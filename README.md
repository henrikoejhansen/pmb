# Plan my Bash

A family of small planning tools for the terminal, written in plain Bash: tasks, projects, a calendar, users and documentation, all stored as plain text files you own.

No dependencies, no database: if you have Bash, it runs.

## Tools

| Tool                            | What it does                                                         | Status    |
|---------------------------------|----------------------------------------------------------------------|-----------|
| [pmb-tui](pmb-tui/)             | The `pmb` command: the full-screen home of every tool                | Groundwork |
| [pmb-task](pmb-task/)           | Tasks, subtasks, priorities, deadlines, assignees and history        | Available |
| [pmb-project](pmb-project/)     | Projects for work and daily life, linked to every pmb tool           | Planned   |
| [pmb-calendar](pmb-calendar/)   | An overview of your active projects and tasks over time              | Planned   |
| [pmb-user](pmb-user/)           | Manage everyone who uses Plan my Bash                                | Planned   |
| [pmb-docs](pmb-docs/)           | Documentation attached to any pmb record or product                  | Planned   |
| [pmb-test](pmb-test/)           | Write and run tests for Plan my Bash and any Bash script             | Planned   |

## Quick start

```bash
ln -s "$PWD/pmb" ~/.local/bin/pmb    # once, from this folder
pmb                                  # the full-screen home
pmb task                             # or straight into a tool
```

All data is kept in `~/.pmb`. For a walkthrough and everything else, see the documentation.

## Documentation

All documentation lives in **[pmb-docs](pmb-docs/README.md)**:

- [Overview](pmb-docs/overview.md): what Plan my Bash is and how the tools fit together
- [Getting started](pmb-docs/getting-started.md): install and your first task in five minutes
- [pmb-task user guide](pmb-docs/products/pmb-task.md)
- [Data format](pmb-docs/reference/data-format.md): the files the tools share
- [Developer guide](pmb-docs/developer/architecture.md): how the tools are built, and how to build a new one
- [Roadmap](pmb-docs/roadmap.md) and [changelog](pmb-docs/changelog.md)

## Tests

```bash
pmb-task/tests/events.sh
pmb-task/tests/regression.sh
pmb-task/tests/tui.sh
pmb-tui/tests/tui.sh
```

See [Testing](pmb-docs/developer/testing.md).

## Contributing

One thing at a time, with its tests and docs. See [CONTRIBUTING.md](CONTRIBUTING.md).
