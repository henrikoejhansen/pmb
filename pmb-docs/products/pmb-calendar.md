title: pmb-calendar
attached: pmb-calendar

# pmb-calendar

> **Status: planned.** This page describes what pmb-calendar is for. It will grow into a user guide once the tool exists.

**Plan my Bash - Calendar** gives you an overview of your active projects and tasks through a calendar.

## What it will do
- Show tasks by their deadline, and projects by their dates, on a day, week or month view
- Highlight overdue and upcoming work, using the same rules and colors as pmb-task
- Open from the `pmb` home screen like every other product
- Show only what is active: `Open` and `In progress` tasks, and active projects

## How it fits in
pmb-calendar reads what the other tools write. It does not need records of its own to show your plan:

- **Tasks** come from pmb-task's files. Each task's `deadline:` gives its date.
- **Projects** come from pmb-project's records.
- **Urgency** uses the deadline rule in pmb-task's storage library (`deadline_level`), so "overdue", "due today" and "due soon" mean exactly the same in the calendar as in the task list.

See the [data format](../reference/data-format.md) for the files it reads.

## Open questions
- Whether the calendar is view-only, or can also change deadlines.
- Whether it has events of its own (meetings, appointments) as well as tasks and projects.
- Filtering by assignee and by project.
