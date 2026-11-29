---
title: Roadmap
attached: plan-my-bash
---

# Roadmap

Where Plan my Bash is heading. The detailed, checklist-level plan for pmb-task lives in [pmb-task/roadmap.md](../pmb-task/roadmap.md).

## The family

| Product       | Now                         | Next                                              |
|---------------|-----------------------------|---------------------------------------------------|
| pmb-task      | v1 done, v1.5 in progress   | Report view, notification daemon                  |
| pmb-project   | Planned                     | Define the project record format                  |
| pmb-calendar  | Planned                     | Decide view-only or editable                      |
| pmb-user      | Planned                     | Decide where the shared user list lives           |
| pmb-docs      | Planned; this folder is its first use | Decide where user docs live and how they are linked |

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
Tasks folder as a Git repository: a commit per change, undo, history per task, optional sync with a remote.

### v3: Full-screen client
A real terminal UI with `tput` and ANSI escapes: task list, detail pane, single-key commands, `j`/`k` navigation.

### v4: Polish
Non-interactive commands (`pmb-task add`, `pmb-task done 3`, `--help`), an install script, ShellCheck-clean code, tests ported to `bats`, a README with a demo.

### Ideas for later
Edit name and description in the app; delete tasks; a "due soon" view; tags; deeper subtask nesting.

## Decisions still open
- **Notification daemon:** a long-running loop, or a one-shot check run by cron or a systemd timer? Proposal: build the one-shot first; the loop wraps it.
- **Users:** free-text names, or tied to system accounts? Proposal: names, until sharing between machines arrives with Git in v2. To be settled together with pmb-user.
- **pmb-docs:** where user docs live, doc IDs, and which side holds the link. See [pmb-docs](products/pmb-docs.md).
