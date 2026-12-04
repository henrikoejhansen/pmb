title: pmb-test
attached: pmb-test

# pmb-test

> **Status: planned.** This page describes what pmb-test is for. It will grow into a user guide for writing tests once the tool exists. The plan and its steps are in [FEAT00026](../features/FEAT00026.md).

**Plan my Bash - Test** is a small Bash library for writing tests, and a runner for running them. It tests Plan my Bash itself, and it can test any other Bash script.

## What it will do
- **Assertions** for the everyday checks: equal, contains, does not contain, matches, exit status, a file exists, a file's contents.
- **Test names and sections,** pass, fail and skip, and a summary at the end.
- **A temporary folder for every test,** removed afterwards, so tests never touch your real `~/.pmb`.
- **Running a command with typed input,** for line menus, with `PMB_*`, `EDITOR`, `NO_COLOR` and the like reset first.
- **Recorded output** compared with a saved "golden" file, and recorded again when you ask for it.
- **Dates relative to today,** and timestamps made the same in every run, so recorded output does not go stale.
- **Full screens driven by keys,** in a pseudo-terminal, using the `script` command: plain Bash, no Python.
- **A runner:** `pmb test` runs every product's tests, `pmb test PRODUCT` one product's, and `pmb test FILE` one test file. It exits with a non-zero status when a test fails, so it works in CI.

## How it fits in
- **For Plan my Bash,** every product's tests move to pmb-test, one suite at a time, with the same checks before and after. Work on pmb becomes test-driven: a change starts with a pmb-test test that fails.
- **For any Bash script,** a test file sources the library and runs with the same runner. Nothing in it depends on the rest of Plan my Bash.
- **Like every pmb library,** `pmb-test/lib/test.sh` only defines functions: sourcing it prints nothing and changes nothing.

Until then, the tests are run as described in [Testing](../developer/testing.md).

## Left out
- Code coverage, and a full-screen view of test results: plain text output first.
- Running the tests on every save or commit.
- BSD and macOS `script`, whose options differ: tests that need a pseudo-terminal are skipped there.
