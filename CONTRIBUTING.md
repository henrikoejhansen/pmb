# Contributing to Plan my Bash

How we work on Plan my Bash. The short version: **one thing at a time**, each with its tests and docs, each in its own commit.

## One thing at a time
Work on a single fix or change until it is done, committed and the tests pass. Then pick the next one.

- **One thing** is one bug fixed, one feature added, or one refactor, small enough to describe in a single sentence without "and".
- **Found something else along the way?** Don't fix it alongside. File an [issue](pmb-docs/issues/README.md) for an error, or a [feature](pmb-docs/features/README.md) for an idea, and get back to what you were doing.
- **Refactors go on their own.** Moving or renaming code is a separate commit from changing what it does, so the tests can prove the move changed nothing.
- **Big features are a series** of small steps, each one working, tested and committed before the next. The feature lists its steps.

### Is it one thing?
It is probably too big when:

- the commit message needs a list of unrelated changes;
- it changes more than one product, unless the change *is* the link between them;
- it mixes a refactor with new behaviour;
- it can't be reviewed in one sitting.

**Example.** "Open pmb-task inside the TUI" (`5d26e13`) was one commit. As a series it would have been:

1. Move filter, sort and the subtask tree from `pmb-task.sh` to `lib/view.sh` (refactor; the regression tests prove nothing changed)
2. Add dialogs to `pmb-tui/lib/screen.sh`
3. Let products name a full screen with `screen:`, run inside pmb
4. pmb-task's full screen: the list and the task view
5. pmb-task's full screen: the actions
6. Getting started and the user guide for the full screen

Compare "Fix launching pmb-task through a symlink" (`d613183`): one fix, its tests, one commit.

## The workflow
Every piece of work starts from a record in pmb-docs:

- **An issue** (`ISSUE00001`) for an error: something crashes, gives the wrong result, or does not do what the docs say. See [Issues](pmb-docs/issues/README.md).
- **A feature** (`FEAT00001`) for a change or an addition: something new, or something that works but should work differently, refactors included. See [Features](pmb-docs/features/README.md).

Changes and additions worth discussing get a feature first; a tiny, obvious one (a typo in the docs, a broken link) can skip it. Errors never skip their issue (see below).

### Every error gets an issue
Any error, failed test or problem you find gets an issue, always. That includes:

- errors in code that is already committed, found while doing something else;
- a test that fails, even when the fix is quick;
- mistakes in your own work, code or tests, found before you commit it.

A mistake that is found and fixed before its work is committed is filed as a closed issue, straight into `pmb-docs/issues/archive/`: its sections as usual, a line saying it was found and fixed while building the feature or fix it belonged to, and **Fixed in** naming that commit. [ISSUE00002](pmb-docs/issues/archive/ISSUE00002.md) to [ISSUE00004](pmb-docs/issues/archive/ISSUE00004.md) are examples.

Filing it is not the same as fixing it now: an error outside what you're doing stays an open issue, to fix as its own piece of work (see [One thing at a time](#one-thing-at-a-time)).

