title: pmb-project
attached: pmb-project

# pmb-project

> **Status: planned.** This page describes what pmb-project is for and what is already decided. It will grow into a user guide once the tool exists.

**Plan my Bash - Project** is a Bash-driven project management tool for all your projects, whether at work or in your daily life. It integrates with every Plan my Bash product.

## What it will do
- Create, list and archive projects
- Group tasks from pmb-task into projects
- Milestones, plans and progress
- Show a project's tasks and how far along they are

## What is already decided
These parts were settled while building pmb-task:

- **Its own folder and its own records.** pmb-project lives in `pmb-project/`, stores its records in `~/.pmb/project`, and owns its project files, stored in their own folder, with their own ID counter.
- **Project IDs** look like `PROJ00001`: a prefix and five digits, like every Plan my Bash ID.
- **Project records** use the shared Plan my Bash record format, with at least `name`, `status` and `created` in the header and a free-form body.
- **Linking a task to a project** is done by writing a `project: PROJ00001` line in the task's header. pmb-project can do this through pmb-task's [storage library](../developer/storage-api.md) or by following the [data format](../reference/data-format.md) directly.
- **Subtasks follow their parent.** A subtask takes its parent's project when it is created.
- **Unknown fields are safe.** pmb-task keeps header lines it doesn't know, so pmb-project can add fields to task files without breaking pmb-task.
- **A missing or archived project never breaks a task.** The reference is kept and shown as unknown or grey.

## Integration with pmb-task
Already in pmb-task:
- The optional `project:` header field, read, written and recorded in the history.

Planned in pmb-task once pmb-project's record format is defined:
- The project shown on the task screen, and as a column and filter in the list.
- The task report grouped by project.

## Open questions
- Whether a project can have sub-projects.
- How projects are linked to calendar entries and docs.
