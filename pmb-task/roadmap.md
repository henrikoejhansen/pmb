# pmb-task roadmap
Each open item below has a feature in [pmb-docs/features](../pmb-docs/features/README.md): the report is FEAT00003, notifications FEAT00004, projects in tasks FEAT00007, search FEAT00014, editing FEAT00016, deleting FEAT00017, Git FEAT00018, subcommands FEAT00019, ShellCheck FEAT00020, the README demo FEAT00021 and the install script FEAT00002. The missing color recording is [ISSUE00006](../pmb-docs/issues/ISSUE00006.md).

pmb-task (Plan my Bash - Task) was called taskman until v1.5. The script is now `pmb-task.sh`, tasks live in `~/.pmb/task`, inside the shared Plan my Bash data folder (tasks in `~/.pmb-task` or `~/.taskman` are moved there on first start), and the variables are `PMB_TASK_DIR` and `PMB_TASK_USER` (the old `TASKMAN_*` names still work). Projects are a separate tool, pmb-project; see section 5 of v1.5.

## v1: Local and plain text (complete)
Fully local, saved as plain text in `~/.pmb/task`.

- [x] Interactive menu: Create, List, Exit (a task is opened from the list)
- [x] One file per task with a metadata header and a free-form body (`TASK00001.txt`)
- [x] Collision-safe IDs: a persistent counter in `~/.pmb/task/.counter`, so IDs are never reused, even after a task is deleted
- [x] Input handling: names are trimmed, empty names are rejected, and Danish characters (å, æ, ø) align correctly in the table
- [x] **State on tasks**: `Open`, `In progress`, `Complete`, `Cancelled`, `Archived`
  - [x] New tasks start as `Open`
  - [x] Change state when a task is opened
  - [x] State shown in the list
  - [x] `Archived` tasks hidden from the default list, shown via the filter
- [x] **Row numbers in the list**: type `3` instead of `TASK00003` (full IDs still work, and can open hidden tasks)
- [x] **Color coding** following the design manual below
  - [x] One central place for color definitions
  - [x] Colors only on a terminal, and never when `NO_COLOR` is set
  - [x] Padding computed before coloring, so the table stays aligned
- [x] **Creation timestamp** stored in the task file (`created:`)
- [x] Metadata header with `name`, `status`, `priority`, `created`, `deadline`
- [x] Automatic migration of tasks from the old `TASK00001 - name.txt` format
- [x] **Deadline**: optional at creation, validated (month lengths and leap years), changeable or removable later, overdue and due-soon highlighting
- [x] Priority (Low, Medium, High): chosen at creation, changeable later
- [x] Sort the list by ID, priority, state or deadline
- [x] Filter the list by state and by priority
- [x] `PMB_TASK_DIR` environment variable to override `~/.pmb/task`
- [x] Ctrl-D (end of input) exits cleanly instead of looping

### Behavior notes
- Row numbers (`#`) are positions in the *current* view and change with filter and sort. IDs never change.
- The Created column is hidden automatically on terminals too narrow to fit it. The date is always shown when opening a task.
- Long names are truncated in the list to fit the terminal width.
- Deadline highlighting only applies to active tasks (`Open`, `In progress`). `Complete` tasks are not highlighted, and `Cancelled` and `Archived` tasks are grey.

### Color design manual
| Color  | Meaning            | Used for                                                        |
|--------|--------------------|-----------------------------------------------------------------|
| Red    | Urgent             | Overdue or due-today deadlines, `High` priority                 |
| Yellow | Important          | Deadline within 3 days, `Medium` priority, input warnings       |
| Green  | Good / Approved    | `Complete` tasks, success messages                              |
| Grey   | Expired / Disabled | `Cancelled` and `Archived` tasks                                |
| Blue   | Information        | Menu, table headers, labels, prompts, `In progress`             |
| Purple | Descriptive text   | Task descriptions                                               |

## v1.5: Subtasks, users, notifications and reports (in progress)
Tasks can be broken down, handed to someone, watched for deadlines, reported on, and linked to a project from pmb-project. Everything stays plain text, and tasks created in v1 keep working unchanged.

