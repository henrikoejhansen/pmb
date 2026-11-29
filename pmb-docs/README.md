---
title: Plan my Bash documentation
attached: plan-my-bash
---

# Plan my Bash documentation

Plan my Bash (pmb) is a family of small planning tools written in plain Bash: tasks, projects, a calendar, users and documentation, all stored as plain text files you own.

These pages are written for everyone. Start at the top and stop when you have what you need.

| If you want to...                          | Read                                                     |
|--------------------------------------------|----------------------------------------------------------|
| Understand what Plan my Bash is            | [Overview](overview.md)                                  |
| Start using it in five minutes             | [Getting started](getting-started.md)                    |
| Learn a tool in depth                      | [Products](#products)                                    |
| Read or write pmb files from your own code | [Reference](#reference)                                  |
| Contribute, or build a new pmb tool        | [Developer guide](#developer-guide)                      |
| See what is coming                         | [Roadmap](roadmap.md) and [Changelog](changelog.md)      |

## Products

| Product                                   | What it does                                                    | Status    |
|-------------------------------------------|-----------------------------------------------------------------|-----------|
| [pmb-task](products/pmb-task.md)          | Tasks, subtasks, assignees, deadlines and history               | Available |
| [pmb-project](products/pmb-project.md)    | Projects for work and daily life, linked to every pmb product   | Planned   |
| [pmb-calendar](products/pmb-calendar.md)  | An overview of your active projects and tasks over time         | Planned   |
| [pmb-user](products/pmb-user.md)          | Manage everyone who uses Plan my Bash                           | Planned   |
| [pmb-docs](products/pmb-docs.md)          | Documentation attached to any pmb record or product             | Planned   |

## Reference
- [Configuration](reference/configuration.md): environment variables and settings
- [Data format](reference/data-format.md): the data directory, task files, the event log, IDs and locking. This is the contract between pmb tools.
- [Color design manual](reference/colors.md): what each color means, in every pmb tool

## Developer guide
- [Architecture](developer/architecture.md): how a pmb tool is built, and how to build a new one
- [Storage library API](developer/storage-api.md): every function in `lib/storage.sh`
- [Testing](developer/testing.md): running and recording the tests

## About these pages
This folder is the home of pmb-docs. Every page starts with a small header saying what it is attached to:

```
---
title: pmb-task user guide
attached: pmb-task
---
```

`attached` names a product (`pmb-task`), the whole family (`plan-my-bash`), or later a single record such as `TASK00003` or `PROJ0001`. A product or record can have any number of pages attached. See [pmb-docs](products/pmb-docs.md) for where this is heading.
