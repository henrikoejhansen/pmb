---
title: Architecture
attached: plan-my-bash
---

# Architecture

How a Plan my Bash tool is built, using pmb-task as the example, and how to build a new one.

## Repository
All of Plan my Bash lives in one Git repository, with one folder per product:

```
pmb/
├── pmb-task/       tasks (available)
├── pmb-project/    projects (planned)
├── pmb-calendar/   calendar (planned)
├── pmb-user/       users (planned)
└── pmb-docs/       this documentation
```

One repository keeps changes that span several tools, such as a format change and the docs for it, in a single commit. The folders still stay independent: each product can be installed and run on its own, and tools never require each other's code. They share data through files, following the [data format](../reference/data-format.md). A tool *may* source another tool's storage library when it is installed, as a convenience.

## pmb-task layout

| File                   | Purpose                                                                  | Status        |
|------------------------|--------------------------------------------------------------------------|---------------|
| `pmb-task.sh`          | Entry point: the menu, every screen, the table, colors, filter and sort  | v1.5          |
| `lib/storage.sh`       | Reading and writing tasks, the event log, IDs and locking, dates and deadline rules, subtask rules, users | v1.5 |
| `tests/events.sh`      | Library and behaviour tests                                              | v1.5          |
| `tests/regression.sh`  | Scripted sessions compared with recorded output                          | v1.5          |
| `git.sh`               | Git-backed storage                                                       | placeholder (v2) |
| `tui.sh`               | Full-screen terminal client                                              | placeholder (v3) |
| `description.md`       | The tool's README                                                        |               |
| `roadmap.md`           | Detailed roadmap                                                         |               |

## Two layers

```
┌───────────────────────────────────────────────────┐
│ pmb-task.sh  (interface)                          │
│  menu · screens · table · colors · prompts        │
│  asks the questions, shows the answers            │
└────────────────────────┬──────────────────────────┘
                         │ source
┌────────────────────────▼──────────────────────────┐
│ lib/storage.sh  (storage and rules)               │
│  files · event log · IDs · locking · dates        │
│  completion rule · deadline levels · users        │
│  no output, no prompts, no exit                   │
└────────────────────────┬──────────────────────────┘
                         │
                ~/.pmb-task/*.txt, .history, .counter, users
```

### The storage library
`lib/storage.sh` is built to be sourced by more than one program: the menu today, and later the notification daemon, the report, the full-screen client and other pmb tools.

- **It only defines functions.** Sourcing it prints nothing, asks nothing and changes nothing. `storage_init` does the setup when you call it.
- **It never prints and never exits.** Results come back through return codes and global variables (`T_NAME`, `NEW_TASK_ID`, `BLOCKERS`, ...). The caller decides what to show.
- **Rules live here, once.** The completion rule (a parent can't be completed while a subtask is open) is enforced in `update_task`, so every program follows it. The deadline rule (`deadline_level`) is here so the list colors and future notifications agree.

See the [Storage library API](storage-api.md).

### The interface
`pmb-task.sh` sources the library, calls `storage_init`, reports any migration, and runs the menu. It turns library results into screens and colors. It also handles the *interactive* parts of the rules: asking whether to cascade a cancel or archive to subtasks, and offering to complete a parent when its last subtask is finished. Those are questions, so they belong to the interface, not the library.

## Design decisions
| Decision | Why |
|---|---|
| Plain Bash, no dependencies | Runs anywhere Bash runs; nothing to install. |
| One file per task | Easy to read, grep and edit by hand. Conflicts stay small when tasks are synced with Git (v2). |
| Name in the header, not the file name | Names can contain any character. |
| IDs from a locked counter that only goes up | IDs are never reused, even when tasks are created from two terminals at once. |
| Unknown header lines kept | Other tools and later versions can add fields safely. |
| Optional fields only written when set | Files from v1 are rewritten byte for byte as before. |
| Append-only event log | History and reports without a database; safe to append from parallel processes. |
| Pure-Bash date arithmetic | GNU and BSD `date` differ; this works on both Linux and macOS. |
| `mkdir` lock as fallback | macOS has no `flock`. |
| Subtasks one level deep | Keeps the list and the rules simple. Can be revisited. |
| Assignees as names, not OS accounts | Sharing between machines comes with Git in v2. |

## Building a new pmb tool
1. **Its own folder** in the repository, named `pmb-<name>`, with `pmb-<name>.sh` as the entry point.
2. **The same two layers:** a `lib/storage.sh` that only defines functions and never prints, and an interface that sources it.
3. **Its own data folder,** `~/.pmb-<name>`, overridable with `PMB_<NAME>_DIR`.
4. **Its own records,** in the same shape as tasks: one file per record, `key: value` header, blank line, free body. IDs with their own prefix and a locked counter (`PROJ0001`).
5. **Read other tools' files** following the [data format](../reference/data-format.md). Keep unknown header lines when you write them, and log your changes to their event log.
6. **Follow the [color design manual](../reference/colors.md)** and honor `NO_COLOR`.
7. **Never break existing data.** Old files must keep working; migrate them automatically when the format changes.
8. **Test with a temporary data folder,** never the real one. See [Testing](testing.md).
9. **Document it here,** in `pmb-docs/products/pmb-<name>.md`.