### Groundwork (do first)
The daemon and the report both need the same storage code as the menu, and the app and the daemon will run at the same time, so a few foundations come first.

- [x] Split `pmb-task.sh` into a storage library (`lib/storage.sh`) and the menu, so the daemon and report can reuse it (pulled forward from v3)
  - [x] The deadline rule now lives in the library as `deadline_level`; the menu only maps levels to colors, and the daemon will reuse the same rule
  - [x] The library only defines functions; `storage_init` does the setup, so it can be sourced without side effects
- [x] New optional header fields, all backward compatible (a missing field means "none"): `parent`, `assignee`, `project`
  - [x] Only written when set, so v1 files are rewritten byte for byte as before
  - [x] Read, changed, cleared and logged through the library (`load_task`, `update_task`, `add_task`, `load_rows`); not shown in the menu yet, that comes with sections 1, 2 and 5
  - [x] Header lines with an unknown key are kept when a task is rewritten, so a later version or the project tool can add fields safely
- [x] Append-only event log `~/.pmb/task/.history`: timestamp, task ID, event, old value, new value. Written on create and on every change. The report view depends on it.
  - [x] `[h] History` in the open-task screen shows a task's timeline
  - [x] Changes that don't change anything are not logged; migrated tasks get no invented history
- [x] Locking around the ID counter: `flock` where available, with a `mkdir`-based lock as fallback (macOS has no `flock`)
  - [x] A lock left behind by a process that died is taken over; a lock that is held gives up after 10 seconds and the task is not created
  - [x] The counter skips IDs whose file already exists, so a reset or damaged counter can never overwrite a task
  - [x] Checked with 30 parallel creates, with both lock types
- [x] Existing v1 tasks open, list and migrate without the new fields (checked by `tests/regression.sh`)
  - [x] Expected output recorded from the V1 release (`d9c672b`), so the split is checked against real V1 behavior: a full session at 100 and 60 columns, and migration of old-format tasks
  - [ ] Expected output for the color test (`color-pty`): needs the `script` command, and must be recorded from the current code, since the open-task prompt now includes `[h] History`
- [x] `tests/events.sh`: event log and library tests, including 40 parallel log appends with no interleaved lines

The groundwork is done, apart from the color test's expected output. Appending a single log line is safe without a lock (covered by `tests/events.sh`). Two processes changing the *same task* at the same moment can still lose one of the changes; that is acceptable while the daemon only reads tasks, and should be revisited if it ever writes them.

### 1. Tasks and subtasks (done)
A task with subtasks can only be completed when every subtask is `Complete` or `Cancelled`.

- [x] `parent:` header field holding another task's ID
- [x] "Add subtask" action when a task is open (same create flow, parent pre-filled)
- [x] List shows subtasks indented under their parent; the parent shows progress, e.g. `2/5`
- [x] Completion rule: a parent cannot become `Complete` while any subtask is still `Open` or `In progress`; the message lists the blocking subtasks
- [x] When the last open subtask is finished, offer to complete the parent
- [x] Cancelling or archiving a parent asks what to do with its open subtasks
- [x] Subtasks inherit the parent's project and can inherit its assignee; a subtask deadline later than the parent's deadline gives a warning
- [x] Filters and sorting keep working: a matching subtask is shown under its parent, with the parent in grey as context
- [x] One level of nesting to start with (see "Decisions to make")

#### Behavior notes
- The completion rule lives in the library (`update_task` refuses, `BLOCKERS` names the subtasks), so the daemon and later subcommands follow it too.
- Progress counts `Complete` subtasks out of all subtasks except `Cancelled` and `Archived` ones. A task with no counted subtasks shows no progress.
- Cancelling a parent offers to cancel its open subtasks. Archiving a parent offers to archive every subtask not yet archived, so the group disappears together. Both can be declined, or the change abandoned.
- Reopening a subtask of a `Complete` parent offers to set the parent back to `In progress`, so a complete parent never hides open work.
- Subtasks cannot be added to a `Complete` parent, or to a subtask.
- A subtask takes the parent's assignee by default, and another one can be picked when it is created.
- Deadline warnings appear when a subtask is created or given a deadline after its parent's, and when a parent's new deadline is earlier than an open subtask's.
- Sorting orders parents among each other and subtasks within their parent; subtasks never move away from their parent.
- A subtask whose parent is missing is shown as a top-level task.
- On narrow terminals the progress is dropped before a parent's name is cut below 6 characters.
- Checked by `tests/events.sh` (library rules) and the `subtasks` sessions in `tests/regression.sh`, recorded from this version.

