title: Issues
attached: plan-my-bash

# Issues

Known bugs and wishes for Plan my Bash. Each issue is a record in the shared Plan my Bash format, in this folder: `ISSUE00001.md`, `ISSUE00002.md`, ...

## Open

| ID                                | Title                                         | Product            | Type | Priority |
|-----------------------------------|-----------------------------------------------|--------------------|------|----------|

## Closed

| ID                                | Title                                         | Product            | Type | Closed     |
|-----------------------------------|-----------------------------------------------|--------------------|------|------------|
| [ISSUE00001](ISSUE00001.md)       | Task list flickers when moving through it     | pmb-task, pmb-tui  | Bug  | 2026-11-29 |

## Adding an issue
1. Take the next free number: one higher than the highest `ISSUE` file here. Numbers are never reused.
2. Create `ISSUE0000N.md` with this header, a blank line, and the description:

```
title: Short description of the problem
attached: pmb-task
type: Bug
status: Open
priority: Medium
created: 2026-11-29

# ISSUE0000N: Short description of the problem

## What happens
## Steps to reproduce
## Cause
## Suggested fix
```

3. Add it to the table above.

| Field      | Values                                                        |
|------------|---------------------------------------------------------------|
| `title`    | One line                                                      |
| `attached` | The products it concerns, separated by commas (as for all docs) |
| `type`     | `Bug` or `Wish`                                               |
| `status`   | `Open` or `Closed`                                            |
| `priority` | `Low`, `Medium` or `High`, as for tasks                       |
| `created`  | `YYYY-MM-DD`                                                  |
| `closed`   | `YYYY-MM-DD`, added when the issue is closed                  |

Leave out the Cause and Suggested fix sections when they're not known yet.

## Closing an issue
Set `status: Closed`, add `closed:` with the date and a short "Fixed in" note at the end (the commit or what changed), and move its row to Closed.

Finding issues from the terminal:

```bash
grep -l '^status: Open' pmb-docs/issues/ISSUE*.md
grep -l '^attached:.*pmb-task' pmb-docs/issues/ISSUE*.md
```
