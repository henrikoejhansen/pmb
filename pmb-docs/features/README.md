title: Features
attached: plan-my-bash

# Features

Changes and additions to Plan my Bash. Every new feature, and every change to how something works, starts as a feature here, and every planned item on the [roadmap](../roadmap.md) has one. Errors go in [Issues](../issues/README.md) instead.

Each feature is a record in the shared Plan my Bash format, in this folder: `FEAT00001.md`, `FEAT00002.md`, ...

## Open

| ID                                | Title                                         | Product            | Type     | Status      | Priority |
|-----------------------------------|-----------------------------------------------|--------------------|----------|-------------|----------|
| [FEAT00002](FEAT00002.md)         | Install script that puts pmb on the PATH | plan-my-bash, pmb-tui | Addition | Planned     | Medium |
| [FEAT00003](FEAT00003.md)         | Report view in pmb-task | pmb-task | Addition | Planned     | High |
| [FEAT00004](FEAT00004.md)         | Deadline notifications for pmb-task | pmb-task | Addition | Planned     | Medium |
| [FEAT00005](FEAT00005.md)         | Overview on the pmb home screen | pmb-tui | Addition | Planned     | Medium |
| [FEAT00006](FEAT00006.md)         | pmb-project, first version | pmb-project | Addition | Planned     | Medium |
| [FEAT00007](FEAT00007.md)         | Projects in pmb-task | pmb-task | Addition | Planned     | Medium |
| [FEAT00008](FEAT00008.md)         | pmb-user, first version | pmb-user | Addition | Planned     | Low |
| [FEAT00009](FEAT00009.md)         | pmb-calendar, first version | pmb-calendar | Addition | Planned     | Low |
| [FEAT00010](FEAT00010.md)         | pmb-docs, first version | pmb-docs | Addition | Planned     | Low |
| [FEAT00011](FEAT00011.md)         | Docs for the selected product or record in pmb-tui | pmb-tui, pmb-docs | Addition | Planned     | Low |
| [FEAT00012](FEAT00012.md)         | pmb-settings | pmb-settings, plan-my-bash | Addition | Planned     | Low |
| [FEAT00013](FEAT00013.md)         | Help screen in pmb-tui | pmb-tui | Addition | Planned     | Low |
| [FEAT00014](FEAT00014.md)         | Search in pmb-task | pmb-task | Addition | Planned     | Medium |
| [FEAT00015](FEAT00015.md)         | Search across products in pmb-tui | pmb-tui | Addition | Planned     | Low |
| [FEAT00016](FEAT00016.md)         | Edit a task's name and description | pmb-task | Addition | Planned     | Medium |
| [FEAT00017](FEAT00017.md)         | Delete a task for good | pmb-task | Addition | Planned     | Low |
| [FEAT00018](FEAT00018.md)         | Git-backed data | plan-my-bash, pmb-task | Addition | Planned     | Low |
| [FEAT00019](FEAT00019.md)         | Non-interactive pmb-task commands | pmb-task | Addition | Planned     | Low |
| [FEAT00020](FEAT00020.md)         | ShellCheck-clean code | plan-my-bash | Change | Planned     | Low |
| [FEAT00021](FEAT00021.md)         | README with a demo | plan-my-bash | Addition | Planned     | Low |
| [FEAT00022](FEAT00022.md)         | Extend the splash screen to 5 seconds | pmb-tui | Change | Planned     | Low |
| [FEAT00023](FEAT00023.md)         | Issue and feature READMEs explain the records instead of listing them | plan-my-bash | Change | Planned     | Medium |

## Done

| ID                                | Title                                         | Product            | Type     | Done       |
|-----------------------------------|-----------------------------------------------|--------------------|----------|------------|
| [FEAT00001](FEAT00001.md)         | Splash screen when pmb starts                 | pmb-tui            | Addition | 2026-11-29 |

## Feature or issue?
- **Something is wrong** (it crashes, gives the wrong result, or does not do what the docs say): an [issue](../issues/README.md).
- **Something new, or something that works but should work differently**: a feature.
- **A refactor** (moving or renaming code without changing what it does): a feature of type `Change`, or a step in the feature it prepares for.

## Adding a feature
1. Take the next free number: one higher than the highest `FEAT` file here. Numbers are never reused.
2. Create `FEAT0000N.md` with this header, a blank line, and the description:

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
1. ...
```

3. Add it to the Open table above.

| Field      | Values                                                          |
|------------|-----------------------------------------------------------------|
| `title`    | One line                                                        |
| `attached` | The products it concerns, separated by commas (as for all docs) |
| `type`     | `Addition` (something new) or `Change` (something that exists works differently) |
| `status`   | `Planned`, `In progress` or `Done`                              |
| `priority` | `Low`, `Medium` or `High`, as for tasks                         |
| `created`  | `YYYY-MM-DD`                                                    |
| `done`     | `YYYY-MM-DD`, added when the feature is done                    |

**What** says what the user (or developer) gets, in plain words. **Why** says what it is for. **Scope** is agreed before work starts: what is in, and what is deliberately left out. Things left out can become features of their own.

**Steps** splits the feature into [one thing at a time](../../CONTRIBUTING.md#one-thing-at-a-time): each step is one commit, working and tested on its own. A small feature has one step. Leave the section out until the steps are known.

## Working on a feature
1. Set `status: In progress`, and update its row in the Open table.
2. Make each step its own commit. A step's commit message ends with "Part of FEAT0000N"; the last step's ends with "Completes FEAT0000N" instead.
3. Tick off steps as they are done (`1. [x] ...`), in the commit that does them.

## Finishing a feature
A finished feature documents itself, so anyone can later see what was built, why, and where.

1. In the last step's commit, set `status: Done` and add `done:` with the date.
2. Add a **Done** section at the end of the feature:

```
## Done
**What we built.** What the feature does now, in plain words.
Anything that turned out different from the plan, and why.

**Left out:** what was in the scope but was not built, and where it went
(a new feature, the roadmap, or dropped).

**Tests:** what now checks it.

**Built in:** `PENDING` (recorded after the commit).
```

3. Move its row from Open to Done, with the date.
4. A commit can't name its own hash, so right after, replace `PENDING` with the short hash and subject of every commit in the feature, one per line, and commit that on its own: "Record the commits for FEAT0000N".

See also [CONTRIBUTING](../../CONTRIBUTING.md#finishing-a-feature).

Finding features from the terminal:

```bash
grep -l '^status: In progress' pmb-docs/features/FEAT*.md
grep -l '^attached:.*pmb-task' pmb-docs/features/FEAT*.md
git log --grep='FEAT00001'
```
