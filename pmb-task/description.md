# Bash Task
An interactive Task Manager written 100% in Bash

## How to
Launch with `./taskman.sh`.

Select one of 3 options:
1. Create Task
2. List Tasks
3. Exit

Tasks are stored as plain text files in `~/.taskman`.


### Create Task
- Asks for the name of the task (required; whitespace is trimmed, `/` is replaced with `-`)
- Asks for the description of the task
- Assigns the next free task ID (`TASK00001`, `TASK00002`, ...)

### List Tasks
- Shows an ASCII table of all tasks with ID, name and creation date
- Input to select a task, by number (`3`, `00003`) or full ID (`TASK00003`)
- Selecting a task opens it
- A blank input returns to the menu

### Open Task
- Reached from the list
- Shows ID, name, creation date and description
- Press Enter to return

### Exit
Exits


## Storage
One file per task in `~/.taskman`, named by ID and name:

```
~/.taskman/.counter
~/.taskman/TASK00001 - Clean the living room.txt
~/.taskman/TASK00002 - Buy presents.txt
```

The file body is the task description:

```
The whole living room must be tidied so we can decorate.
```

- IDs come from a counter in `~/.taskman/.counter`. They only go up, so an ID is never reused, even if a task is deleted.
- The creation date shown is the file's modification time. A proper stored timestamp is planned.
- The format is plain text, so it works with `grep`, `cat` and any editor.


## Planned storage format
State, creation timestamp and deadline need somewhere to live, so tasks will get a small metadata header followed by a free-form body, and the filename will become just the ID (task names can then contain any characters):

```
name: Clean the living room
status: Open
created: 2026-11-28 14:05:00
deadline: 2026-12-20

The whole living room must be tidied so we can decorate.
```

Allowed states: `Open`, `In progress`, `Complete`, `Cancelled`, `Archived`.
Priority (`Low`, `Medium`, `High`) is also planned. See `roadmap.md`.


## Color design manual
Colors are planned (see `roadmap.md`). They follow a fixed set of meanings:

| Color  | Meaning            |
|--------|--------------------|
| Red    | Urgent             |
| Yellow | Important          |
| Green  | Good / Approved    |
| Grey   | Expired / Disabled |
| Blue   | Information        |
| Purple | Descriptive text   |


## Project layout
| File          | Purpose                                              | Status             |
|---------------|------------------------------------------------------|--------------------|
| `taskman.sh`  | Storage backend, interactive menu, entry point       | v1, in progress    |
| `git.sh`      | Git-backed storage (commit on every change)          | v2, planned        |
| `tui.sh`      | Full-screen terminal client                          | v3, planned        |

See `roadmap.md` for the plan.
