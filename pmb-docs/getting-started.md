title: Getting started
attached: plan-my-bash

# Getting started

This guide gets Plan my Bash running and walks you through your first task in about five minutes.

## Requirements
- **Bash.** Developed and tested with Bash 5.
- **Standard Unix tools:** `awk`, `sed`, `grep`, `date`, `mv`, `mkdir`, `stty`. Every Linux distribution and macOS has them.
- **Optional:** `tput`, so lists fit your terminal width, and `flock`, for locking (without it a portable fallback is used).
- **A UTF-8 terminal**, so names with characters such as å, æ and ø line up.

## Install
There is no installer yet (it is on the [roadmap](roadmap.md)). Put the Plan my Bash folder (`pmb`, which holds every tool) wherever you keep your tools, for example `~/Projects/bash/pmb`, and link the `pmb` command into a folder on your `PATH`:

```bash
ln -s ~/Projects/bash/pmb/pmb ~/.local/bin/pmb
```

Keep the `pmb` folder together: the command finds the tools next to the real file, wherever the link points.

## Start Plan my Bash
```bash
pmb
```

The home screen fills the terminal and lists the products:

```
+------------------------------------------------------------------------------+
| Plan my Bash                                                      2026-11-29 |
+------------------------------------------------------------------------------+
|                                                                              |
| > 1  Task      Tasks, subtasks, priorities, deadlines, assigne...  available |
|   2  Project   Projects for work and daily life, linked to eve...  planned   |
|   3  Calendar  An overview of your active projects and tasks o...  planned   |
|   4  User      Manage everyone who uses Plan my Bash               planned   |
|   5  Docs      Documentation attached to any pmb record or pro...  planned   |
|                                                                              |
+------------------------------------------------------------------------------+
| Task (pmb-task)                                                              |
| Break your work into tasks and subtasks. Give them a priority, a deadline    |
| and someone to do them, filter and sort the list, and see every change in    |
| each task's history.                                                         |
|                                                                              |
+------------------------------------------------------------------------------+
| j/k move  Enter open  ? help  q quit                                         |
+------------------------------------------------------------------------------+
```

Task is selected. Press **Enter** to open it. (`pmb task` opens it directly.)

Your data is saved in `~/.pmb`. The folder is created on the first start. If you used pmb-task before, as `~/.pmb-task` or under its old name taskman (`~/.taskman`), your tasks are moved to `~/.pmb/task` automatically.

## Your first task
pmb-task opens inside the same full screen, with an empty list. Press **n** for a new task. Each question appears in a box over the list; type the answer and press Enter:

```
+------------------------------------------+
| New task                                 |
+------------------------------------------+
| Name                                     |
| > Decorate the Christmas tree_           |
|                                          |
| Enter accept  Esc cancel                 |
+------------------------------------------+
```

Then the description, the priority (press `2` or Enter for Medium), the deadline (`2026-12-20`) and who it is for (Enter keeps you). Esc at any question cancels.

## Break it down into subtasks
With the task selected, press **a** twice to add "Buy lights" and "Find the decorations". The subtasks appear under their parent, and the parent shows its progress:

```
+------------------------------------------------------------------------------+
| Plan my Bash > Task                                               2026-11-29 |
+------------------------------------------------------------------------------+
| Showing 3 of 3 tasks | Filter: all except Archived, any priority | Sort: id  |
|   ID         Name                          Status       Priority  Deadline   |
| > TASK00001  Decorate the Christ... (0/2)  Open         Medium    2026-12-20 |
|   TASK00002  └ Buy lights                  Open         Low       -          |
|   TASK00003  └ Find the decorations        Open         Medium    -          |
|                                                                              |
+------------------------------------------------------------------------------+
| TASK00001 - Decorate the Christmas tree                                      |
| Deadline: 2026-12-20 (in 21 days)   Assignee: henrik                         |
| The whole family helps.                                                      |
|                                                                              |
+------------------------------------------------------------------------------+
| j/k move  Enter open  n new  s state  f filter  o sort  ? all keys  q back   |
+------------------------------------------------------------------------------+
```

The box under the list shows the selected task. Wider terminals also show the Assignee and Created columns.

## Finish the work
Press **j** to select "Buy lights", then **s** and **3** to set it to Complete. Do the same for "Find the decorations". When the last subtask is done, pmb-task asks:

```
All subtasks of TASK00001 - Decorate the Christmas tree are finished.
Complete TASK00001 too?

y yes   n no
```

Press **y**. Then select the task and press **Enter** to see everything about it, including its history: when it was created and every change since. Press **q** to go back to the list, **q** again for the home screen, and **q** once more to leave Plan my Bash.

## Look at the files
Everything you just did is plain text:

```bash
ls ~/.pmb/task
cat ~/.pmb/task/TASK00001.txt
```

```
name: Decorate the Christmas tree
status: Complete
priority: Medium
created: 2026-11-29 14:05:00
deadline: 2026-12-20
assignee: henrik

The whole family helps.
```

Every Plan my Bash file has this shape: a header of `key: value` lines, a blank line, and a free-form body.

## Next steps
- The home screen and the `pmb` command: [pmb-tui](products/pmb-tui.md)
- Every key and rule in pmb-task: [pmb-task user guide](products/pmb-task.md)
- Settings such as a different data folder or no colors: [Configuration](reference/configuration.md)
