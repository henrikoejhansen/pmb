title: Overview
attached: plan-my-bash

# Plan my Bash: overview

Plan my Bash is a planning suite for the terminal. It helps you keep track of what has to be done, who does it, which project it belongs to and when it is due, whether that is a work project or decorating the Christmas tree.

Type `pmb` and a full-screen home screen shows every product. Every tool is written in plain Bash, and everything it knows is stored in plain text files that you can read with `cat`, search with `grep` and change in any editor.

## Principles

**Plain Bash, no dependencies.** If you have Bash and the standard Unix tools (`awk`, `sed`, `date`), Plan my Bash runs. There is nothing to compile and no package manager to use.

**One command, one home.** `pmb` opens the full-screen home of Plan my Bash, and the products are reached from there. Each product can also be started on its own.

**Plain text you own, in one place.** All data lives in `~/.pmb`, one subfolder per tool. Every record is a small text file in the same format: a header of `key: value` lines, a blank line, and a free-form body. No database, no hidden format, no lock-in.

**One tool per job.** Tasks, projects, the calendar, users and docs are separate tools, each in its own folder of the Plan my Bash repository. Use one, or all of them.

**Tools share files, not code.** Tools work together by reading and writing each other's files through a documented [data format](reference/data-format.md). No tool needs another tool's code to work.

**Never break your data.** New versions read old files unchanged. Files and folders from older versions are migrated automatically. Fields a tool does not know are kept when it saves a record, so tools can grow without stepping on each other.

**Linux and macOS.** Date arithmetic is done in pure Bash, and locking falls back to a portable method where `flock` is missing.

## The family

| Product                                   | Purpose                                                                                 | Status    |
|-------------------------------------------|-----------------------------------------------------------------------------------------|-----------|
| [pmb-tui](products/pmb-tui.md)            | The `pmb` command: a full-screen ASCII home that shows the available products           | Available (groundwork) |
| [pmb-task](products/pmb-task.md)          | An interactive task manager: tasks, subtasks, priorities, deadlines, assignees, history | Available (v1.5 in progress) |
| [pmb-project](products/pmb-project.md)    | Project management for all your projects, work or daily life. Integrates with every pmb product. | Planned |
| [pmb-calendar](products/pmb-calendar.md)  | An overview of your active projects and tasks through a calendar                        | Planned   |
| [pmb-user](products/pmb-user.md)          | A Bash way to manage everyone who uses Plan my Bash                                     | Planned   |
| [pmb-docs](products/pmb-docs.md)          | Documentation integrated across Plan my Bash. Any record or product can have several docs attached. | Planned |
| [pmb-test](products/pmb-test.md)          | A Bash library and runner for testing Plan my Bash and any other Bash script            | Planned   |

## How the tools fit together

```
                         $ pmb
                           │
                 ┌─────────▼─────────┐
                 │      pmb-tui      │  full-screen home, lists every product
                 └─────────┬─────────┘
          ┌───────────┬────┴──────┬────────────┬────────────┐
          ▼           ▼           ▼            ▼            ▼
     ┌─────────┐ ┌─────────┐ ┌──────────┐ ┌─────────┐ ┌─────────┐
     │  task   │ │ project │ │ calendar │ │  user   │ │  docs   │
     └────┬────┘ └────┬────┘ └────┬─────┘ └────┬────┘ └────┬────┘
          │           │           │            │           │
          ▼           ▼           ▼ reads      ▼           ▼
   ~/.pmb/task  ~/.pmb/project   all     ~/.pmb/user  ~/.pmb/docs
          ▲           │
          └───────────┘  project: PROJ00001 in a task's header
```

- **pmb-tui** is what `pmb` opens. It finds the products by their `product.txt` files and starts the one you pick.
- **pmb-task** owns the task files in `~/.pmb/task`.
- **pmb-project** will own project records and link a task to a project by writing the `project:` line in the task's header.
- **pmb-calendar** will read tasks and projects and lay them out by date. It does not need records of its own to show your plan.
- **pmb-user** will own the list of people that tasks and projects can be assigned to.
- **pmb-docs** will attach documents to products and to individual records.
- **pmb-test** will test every product, and any other Bash script. It keeps no data in `~/.pmb`, so it is not in the picture above.

pmb-tui and pmb-task exist today; the rest shows where the family is going. What is already in place is the groundwork that makes it possible: the shared record format, the shared `~/.pmb` folder, product descriptions that the TUI picks up by itself, the `project:` field on tasks, the rule that unknown header lines are kept, and a [storage library](developer/storage-api.md) that other tools can source.

## Where to go next
- New here: [Getting started](getting-started.md)
- Using tasks: [pmb-task user guide](products/pmb-task.md)
- Building on pmb files: [Data format](reference/data-format.md)
