title: Issues
attached: plan-my-bash

# Issues

Errors found in Plan my Bash: anything that crashes, gives the wrong result, or does not do what the docs say. New things and changes to how something works are [Features](../features/README.md), not issues.

Each issue is a record in the shared Plan my Bash format, in this folder: `ISSUE00001.md`, `ISSUE00002.md`, ...

## Open

| ID                                | Title                                         | Product            | Type | Priority |
|-----------------------------------|-----------------------------------------------|--------------------|------|----------|
| [ISSUE00009](ISSUE00009.md)       | pmb-task's roadmap still calls the color recording missing | pmb-task | Bug  | Low      |

## Closed

| ID                                | Title                                         | Product            | Type | Closed     |
|-----------------------------------|-----------------------------------------------|--------------------|------|------------|
| [ISSUE00001](ISSUE00001.md)       | Task list flickers when moving through it     | pmb-task, pmb-tui  | Bug  | 2026-11-29 |
| [ISSUE00002](ISSUE00002.md)       | Splash screen: every cell is a star, all appearing at once | pmb-tui | Bug  | 2026-11-29 |
| [ISSUE00003](ISSUE00003.md)       | Splash margin test reads the art as a tr character range | pmb-tui | Bug  | 2026-11-29 |
| [ISSUE00004](ISSUE00004.md)       | Splash color test expects a color reset that never comes | pmb-tui | Bug  | 2026-11-29 |
| [ISSUE00005](ISSUE00005.md)       | Splash tests don't catch stars everywhere or letters appearing at once | pmb-tui | Bug  | 2026-11-29 |
| [ISSUE00007](ISSUE00007.md)       | Splash ends after its first frame, because a timeout counted as a key | pmb-tui | Bug  | 2026-11-29 |
| [ISSUE00008](ISSUE00008.md)       | Splash tests run a shell function through env | pmb-tui | Bug  | 2026-11-29 |
| [ISSUE00006](ISSUE00006.md)       | The color regression test has no recording, so it fails wherever it can run | pmb-task | Bug  | 2026-11-29 |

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

Every error, failed test or problem found gets an issue, including mistakes in your own work found before you commit it (see [CONTRIBUTING](../../CONTRIBUTING.md#every-error-gets-an-issue)). One found and fixed before its work was committed is filed already closed: below its heading, a line saying where it was found ("Found and fixed while building step 1 of FEAT00001, before it was committed."), then the sections as usual, a **Fix** section, and **Fixed in** naming the commit that holds the fix. [ISSUE00002](ISSUE00002.md) is an example.

| Field      | Values                                                        |
|------------|---------------------------------------------------------------|
| `title`    | One line                                                      |
| `attached` | The products it concerns, separated by commas (as for all docs) |
| `type`     | `Bug`. Wishes are [features](../features/README.md) now       |
| `status`   | `Open` or `Closed`                                            |
| `priority` | `Low`, `Medium` or `High`, as for tasks                       |
| `created`  | `YYYY-MM-DD`                                                  |
| `closed`   | `YYYY-MM-DD`, added when the issue is closed                  |

Leave out the Cause and Suggested fix sections when they're not known yet. The Fix section is added when the issue is closed.

## Closing an issue
A closed issue documents what the problem was and how it was fixed, and names the commit that fixed it.

1. Set `status: Closed` and add `closed:` with the date.
2. Add a **Fix** section at the end of the issue:

```
## Fix
**What the problem was.** The cause, in plain words.

**How we fixed it.** What changed, and why that is the right fix.
Mention suggestions that were left out, and why.

**Tests:** what now checks it, and that it failed before the fix.

**Fixed in:** commit `PENDING` (recorded after the commit).
```

3. Move its row from Open to Closed, with the closing date.
4. Commit the fix together with the closed issue; the message ends with "Closes ISSUE0000N".
5. A commit can't name its own hash, so right after, replace `PENDING` with the fix commit's short hash and subject, and commit that on its own: "Record the fix commit for ISSUE0000N".

[ISSUE00001](ISSUE00001.md) shows a closed issue. See also [CONTRIBUTING](../../CONTRIBUTING.md#closing-an-issue).

Finding issues from the terminal:

```bash
grep -l '^status: Open' pmb-docs/issues/ISSUE*.md
grep -l '^attached:.*pmb-task' pmb-docs/issues/ISSUE*.md
```
