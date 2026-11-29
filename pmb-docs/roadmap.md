title: Roadmap
attached: plan-my-bash

# Roadmap

Where Plan my Bash is heading. When work on an item starts, it becomes a [feature](features/README.md), with its scope and steps. The detailed, checklist-level plan for pmb-task lives in [pmb-task/roadmap.md](../pmb-task/roadmap.md).

## The family

| Product       | Now                         | Next                                              |
|---------------|-----------------------------|---------------------------------------------------|
| pmb-tui       | Home screen, product discovery, product screens, dialogs | Overview on the home screen; search |
| pmb-task      | v1 and v3 (full screen) done, v1.5 in progress | Report view, notification daemon        |
| pmb-project   | Planned                     | Define the project record and its states           |
| pmb-calendar  | Planned                     | Decide view-only or editable                      |
| pmb-user      | Planned                     | Decide names or IDs                               |
| pmb-docs      | Planned; this folder is its first use | Decide doc IDs and which side holds the link |

## Shared groundwork
| Part                                                   | Status |
|--------------------------------------------------------|--------|
| One repository, one folder per product                 | Done   |
| One record format for every file                       | Done   |
| All data in `~/.pmb`, one subfolder per tool; older task folders moved automatically | Done |
| `product.txt` in every product folder                  | Done   |
| The `pmb` command and the full-screen home (pmb-tui)   | Done   |
| One ID scheme: a prefix and five digits (`TASK00001`, `PROJ00001`) | Done   |
| Install script that links `pmb` into the `PATH`        | Planned |

## pmb-tui
### Groundwork (done)
`pmb` command; full-screen ASCII home screen that fits and follows the terminal size; products discovered from `product.txt`; available products open, planned ones explain themselves; the terminal is always restored; `pmb PRODUCT`, `pmb --list`, `pmb --help`; tests including the interactive screen.

### Product screens (done)
Products can have a full screen of their own, opened inside pmb without leaving the full screen. Shared dialogs for choosing, typing, confirming and messages. pmb-task's full screen is the first.

### Next
- **An overview on the home screen:** overdue and due-soon tasks, active projects, using the shared deadline rule
- **Search** across products
- **Docs** attached to the selected product or record (with pmb-docs)
- **Help screen** instead of the one-line key list

## pmb-task

### v1: Local and plain text (done)
Menu; one file per task; IDs that are never reused; states; priority; validated deadlines with highlighting; filter and sort; row numbers; colors; migration from the first format.

### v1.5: Subtasks, users, notifications and reports (in progress)
| Part                    | Status |
|-------------------------|--------|
| Groundwork: storage library, event log, counter locking, optional fields, regression tests | Done (color test output still to record) |
| Subtasks                | Done   |
| Assignees               | Done   |
| Report view: summary by state and priority, time ranges, per-task timeline, per-assignee breakdown, metrics, Markdown export | Next |
| Notification daemon `pmb-taskd.sh`: deadline notifications (3 days, today, overdue) via `notify-send` or `osascript`, once per level per task | After the report |
| Showing projects in tasks and the list | Once pmb-project defines its records |

### v2: Git-backed
Data folder as a Git repository: a commit per change, undo, history per task, optional sync with a remote. With all data in `~/.pmb`, this can cover every tool at once.

### v3: Full-screen client (done)
pmb-task's full screen, opened from the `pmb` home screen or with `pmb task`: the list with the subtask tree, a task's details and history, `j`/`k` navigation, single-key commands, and dialogs for every action, with the same rules as the line menu. The line menu stays, as `pmb-task.sh`.

### v4: Polish
Non-interactive commands (`pmb-task add`, `pmb-task done 3`, `--help`), ShellCheck-clean code, tests ported to `bats`, a README with a demo.

### Ideas for later
Edit name and description in the app; delete tasks; a "due soon" view; tags; deeper subtask nesting.

## Decisions
### Made
- **Repository:** one, with a folder per product.
- **Record format:** the same `key: value` header, blank line and body for every file, including docs.
- **Data folder:** `~/.pmb`, a subfolder per tool, overridable with `PMB_HOME`.
- **Entry point:** `pmb`, opening a full-screen ASCII home (pmb-tui) that shows the available products.
- **IDs:** a prefix in capitals and a five-digit number, for every record type: `TASK00001`, `PROJ00001`.

### Still open
- **Notification daemon:** a long-running loop, or a one-shot check run by cron or a systemd timer? Proposal: build the one-shot first; the loop wraps it.
- **Users:** free-text names or IDs, and tied to system accounts or not. To be settled with pmb-user.
- **pmb-docs:** doc IDs, and which side holds the link. See [pmb-docs](products/pmb-docs.md).
- **pmb-project:** project states, dates, owner. See [pmb-project](products/pmb-project.md).
- **pmb-tui:** Add an animated intro splash screen, ASCII art, that "fades in" Plan My Bash with stars. The splash screen can then be disabled in a new module called "pmb-settings". Now [FEAT00001](features/FEAT00001.md).
- **pmb-setting:** Stores all properties and settings related to Plan My Bash
