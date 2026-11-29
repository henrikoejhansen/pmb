# Contributing to Plan my Bash

How we work on Plan my Bash. The short version: **one thing at a time**, each with its tests and docs, each in its own commit.

## One thing at a time
Work on a single fix or change until it is done, committed and the tests pass. Then pick the next one.

- **One thing** is one bug fixed, one feature added, or one refactor, small enough to describe in a single sentence without "and".
- **Found something else along the way?** Don't fix it alongside. File an [issue](pmb-docs/issues/README.md) and get back to what you were doing.
- **Refactors go on their own.** Moving or renaming code is a separate commit from changing what it does, so the tests can prove the move changed nothing.
- **Big features are a series** of small steps, each one working, tested and committed before the next.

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

1. **Start from an issue.** Bugs and wishes live in [pmb-docs/issues](pmb-docs/issues/README.md). Small, obvious fixes can skip this, but anything worth discussing gets an issue first.
2. **Agree on the scope** before starting: what is in, what is out.
3. **Make the change.**
4. **Test it.** Add or update a test that fails without the change, and run every suite (see [Tests](#tests)).
5. **Update the docs** in the same commit: the pages in [pmb-docs](pmb-docs/README.md) the change affects, and an entry under *Unreleased* in the [changelog](pmb-docs/changelog.md).
6. **Close the issue** in the same commit: `status: Closed`, a `closed:` date, its row moved to Closed in the issue list, and a **Fix** section in the issue (see [Closing an issue](#closing-an-issue)).
7. **Commit** (see [Commits](#commits)).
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

[ISSUE00001](pmb-docs/issues/ISSUE00001.md) (`1b7d2fd` and `9074bbb`) is the example to follow.

## Tests
Every commit leaves every suite passing:

```bash
pmb-task/tests/events.sh        # pmb-task: library and behaviour
pmb-task/tests/regression.sh    # pmb-task: the line menu, compared with recorded output
pmb-task/tests/tui.sh           # pmb-task: the full screen
pmb-tui/tests/tui.sh            # pmb-tui and the pmb command
```

- Tests never touch your real `~/.pmb`; they use temporary folders.
- A change that is meant to change the line menu's output needs `pmb-task/tests/regression.sh --record`, and a careful read of `git diff pmb-task/tests/golden/` to check it contains only what you meant.
- Full-screen tests need `python3`, and are skipped without it. Say so if they were skipped.

See [Testing](pmb-docs/developer/testing.md) for writing tests.

## Commits
- **Subject:** what the commit does, in the imperative, under about 72 characters: "Fix launching pmb-task through a symlink".
- **Body:** why, and anything a reader would not see from the diff. Wrap at about 72 characters.
- **Issues:** name the issue the commit closes: "Closes ISSUE00001". The follow-up that records the hash is the one commit allowed to do nothing else.
- One thing per commit (see above). If the body needs a bullet list of unrelated changes, split the commit.

## Conventions
These hold across all of Plan my Bash. The [architecture](pmb-docs/developer/architecture.md) explains why.

- **Plain Bash, no dependencies** beyond the standard Unix tools. Tests may use `python3` where Bash can't (the pseudo-terminal), and must skip without it.
- **Tabs** for indentation, as in the existing code.
- **Libraries only define functions:** sourcing them prints nothing, asks nothing, changes nothing. They never print and never exit; results come back in return codes and variables.
- **The shared record format** for every file: `key: value` header lines, a blank line, the body. Keep header lines you don't know when you write a record.
- **IDs** are a prefix in capitals and five digits: `TASK00001`, `PROJ00001`, `ISSUE00001`. Never reused.
- **Data** goes in `$PMB_HOME/<tool>` (`~/.pmb/<tool>`). A tool only writes in its own folder, except where the [data format](pmb-docs/reference/data-format.md) says otherwise.
- **Never break existing data.** Old files keep working; when a format or location changes, migrate automatically and tell the user.
- **Colors** follow the [color design manual](pmb-docs/reference/colors.md); `NO_COLOR` turns them off, and color is never the only signal.
- **Scripts follow symlinks** to find their own files, so they can be linked into `~/.local/bin`.
- **Full screens restore the terminal**, always: on quit, on error, on Ctrl-C.

## Docs
- Every page in `pmb-docs` starts with a header in the shared format: `title:` and `attached:` (the products it belongs to).
- Write for everyone: plain words, short sentences, examples taken from real output.
- The docs describe what the code does now. Plans go in the [roadmap](pmb-docs/roadmap.md), not on the product pages.
