title: Testing
attached: pmb-task

# Testing

Every test suite is plain Bash, and none touches your real `~/.pmb`: every test uses its own temporary folder.

```bash
pmb-task/tests/events.sh        # pmb-task: library and behaviour tests
pmb-task/tests/regression.sh    # pmb-task: scripted sessions compared with recorded output
pmb-task/tests/tui.sh           # pmb-task's full screen
pmb-tui/tests/tui.sh            # pmb-tui and the pmb command
```

Both exit with a non-zero status when a test fails, so they can run in CI.

To test another copy of the script, set `PMB_TASK_BIN`:

```bash
PMB_TASK_BIN=/path/to/pmb-task.sh tests/regression.sh
```

## tests/events.sh
Checks the event log, the storage library and specific behaviours, by calling the library directly or by feeding typed input to the app.

| Section | Covers                                                                     |
|---------|----------------------------------------------------------------------------|
| 1       | A full session logs exactly the real changes                               |
| 2       | Tabs in names can't break the log                                          |
| 3       | Migrated tasks get no invented history                                     |
| 4       | The library works without the menu and prints nothing when sourced         |
| 5       | The deadline rule                                                          |
| 6       | An unwritable log, and 40 parallel appends                                 |
| 7       | Optional header fields; v1 files unchanged; unknown header lines kept      |
| 8       | Subtasks and the completion rule                                           |
| 9       | Users, assignees, sorting by assignee and created                          |
| 9b      | Moving older task folders to `~/.pmb/task`; `PMB_HOME`; the old variable names |
| 10      | Counter locking: 30 parallel creates with both lock types, stale and held locks, damaged counters |
| 11      | Launching from another folder or through symlinks; Ctrl-D exits cleanly    |

### Writing a test
Use the helpers at the top of the file:

```bash
dir=$(mktemp -d)
out=$(run_app "$dir" 1 "Buy presents" "" "" "" "" 3)   # each argument is one typed line
assert_contains "create: confirms the new task" "$out" "Created TASK00001"
assert_eq "create: one task file" "1" "$(ls "$dir"/TASK*.txt | wc -l | tr -d ' ')"
rm -rf "$dir"
```

| Helper                                | Use                                       |
|---------------------------------------|-------------------------------------------|
| `run_app DIR LINE...`                 | Run pmb-task in `DIR`, typing each line   |
| `assert_eq NAME EXPECTED ACTUAL`      | Exact match (shows hidden characters on failure) |
| `assert_contains NAME TEXT NEEDLE`    | `TEXT` contains `NEEDLE`                  |
| `assert_not_contains NAME TEXT NEEDLE`| `TEXT` doesn't contain `NEEDLE`           |
| `day N`                               | The date `N` days from today              |

## tests/regression.sh
Plays recorded input sessions (`tests/sessions/*.in`) and compares the output with the expected output (`tests/golden/*.out`).

| Test            | Session     | Width | What it checks                         |
|-----------------|-------------|-------|----------------------------------------|
| `basic-100`     | `basic`     | 100   | A full session: create, list, open, change, filter, sort |
| `basic-60`      | `basic`     | 60    | The same on a narrow terminal          |
| `migrate`       | `migrate`   | 100   | Converting old-format tasks            |
| `subtasks-100`  | `subtasks`  | 100   | Subtasks and their rules               |
| `subtasks-60`   | `subtasks`  | 60    | The same on a narrow terminal          |
| `assign-100`    | `assign`    | 100   | Assignees, filter and sort             |
| `assign-60`     | `assign`    | 60    | The same on a narrow terminal          |
| `edit-100`      | `edit`      | 100   | Renaming a task and changing its description |
| `color-pty`     | `color`     | 100   | Colors, run in a pseudo-terminal       |

### Dates
Session files use placeholders for dates relative to today, so the tests don't go stale:

