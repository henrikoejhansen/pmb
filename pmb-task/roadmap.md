# Roadmap

## v1: Local and plain text (in progress)
Fully local, saved as plain text in `~/.taskman`.

### Done
- [x] Interactive menu: Create, List, Exit (a task is opened from the list)
- [x] One file per task with a free-form body (name is still part of the filename, see "Next up")
- [x] Collision-safe IDs: a persistent counter in `~/.taskman/.counter`, so IDs are never reused, even after a task is deleted
- [x] List tasks in an ASCII table (ID, name, created) and open one by ID
- [x] Input handling: names are trimmed, empty names are rejected, `/` is replaced, and Danish characters (å, æ, ø) align correctly in the table

### Next up
Work through these in order. Items 1, 4 and 5 all need a place to store metadata, so step 4 also introduces the metadata header (see `description.md`, "Planned storage format").

1. **State on tasks**: `Open`, `In progress`, `Complete`, `Cancelled`, `Archived`
   - [ ] New tasks start as `Open`
   - [ ] Option to change state when a task is opened
   - [ ] State shown in the list
   - [ ] `Archived` tasks hidden from the default list, with a way to show them
2. **Row numbers in the list**: `1, 2, 3...` instead of typing `TASK00003`
   - [ ] Row number as the first column; typing it opens the task
   - [ ] Full task IDs still accepted, since row numbers change when the list changes while IDs stay fixed
3. **Color coding**: see the design manual below
   - [ ] One central place for color definitions (variables or small helper functions)
   - [ ] Only use color when output is a terminal, and respect `NO_COLOR`
   - [ ] Compute column padding on the plain text *before* adding color codes, otherwise the table misaligns
4. **Creation timestamp**
   - [ ] Store `created:` in the task file instead of relying on the file's modification time, which changes on every edit
   - [ ] Introduce the metadata header (`name`, `status`, `created`, ...) with a free-form body below it
   - [ ] Decide on migrating existing tasks from the old `TASK00001 - name.txt` format
5. **Deadline**
   - [ ] Optional `deadline:` field (`YYYY-MM-DD`) when creating a task, with validation
   - [ ] Option to set or change the deadline on an existing task
   - [ ] Deadline column in the list; overdue deadlines highlighted (see the color manual)

### Remaining for v1
- [ ] Priority (Low, Medium, High) when creating a task
- [ ] Sort and filter the list (by priority, by status, by deadline)
- [ ] `TASKMAN_DIR` environment variable to override `~/.taskman`

### Color design manual
| Color  | Meaning            | Intended use (proposed)                                  |
|--------|--------------------|----------------------------------------------------------|
| Red    | Urgent             | Overdue deadlines, high priority                         |
| Yellow | Important          | Deadline approaching, medium priority                    |
| Green  | Good / Approved    | `Complete` tasks, success messages                       |
| Grey   | Expired / Disabled | `Cancelled` and `Archived` tasks                         |
| Blue   | Information        | Table headers, menu, hints and prompts, `In progress`    |
| Purple | Descriptive text   | Task descriptions                                        |

The meanings are fixed by the manual. The "intended use" column is a first proposal and can change.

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

## v4: Polish

- [ ] Non-interactive subcommands: `taskman add`, `taskman list --done`, `taskman done 3`, `--help`
- [ ] `bashtask` launcher / install script
- [ ] ShellCheck-clean
- [ ] Tests with `bats`, using a temporary `TASKMAN_DIR`
- [ ] README with demo

## Ideas for later
- "Due soon" view
- Tags
- Export to Markdown
