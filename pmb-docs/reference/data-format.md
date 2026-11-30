title: Data format
attached: plan-my-bash

# Data format

This page describes the files Plan my Bash writes. It is the contract between Plan my Bash tools: pmb-tui, pmb-task, pmb-project, pmb-calendar and any script of your own can rely on it.

> **Stability.** The record format, the task files and the event log are stable as described here. New optional header fields may be added; existing fields will not change meaning. Anything marked *internal* may change.

## The record format
Every Plan my Bash file uses one format: a **header** of `key: value` lines, a **blank line**, and a free-form **body**.

```
name: Decorate the Christmas tree
status: Open

Anything below the blank line is the body.
```

Tasks, product descriptions and docs all follow it, and so will projects and users.

### Reading
- The header ends at the **first empty line**. Everything after it is the body.
- The key is everything before the first `:`. One space after the colon is removed; the rest is the value, so values may contain colons.
- A missing key means "none" (or the default the record type defines).
- Ignore header lines you don't know.

### Writing
- Write the known keys first, in the order the record type defines.
- **Keep header lines you don't know**, after the known ones, exactly as they were. This is how tools add their own fields without breaking each other.
- Values are a single line. Replace newlines and carriage returns with spaces.
- Write to a temporary file in the same folder and `mv` it into place, so no reader ever sees half a file.

The shell code for reading is in `pmb-tui/lib/records.sh` (`read_record`, `header_value`) and, for tasks, in pmb-task's [storage library](../developer/storage-api.md).

## The data folder
All Plan my Bash data lives in one folder, `~/.pmb` by default, or the folder in `PMB_HOME` (see [Configuration](configuration.md)). Each tool has a subfolder named after it:

```
~/.pmb/
├── task/          pmb-task
├── project/       pmb-project (planned)
├── calendar/      pmb-calendar (planned, if it needs any)
├── user/          pmb-user (planned)
└── docs/          pmb-docs (planned)
```

A tool only writes inside its own subfolder, except where this page says otherwise (pmb-project writing the `project:` line of tasks).

### The task folder

```
~/.pmb/task/
├── TASK00001.txt      one file per task
├── TASK00002.txt
├── .counter           the last ID handed out
├── .counter.lock      lock file for the counter (internal)
├── .history           the event log
└── users              known people, one name per line
```

`PMB_TASK_DIR` points pmb-task at another folder directly.

## Product descriptions
Each product folder in the repository (`pmb-task/`, `pmb-project/`, ...) has a `product.txt` describing it. [pmb-tui](../products/pmb-tui.md) builds its home screen from these files.

```
name: pmb-task
title: Task
summary: Tasks, subtasks, priorities, deadlines, assignees and history
status: available
entry: pmb-task.sh
screen: tui.sh
order: 1

Break your work into tasks and subtasks. ...
```

| Field     | Meaning                                                    | Default when missing   |
|-----------|------------------------------------------------------------|------------------------|
| `name`    | The product's name, `pmb-<name>`                           | the folder name        |
| `title`   | The short name shown on the home screen                    | the name               |
| `summary` | One line about the product                                 | empty                  |
| `status`  | `available` or `planned`                                   | `planned`              |
| `entry`   | The script that starts it, relative to the product folder  | none                   |
| `screen`  | Optional: its full screen, which pmb opens inside its own full screen | none (the entry runs in the normal terminal) |
| `order`   | Its position in lists, lowest first                        | after the numbered ones|

The body is the longer description shown in the details pane. A product is available when `status` is `available` and the `entry` script exists.

## Task files
One file per task, named after its ID: `TASK00001.txt`.

```
name: Decorate the Christmas tree
status: In progress
priority: Medium
created: 2026-11-29 14:05:00
deadline: 2026-12-20
assignee: Henrik
project: PROJ00001

The whole family helps.
Lights are in the attic.
```

### Header fields

| Field      | Required | Values                                                     | Default when missing |
|------------|----------|------------------------------------------------------------|----------------------|
| `name`     | yes      | Any text on one line                                       | empty                |
| `status`   | yes      | `Open`, `In progress`, `Complete`, `Cancelled`, `Archived` | `Open`               |
| `priority` | yes      | `Low`, `Medium`, `High`                                    | `Medium`             |
| `created`  | yes      | `YYYY-MM-DD HH:MM:SS`, local time                          | unknown              |
| `deadline` | yes      | `YYYY-MM-DD`, or empty (`deadline:`)                       | none                 |
| `parent`   | no       | The ID of the parent task (subtasks only)                  | none                 |
| `assignee` | no       | A person's name                                            | unassigned           |
| `project`  | no       | A project ID from pmb-project, e.g. `PROJ00001`             | no project           |

