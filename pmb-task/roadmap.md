# Roadmap

## v1: Local and plain text
Fully local, saved as plain text in `~/.taskman`.

- [ ] One file per task with a small metadata header and a free-form body
- [ ] IDs based on highest existing number, safe against collisions
- [x] Interactive menu: Create, Open, See tasks, Exit
- [ ] Sort and filter the list (by priority, by status)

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
- [ ] Colors by priority
- [ ] Always restore the terminal on exit or Ctrl-C (`trap`)

## v4: Polish

- [ ] Non-interactive subcommands: `taskman add`, `taskman list --done`, `taskman done 3`, `--help`
- [ ] ShellCheck-clean
- [ ] Tests with `bats`, using a temporary `TASKMAN_DIR`
- [ ] Install script and a README with demo

## Ideas for later
- Due dates and a "due soon" view
- Tags
- Archive for completed tasks
- Export to Markdown
