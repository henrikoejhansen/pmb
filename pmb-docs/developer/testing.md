title: Testing
attached: pmb-task

# Testing

Every test suite is plain Bash, and none touches your real `~/.pmb`: every test uses its own temporary folder.

```bash
pmb-task/tests/events.sh        # pmb-task: library and behaviour tests
pmb-task/tests/regression.sh    # pmb-task: scripted sessions compared with recorded output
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
`color-pty` needs the `script` command (from util-linux) and is skipped without it. Its expected output has not been recorded yet; see the [roadmap](../roadmap.md).

## pmb-tui/tests/tui.sh
| Section | Covers                                                                     |
|---------|----------------------------------------------------------------------------|
| 1       | Reading records: values with colons, empty values, the body               |
| 2       | Finding products: order, defaults, available or not, by short or full name |
| 3       | Drawing: every frame is exactly the requested size, at narrow, normal, wide and too-small sizes |
| 4       | The `pmb` command: `--list`, `--help`, errors, starting a product, symlinks, `PMB_HOME` |
| 5       | The full screen in a pseudo-terminal: moving, help, opening a product and coming back, terminal restore |

Section 5 runs `pmb` in a real pseudo-terminal through `tests/pty_drive.py`, typing keys into it. It needs `python3` and is skipped without it. The rest is plain Bash.

To test drawing, source the libraries and call `render_home` with a size; no terminal is needed:

```bash
for l in records products screen; do source pmb-tui/lib/$l.sh; done
discover_products .
render_home 80 24 0 "A message"
```

## Conventions
- Tests run with `PMB_TASK_USER=tester`, `LANG=C.UTF-8` and `TERM=xterm`, so the output is the same on every machine.
- Every test creates its own temporary folder and removes it afterwards.
- Test both Linux and macOS behaviour where they differ (`date`, `flock`). `PMB_TASK_LOCK=mkdir` tests the macOS lock on Linux.