Task files follow the [record format](#the-record-format), plus:

- Write the fields in the order above: `name`, `status`, `priority`, `created`, `deadline`, then `parent`, `assignee`, `project` if set, then unknown lines.
- `deadline:` is always written, with an empty value when there is no deadline. `parent`, `assignee` and `project` are only written when they have a value.
- When you change a field, add an event to the [event log](#the-event-log).

### Subtasks
A subtask is a task with a `parent:` line. Subtasks are one level deep: a parent never has a `parent:` line itself. When reading, treat a task whose parent is missing, or is itself a subtask, as a top-level task.

### Older formats and locations
- The first version stored tasks as `TASK00001 - name.txt` with only a body. pmb-task converts these on startup: the name comes from the file name, the creation time from the file's modification time, and the state and priority are set to `Open` and `Medium`.
- Tasks used to live in `~/.pmb-task`, and before that in `~/.taskman`. pmb-task moves them to `~/.pmb/task` on its first start.

## The event log
`.history` records every change to every task. It is **append-only**: lines are added, never changed or removed.

Each line is one event with five **tab-separated** fields:

```
TIMESTAMP            TASK_ID    EVENT     OLD   NEW
2026-11-29 14:05:00  TASK00001  created         Decorate the Christmas tree
2026-11-29 14:05:00  TASK00001  priority        Medium
2026-11-29 14:05:00  TASK00001  deadline        2026-12-20
2026-12-02 09:12:44  TASK00001  status    Open  In progress
```

| Event      | OLD             | NEW                   |
|------------|-----------------|-----------------------|
| `created`  | empty           | the task's name       |
| `status`   | the old state   | the new state         |
| `priority` | the old priority| the new priority      |
| `deadline` | the old date    | the new date          |
| `parent`   | the old parent  | the new parent        |
| `assignee` | the old name    | the new name          |
| `project`  | the old project | the new project       |
| `name`     | the old name    | the new name          |
| `description` | the old description | the new description |

- An empty OLD means the field was set for the first time. An empty NEW means it was removed.
- **A new task** logs `created`, then its starting `priority`, plus `deadline`, `parent`, `assignee` and `project` if set, all with the creation timestamp and an empty OLD. Its starting state is always `Open` and is not logged.
- **A change that changes nothing** (setting the value a field already has) is not logged.
- **Tabs and newlines** in values are written as spaces, so every event is exactly one line of five fields.
- **Tasks from before the log existed** have no events. Nothing is invented for them.
- **Writing.** Append one complete line with a single write (`>>`). Appending one line at a time is safe without a lock.
- **Reading.** Fields can be empty, so split on every tab. `awk -F'\t'` works; Bash `read` with a tab `IFS` merges empty fields and must not be used.

Find every change to one task:

```bash
awk -F'\t' '$2 == "TASK00001"' ~/.pmb/task/.history
```

## IDs
Every Plan my Bash ID has the same shape: a prefix in capitals naming the record type, then a number padded to **five digits**.

| Record   | Prefix | Example     |
|----------|--------|-------------|
| Task     | `TASK` | `TASK00001` |
| Project  | `PROJ` | `PROJ00001` (planned) |
| User     | `USER` | `USER00001` (planned, if users get IDs) |
| Doc      | `DOC`  | `DOC00001` (planned, if docs get IDs) |
| Issue    | `ISSUE`| `ISSUE00001` (see [Issues](../issues/README.md)) |
| Feature  | `FEAT` | `FEAT00001` (see [Features](../features/README.md)) |

Past 99999 the number simply grows (`TASK100000`); IDs are never cut or reused. Typing an ID is forgiving where a tool reads it from you: pmb-task accepts `task3` for `TASK00003`.

## The task counter
- Task IDs are `TASK` followed by a five-digit number: `TASK00001`.
- `.counter` holds the number of the last ID handed out.
- **IDs only go up.** An ID is never reused, even after its file is deleted.
- To get a new ID: take the lock, read the counter, add one, **skip any number whose file already exists**, write the counter back, release the lock. Skipping taken numbers means a reset or damaged counter can never overwrite a task.

### Locking
The counter is locked while it is updated, so two tools, or two terminals, creating tasks at the same moment always get different IDs.

- With `flock` available, the lock is taken on `.counter.lock`.
- Without `flock` (macOS), the lock is the directory `.counter.lock.d`, created with `mkdir`, which is atomic. It holds the owner's PID in `pid`. A lock whose owner is no longer running is taken over.
- Waiting for a lock gives up after 10 seconds; the task is then not created.

The easiest way to follow these rules is to use the [storage library](../developer/storage-api.md), which implements them.

> **Known limit.** Only the counter is locked. Two processes changing *the same task file* at the same moment can lose one of the changes.

## The users file
`~/.pmb/task/users` lists known people, one name per line, in the order they were added. Blank lines and duplicates are ignored when reading. The current user is never written to it. This file is expected to move to [pmb-user](../products/pmb-user.md).
