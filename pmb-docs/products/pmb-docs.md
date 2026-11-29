title: pmb-docs
attached: pmb-docs

# pmb-docs

> **Status: planned.** The documentation you are reading is the first use of pmb-docs: plain Markdown files with a small header saying what they belong to.

**Plan my Bash - Docs** integrates documentation across the whole of Plan my Bash. Any Plan my Bash record or product can have several docs attached.

## What it will do
- Attach documents to a product (`pmb-task`), to the whole family, or to a single record: a task (`TASK00003`), a project (`PROJ00001`), a user
- Show the docs attached to a record from inside the other tools, and from the [pmb-tui](pmb-tui.md) home screen
- List, open and search docs from the terminal

## How docs work today
A doc is a record in the [shared Plan my Bash format](../reference/data-format.md#the-record-format): a header of `key: value` lines, a blank line, and a body, which for docs is Markdown.

```
title: pmb-task user guide
attached: pmb-task

# pmb-task
...
```

| Field      | Meaning                                                                       |
|------------|-------------------------------------------------------------------------------|
| `title`    | The doc's name                                                                |
| `attached` | What the doc belongs to: a product name, `plan-my-bash` for the whole family, or a record ID |

Because it is the same format as every other record, any pmb tool can read a doc's header with the same code it uses for tasks. On a Git host the header lines show as a short paragraph above the page.

## Proposed: attaching to several things
A doc that belongs to more than one record lists them all, separated by commas:

```
attached: TASK00001, TASK00004, PROJ00001
```

Because the link lives in the doc, nothing has to change in a task or project file to attach a doc to it. Finding a record's docs is a search:

```bash
grep -l '^attached:.*TASK00001' ~/.pmb/docs/*.md
```

## Issues and features
The [issue tracker](../issues/README.md) and the [feature list](../features/README.md) are built the same way: each issue or feature is a doc in the shared format, attached to the products it concerns, with its own `ISSUE00001` or `FEAT00001` style ID. It shows how far plain records go before pmb-docs has any code.

## Decided
- **Header format:** the shared Plan my Bash record format, the same as tasks.
- **Where your docs live:** `~/.pmb/docs`, like every tool's data. Product docs like these ship with the code in `pmb-docs/`.

## Open questions
- **Doc IDs.** Whether docs get IDs like `DOC00001`, following the other tools, or are named by file.
- **Which side holds the link.** In the doc (above), or also in the record, as a `docs:` header line. pmb-task already keeps header lines it doesn't know, so either works without breaking it.
