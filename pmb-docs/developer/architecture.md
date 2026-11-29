title: Architecture
attached: plan-my-bash

# Architecture

How Plan my Bash is built, and how to add a new product.

## Repository
All of Plan my Bash lives in one Git repository, with one folder per product:

```
pmb/
├── pmb             the command: starts pmb-tui
├── pmb-tui/        full-screen home
├── pmb-task/       tasks (available)
├── pmb-project/    projects (planned)
├── pmb-calendar/   calendar (planned)
├── pmb-user/       users (planned)
└── pmb-docs/       this documentation
```

One repository keeps changes that span several tools, such as a format change and the docs for it, in a single commit. The folders still stay independent: each product can be run on its own, and tools never require each other's code. They share data through files, following the [data format](../reference/data-format.md).

## The big picture

```
$ pmb ──► pmb (finds the repository through any symlink)
            │
            ▼
      pmb-tui/pmb-tui.sh ──── reads ───► pmb-*/product.txt
            │                             (which products exist)
            │ runs the chosen product's screen, inside the full screen
            ▼
      pmb-task/tui.sh ──── sources ──► pmb-tui/lib/screen.sh   (drawing, dialogs)
            │
            └──────────── sources ──► pmb-task/lib/view.sh     (filter, sort, tree)
                                       pmb-task/lib/storage.sh (files, rules)
                                               │
                                               ▼
                                        ~/.pmb/task/

      pmb-task/pmb-task.sh (the line menu) sources the same view.sh and storage.sh
```

- **`pmb`** is a few lines: it resolves symlinks to find the repository and runs `pmb-tui/pmb-tui.sh`.
- **pmb-tui** discovers the products from their `product.txt` files, draws the home screen, and starts a product in a child Bash process when it is picked. A product with a screen runs inside the full screen; one without gets the normal terminal until it exits.
- **Each product** is a self-contained program with its own entry script, an optional full screen, and its own data folder under `~/.pmb`.

## pmb-tui

| File                    | Purpose                                                         |
|-------------------------|-----------------------------------------------------------------|
| `pmb-tui.sh`            | Entry point: command-line options, the home-screen loop, starting products |
| `lib/records.sh`        | Reading the shared record format (`read_record`, `header_value`) |
| `lib/products.sh`       | Finding products (`discover_products`, `find_product`)          |
| `lib/screen.sh`         | Drawing (`render_home`), colors, text helpers (`fit`, `fit_to`, `wrap`), the terminal (`term_enter`, `term_leave`, `screen_start`, `screen_stop`, `read_key`) and the dialogs |
| `lib/splash.sh`         | The splash screen's frames (`render_splash`, `splash_fits`). Not played yet: see [FEAT00001](../features/archive/FEAT00001.md) |
| `tests/tui.sh`          | Tests for all of the above, including the full screen           |
| `tests/pty_drive.py`    | Runs the full screen in a pseudo-terminal for the tests         |

**Drawing is separate from the terminal.** `render_home COLS ROWS SELECTED MESSAGE` (and `render_splash COLS ROWS STEP`) only prints a frame of exactly that size; it doesn't know about the terminal. That keeps it testable at any size without a terminal. The loop in `pmb-tui.sh` measures the terminal, moves the cursor home, prints the frame, and waits for a key. Every line of the frame is padded to the full width, so a redraw overwrites the old frame without clearing (no flicker); the screen is only cleared after a resize.

**The terminal is always restored.** `term_enter` saves the `stty` settings, switches to the alternate screen and hides the cursor; `term_leave` undoes all of it. It runs on quit, on exit (including Ctrl-C, through a trap), and before a product starts.

**Keys** are read one at a time with a one-second timeout, so the screen also redraws after a resize without a key being pressed. Arrow keys arrive as escape sequences and are turned into `UP` and `DOWN`.

### Product screens
A product's screen (`screen:` in its `product.txt`) runs as a **child process** of pmb, with the full screen left on. pmb sets `PMB_IN_TUI=1` and `PMB_TUI_LIB` for it. The child shares the terminal but none of pmb's variables, so a product can't disturb pmb; when it returns, pmb sets the screen up again and redraws.

A screen sources `screen.sh` from `PMB_TUI_LIB` (or `../pmb-tui/lib` when started on its own) and calls `screen_start`/`screen_stop`, which leave the full screen alone inside pmb and switch it on and off otherwise.

**Dialogs** are boxes drawn over the screen with cursor positioning: `dialog_choose`, `dialog_input`, `dialog_confirm` and `dialog_message`. Each waits for its answer and returns 1 when cancelled with Esc. A screen sets `DIALOG_BACKDROP` to its draw function, so a dialog can redraw the screen behind it after a resize.

**Speed.** A frame is rebuilt on every key. Cells are fitted with `fit_to`, which writes into a variable instead of starting a subshell, so a full list redraws in tens of milliseconds.

## pmb-task

| File                   | Purpose                                                                  |
|------------------------|--------------------------------------------------------------------------|
| `pmb-task.sh`          | The line menu: its menus, prompts and table                              |
| `tui.sh`               | The full screen: list, task view, dialogs for every action (v3)          |
| `lib/view.sh`          | Shared by both: filter, sort, the subtask tree, deadline notes, color rules |
| `lib/storage.sh`       | Reading and writing tasks, the event log, IDs and locking, dates and deadline rules, subtask rules, users |
| `product.txt`          | How pmb-tui shows it, and that `tui.sh` is its screen                    |
| `tests/events.sh`      | Library and behaviour tests                                              |
| `tests/regression.sh`  | The line menu: scripted sessions compared with recorded output           |
| `tests/tui.sh`         | The full screen: drawing at several sizes, and every action in a pseudo-terminal |
| `git.sh`               | Git-backed storage (placeholder, v2)                                     |
| `description.md`, `roadmap.md` | The tool's own README and detailed roadmap                       |

