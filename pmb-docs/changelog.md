---
title: Changelog
attached: plan-my-bash
---

# Changelog

## pmb-task

### Unreleased
- Fixed: starting pmb-task through a symlink (e.g. `~/.local/bin/pmb-task`) failed with `Cannot load .../lib/storage.sh`. The script now follows symlinks to find its library.

### Renamed to pmb-task (2026-11-29)
- taskman is now **pmb-task (Plan my Bash - Task)**. The script is `pmb-task.sh`.
- Tasks live in `~/.pmb-task`. An existing `~/.taskman` is moved there on the first start.
- New variables `PMB_TASK_DIR` and `PMB_TASK_USER`. The old `TASKMAN_DIR` and `TASKMAN_USER` still work.
- Projects moved out to their own tool, pmb-project. pmb-task keeps the `project:` field on tasks.

### v1.5: Assignees (2026-11-29)
- Assign tasks to people: you by default, someone from the list, nobody, or someone new.
- Known people are remembered in `~/.pmb-task/users`.
- `[u] Assignee` on the task screen; Assignee column in the list.
- Filter by assignee (anyone, mine, unassigned, a name). Sort by assignee and by creation date.

### v1.5: Subtasks (2026-11-29)
- Break a task into subtasks with `[a] Add subtask`.
- Subtasks shown indented under their parent, with progress such as `(2/3)`.
- A parent can't be completed while a subtask is open. Finishing the last subtask offers to complete the parent.
- Cancelling or archiving a parent asks about its subtasks.
- Warnings when a subtask is due after its parent.

### v1.5: Groundwork (2026-11-29)
- The storage code moved into a library, `lib/storage.sh`, that other programs can source.
- The event log `.history`, and `[h] History` on the task screen.
- The ID counter is locked, so tasks created at the same moment get different IDs.
- Optional header fields `parent`, `assignee` and `project`. Unknown header lines are kept.
- Regression tests and library tests.

### v1 (2026-11-29)
- Menu: Create, List, Exit.
- One file per task with a header, in `~/.pmb-task` (then `~/.taskman`).
- States, priorities, validated deadlines with overdue and due-soon highlighting.
- Row numbers, filter and sort in the list. The table fits the terminal.
- Colors following the design manual; `NO_COLOR` support.
- Automatic migration from the first file format.

### Proof of concept (2026-11-28)
- First version: create and list tasks as text files.