### Fixing an issue
1. **File the issue**, or pick an open one.
2. **Agree on the scope** before starting: what is in, what is out.
3. **Make the fix.**
4. **Test it.** Add or update a test that fails without the fix, and run every suite (see [Tests](#tests)).
5. **Update the docs** in the same commit: the pages in [pmb-docs](pmb-docs/README.md) the fix affects, and an entry under *Unreleased* in the [changelog](pmb-docs/changelog.md).
6. **Close the issue** in the same commit: `status: Closed`, a `closed:` date, a **Fix** section in the issue (see [Closing an issue](#closing-an-issue)), and the issue moved to `pmb-docs/issues/archive/`, with the navigation pages that link it updated (see [Moving to the archive](pmb-docs/issues/README.md#moving-to-the-archive)).
7. **Commit** (see [Commits](#commits)). The message ends with "Closes ISSUE0000N".
8. **Record the commit** in the issue, in a second small commit (see below).

### Closing an issue
A fixed issue documents itself, so anyone can later see what went wrong and why the code looks the way it does. Its **Fix** section says:

- **What the problem was:** the cause, in plain words.
- **How we fixed it:** what changed, and why that is the right fix. Mention suggestions that were left out, and why.
- **Tests:** what now checks it, and that it failed before the fix.
- **Fixed in:** the commit that fixed it.

A commit can't contain its own hash, so this takes two commits:

1. **The fix**, with its tests, docs, changelog entry and the closed issue, where "Fixed in" still says `PENDING`. Its message ends with "Closes ISSUE0000N".
2. **"Record the fix commit for ISSUE0000N"**, right after, which only replaces `PENDING` with the fix commit's short hash and subject.

[ISSUE00001](pmb-docs/issues/archive/ISSUE00001.md) (`1b7d2fd` and `9074bbb`) is the example to follow.

### Building a feature
1. **Write the feature**, or pick an open one: what, why, and the scope.
2. **Agree on the scope** before starting: what is in, what is out.
3. **Split it into steps**, one thing each (see [One thing at a time](#one-thing-at-a-time)). A small feature is one step. Set `status: In progress`.
4. **For each step:** make the change, test it (run every suite, see [Tests](#tests)), update the docs and the changelog, tick the step off in the feature, and commit. The message ends with "Part of FEAT0000N".
5. **Finish the feature** in the last step's commit, whose message ends with "Completes FEAT0000N" (see [Finishing a feature](#finishing-a-feature)).
6. **Record the commits** in the feature, in a second small commit.

### Finishing a feature
A finished feature documents itself, so anyone can later see what was built, why, and where. Its **Done** section says:

- **What we built:** what the feature does now, and anything that turned out different from the plan, and why.
- **Left out:** what was in the scope but not built, and where it went (a new feature, the roadmap, or dropped).
- **Tests:** what now checks it.
- **Built in:** every commit of the feature.

The last step's commit sets `status: Done`, adds a `done:` date and adds the **Done** section, with "Built in" still saying `PENDING`, and moves the feature to `pmb-docs/features/archive/`, with the navigation pages that link it updated (see [Moving to the archive](pmb-docs/features/README.md#moving-to-the-archive)). Right after, **"Record the commits for FEAT0000N"** replaces `PENDING` with the short hash and subject of each commit, and does nothing else.

### Cancelling an issue or a feature
An issue that won't be fixed, or a feature that won't be built, is cancelled, not deleted, so the reason stays on record.

1. **Agree on it** first: cancelling is a decision, like a scope.
2. **Cancel it** in one commit: `status: Cancelled`, a `cancelled:` date, and a **Cancelled** section saying why (see [Issues](pmb-docs/issues/README.md#the-life-of-an-issue) and [Features](pmb-docs/features/README.md#the-life-of-a-feature)). Move it to the `archive` folder next to it, and update or remove links that call it open or planned, such as a roadmap item. The message ends with "Cancels ISSUE0000N" or "Cancels FEAT0000N".

No code changes, so there is no hash to record afterwards.

## Tests
Every commit leaves every suite passing:

```bash
pmb-task/tests/events.sh        # pmb-task: library and behaviour
pmb-task/tests/regression.sh    # pmb-task: the line menu, compared with recorded output
pmb-task/tests/tui.sh           # pmb-task: the full screen
pmb-tui/tests/tui.sh            # pmb-tui and the pmb command
```

- A failing test gets an issue (see [Every error gets an issue](#every-error-gets-an-issue)).
- Tests never touch your real `~/.pmb`; they use temporary folders.
- A change that is meant to change the line menu's output needs `pmb-task/tests/regression.sh --record`, and a careful read of `git diff pmb-task/tests/golden/` to check it contains only what you meant.
- Full-screen tests need `python3`, and are skipped without it. Say so if they were skipped.

See [Testing](pmb-docs/developer/testing.md) for writing tests.

## Commits
- **Subject:** what the commit does, in the imperative, under about 72 characters: "Fix launching pmb-task through a symlink".
- **Body:** why, and anything a reader would not see from the diff. Wrap at about 72 characters.
- **Issues and features:** name the record the commit belongs to: "Closes ISSUE00001", "Part of FEAT00001", "Completes FEAT00001", or "Cancels" either one. The follow-ups that record hashes are the only commits allowed to do nothing else.
- One thing per commit (see above). If the body needs a bullet list of unrelated changes, split the commit.

## Conventions
These hold across all of Plan my Bash. The [architecture](pmb-docs/developer/architecture.md) explains why.

- **Plain Bash, no dependencies** beyond the standard Unix tools. Tests may use `python3` where Bash can't (the pseudo-terminal), and must skip without it.
- **Tabs** for indentation, as in the existing code.
- **Libraries only define functions:** sourcing them prints nothing, asks nothing, changes nothing. They never print and never exit; results come back in return codes and variables.
- **The shared record format** for every file: `key: value` header lines, a blank line, the body. Keep header lines you don't know when you write a record.
- **IDs** are a prefix in capitals and five digits: `TASK00001`, `PROJ00001`, `ISSUE00001`, `FEAT00001`. Never reused.
- **Data** goes in `$PMB_HOME/<tool>` (`~/.pmb/<tool>`). A tool only writes in its own folder, except where the [data format](pmb-docs/reference/data-format.md) says otherwise.
- **Never break existing data.** Old files keep working; when a format or location changes, migrate automatically and tell the user.
- **Colors** follow the [color design manual](pmb-docs/reference/colors.md); `NO_COLOR` turns them off, and color is never the only signal.
- **Scripts follow symlinks** to find their own files, so they can be linked into `~/.local/bin`.
- **Full screens restore the terminal**, always: on quit, on error, on Ctrl-C.

## Docs
- Every page in `pmb-docs` starts with a header in the shared format: `title:` and `attached:` (the products it belongs to).
- **Issues and features name, they don't link:** another record by its ID ("see FEAT00010"), a file by its path from the repository root in backticks (`pmb-docs/reference/colors.md`). Records move to the archive, and relative links would break. The navigation pages (READMEs, roadmap, changelog, this file) do link. See [Naming other records and files](pmb-docs/issues/README.md#naming-other-records-and-files).
- Write for everyone: plain words, short sentences, examples taken from real output.
- The docs describe what the code does now. Plans go in the [roadmap](pmb-docs/roadmap.md), not on the product pages. Every planned roadmap item has a [feature](pmb-docs/features/README.md), linked from the roadmap.