### 2. Assign tasks to users (done)
- [x] `assignee:` header field (a name, not an OS account)
- [x] New tasks default to the current user (`$USER`, overridable with `PMB_TASK_USER`), and can be left unassigned
- [x] Known users in `~/.pmb/task/users` (one per line): pick from the list or add a new one
- [x] Assign and reassign when a task is open
- [x] Assignee column in the list (hidden on narrow terminals, like Created)
- [x] Filter by assignee, "mine" and "unassigned"
- [x] Assignments recorded in the event log

#### Behavior notes
- The picker lists the current user first, then the users file in its own order, then "Unassigned" and "Someone new". Enter keeps the default: the current user for a new task, the parent's assignee for a subtask, the current assignee when reassigning.
- A name that is no longer in the users file still shows up as the default when reassigning, so it is never lost by accident.
- New names are trimmed and added to the users file once. The current user is never written to it.
- `[u] Assignee` in the open-task screen assigns, reassigns or unassigns. Reassigning a parent leaves its subtasks as they are.
- The Assignee column appears once any task has an assignee, whatever the filter, so columns don't jump between views. When space is short, Created is dropped before Assignee; both are always shown when a task is opened.
- The list can also be sorted by assignee (A to Z ignoring case, unassigned last) and by creation date (newest first, since oldest first is the same as sorting by ID). Subtasks stay under their parent and are sorted the same way.
- The assignee filter is a third question after state and priority (Enter leaves it unchanged). It offers Anyone, Mine, Unassigned, and every known or used name. The list header only mentions it when it narrows the list.
- The tests run as `PMB_TASK_USER=tester`, so the recorded output is the same on every machine. Adding this step and column changed the recorded output of every session; the diff was checked to contain only those changes.

### 3. Notification daemon
Tasks with deadlines generate notifications.

- [ ] `pmb-taskd.sh`, sourcing the storage library
- [ ] One-shot mode (`pmb-taskd.sh --once`) for cron or a systemd timer, and a loop mode (`start`, `stop`, `status`, with a PID file in `~/.pmb/task`)
- [ ] Rules: notify when a deadline is 3 days away, when it is due today, and when it is overdue
- [ ] Only active tasks (`Open`, `In progress`) and only tasks assigned to the current user or unassigned
- [ ] Each notification is sent once per level per task, tracked in `~/.pmb/task/.notified`; the record resets when the deadline changes
- [ ] Delivery: `notify-send` on Linux, `osascript` on macOS, with `~/.pmb/task/notifications.log` as the fallback
- [ ] A one-line summary when the app starts, e.g. "2 overdue, 1 due today", using the same rules
- [ ] Settings in `~/.pmb/task/config`: check interval and lead time in days

### 4. Report view
A historical overview of all tasks. Unlike the normal list, it includes `Complete` and `Archived` tasks.

- [ ] New menu option: Report
- [ ] Summary: tasks by state and priority, currently overdue, created versus completed in the period
- [ ] Time range: last 7 days, last 30 days, this year, or a custom range
- [ ] Per-task timeline from the event log: created, state changes, deadline changes, reassignments
- [ ] Breakdown per assignee (per project follows once pmb-project exists, see section 5)
- [ ] Metrics: average time from created to complete, deadlines met versus missed
- [ ] Export to Markdown (moved up from "Ideas for later")
- [ ] Tasks that pre-date the event log are included from their `created` date and current state, marked as "no history"

### 5. Projects: moved to pmb-project
Projects become their own tool, **pmb-project** (Plan my Bash - Project), in its own folder, `pmb-project/`, of the Plan my Bash repository. pmb-task keeps only the task side of the link. The two tools share data through files, so neither depends on the other's code.

Done here:
- [x] Optional `project:` field on tasks holding a project ID, e.g. `PROJ00001`
- [x] Subtasks inherit their parent's project
- [x] Header lines pmb-task doesn't know are kept when a task is saved, so pmb-project can add fields without breaking pmb-task