| Placeholder | Becomes                    |
|-------------|----------------------------|
| `{D+0}`     | today                      |
| `{D+3}`     | three days from now        |
| `{D-5}`     | five days ago              |

Available offsets: -30, -5, -2, -1, 0, 1, 2, 3, 5, 10, 30, 100.

In the output, timestamps become `<TS>` and dates become `<DATE>` before comparing.

### Recording expected output
After a change that is *meant* to change the output:

```bash
tests/regression.sh --record
git diff tests/golden/
```

Read the diff and check that it contains only the changes you intended before committing it.

### The color test
`color-pty` runs a session in a pseudo-terminal, so pmb-task turns its colors on, and compares the output, escape codes included, with `golden/color-pty.out`. It needs the `script` command (from util-linux) and is skipped without it; say so when it was skipped. When you record it, check that every color in the diff matches the [color design manual](../reference/colors.md).

## pmb-task/tests/tui.sh
Tests pmb-task's full screen.

- **Drawing**, without a terminal: the test sources `tui.sh` (which then doesn't start) and calls `render_list` and `render_detail` at several sizes. Every frame must be exactly the requested size, and the content is checked: progress, indented subtasks, details, history, "more below", empty lists, too small.
- **Using it**, in a pseudo-terminal: creating a task through every dialog (including a refused date), changing state, priority, assignee and deadline, Esc cancelling, adding a subtask for someone new, the completion rule, completing the parent when the last subtask is done, cascading a cancel to subtasks, filtering, sorting, the task view and help. Each test checks the task files and the event log, not just the screen.

Tasks for a test are set up through the line menu, so both interfaces are exercised on the same files.

## pmb-tui/tests/tui.sh
| Section | Covers                                                                     |
|---------|----------------------------------------------------------------------------|
| 1       | Reading records: values with colons, empty values, the body               |
| 2       | Finding products: order, defaults, available or not, by short or full name |
| 3       | Drawing: every frame is exactly the requested size, at narrow, normal, wide and too-small sizes |
| 3b      | Drawing the splash: frame sizes, the art complete and centred, letters fading in, stars rare, twinkling and away from the letters, colors |
| 4       | The `pmb` command: `--list`, `--help`, errors, starting a product, symlinks, `PMB_HOME` |
| 5       | The full screen in a pseudo-terminal: moving, help, opening a product and coming back, terminal restore; the splash playing, skipped by a key (which is swallowed), Ctrl-C, `NO_COLOR`, `PMB_NO_SPLASH` and too small |

Section 5 runs `pmb` in a real pseudo-terminal through `tests/pty_drive.py`, typing keys into it. It needs `python3` and is skipped without it. The rest is plain Bash.

The suite sets `PMB_NO_SPLASH=1`, so the home screen is there at once and the splash doesn't eat the first keys. The splash tests unset it. `pty_drive.py` waits a second before the first key and each `WAIT` is another second; the splash lasts about five, so a first key arrives while the splash plays, and the tests that watch it end send six `WAIT`s first.

`pty_drive.py` takes the keys as one string of steps separated by spaces: a key (`j`, `3`), a special key (`ENTER`, `ESC`, `UP`, `DOWN`, `BS`, `CTRL-C`), `TYPE:text` to type text, `LINE:text` to type a line and press Enter, and `WAIT` for an extra pause. In text, `%20` is a space.

To test drawing, source the libraries and call `render_home` with a size; no terminal is needed:

```bash
for l in records products screen splash; do source pmb-tui/lib/$l.sh; done
discover_products .
render_home 80 24 0 "A message"
render_splash 80 24 20   # the splash halfway through its fade
```

## Conventions
- Tests run with `PMB_TASK_USER=tester`, `LANG=C.UTF-8` and `TERM=xterm`, so the output is the same on every machine.
- Every test creates its own temporary folder and removes it afterwards.
- Test both Linux and macOS behaviour where they differ (`date`, `flock`). `PMB_TASK_LOCK=mkdir` tests the macOS lock on Linux.
