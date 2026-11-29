title: pmb-tui
attached: pmb-tui

# pmb-tui

> **Status: groundwork.** The home screen, the `pmb` command and product discovery work today. Products open in their own screens; full-screen product screens come later.

**Plan my Bash - TUI** is the full-screen home of Plan my Bash. Type `pmb` in a terminal: it fills the screen, shows the products that are installed, and opens the one you pick. It is drawn in plain ASCII, with nothing but Bash and ANSI escape codes.

## The pmb command

| Command            | What it does                                                    |
|--------------------|-----------------------------------------------------------------|
| `pmb`              | Open the full-screen home screen                                |
| `pmb PRODUCT`      | Start a product directly, e.g. `pmb task`. Extra arguments are passed on. |
| `pmb --list`       | List the products and whether they are available                |
| `pmb --help`       | Show help, the data folder and where the docs are               |

Products can be named with or without the `pmb-` prefix, in any case: `pmb task`, `pmb pmb-task` and `pmb Task` are the same.

```
$ pmb --list
task      available  Tasks, subtasks, priorities, deadlines, assignees and history
project   planned    Projects for work and daily life, linked to every pmb tool
calendar  planned    An overview of your active projects and tasks over time
user      planned    Manage everyone who uses Plan my Bash
docs      planned    Documentation attached to any pmb record or product
```

The full screen needs a terminal. When the output is a pipe or a file, `pmb` says so and exits with status 2; `pmb --list` and `pmb PRODUCT` work anywhere.

## The home screen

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

From top to bottom: the title and today's date; the products; details about the selected product; a message line; the keys.

| Key                 | Action                                     |
|---------------------|--------------------------------------------|
| `j` / Down          | Next product                               |
| `k` / Up            | Previous product                           |
| `g` / `G`           | First / last product                       |
| Enter / `l`         | Open the selected product                  |
| `1` to `9`          | Open that product                          |
| `?`                 | Show the keys on the message line          |
| `q` / Esc           | Quit                                       |

- **Available** products open on Enter. When the product exits, you are back on the home screen.
- **Planned** products are shown in grey. Opening one explains that it isn't available yet.
- **The screen fits the terminal** and redraws when it is resized. Long summaries are shortened with `...`, and the details pane shows as much as fits. Below 40 columns, or too few rows for the list, it asks you to make the terminal bigger.
- **Your terminal is always restored**: on quit, when a product starts, and after Ctrl-C. While a product runs, Ctrl-C belongs to the product.
- **Colors** follow the [color design manual](../reference/colors.md): blue for titles and labels, green for "available", grey for planned products, purple for descriptions, yellow for messages. The selected row is shown in reverse. `NO_COLOR` turns colors off.

## How products are found
pmb-tui shows every folder next to it whose name starts with `pmb-` and that has a `product.txt`. The file is a record in the shared format:

```
name: pmb-task
title: Task
summary: Tasks, subtasks, priorities, deadlines, assignees and history
status: available
entry: pmb-task.sh
order: 1

Break your work into tasks and subtasks. Give them a priority, a deadline
and someone to do them, filter and sort the list, and see every change in
each task's history.
```

A product is **available** when its status is `available` and its entry script exists. Adding a product to Plan my Bash means adding its folder with a `product.txt`: the TUI picks it up without being changed. See the [data format](../reference/data-format.md#product-descriptions) for every field.

## Where it is heading
- Full-screen product screens inside the TUI, starting with tasks (pmb-task v3)
- An overview on the home screen: tasks due soon, overdue work, active projects
- Search across products
- Opening the docs attached to the selected product or record (pmb-docs)

See the [roadmap](../roadmap.md).