Still to do here, once pmb-project defines its record format:
- [ ] The task file format (header fields, event log, IDs and counter) documented as a stable contract for pmb-project
- [ ] Project shown in the task view, and as a column and filter in the list
- [ ] A missing or archived project never breaks a task: the reference is kept and shown as unknown or grey
- [ ] Report grouped by project (see section 4)

Moved to pmb-project:
- Project records (`PROJ00001` with `name`, `status`, `created` and a free-form body, with their own counter) and where they are stored
- Creating, listing and archiving projects
- Linking and unlinking tasks, by writing the `project:` line of pmb-task's files (through pmb-task's storage library or the documented format)
- Milestones, plans and progress

### Suggested order
1. Groundwork (done)
2. Subtasks (done)
3. Assignee (done)
4. Report, now that history, subtasks and assignees exist; the per-project breakdown waits for pmb-project
5. Notification daemon, which needs the library and the assignee
6. Showing projects (section 5), once pmb-project defines its records

### Decisions to make
- **Subtask depth:** decided: one level, revisit later.
- **Cancelling a parent:** decided: ask.
- **Daemon style:** a long-running loop, or a scheduler running a one-shot check? Proposal: build the one-shot first, since the loop is a thin wrapper around it.
- **Users:** free-text names, or tied to OS accounts? Proposal: names, because sharing between machines only arrives with git in v2.

## v2: Git-backed
Your tasks become a repository, with history and optional sync.

- [ ] `git.sh`, sourced by `pmb-task.sh`
- [ ] `git init` on first run if `~/.pmb` (all Plan my Bash data) is not a repository
- [ ] Meaningful commit messages ("Create TASK00003", "Complete TASK00001")
- [ ] History view for a task (`git log` on its file)
- [ ] Undo the last change
- [ ] Optional remote: `sync` command to pull and push
- [ ] Conflict handling, which is easy because each task is its own file
- [ ] `.gitattributes` with `merge=union` for the append-only `.history`, and a `.gitignore` for machine-local files (`.notified`, daemon PID file, `notifications.log`)

The v1.5 event log keeps feeding the report view. Git history complements it with file-level history and undo.

## v3: Full-screen client (done)
pmb-task's full screen (`tui.sh`), opened inside pmb-tui, the Plan my Bash full screen started by `pmb`, or with `pmb task`. A real TUI on top of the same backend. No dependencies, only `tput` and ANSI escapes.

- [x] `tui.sh`: full screen, task list, detail pane for the selected task, message line, key line
- [x] Navigation with `j` / `k` (and arrows, `g` / `G`); Enter opens a task with its subtasks and history
- [x] Single-key commands: `n` new, `a` subtask, `s` state, `p` priority, `d` deadline, `u` assignee, `f` filter, `o` sort, `?` keys, `q` back
- [x] Dialogs for every question, with the same rules as the line menu (completion rule, cascades, parent prompts, deadline warnings)
- [x] Colors by state and priority, reusing the v1 color manual
- [x] Subtask tree with progress, assignee and project visible in the list and task view
- [x] Always restore the terminal on exit or Ctrl-C (`trap`); runs inside pmb without leaving its full screen
- [x] List logic shared with the line menu (`lib/view.sh`), so the two can't drift apart
- [ ] `e` edit name and description, `x` delete (both still "Ideas for later")
- [ ] `/` search

## v4: Polish

- [ ] Non-interactive subcommands: `pmb-task add`, `pmb-task list --done`, `pmb-task done 3`, `--help`
- [ ] `pmb-task` launcher / install script
- [ ] ShellCheck-clean
- [ ] Tests with `bats`, using a temporary `PMB_TASK_DIR`, including the subtask completion rule and the notification rules (with a fake clock). The plain-Bash tests in `tests/` (v1.5) already use a temporary `PMB_TASK_DIR` and can be ported.
- [ ] README with demo

## Ideas for later
- Edit name and description from inside the app
- Delete a task for good (today: set it to `Archived` or `Cancelled`)
- "Due soon" view
- Tags
- Deeper subtask nesting
