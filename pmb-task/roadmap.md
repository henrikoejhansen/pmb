# Roadmap

## v1: Local and plain text (complete)
Fully local, saved as plain text in `~/.taskman`.

- [x] Interactive menu: Create, List, Exit (a task is opened from the list)
- [x] One file per task with a metadata header and a free-form body (`TASK00001.txt`)
- [x] Collision-safe IDs: a persistent counter in `~/.taskman/.counter`, so IDs are never reused, even after a task is deleted
- [x] Input handling: names are trimmed, empty names are rejected, and Danish characters (å, æ, ø) align correctly in the table
- [x] **State on tasks**: `Open`, `In progress`, `Complete`, `Cancelled`, `Archived`
  - [x] New tasks start as `Open`
  - [x] Change state when a task is opened
  - [x] State shown in the list
  - [x] `Archived` tasks hidden from the default list, shown via the filter
- [x] **Row numbers in the list**: type `3` instead of `TASK00003` (full IDs still work, and can open hidden tasks)
- [x] **Color coding** following the design manual below
  - [x] One central place for color definitions
  - [x] Colors only on a terminal, and never when `NO_COLOR` is set
  - [x] Padding computed before coloring, so the table stays aligned
- [x] **Creation timestamp** stored in the task file (`created:`)
- [x] Metadata header with `name`, `status`, `priority`, `created`, `deadline`
- [x] Automatic migration of tasks from the old `TASK00001 - name.txt` format
- [x] **Deadline**: optional at creation, validated (month lengths and leap years), changeable or removable later, overdue and due-soon highlighting
- [x] Priority (Low, Medium, High): chosen at creation, changeable later
- [x] Sort the list by ID, priority, state or deadline
- [x] Filter the list by state and by priority
- [x] `TASKMAN_DIR` environment variable to override `~/.taskman`
- [x] Ctrl-D (end of input) exits cleanly instead of looping

### Behavior notes
- Row numbers (`#`) are positions in the *current* view and change with filter and sort. IDs never change.
- The Created column is hidden automatically on terminals too narrow to fit it. The date is always shown when opening a task.
- Long names are truncated in the list to fit the terminal width.
- Deadline highlighting only applies to active tasks (`Open`, `In progress`). `Complete` tasks are not highlighted, and `Cancelled` and `Archived` tasks are grey.

### Color design manual
| Color  | Meaning            | Used for                                                        |
|--------|--------------------|-----------------------------------------------------------------|
| Red    | Urgent             | Overdue or due-today deadlines, `High` priority                 |
| Yellow | Important          | Deadline within 3 days, `Medium` priority, input warnings       |
| Green  | Good / Approved    | `Complete` tasks, success messages                              |
| Grey   | Expired / Disabled | `Cancelled` and `Archived` tasks                                |
| Blue   | Information        | Menu, table headers, labels, prompts, `In progress`             |
| Purple | Descriptive text   | Task descriptions                                               |

## v2: Git-backed
Your tasks become a repository, with history and optional sync.

- [ ] `git.sh`, sourced by `taskman.sh`
- [ ] `git init` on first run if `~/.taskman` is not a repository
- [ ] Meaningful commit messages ("Create TASK00003", "Complete TASK00001")
- [ ] History view for a task (`git log` on its file)
- [ ] Undo the last change
- [ ] Optional remote: `sync` command to pull and push
- [ ] Conflict handling, which is easy because each task is its own file

## v3: Full-screen client
A real TUI on top of the same backend. No dependencies, only `tput` and ANSI escapes.

- [ ] `tui.sh`: alternate screen, task list, detail pane, status bar
- [ ] Navigation with `j` / `k`
- [ ] Single-key commands: `n` new, `e` edit, `d` done, `x` delete, `/` search, `q` quit
- [ ] Colors by state and priority, reusing the v1 color manual
- [ ] Always restore the terminal on exit or Ctrl-C (`trap`)
- [ ] Split `taskman.sh` into a storage library and the menu, so both clients share one backend

## v4: Polish

- [ ] Non-interactive subcommands: `taskman add`, `taskman list --done`, `taskman done 3`, `--help`
- [ ] `bashtask` launcher / install script
- [ ] ShellCheck-clean
- [ ] Tests with `bats`, using a temporary `TASKMAN_DIR`
- [ ] README with demo

## Ideas for later
- Edit name and description from inside the app
- Delete a task for good (today: set it to `Archived` or `Cancelled`)
- "Due soon" view
- Tags
- Export to Markdown
- Locking around the ID counter if two instances ever run at once
