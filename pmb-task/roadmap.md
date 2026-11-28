# Roadmap

Guiding idea: the **backend** (storage functions) and the **interface** (menus, screens) stay separate.
Every version adds a layer on top of the previous one instead of rewriting it.

## v1: Local and plain text
Fully local, saved as plain text in `~/.taskman`.

- [x] Storage backend: create, read fields, update fields, delete
- [x] One file per task with a small metadata header and a free-form body
- [x] IDs based on highest existing number, safe against collisions
- [x] Interactive menu: Create, Open, See tasks, Exit
- [x] Multi-line description input in the terminal
- [x] Edit in `$EDITOR`, mark done / reopen, delete with confirmation
- [x] `on_task_change` hook, so later versions can react to changes
- [ ] Migrate old filename-based tasks (`TASK00001 - Name - Priority: Medium.txt`) to the new format
- [ ] Sort and filter the list (by priority, by status)

## v2: Git-backed
Your tasks become a repository, with history and optional sync.

- [ ] `git.sh`, sourced by `taskman.sh`, overrides `on_task_change` to commit
- [ ] `git init` on first run if `~/.taskman` is not a repository
- [ ] Meaningful commit messages ("Create TASK00003", "Complete TASK00001")
- [ ] History view for a task (`git log` on its file)
- [ ] Undo the last change
- [ ] Optional remote: `sync` command to pull and push
- [ ] Conflict handling, which is easy because each task is its own file

## v3: Full-screen client
A real TUI on top of the same backend. No dependencies, only `tput` and ANSI escapes.

- [ ] `tui.sh`: alternate screen, task list, detail pane, status bar
- [ ] Navigation with arrows or `j` / `k`
- [ ] Single-key commands: `n` new, `e` edit, `d` done, `x` delete, `/` search, `q` quit
- [ ] Colors by priority
- [ ] Redraw on terminal resize (`SIGWINCH`)
- [ ] Always restore the terminal on exit or Ctrl-C (`trap`)

## v4: Polish
What turns a script into a project.

- [ ] Non-interactive subcommands: `taskman add`, `taskman list --done`, `taskman done 3`, `--help`
- [ ] ShellCheck-clean
- [ ] Tests with `bats`, using a temporary `TASKMAN_DIR`
- [ ] Install script and a README with a demo GIF

## Ideas for later
- Due dates and a "due soon" view
- Tags
- Archive for completed tasks
- Export to Markdown
