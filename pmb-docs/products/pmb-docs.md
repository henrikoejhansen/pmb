---
title: pmb-docs
attached: pmb-docs
---

# pmb-docs

> **Status: planned.** The documentation you are reading is the first use of pmb-docs: plain Markdown files with a small header saying what they belong to.

**Plan my Bash - Docs** integrates documentation across the whole of Plan my Bash. Any Plan my Bash record or product can have several docs attached.

## What it will do
- Attach documents to a product (`pmb-task`), to the whole family, or to a single record: a task (`TASK00003`), a project (`PROJ0001`), a user
- Show the docs attached to a record from inside the other tools
- List, open and search docs from the terminal

## How docs work today
Every page in this folder starts with a header:

```
---
title: pmb-task user guide
attached: pmb-task
---
```

| Field      | Meaning                                                                       |
|------------|-------------------------------------------------------------------------------|
| `title`    | The page's name                                                               |
| `attached` | What the page belongs to: a product name, `plan-my-bash` for the whole family, or a record ID |

The body is ordinary Markdown, so it reads well in a terminal, in an editor and on any Git host.

## Proposed: attaching to several things
A doc that belongs to more than one record lists them all, separated by commas:

```
attached: TASK00001, TASK00004, PROJ0001
```

Because the link lives in the doc, nothing has to change in a task or project file to attach a doc to it. Finding a record's docs is a search:

```bash
grep -l '^attached:.*TASK00001' ~/.pmb-docs/*.md
```

## Open questions
- **Where docs live.** A folder such as `~/.pmb-docs` for your own docs, next to product docs like these, which ship with the code.
- **Doc IDs.** Whether docs get IDs like `DOC0001`, following the other tools, or are named by file.
- **Which side holds the link.** In the doc (above), or also in the record, as a `docs:` header line. pmb-task already keeps header lines it doesn't know, so either works without breaking it.
- **The header format.** The `---` block above renders well on Git hosts. The other pmb tools use plain `key: value` lines ending at a blank line. One shared format for all records would be simpler for tools to read.
