title: Roadmap
attached: plan-my-bash

# Roadmap

Where Plan my Bash is heading. Every planned item has a [feature](features/README.md) (`FEAT00001`, ...), with its scope and steps; the links below lead to them. The detailed, checklist-level plan for pmb-task lives in [pmb-task/roadmap.md](../pmb-task/roadmap.md).

## The family

| Product       | Now                         | Next                                              |
|---------------|-----------------------------|---------------------------------------------------|
| pmb-tui       | Home screen, product discovery, product screens, dialogs | Overview on the home screen; search |
| pmb-task      | v1 and v3 (full screen) done, v1.5 in progress | Report view, notification daemon        |
| pmb-project   | Planned                     | Define the project record and its states           |
| pmb-calendar  | Planned                     | Decide view-only or editable                      |
| pmb-user      | Planned                     | Decide names or IDs                               |
| pmb-docs      | Planned; this folder is its first use | Decide doc IDs and which side holds the link |
| pmb-test      | Planned                     | The test library and runner, then every suite moved to it: [FEAT00026](features/FEAT00026.md) |

## Shared groundwork
| Part                                                   | Status |
|--------------------------------------------------------|--------|
| One repository, one folder per product                 | Done   |
| One record format for every file                       | Done   |
| All data in `~/.pmb`, one subfolder per tool; older task folders moved automatically | Done |
| `product.txt` in every product folder                  | Done   |
| The `pmb` command and the full-screen home (pmb-tui)   | Done   |
| One ID scheme: a prefix and five digits (`TASK00001`, `PROJ00001`) | Done   |
| Install script that links `pmb` into the `PATH`        | Planned: [FEAT00002](features/FEAT00002.md) |

## pmb-tui
### Groundwork (done)
`pmb` command; full-screen ASCII home screen that fits and follows the terminal size; products discovered from `product.txt`; available products open, planned ones explain themselves; the terminal is always restored; `pmb PRODUCT`, `pmb --list`, `pmb --help`; tests including the interactive screen.

### Product screens (done)
Products can have a full screen of their own, opened inside pmb without leaving the full screen. Shared dialogs for choosing, typing, confirming and messages. pmb-task's full screen is the first.

### Splash screen (done)
`pmb` opens with "Plan my Bash" fading in on a field of stars, about five seconds in all; any key skips it, `PMB_NO_SPLASH=1` turns it off ([FEAT00001](features/archive/FEAT00001.md), [FEAT00022](features/archive/FEAT00022.md)).

### Next
- **An overview on the home screen:** overdue and due-soon tasks, active projects, using the shared deadline rule ([FEAT00005](features/FEAT00005.md))
- **Search** across products ([FEAT00015](features/FEAT00015.md))
- **Docs** attached to the selected product or record (with pmb-docs) ([FEAT00011](features/FEAT00011.md))
- **Help screen** instead of the one-line key list ([FEAT00013](features/FEAT00013.md))

## pmb-test
A Bash library for writing tests and a runner for running them, for Plan my Bash and any Bash script, in plain Bash: assertions, temporary folders, typed input, recorded output, relative dates, and full screens driven through `script` instead of Python. `pmb test` runs every suite. Every existing suite moves to it, and work on pmb becomes test-driven ([FEAT00026](features/FEAT00026.md)). Next, before pmb-report ([FEAT00003](features/FEAT00003.md)), so the report is built test-first.

## pmb-task

### v1: Local and plain text (done)
Menu; one file per task; IDs that are never reused; states; priority; validated deadlines with highlighting; filter and sort; row numbers; colors; migration from the first format.

### v1.5: Subtasks, users, notifications and reports (in progress)
| Part                    | Status |
|-------------------------|--------|
| Groundwork: storage library, event log, counter locking, optional fields, regression tests | Done |
| Subtasks                | Done   |
| Assignees               | Done   |
| Report view: summary by state and priority, time ranges, per-task timeline, per-assignee breakdown, metrics, Markdown export | Next: [FEAT00003](features/FEAT00003.md) |
| Notification daemon `pmb-taskd.sh`: deadline notifications (3 days, today, overdue) via `notify-send` or `osascript`, once per level per task | After the report: [FEAT00004](features/FEAT00004.md) |
| Showing projects in tasks and the list | Once pmb-project defines its records: [FEAT00007](features/FEAT00007.md) |

### v2: Git-backed
Data folder as a Git repository: a commit per change, undo, history per task, optional sync with a remote. With all data in `~/.pmb`, this can cover every tool at once. [FEAT00018](features/FEAT00018.md).

### v3: Full-screen client (done)
pmb-task's full screen, opened from the `pmb` home screen or with `pmb task`: the list with the subtask tree, a task's details and history, `j`/`k` navigation, single-key commands, and dialogs for every action, with the same rules as the line menu. Editing a task's name and description, in both clients, is done ([FEAT00016](features/archive/FEAT00016.md)). The line menu stays, as `pmb-task.sh`.

### v4: Polish
Non-interactive commands (`pmb-task add`, `pmb-task done 3`, `--help`: [FEAT00019](features/FEAT00019.md)), ShellCheck-clean code ([FEAT00020](features/FEAT00020.md)), a README with a demo ([FEAT00021](features/FEAT00021.md)). The install script is [FEAT00002](features/FEAT00002.md).

### Ideas for later
Delete tasks ([FEAT00017](features/FEAT00017.md)); search in the full screen ([FEAT00014](features/FEAT00014.md)); a "due soon" view; tags; deeper subtask nesting; tests ported to `bats` (a dependency, so not planned; pmb-test is the home-grown answer, [FEAT00026](features/FEAT00026.md)).

## Decisions
### Made
- **Repository:** one, with a folder per product.
- **Record format:** the same `key: value` header, blank line and body for every file, including docs.
- **Data folder:** `~/.pmb`, a subfolder per tool, overridable with `PMB_HOME`.
- **Entry point:** `pmb`, opening a full-screen ASCII home (pmb-tui) that shows the available products.
- **IDs:** a prefix in capitals and a five-digit number, for every record type: `TASK00001`, `PROJ00001`.

### Still open
- **Notification daemon:** a long-running loop, or a one-shot check run by cron or a systemd timer? Proposal: build the one-shot first; the loop wraps it.
- **Users:** free-text names or IDs, and tied to system accounts or not. To be settled with pmb-user ([FEAT00008](features/FEAT00008.md)).
- **pmb-docs:** doc IDs, and which side holds the link. See [pmb-docs](products/pmb-docs.md); the first step of [FEAT00010](features/FEAT00010.md).
- **pmb-project:** project states, dates, owner. See [pmb-project](products/pmb-project.md); the first step of [FEAT00006](features/FEAT00006.md).
- **pmb-calendar:** view-only or editable. See [pmb-calendar](products/pmb-calendar.md); the first step of [FEAT00009](features/FEAT00009.md).
- **pmb-tui:** Add an animated intro splash screen, ASCII art, that "fades in" Plan My Bash with stars. The splash screen can then be disabled in a new module called "pmb-settings". Now [FEAT00001](features/archive/FEAT00001.md).
- **pmb-settings:** Stores all properties and settings related to Plan My Bash. Now [FEAT00012](features/FEAT00012.md).
