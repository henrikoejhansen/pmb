title: Changelog
attached: plan-my-bash

# Changelog

## Plan my Bash

### Unreleased
- **pmb-test, planned:** a test library and runner for Plan my Bash and any Bash script. It is on the home screen and in `pmb --list` as a planned product, with a [product page](products/pmb-test.md) ([FEAT00026](features/FEAT00026.md)).
- Fixed: the narrow home screen test fitted exactly five products, so a sixth broke it ([ISSUE00018](issues/archive/ISSUE00018.md)).
- **A longer splash screen:** about five seconds instead of two. The letters fade in over about three seconds, then the stars twinkle for about two more ([FEAT00022](features/archive/FEAT00022.md)).
- **Splash screen:** `pmb` opens with "Plan my Bash" in ASCII art fading in on a field of twinkling stars, for about two seconds. Any key skips it; `PMB_NO_SPLASH=1` turns it off ([FEAT00001](features/archive/FEAT00001.md)).
- **The `pmb` command** opens pmb-tui, the full-screen ASCII home of Plan my Bash. It lists every product, opens the available ones and explains the planned ones. `pmb PRODUCT` starts a product directly and `pmb --list` lists them.
- **Products describe themselves** in a `product.txt` in their folder, so new products appear in the TUI by themselves.
- **Product screens:** a product can have its own full screen, which opens inside pmb without leaving the full screen. Shared dialogs for choosing, typing, confirming and messages.
- **All data in `~/.pmb`,** one subfolder per tool. `PMB_HOME` moves it.
- **One record format** for every file, docs included: `key: value` header lines, a blank line, a body.
- **One ID scheme:** a prefix and five digits for every record type, e.g. `TASK00001`, `PROJ00001`.
- **One repository** for the whole family, with pmb-task's history kept.
- **Documentation** for the whole family in `pmb-docs`.
- Fixed: [ISSUE00009](issues/archive/ISSUE00009.md) quoted a link that led nowhere from where it stood ([ISSUE00010](issues/archive/ISSUE00010.md)).
- **`.gitignore`** for editor and system leftovers, such as Vim's swap files, after one was committed by mistake ([ISSUE00014](issues/archive/ISSUE00014.md)).
- **Issues and features name other records by ID:** inside a record, another record is named by its ID and a file by its path from the repository root, so nothing breaks when a record moves to the archive. The navigation pages keep their links ([FEAT00025](features/archive/FEAT00025.md)).
- **Archive for finished issues and features:** closed, done and cancelled records move to `pmb-docs/issues/archive/` and `pmb-docs/features/archive/`, so the folders themselves show the work still to do ([FEAT00024](features/archive/FEAT00024.md)).
- **Issues and features can be cancelled:** an issue that won't be fixed and a feature that won't be built get `status: Cancelled` and a section saying why, instead of being deleted ([FEAT00024](features/archive/FEAT00024.md)).
- **Issues and features track themselves:** the issue and feature READMEs explain what the records are, how they move from status to status and how to find them with `grep`, instead of keeping a table of every record ([FEAT00023](features/archive/FEAT00023.md)).

## pmb-task

### Unreleased
- **`e` Edit in the full screen:** in the list and in a task, with the description in `$EDITOR` when it is set. The task's history shows a changed description as "description changed" ([FEAT00016](features/archive/FEAT00016.md)).
- **Renaming a task and changing its description** in the storage library: `update_task` takes `name` and `description`, and logs both. The name is trimmed and never empty. The line menu and the full screen follow ([FEAT00016](features/archive/FEAT00016.md)).
- **`[e] Edit` in the line menu's task view:** rename a task and change its description, in `$EDITOR` when it is set. The history shows a changed description as "description changed" ([FEAT00016](features/archive/FEAT00016.md)).
- **Full screen (v3):** pmb-task opens inside pmb, with the list and subtask tree, a task's details and history, single-key commands and dialogs for every action. `pmb task` opens it directly. The line menu stays, as `pmb-task.sh`.
- The list logic (filter, sort, subtask tree) moved to `lib/view.sh`, shared by the line menu and the full screen.
- Fixed: the color regression test (`color-pty`) had no expected output, so it failed wherever the `script` command was installed. Its output is now recorded and checked ([ISSUE00006](issues/archive/ISSUE00006.md)).
- Fixed: pmb-task's roadmap still said the color test's recording was missing ([ISSUE00009](issues/archive/ISSUE00009.md)).
- Fixed: the full screen's task list flickered on every key, because the screen was cleared after each one ([ISSUE00001](issues/archive/ISSUE00001.md)).
- Tasks now live in `~/.pmb/task`. Tasks in `~/.pmb-task`, or in `~/.taskman` from before the rename, are moved there on the first start.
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
- One file per task with a header, in `~/.taskman`.
- States, priorities, validated deadlines with overdue and due-soon highlighting.
- Row numbers, filter and sort in the list. The table fits the terminal.
- Colors following the design manual; `NO_COLOR` support.
- Automatic migration from the first file format.

### Proof of concept (2026-11-28)
- First version: create and list tasks as text files.
