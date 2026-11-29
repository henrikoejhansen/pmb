title: Features
attached: plan-my-bash

# Features

A feature is a change or an addition to Plan my Bash: something new, or something that works but should work differently, refactors included. Every one starts as a feature, and every planned item on the [roadmap](../roadmap.md) has one. Errors are [issues](../issues/README.md) instead.

Each feature is a record of its own: `FEAT00001.md`, `FEAT00002.md`, ... The record is the only place that tracks the feature. There is no list to keep up to date: to see what is planned or in progress, ask the records (see [Finding features](#finding-features)).

- **This folder** holds the features still to build: planned or in progress.
- **[archive/](archive/)** holds the done and cancelled ones. They stay in the repository, because they explain why things are the way they are.

## What a feature is for
A feature does two jobs:

- **Before the work,** it says what we will build, why, and where the edges are: what is in and what is deliberately left out. The scope is agreed before work starts, and it splits the work into steps.
- **After the work,** it says what was built, what changed from the plan, and in which commits. Months later, it explains why things are the way they are.

## Feature or issue?
- **Something is wrong** (it crashes, gives the wrong result, or does not do what the docs say): an [issue](../issues/README.md).
- **Something new, or something that works but should work differently**: a feature.
- **A refactor** (moving or renaming code without changing what it does): a feature of type `Change`, or a step in the feature it prepares for.

A tiny, obvious change, such as a typo in the docs or a broken link, can skip the feature. An error never skips its issue.

## The record
A feature is a doc in the [shared record format](../reference/data-format.md): header lines, a blank line, and the body.

```
title: Short description of the feature
attached: pmb-task
type: Addition
status: Planned
priority: Medium
created: 2026-11-29

# FEAT0000N: Short description of the feature

## What
## Why
## Scope
**In:**
**Out:**

## Steps
1. [ ] ...
```

| Field      | Values                                                          |
|------------|-----------------------------------------------------------------|
| `title`    | One line, saying what we get                                    |
| `attached` | The products it concerns, separated by commas (as for all docs) |
| `type`     | `Addition` (something new) or `Change` (something that exists works differently) |
| `status`   | `Planned`, `In progress`, `Done` or `Cancelled`                 |
| `priority` | `Low`, `Medium` or `High`, as for tasks                         |
| `created`  | `YYYY-MM-DD`                                                    |
| `done`     | `YYYY-MM-DD`, added when the feature is done                    |
| `cancelled`| `YYYY-MM-DD`, added when the feature is cancelled               |

The sections:

- **What:** what the user (or developer) gets, in plain words.
- **Why:** what it is for.
- **Scope:** what is **in**, and what is deliberately **out**. Things left out can become features of their own; name them by ID.
- **Steps:** the work split into [one thing at a time](../../CONTRIBUTING.md#one-thing-at-a-time). Each step is one commit, working and tested on its own, and is ticked off (`1. [x] ...`) in the commit that does it. A small feature has one step. Leave the section out until the steps are known.
- **Done:** added when the feature is finished (see below).
- **Cancelled:** added instead of Done when the feature is dropped (see below).

The number is one higher than the highest `FEAT` file, in this folder or in the archive. Numbers are never reused, not even when a feature is dropped.

## The life of a feature
1. **Planned.** Written with `status: Planned`: what, why and the scope.
2. **In progress.** Set when work starts, once the scope is agreed and the steps are known. Each step is its own commit.
3. **Done.** The last step's commit finishes it: `status: Done`, a `done:` date, and a **Done** section at the end. The same commit moves it to the archive (`git mv pmb-docs/features/FEAT0000N.md pmb-docs/features/archive/`) and updates the navigation pages that link it (see [Moving to the archive](#moving-to-the-archive)).

```
## Done
**What we built.** What the feature does now, in plain words.
Anything that turned out different from the plan, and why.

**Left out:** what was in the scope but was not built, and where it went
(a new feature, the roadmap, or dropped).

**Tests:** what now checks it.

**Built in:** `PENDING` (recorded after the commit).
```

4. **Recorded.** A commit can't name its own hash, so the next commit replaces `PENDING` with the short hash and subject of every commit in the feature, one per line, in the archived record.

A feature that won't be built is **cancelled** instead, whether it is planned or in progress: `status: Cancelled`, a `cancelled:` date, and a **Cancelled** section at the end:

```
## Cancelled
**Why.** Why it is dropped: no longer needed, replaced by another
feature, or not worth what it costs.

**What happens to it.** Where the idea went (another feature, the
roadmap, or nowhere), and, if steps were already built, what stays and
in which commits.
```

Cancelling is one commit, and there is no hash to record. That commit moves the feature to the archive, like a done one. A roadmap item that links the feature is removed or updated in the same commit.

[FEAT00001](archive/FEAT00001.md) shows a complete finished feature. [CONTRIBUTING](../../CONTRIBUTING.md#building-a-feature) has the working steps: agreeing the scope, tests, docs and commits.

## Naming other records and files
Inside a feature, name another issue or feature by its ID, in plain text: "see FEAT00010", "found while fixing ISSUE00006". Name a file by its path from the repository root, in backticks: `pmb-docs/products/pmb-project.md`. Don't use relative Markdown links: records move to the archive, and a relative link breaks when either end moves. An ID never changes and is never reused, and finding its file is one command:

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
Moving a feature to the archive is a `git mv`. Nothing inside it changes, and no other record points at its path. Only the navigation pages link it, so check them in the same commit:

- **Changelog:** the entry for the last step is written in this commit, so it links the archive straight away: `features/archive/FEAT0000N.md`. Entries from earlier steps link the open feature; update them to the archive.
- **Roadmap:** the item that links the feature is updated, to say it is done, or removed if it is cancelled.

To find the links to it:

```bash
grep -rn 'FEAT0000N\.md' --include='*.md' .
```

## How features tie in
- **Commits:** each step's message ends with "Part of FEAT0000N", and the last one's with "Completes FEAT0000N" (or "Cancels FEAT0000N" for the commit that cancels it), so `git log --grep=FEAT0000N` finds the whole feature.
- **Roadmap:** every planned item on the [roadmap](../roadmap.md) links its feature. The roadmap says where things are heading; the feature holds the detail.
- **Changelog:** each step that changes what people see gets an entry under *Unreleased* in the [changelog](../changelog.md), linking the feature.

## Finding features
The records are plain text, so `grep` answers most questions. `-s` keeps `grep` quiet when there are no open records at all:

```bash
# Features not done yet, with their titles
grep -sH '^title:' pmb-docs/features/FEAT*.md

# Features in progress
grep -sl '^status: In progress' pmb-docs/features/FEAT*.md | xargs grep -H '^title:'

# Features still to build for one product
grep -sl '^attached:.*pmb-task' pmb-docs/features/FEAT*.md | xargs grep -H '^title:'

# Every feature ever, open or archived
find pmb-docs/features -name 'FEAT*.md' | sort

# The highest number so far, for a new feature
find pmb-docs/features -name 'FEAT*.md' | sed 's/.*FEAT//; s/\.md//' | sort -n | tail -1

# Every commit of one feature
git log --grep='FEAT00001'
```
