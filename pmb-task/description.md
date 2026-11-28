# Bash Task
An interactive Task Manager written 100% in Bash

## How to
Launch with `bashtask` (or `./taskman.sh`).

Select one of 4 options:
1. Create Task
2. Open Task
3. See Tasks
4. Exit

Tasks are stored as plain text files in `~/.taskman`.
Set `TASKMAN_DIR` to use a different directory.


### Create Task
- Asks for name of task (required)
- Asks for description of task
    - Multi-line, with arrow keys and line editing
    - Finish with an empty line
- Asks for priority
    - Low
    - Medium
    - High

### Open Task
- Asks for Task number, or `l` to show the list of tasks
- List of Tasks is same as "See Tasks"
- Shows the task, then offers:
    - `e` edit the task file in `$EDITOR` (falls back to vim)
    - `d` mark done / reopen
    - `x` delete (asks for confirmation)
    - `b` back

### See Tasks
- Shows lists of Tasks
    - Number, done mark `[ ]` / `[x]`, priority and name
- Input to select a task (opens it like "Open Task")

### Exit
Exits


## Storage
One file per task, named by ID: `~/.taskman/TASK00001.txt`.

```
name: Clean the living room
priority: Medium
status: open
created: 2026-11-28 14:05:00

Free-form, multi-line description goes here.
Everything after the first blank line is the body.
```

- IDs are never typed by hand in the filename, so task names can contain any characters.
- The format is plain text, so it works with `grep`, `cat` and any editor.


## Project layout
| File          | Purpose                                              | Status      |
|---------------|------------------------------------------------------|-------------|
| `taskman.sh`  | Storage backend, interactive menu, entry point       | v1, done    |
| `git.sh`      | Git-backed storage (commit on every change)          | v2, planned |
| `tui.sh`      | Full-screen terminal client                          | v3, planned |

See `roadmap.md` for the plan.
