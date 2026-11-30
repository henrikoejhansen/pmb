title: Storage library API
attached: pmb-task

# Storage library API

`pmb-task/lib/storage.sh` holds everything that reads or writes tasks, plus the rules for dates, deadlines and subtasks. Any Bash program can source it.

```bash
source /path/to/pmb-task/lib/storage.sh
storage_init || exit 1

add_task "Buy lights" "For the tree" High "2026-12-10"
echo "Created $NEW_TASK_ID"
update_task "$TASK_DIR/$NEW_TASK_ID.txt" status "In progress"
```

## Conventions
- **No output.** Functions never print to the screen (except where a function's job is to print data, such as `task_history`, `generate_task_id` and the text helpers) and never exit. The only exception is a warning on stderr when the event log can't be written.
- **Results in globals.** Functions that load data set global variables with a fixed prefix: `T_` (one task), `R_` (all tasks), `SUB_` (subtasks), `EV_` (one event), `DL_` (deadline).
- **`load_task` overwrites `T_*`.** So do the functions that call it: `update_task`, `load_subtasks`, `add_subtask`. Copy values you need to keep into locals first, or call it in a subshell.
- **Files are paths, tasks are IDs.** Functions that take `FILE` want `$TASK_DIR/TASK00001.txt`; functions that take an ID want `TASK00001`.
- **Return codes.** `0` is success. Other codes are documented per function.
- **Values are not validated.** `update_task` stores what you give it, except that a name is trimmed and never empty. Check values against `STATUSES` and `PRIORITIES`, and dates with `valid_date`, before calling it.

## Constants

| Name           | Value                                                       |
|----------------|-------------------------------------------------------------|
| `STATUSES`     | `("Open" "In progress" "Complete" "Cancelled" "Archived")`  |
| `PRIORITIES`   | `("Low" "Medium" "High")`                                   |
| `LOCK_TIMEOUT` | `10` (seconds)                                              |

## Setup

### `storage_init`
Sets the paths, creates the folder and counter if needed, moves tasks from an older folder (`~/.pmb-task`, then `~/.taskman`) to `$PMB_HOME/task`, and migrates old-format task files. Prints nothing.

| Sets              | Meaning                                                                 |
|-------------------|-------------------------------------------------------------------------|
| `PMB_HOME`        | The Plan my Bash data folder (`PMB_HOME`, default `~/.pmb`)             |
| `TASK_DIR`        | The task folder: `PMB_TASK_DIR`, else `TASKMAN_DIR`, else `$PMB_HOME/task` |
| `COUNTER_FILE`    | `$TASK_DIR/.counter`                                                    |
| `HISTORY_FILE`    | `$TASK_DIR/.history`                                                    |
| `USERS_FILE`      | `$TASK_DIR/users`                                                       |
| `MIGRATED_COUNT`  | How many old-format tasks were converted                                |
| `DIR_MOVED_FROM`  | The older folder that was just moved, if any; otherwise empty           |
| `OLD_DIR_LEFT`    | An older folder that still exists but was not moved (the first found); otherwise empty |

Returns 1 if the folder can't be created.

## Reading tasks

### `load_task FILE`
Reads a task's header into `T_ID`, `T_NAME`, `T_STATUS`, `T_PRIORITY`, `T_CREATED`, `T_DEADLINE`, `T_PARENT`, `T_ASSIGNEE` and `T_PROJECT`. Missing fields are empty, except `T_STATUS` (`Open`) and `T_PRIORITY` (`Medium`). Unknown header lines are collected in `T_EXTRA`.

### `task_body FILE`
Prints everything below the header.

### `load_rows`
Loads every task into parallel arrays, one entry per task, in file order: `R_ID`, `R_NAME`, `R_STATUS`, `R_PRIO`, `R_DEADLINE`, `R_CREATED` (date only, `YYYY-MM-DD`), `R_PARENT`, `R_ASSIGNEE`, `R_PROJECT`.

## Creating tasks

### `add_task NAME DESCRIPTION PRIORITY DEADLINE [PARENT ASSIGNEE PROJECT]`
Creates a task with state `Open`, a new ID and the current time, and logs it. Sets `NEW_TASK_ID`. Returns 1 if no ID could be taken (lock timeout) or the file couldn't be written.

`add_task` does not check subtask rules; use `add_subtask` for subtasks.

### `add_subtask PARENT_ID NAME DESCRIPTION PRIORITY DEADLINE [ASSIGNEE]`
Creates a subtask. It inherits the parent's project, and the parent's assignee unless `ASSIGNEE` is given (an empty `ASSIGNEE` means unassigned). Sets `NEW_TASK_ID`.

| Returns | Meaning                                |
|---------|----------------------------------------|
| 0       | Created                                |
| 1       | Could not be saved                     |
| 2       | The parent does not exist              |
| 3       | The parent is itself a subtask         |
| 4       | The parent is `Complete`               |

## Changing tasks

### `update_task FILE KEY VALUE`
Changes one field of a task, keeps everything else (including unknown header lines), and logs the change. `KEY` is `status`, `priority`, `deadline`, `parent`, `assignee`, `project`, `name` or `description`. An empty `VALUE` clears the field. Setting the value the field already has does nothing and logs nothing.

- **`name`** is trimmed, and tabs and newlines become spaces, as when a task is created. A name that is empty after trimming is refused.
- **`description`** replaces the body, and is kept as given, lines included; trailing newlines are dropped. An empty `VALUE` leaves the body empty.

| Returns | Meaning                                                                         |
|---------|---------------------------------------------------------------------------------|
| 0       | Changed, or nothing to change                                                   |
| 1       | Unknown `KEY`, or the file could not be saved                                   |
| 2       | Refused: `VALUE` is `Complete` and the task still has open subtasks. `BLOCKERS` holds their IDs. Nothing is changed or logged. |
| 3       | Refused: `KEY` is `name` and `VALUE` is empty after trimming. Nothing is changed or logged. |

`update_task` enforces the completion rule only. Cascading a cancel or archive to subtasks, and completing a parent when its last subtask is done, are up to the caller.

### `write_task FILE NAME STATUS PRIORITY CREATED DEADLINE BODY [PARENT ASSIGNEE PROJECT]`
Writes a whole task file, replacing what is there. Logs nothing and drops unknown header lines. Low level: prefer `add_task` and `update_task`.

### `save_task FILE BODY`
Writes the header from the current `T_*` variables (including `T_EXTRA`), then `BODY`, through a temporary file. Low level.

## Subtasks

### `subtask_ids PARENT_ID`
Prints the IDs of the task's subtasks, one per line, in ID order. Only headers are searched, so a description containing `parent:` never counts.

### `load_subtasks PARENT_ID`

| Sets            | Meaning                                                          |
|-----------------|------------------------------------------------------------------|
| `SUB_IDS`, `SUB_NAMES`, `SUB_STATUSES`, `SUB_DEADLINES` | The subtasks, in ID order    |
| `SUB_OPEN`      | IDs of subtasks that are `Open` or `In progress`                 |
| `SUB_DONE`      | Number of `Complete` subtasks                                    |
| `SUB_COUNTED`   | Number of subtasks that are not `Cancelled` or `Archived`        |

Progress is `SUB_DONE/SUB_COUNTED`.

### `is_open_status STATUS`
True for `Open` and `In progress`.

## Event log

### `log_event TASK_ID EVENT OLD NEW [TIMESTAMP]`
Appends one event. Tabs and newlines in values become spaces. If the log can't be written, prints a warning on stderr and returns 0, so the change itself is never lost. `add_task` and `update_task` call this for you.

### `task_history TASK_ID`
Prints that task's event lines, oldest first. Prints nothing if there are none.

### `parse_event LINE`
Splits an event line into `EV_TS`, `EV_ID`, `EV_EVENT`, `EV_OLD`, `EV_NEW`. Handles empty fields correctly.

```bash
while IFS= read -r line; do
	parse_event "$line"
	echo "$EV_TS $EV_EVENT: $EV_OLD -> $EV_NEW"
done < <(task_history TASK00001)
```

## Dates and deadlines

### `valid_date DATE`
True for a real `YYYY-MM-DD` date, checking month lengths and leap years.

### `date_to_days DATE`
Prints the number of days since 1970-01-01. Pure Bash, the same on Linux and macOS.

### `refresh_today`
Sets `TODAY_DAYS` to today as a day number. Call it before `deadline_level`.

### `deadline_level DEADLINE STATUS`
The deadline rule, shared by every program. Sets `DL_LEVEL` and `DL_DIFF` (days until the deadline; negative when overdue).

| `DL_LEVEL` | When                                     |
|------------|------------------------------------------|
| `none`     | No deadline                              |
| `inactive` | The task is `Cancelled` or `Archived`    |
| `done`     | The task is `Complete`                   |
| `overdue`  | The deadline has passed                  |
| `today`    | Due today                                |
| `soon`     | Due in 1 to 3 days                       |
| `later`    | Due in more than 3 days                  |

### `deadline_after A B`
True when both dates are set and `A` is later than `B`.

### `fmt_days N`
Prints `1 day` or `N days`.

## IDs and locking

### `generate_task_id`
Prints the next free task ID, holding the counter lock. Returns 1 if the lock couldn't be taken within `LOCK_TIMEOUT`.

### `with_lock LOCKFILE COMMAND [ARG...]`
Runs `COMMAND` while holding a lock: `flock` if available, otherwise a `mkdir` lock with stale-lock takeover. Returns the command's status, or 1 on timeout. Set `PMB_TASK_LOCK=mkdir` to force the fallback.

## Users

### `current_user`
Prints the current user: `PMB_TASK_USER`, else `TASKMAN_USER`, else `$USER`, else `id -un`. Trimmed, one line.

### `load_users`
Sets `KNOWN_USERS`: the current user first, then the users file in its own order, without blanks or duplicates.

### `add_user NAME`
Adds a name to the users file if it isn't there yet. Returns 1 for an empty name.

## The view library: lib/view.sh
`lib/view.sh` is how tasks are *shown*, shared by the line menu and the full screen. Like `storage.sh` it only defines functions. It reads the `C_*` color variables, which the caller sets (empty for no color).

| Name | What it does |
|------|--------------|
| `FILTER_STATUS`, `FILTER_PRIORITY`, `FILTER_ASSIGNEE`, `FILTER_ASSIGNEE_NAME`, `SORT_KEY` | The view settings, with their defaults; the caller changes them |
| `build_view` | From the `R_*` arrays (see `load_rows`), sets `VIEW` (row order, subtasks under their parent), `VIEW_KIND` (`top`, `sub` or `context`), and each parent's progress in `P_DONE`/`P_COUNT` |
| `view_name ROW WIDTH` | A row's name as shown: `└ ` for subtasks, ` (2/5)` progress for parents, cut to `WIDTH` |
| `filter_label` | The filter in words, e.g. `all except Archived, any priority, mine` |
| `task_visible STATUS PRIORITY ASSIGNEE` | Whether a task matches the filter (needs `ME`, the current user) |
| `deadline_info DEADLINE STATUS` | `DL_NOTE` (e.g. `due in 2 days`) and `DL_COLOR`, from `deadline_level` |
| `status_color STATUS`, `priority_color PRIORITY STATUS` | The color for a state or priority, following the color design manual |
| `name_of ID` | A task's name, without changing the caller's `T_*` |
| `truncate TEXT WIDTH` | `TEXT` cut to `WIDTH`, ending in `...` |

## Text helpers

| Function          | Prints                                               |
|-------------------|------------------------------------------------------|
| `trim TEXT`       | `TEXT` without leading and trailing whitespace       |
| `one_line TEXT`   | `TEXT` with newlines and carriage returns as spaces  |