### Layers

```
┌────────────────────────┐   ┌──────────────────────────┐
│ pmb-task.sh            │   │ tui.sh                   │
│  line menu, prompts    │   │  full screen, dialogs    │
└───────────┬────────────┘   └────────────┬─────────────┘
            └──────────────┬──────────────┘
                           │ source
┌──────────────────────────▼────────────────────────┐
│ lib/view.sh  (how tasks are shown)                │
│  filter · sort · subtask tree · deadline notes    │
└────────────────────────┬──────────────────────────┘
                         │
┌────────────────────────▼──────────────────────────┐
│ lib/storage.sh  (storage and rules)               │
│  files · event log · IDs · locking · dates        │
│  completion rule · deadline levels · users        │
│  no output, no prompts, no exit                   │
└────────────────────────┬──────────────────────────┘
                         │
          ~/.pmb/task/*.txt, .history, .counter, users
```

**The storage library** is built to be sourced by more than one program: the menu today, and later the notification daemon, the report, full-screen task screens in pmb-tui, and other pmb tools.

- **It only defines functions.** Sourcing it prints nothing, asks nothing and changes nothing. `storage_init` does the setup when you call it.
- **It never prints and never exits.** Results come back through return codes and global variables (`T_NAME`, `NEW_TASK_ID`, `BLOCKERS`, ...). The caller decides what to show.
- **Rules live here, once.** The completion rule (a parent can't be completed while a subtask is open) is enforced in `update_task`, so every program follows it. The deadline rule (`deadline_level`) is here so the list colors, a calendar and future notifications agree.

See the [Storage library API](storage-api.md).

**The view library** holds what both interfaces show the same way: which tasks match the filter, their order, the subtask tree with progress, and the deadline notes and colors. Moving it out of `pmb-task.sh` changed nothing in the line menu's output; the regression tests compare it byte for byte.

**The interfaces** source the libraries, call `storage_init`, report any migration, and run their screens. They also handle the *interactive* parts of the rules: asking whether to cascade a cancel or archive to subtasks, and offering to complete a parent when its last subtask is finished. Those are questions, so they belong to the interfaces, as prompts in the line menu and dialogs in the full screen.

## Design decisions
| Decision | Why |
|---|---|
| Plain Bash, no dependencies | Runs anywhere Bash runs; nothing to install. |
| One command, `pmb`, opening a full-screen home | One place to start; products are discovered, not hard-coded. |
| Products describe themselves in `product.txt` | A new product appears in the TUI without changing the TUI. |
| One record format for every file | One reader for everything; every file is readable with `cat` and editable by hand. |
| All data in `~/.pmb`, a subfolder per tool | One place to back up, move or sync (v2 Git sync can cover everything); tools never write over each other. |
| One file per record | Easy to read, grep and edit by hand. Conflicts stay small when synced with Git. |
| Name in the header, not the file name | Names can contain any character. |
| IDs from a locked counter that only goes up | IDs are never reused, even when records are created from two terminals at once. |
| Unknown header lines kept | Other tools and later versions can add fields safely. |
| Optional fields only written when set | Files from older versions are rewritten byte for byte as before. |
| Append-only event log | History and reports without a database; safe to append from parallel processes. |
| Pure-Bash date arithmetic | GNU and BSD `date` differ; this works on both Linux and macOS. |
| `mkdir` lock as fallback | macOS has no `flock`. |
| Scripts follow symlinks to find their files | Commands can be linked into `~/.local/bin`. |
| Drawing separate from the terminal | Screens can be tested at any size without a terminal. |
| Product screens run as child processes | A product can't break pmb's state; pmb redraws when it returns. |
| One view library for both task interfaces | The line menu and the full screen can't drift apart. |
| Subtasks one level deep | Keeps the list and the rules simple. Can be revisited. |
| Assignees as names, not OS accounts | Sharing between machines comes with Git in v2. |

## Adding a product
1. **A folder** in the repository, named `pmb-<name>`, with `pmb-<name>.sh` as the entry point.
2. **A `product.txt`** describing it (see [product descriptions](../reference/data-format.md#product-descriptions)). Start with `status: planned`; switch to `available` when the entry script works. pmb-tui shows it from then on.
3. **Optionally, a full screen,** named in `screen:`, built on `pmb-tui/lib/screen.sh` (see [product screens](#product-screens)). pmb-task's `tui.sh` is the example to follow.
4. **The same layers:** a `lib/storage.sh` that only defines functions and never prints, and an interface that sources it.
5. **Its data in `$PMB_HOME/<name>`** (default `~/.pmb/<name>`), overridable with `PMB_<NAME>_DIR`.
6. **Records in the [shared format](../reference/data-format.md#the-record-format):** one file per record, IDs with their own prefix and a locked counter (`PROJ00001`).
7. **Read other tools' files** following the data format. Keep unknown header lines when you write them, and log your changes to their event log.
8. **Find your own files through symlinks,** as `pmb-task.sh` and `pmb` do, so the entry script can be linked anywhere.
9. **Follow the [color design manual](../reference/colors.md)** and honor `NO_COLOR`.
10. **Never break existing data.** Old files must keep working; migrate them automatically when the format changes.
11. **Test with a temporary data folder,** never the real one. See [Testing](testing.md).
12. **Document it here,** in `pmb-docs/products/pmb-<name>.md`.
