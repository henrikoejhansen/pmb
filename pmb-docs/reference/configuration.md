---
title: Configuration
attached: pmb-task
---

# Configuration

pmb-task is configured with environment variables. Set them in your shell, or in `~/.bashrc` to make them permanent.

| Variable         | Default                         | Effect                                                     |
|------------------|---------------------------------|------------------------------------------------------------|
| `PMB_TASK_DIR`   | `~/.pmb-task`                   | The folder where tasks are stored                          |
| `PMB_TASK_USER`  | Your login name (`$USER`)       | The name pmb-task uses for "you": the default assignee and the "Mine" filter |
| `NO_COLOR`       | not set                         | When set to anything, colors are turned off               |
| `COLUMNS`        | Your terminal width             | The width the task list is drawn for. Falls back to 80 when the width is unknown. |
| `PMB_TASK_LOCK`  | not set                         | `mkdir` forces the portable lock instead of `flock`. Meant for testing. |

### Old names
These still work, from before pmb-task was renamed. If both the old and new name are set, the new one is used.

| Old name        | New name         |
|-----------------|------------------|
| `TASKMAN_DIR`   | `PMB_TASK_DIR`   |
| `TASKMAN_USER`  | `PMB_TASK_USER`  |

When `PMB_TASK_DIR` or `TASKMAN_DIR` is set, nothing is moved or created in your home folder.

## Examples
Keep separate task lists for work and home:

```bash
alias work-tasks='PMB_TASK_DIR=~/work/.pmb-task pmb-task'
alias home-tasks='PMB_TASK_DIR=~/.pmb-task pmb-task'
```

Use your first name instead of your login name:

```bash
export PMB_TASK_USER=Henrik
```

Turn colors off, for example when writing the output to a file:

```bash
NO_COLOR=1 pmb-task
```

Colors are also off automatically whenever the output is not a terminal.

## Planned settings
The notification daemon (v1.5) will read settings from `~/.pmb-task/config`: how often to check, and how many days ahead to warn about deadlines.
