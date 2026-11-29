# pmb-task
**Plan my Bash - Task**: an interactive task manager written 100% in Bash.

pmb-task is part of Plan my Bash. Projects get their own tool, [pmb-project](#plan-my-bash), which works on the same task files.

## How to
Open it from the `pmb` home screen or with `pmb task` for the full screen: the list, a task's details and history, single keys for every action, and dialogs for the questions. `./pmb-task.sh` starts the line menu described below, which does the same with numbered menus and typed answers.

The full screen is described in the Plan my Bash documentation (`../pmb-docs/products/pmb-task.md`). The line menu has 3 options:
1. Create Task
2. List Tasks
3. Exit

Tasks are stored as plain text files in `~/.pmb/task`, inside the Plan my Bash data folder.
Set `PMB_HOME` to move the whole Plan my Bash data folder, or `PMB_TASK_DIR` to use a different directory for tasks only.
Set `NO_COLOR` to turn colors off.
Set `PMB_TASK_USER` to choose the name used for "you" (default: your login name, `$USER`).

### Coming from an older version
Tasks used to live in `~/.pmb-task`, and before that, when pmb-task was called taskman, in `~/.taskman`. On the first start, tasks from an older folder are moved to `~/.pmb/task` (the app says so). An older folder that is not moved, because `~/.pmb/task` already exists, is mentioned on every start. The old variables `TASKMAN_DIR` and `TASKMAN_USER` still work; the new names win when both are set.


### Create Task
- Asks for the name of the task (required, any characters allowed)
- Asks for the description of the task
- Asks for priority: Low, Medium (default) or High
- Asks for an optional deadline (`YYYY-MM-DD`, validated)
- Asks who the task is assigned to: you (the default), someone from the list, nobody, or someone new
- Assigns the next free task ID (`TASK00001`, `TASK00002`, ...), state `Open` and a creation timestamp

### List Tasks
- Shows an ASCII table with row number, ID, name, state, priority, deadline, and, when there is room, assignee and creation date
- Type a **row number** (`3`) or a full **ID** (`TASK00003`) to open a task
- `f` filters by state, priority and assignee (anyone, mine, unassigned or a name), `s` sorts by ID, priority, state, deadline, assignee (A to Z, unassigned last) or creation date (newest first)
- Archived tasks are hidden by default (filter on "All states" or "Archived" to see them)
- Subtasks are shown indented (`└`) under their parent, and the parent shows its progress, e.g. `Pynt juletræet (2/3)`
- When a filter matches a subtask but not its parent, the parent is shown in grey for context
- A blank input returns to the menu

### Open Task
- Reached from the list
- Shows ID, name, state, priority, creation timestamp, deadline (with days left or overdue), assignee and description
- `s` changes state, `p` changes priority, `d` sets or removes the deadline, `u` assigns, reassigns or unassigns the task
- `h` shows the task's history: when it was created and every change to state, priority and deadline
- `a` adds a subtask (only on tasks that are not subtasks themselves); it uses the same steps as Create Task
- A subtask shows its parent; a parent lists its subtasks with their state and progress
- Enter returns to the list

### States
`Open` → `In progress` → `Complete`, or `Cancelled`, and finally `Archived` to tuck a task away. Any state can be set from any other, with these rules for subtasks:

- A task cannot be completed while any of its subtasks is `Open` or `In progress`; the open subtasks are listed
- Finishing the last open subtask offers to complete the parent, and reopening a subtask of a completed parent offers to set the parent back to `In progress`
- Cancelling a parent asks whether to cancel its open subtasks too; archiving a parent asks whether to archive its subtasks too
- Subtasks are one level deep. They inherit the parent's project, and take the parent's assignee unless you pick someone else
- A subtask due after its parent gives a warning, but is allowed

### Subtasks
Open a task and press `a` to break it down. Subtasks are ordinary tasks with a `parent:` line in the header, so they can be opened, filtered and sorted like any other task.

### Exit
Exits (Ctrl-D also exits)


## Storage
One file per task in `~/.pmb/task`, named by ID:

```
~/.pmb/task/.counter
~/.pmb/task/.history
~/.pmb/task/users
~/.pmb/task/TASK00001.txt
~/.pmb/task/TASK00002.txt
```

Each file has a small header, a blank line, and a free-form body:

```
name: Clean the living room
status: Open
priority: Medium
created: 2026-11-28 14:05:00
deadline: 2026-12-20

The whole living room must be tidied so we can decorate.
```

- `.history` is an append-only event log, one tab-separated line per event: `timestamp, task ID, event, old value, new value`. Events are `created`, `status`, `priority` and `deadline`, plus `parent` for subtasks, and `assignee` and `project` once those are used. Changes that don't change anything are not logged, and tasks that pre-date the log show "No history recorded".
- Three optional header lines: `parent:` (subtasks), `assignee:` (who the task is for) and `project:` (a project ID such as `PROJ00001`, set by pmb-project). They are only written when set; a missing line means "none". Header lines the app doesn't know are kept when a task is saved.
- IDs come from a counter in `~/.pmb/task/.counter`. They only go up, so an ID is never reused. The counter is locked while it is updated, so tasks created at the same moment (for example from two terminals) always get different IDs.
- Task names live in the header, so they can contain any characters.
- The format is plain text, so it works with `grep`, `cat` and any editor.
- Tasks from the earlier format (`TASK00001 - name.txt`) are migrated automatically on startup.


## Color design manual
Colors only appear in a terminal, and never when `NO_COLOR` is set.

| Color  | Meaning            | Used for                                                  |
|--------|--------------------|-----------------------------------------------------------|
| Red    | Urgent             | Overdue or due-today deadlines, `High` priority           |
| Yellow | Important          | Deadline within 3 days, `Medium` priority, warnings       |
| Green  | Good / Approved    | `Complete` tasks, success messages                        |
| Grey   | Expired / Disabled | `Cancelled` and `Archived` tasks                          |
| Blue   | Information        | Menu, table headers, labels, prompts, `In progress`       |
| Purple | Descriptive text   | Task descriptions                                         |


## Project layout
| File          | Purpose                                              | Status             |
|---------------|------------------------------------------------------|--------------------|
| `pmb-task.sh` | Interactive menu and screens, entry point            | v1, done           |
| `lib/storage.sh` | Reading and writing tasks, event log, date and deadline rules (no output, safe to source) | v1.5, done |
| `tests/regression.sh` | Scripted sessions compared with saved output | v1.5, done |
| `tests/events.sh` | Event log and library tests                      | v1.5, done         |
| `git.sh`      | Git-backed storage (commit on every change)          | v2, planned        |
| `tui.sh`      | The full screen, opened inside pmb-tui                | v3, done           |
| `lib/view.sh` | Filter, sort and the subtask tree, shared by both screens | v3, done       |
| `tests/tui.sh`| Tests for the full screen                            | v3, done           |
| `product.txt` | How pmb-tui shows pmb-task                           | done               |

See `roadmap.md` for the plan.


## Plan my Bash
pmb-task is one tool in the Plan my Bash family:

| Tool          | Purpose                                         | Folder               |
|---------------|-------------------------------------------------|----------------------|
| pmb-task      | Tasks, subtasks, assignees, history             | `pmb-task/` (this one) |
| pmb-project   | Projects that group tasks (milestones, plans)   | `pmb-project/`, planned |

All tools live in one repository, one folder each. The full documentation is in `../pmb-docs/`.

The tools share data only through files. pmb-task owns the task files; pmb-project will own its project records and link tasks to projects through the `project:` header line. pmb-task keeps any header line it doesn't know, so pmb-project can add fields without breaking it.
