---
title: Data format
attached: pmb-task
---

# Data format

This page describes the files pmb-task writes. It is the contract between Plan my Bash tools: pmb-project, pmb-calendar and any script of your own can rely on it.

> **Stability.** The task file format and the event log are stable as described here. New optional header fields may be added; existing fields will not change meaning. Anything marked *internal* may change.

## The data directory
By default `~/.pmb-task`, or the folder in `PMB_TASK_DIR` (see [Configuration](configuration.md)).

```
~/.pmb-task/
├── TASK00001.txt      one file per task
├── TASK00002.txt
├── .counter           the last ID handed out
├── .counter.lock      lock file for the counter (internal)
├── .history           the event log
└── users              known people, one name per line
```

## Task files
One file per task, named after its ID: `TASK00001.txt`.

A file has a **header**, a **blank line**, and a **body**:

```
name: Decorate the Christmas tree
status: In progress
priority: Medium
created: 2026-11-29 14:05:00
deadline: 2026-12-20
assignee: Henrik
project: PROJ0001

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
| `project`  | no       | A project ID from pmb-project, e.g. `PROJ0001`             | no project           |

### Rules for reading
- The header ends at the **first empty line**. Everything after it is the body.
- Each header line is `key: value`. The key is everything before the first `:`. One space after the colon is removed; the rest is the value, so values may contain colons.
- A missing field takes the default in the table above.
- Ignore header lines you don't know.

### Rules for writing
- Write the fields in the order above: `name`, `status`, `priority`, `created`, `deadline`, then `parent`, `assignee`, `project` if set.
- `deadline:` is always written, with an empty value when there is no deadline. `parent`, `assignee` and `project` are only written when they have a value.
- **Keep header lines you don't know**, after the known ones, exactly as they were. This is how tools add their own fields without breaking each other.
- Values are a single line. Replace newlines and carriage returns with spaces.
- Write to a temporary file in the same folder and `mv` it into place, so no reader ever sees half a file.
- When you change a field, add an event to the [event log](#the-event-log).

### Subtasks
A subtask is a task with a `parent:` line. Subtasks are one level deep: a parent never has a `parent:` line itself. When reading, treat a task whose parent is missing, or is itself a subtask, as a top-level task.

### Older formats
The first version stored tasks as `TASK00001 - name.txt` with only a body. pmb-task converts these on startup: the name comes from the file name, the creation time from the file's modification time, and the state and priority are set to `Open` and `Medium`.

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

- An empty OLD means the field was set for the first time. An empty NEW means it was removed.
- **A new task** logs `created`, then its starting `priority`, plus `deadline`, `parent`, `assignee` and `project` if set, all with the creation timestamp and an empty OLD. Its starting state is always `Open` and is not logged.
- **A change that changes nothing** (setting the value a field already has) is not logged.
- **Tabs and newlines** in values are written as spaces, so every event is exactly one line of five fields.
- **Tasks from before the log existed** have no events. Nothing is invented for them.
- **Writing.** Append one complete line with a single write (`>>`). Appending one line at a time is safe without a lock.
- **Reading.** Fields can be empty, so split on every tab. `awk -F'\t'` works; Bash `read` with a tab `IFS` merges empty fields and must not be used.

Find every change to one task:

```bash
awk -F'\t' '$2 == "TASK00001"' ~/.pmb-task/.history
```

## IDs and the counter
- Task IDs are `TASK` followed by a number padded to five digits: `TASK00001`.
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
`users` lists known people, one name per line, in the order they were added. Blank lines and duplicates are ignored when reading. The current user is never written to it. This file is expected to move to [pmb-user](../products/pmb-user.md).
