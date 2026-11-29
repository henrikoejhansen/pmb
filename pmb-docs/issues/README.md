title: Issues
attached: plan-my-bash

# Issues

An issue is an error in Plan my Bash: something crashes, gives the wrong result, or does not do what the docs say. Every error gets one, however small, and however quickly it is fixed. New things, and changes to something that works, are [features](../features/README.md) instead.

Each issue is a record of its own: `ISSUE00001.md`, `ISSUE00002.md`, ... The record is the only place that tracks the issue. There is no list to keep up to date: to see what is open, ask the records (see [Finding issues](#finding-issues)).

- **This folder** holds the open issues: the errors still to fix.
- **[archive/](archive/)** holds the closed and cancelled ones. They stay in the repository, because they explain why the code looks the way it does.

## What an issue is for
An issue does two jobs:

- **Before the fix,** it says what is wrong, how to see it, and, once known, why it happens and how it could be fixed. Anyone can pick it up from there.
- **After the fix,** it says what the problem was, how it was fixed and in which commit. Months later, it explains why the code looks the way it does.

## The record
An issue is a doc in the [shared record format](../reference/data-format.md): header lines, a blank line, and the body.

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

| Field      | Values                                                          |
|------------|-----------------------------------------------------------------|
| `title`    | One line, saying what is wrong                                  |
| `attached` | The products it concerns, separated by commas (as for all docs) |
| `type`     | `Bug`. Wishes are [features](../features/README.md)             |
| `status`   | `Open`, `Closed` or `Cancelled`                                 |
| `priority` | `Low`, `Medium` or `High`, as for tasks                         |
| `created`  | `YYYY-MM-DD`                                                    |
| `closed`   | `YYYY-MM-DD`, added when the issue is closed                    |
| `cancelled`| `YYYY-MM-DD`, added when the issue is cancelled                 |

The sections:

- **What happens:** the error as you see it, and where it was found.
- **Steps to reproduce:** numbered steps, then **Expected** and **Actual**.
- **Cause:** why it happens. Leave it out until it is known.
- **Suggested fix:** how it could be fixed. Leave it out until there is an idea.
- **Fix:** added when the issue is closed (see below).
- **Cancelled:** added instead of a Fix when the issue is cancelled (see below).

The number is one higher than the highest `ISSUE` file, in this folder or in the archive. Numbers are never reused, not even when an issue turns out to be wrong.

## The life of an issue
1. **Open.** Filed as soon as the error is found, with `status: Open`. Filing it is not fixing it: an error found while doing something else stays open, to be fixed as a piece of work of its own.
2. **Closed.** The commit that fixes it also closes it: `status: Closed`, a `closed:` date, and a **Fix** section at the end. The same commit moves it to the archive (`git mv pmb-docs/issues/ISSUE0000N.md pmb-docs/issues/archive/`) and updates the navigation pages that link it (see [Moving to the archive](#moving-to-the-archive)).

```
## Fix
**What the problem was.** The cause, in plain words.

**How we fixed it.** What changed, and why that is the right fix.
Mention suggestions that were left out, and why.

**Tests:** what now checks it, and that it failed before the fix.

**Fixed in:** commit `PENDING` (recorded after the commit).
```

3. **Recorded.** A commit can't name its own hash, so the next commit replaces `PENDING` with the fix commit's short hash and subject, in the archived record.

An issue that is not fixed is **cancelled** instead: `status: Cancelled`, a `cancelled:` date, and a **Cancelled** section at the end saying why:

```
## Cancelled
**Why.** Not an error after all (and what is really going on), a duplicate
of which issue, can't be reproduced, or won't be fixed, and why not.
```

Nothing in the code changes, so cancelling is one commit, and there is no hash to record. That commit moves the issue to the archive, like a closed one. An issue that turns out to be a wish, not an error, is cancelled, naming the [feature](../features/README.md) that takes it over by its ID.

A mistake in your own work that is found and fixed before that work is committed still gets an issue. It is filed already closed, with a line under its heading saying where it was found ("Found and fixed while building step 1 of FEAT00001, before it was committed."), and **Fixed in** names the commit that holds the fix. It goes straight into the archive. [ISSUE00002](archive/ISSUE00002.md) is an example.

[ISSUE00001](archive/ISSUE00001.md) shows a complete closed issue. [CONTRIBUTING](../../CONTRIBUTING.md#fixing-an-issue) has the working steps: agreeing the scope, tests, docs and the two commits.

## Naming other records and files
Inside an issue, name another issue or feature by its ID, in plain text: "fixed with ISSUE00006", "see FEAT00010". Name a file by its path from the repository root, in backticks: `pmb-docs/reference/colors.md`. Don't use relative Markdown links: records move to the archive, and a relative link breaks when either end moves. An ID never changes and is never reused, and finding its file is one command:

```bash
find pmb-docs -name 'FEAT00010.md'
```

Links to web pages (`https://...`) are fine, since they don't depend on where the record is. A quote stays exactly as it was, in backticks if it contains a link.

The pages people navigate do link records: the READMEs, the [roadmap](../roadmap.md), the [changelog](../changelog.md) and [CONTRIBUTING](../../CONTRIBUTING.md). They don't move, and they write each link where it will stay (see below).

To check that no record has a relative link:

```bash
grep -rnE --include='ISSUE*.md' --include='FEAT*.md' '(^|[^`])\[[^]]*\]\([^):]+\)' pmb-docs
```

## Moving to the archive
Moving an issue to the archive is a `git mv`. Nothing inside it changes, and no other record points at its path. Only the navigation pages link it, so check them in the same commit:

- **Changelog:** the entry for the fix is written in this commit, so it links the archive straight away: `issues/archive/ISSUE0000N.md`.
- **Roadmap and other pages:** a link that calls the issue open is removed or updated.

To find the links to it:

```bash
grep -rn 'ISSUE0000N\.md' --include='*.md' .
```

## How issues tie in
- **Commits:** the fix commit's message ends with "Closes ISSUE0000N" (or "Cancels ISSUE0000N" when it is cancelled), so `git log --grep=ISSUE0000N` finds everything about an issue.
- **Changelog:** the fix gets an entry under *Unreleased* in the [changelog](../changelog.md), linking the issue.
- **Other docs** can link an issue while it is open, for example the [roadmap](../roadmap.md) when an error holds something up. Those links are removed or updated when it is closed.

## Finding issues
The records are plain text, so `grep` answers most questions. `-s` keeps `grep` quiet when there are no open records at all:

```bash
# Open issues, with their titles
grep -sH '^title:' pmb-docs/issues/ISSUE*.md

# Open issues for one product
grep -sl '^attached:.*pmb-task' pmb-docs/issues/ISSUE*.md

# Open issues with high priority
grep -sl '^priority: High' pmb-docs/issues/ISSUE*.md

# Every issue ever, open or archived
find pmb-docs/issues -name 'ISSUE*.md' | sort

# The highest number so far, for a new issue
find pmb-docs/issues -name 'ISSUE*.md' | sed 's/.*ISSUE//; s/\.md//' | sort -n | tail -1

# Everything about one issue, in the history
git log --grep='ISSUE00001'
```
