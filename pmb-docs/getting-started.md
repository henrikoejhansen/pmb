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

Task is selected. Press **Enter** to open it. (`pmb task` opens it directly, without the home screen.)

Your data is saved in `~/.pmb`. The folder is created on the first start. If you used pmb-task before, as `~/.pmb-task` or under its old name taskman (`~/.taskman`), your tasks are moved to `~/.pmb/task` automatically.

## Your first task
pmb-task opens with its menu:

```
|======================|
|===  Plan My Bash  ===|
|=========Task=========|
|=== 1.  Create     ===|
|=== 2.   List      ===|
|=== 3.   Exit      ===|
|======================|
Choose an option [1-3]:
```

Choose **1** and answer the questions. Press Enter to accept the default shown in brackets.

```
Task name: Decorate the Christmas tree
Task description: The whole family helps.
Priority
  1) Low
  2) Medium
  3) High
Choose [1-3] (Enter = 2):
Deadline YYYY-MM-DD (Enter for none): 2026-12-20
Assignee
  1) henrik
  2) Unassigned
  3) Someone new
Choose [1-3] (Enter = 1):
Created TASK00001 - Decorate the Christmas tree
```

## Break it down into subtasks
Choose **2** to list your tasks, then type `1` (the row number) to open the task:

```
ID:          TASK00001
Name:        Decorate the Christmas tree
Status:      Open
Priority:    Medium
Created:     2026-11-29 14:05:00
Deadline:    2026-12-20 (in 21 days)
Assignee:    henrik
Description:
  The whole family helps.

[s] State  [p] Priority  [d] Deadline  [u] Assignee  [a] Add subtask  [h] History  [Enter] Back:
```

Press `a` and add "Buy lights", then `a` again for "Find the decorations". Press Enter to go back to the list:

```
+---+-----------+-----------------------------------+--------+----------+------------+----------+
| # | ID        | Name                              | Status | Priority | Deadline   | Assignee |
+---+-----------+-----------------------------------+--------+----------+------------+----------+
| 1 | TASK00001 | Decorate the Christmas tree (0/2) | Open   | Medium   | 2026-12-20 | henrik   |
| 2 | TASK00002 | └ Buy lights                      | Open   | Low      | -          | henrik   |
| 3 | TASK00003 | └ Find the decorations            | Open   | Medium   | -          | henrik   |
+---+-----------+-----------------------------------+--------+----------+------------+----------+
```

## Finish the work
Open row `2`, press `s` and choose **Complete**. Do the same for row `3`. When the last subtask is done, pmb-task asks:

```
All subtasks of TASK00001 - Decorate the Christmas tree are finished. Complete TASK00001 too? [y/N]:
```

Answer `y`. Open the task again and press `h` to see its history: when it was created and every change since.

Choose **3. Exit** in pmb-task's menu to go back to the home screen, and press `q` to leave Plan my Bash.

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
- Everything pmb-task can do: [pmb-task user guide](products/pmb-task.md)
- Settings such as a different data folder or no colors: [Configuration](reference/configuration.md)
