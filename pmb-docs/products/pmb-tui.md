title: pmb-tui
attached: pmb-tui

# pmb-tui

> **Status: available.** The splash screen, the home screen, the `pmb` command, product discovery and product screens work today. pmb-task is the first product with its own full screen.

**Plan my Bash - TUI** is the full-screen home of Plan my Bash. Type `pmb` in a terminal: it fills the screen, shows the products that are installed, and opens the one you pick. It is drawn in plain ASCII, with nothing but Bash and ANSI escape codes.

## The pmb command

| Command            | What it does                                                    |
|--------------------|-----------------------------------------------------------------|
| `pmb`              | Open the full-screen home screen                                |
| `pmb PRODUCT`      | Start a product directly, e.g. `pmb task`: its full screen on a terminal, otherwise its entry script. Extra arguments go to the entry script. |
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
test      planned    Write and run tests for Plan my Bash and any Bash script
```

The full screen needs a terminal. When the output is a pipe or a file, `pmb` says so and exits with status 2; `pmb --list` and `pmb PRODUCT` work anywhere.

## The splash screen
When `pmb` opens, a short splash comes first: "Plan my Bash" in large ASCII letters fades in on a field of stars over about three seconds, the stars twinkle for about two more, and then the home screen opens. This is how it ends, on a 72x13 terminal:

```
                 *                               +

                                                           *

        ___  _                               ___            _
       | _ \| | __ _  _ _     _ __   _  _   | _ ) __ _  ___| |_
       |  _/| |/ _` || ' \   | '  \ | || |  | _ \/ _` |(_-<| ' \
       |_|  |_|\__,_||_||_|  |_|_|_| \_, |  |___/\__,_|/__/|_||_|
                                     |__/

.                                      *
        +                         .                                 +
    .                                                         .
```

- **The letters and stars appear a few at a time**, in random order. Each letter fades in as `.`, then `:`, then itself, and the stars twinkle (`*`, `+`, `.`). The picture is the same every time for the same terminal size.
- **Any key skips it.** The key only skips: it is not passed on to the home screen.
- **Colors:** letters are grey while they fade in and blue once they are in; stars are grey, and white when they twinkle brightest. With `NO_COLOR` the same animation plays without colors.
- **It is left out** when the terminal is smaller than the art with a margin of 2 (62x9), or becomes that small during the splash. The home screen then opens straight away.
- **`PMB_NO_SPLASH=1` turns it off** (see [configuration](../reference/configuration.md)). [pmb-settings](../features/FEAT00012.md) will get a setting for it.
- Only `pmb` with no arguments shows it: `pmb PRODUCT`, `pmb --list` and `pmb --help` start straight away. Ctrl-C during the splash quits and restores the terminal.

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
|   6  Test      Write and run tests for Plan my Bash and any Ba...  planned   |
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

- **Available** products open on Enter. A product with its own full screen (like pmb-task) opens inside pmb, without leaving the full screen; one without gets the normal terminal until it exits. Either way, you come back to the home screen.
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

A product is **available** when its status is `available` and its entry script exists. A product with `screen: tui.sh` has a full screen of its own, which pmb opens inside its full screen. Adding a product to Plan my Bash means adding its folder with a `product.txt`: the TUI picks it up without being changed. See the [data format](../reference/data-format.md#product-descriptions) for every field.

## Product screens
A product's screen is a Bash script that pmb runs as a child process, with the full screen still on. Because it is a separate process, a product can't disturb pmb's state, and pmb sets the screen up again when the product returns.

pmb tells the screen it is running inside it through two variables:

| Variable       | Meaning                                                            |
|----------------|--------------------------------------------------------------------|
| `PMB_IN_TUI`   | Set to `1`: the full screen is already on; don't switch it off     |
| `PMB_TUI_LIB`  | Where pmb-tui's libraries are, to source `screen.sh`               |

The screen sources `pmb-tui/lib/screen.sh` and uses `screen_start` and `screen_stop`, which do the right thing inside pmb and when the screen is started on its own. From the same library it gets the drawing helpers and the dialogs:

| Dialog             | For                                             |
|--------------------|-------------------------------------------------|
| `dialog_choose`    | Pick one of several options                     |
| `dialog_input`     | Type a line of text                             |
| `dialog_confirm`   | Yes or no                                       |
| `dialog_message`   | Show something until a key is pressed           |

See the [architecture](../developer/architecture.md#product-screens) for how pmb-task's screen is built.

## Where it is heading
- Full screens for the other products as they arrive
- An overview on the home screen: tasks due soon, overdue work, active projects
- Search across products
- Opening the docs attached to the selected product or record (pmb-docs)

See the [roadmap](../roadmap.md).
