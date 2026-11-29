title: pmb-user
attached: pmb-user

# pmb-user

> **Status: planned.** This page describes what pmb-user is for. It will grow into a user guide once the tool exists.

**Plan my Bash - User** is a Bash way to manage everyone who uses Plan my Bash.

## What it will do
- Add, rename and retire users
- Give every pmb product the same list of people to assign work to
- Answer "who am I?" the same way in every tool

## How users work today
Until pmb-user exists, pmb-task manages users itself:

- **The current user** is `PMB_TASK_USER` if set, otherwise your login name (`$USER`).
- **Known users** live in `~/.pmb/task/users`, one name per line. Names are added when you pick "Someone new" while assigning a task.
- **Assignees are plain names**, not system accounts. The `assignee:` field in a task file holds the name.

## Moving to pmb-user
When pmb-user arrives, it is expected to take over the list of users so that pmb-task, pmb-project and pmb-calendar share one list. Names already used in task files must keep working: a name that is no longer in the list is still shown and kept, as pmb-task already does today.

## Open questions
- The shared user list will live in `~/.pmb/user`. Still open: whether `~/.pmb/task/users` is migrated into it or read as well.
- Whether users get IDs (like `USER00001`) or stay plain names. Plain names are simple and readable; IDs make renaming safe.
- Whether users are ever tied to system accounts, or shared between machines (which arrives with git sync in pmb-task v2).
