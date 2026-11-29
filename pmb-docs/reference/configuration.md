title: Configuration
attached: plan-my-bash

# Configuration

Plan my Bash is configured with environment variables. Set them in your shell, or in `~/.bashrc` to make them permanent.

## All tools

| Variable    | Default                         | Effect                                                     |
|-------------|---------------------------------|------------------------------------------------------------|
| `PMB_HOME`  | `~/.pmb`                        | The folder where all Plan my Bash data is kept, one subfolder per tool |
| `NO_COLOR`  | not set                         | When set to anything, colors are turned off               |
| `COLUMNS`   | Your terminal width             | The width lists are drawn for. Falls back to 80 when the width is unknown. |

## pmb-tui

| Variable    | Default                         | Effect                                                     |
|-------------|---------------------------------|------------------------------------------------------------|
| `PMB_ROOT`  | The folder holding `pmb`        | Where pmb-tui looks for product folders (`pmb-*/product.txt`). Meant for testing. |
| `PMB_NO_SPLASH` | not set                     | When set to anything, `pmb` opens the home screen without the [splash screen](../products/pmb-tui.md#the-splash-screen) |

## pmb-task

| Variable         | Default                         | Effect                                                     |
|------------------|---------------------------------|------------------------------------------------------------|
| `PMB_TASK_DIR`   | `$PMB_HOME/task`                | The folder where tasks are stored, instead of the one under `PMB_HOME` |
| `PMB_TASK_USER`  | Your login name (`$USER`)       | The name pmb-task uses for "you": the default assignee and the "Mine" filter |
| `PMB_TASK_LOCK`  | not set                         | `mkdir` forces the portable lock instead of `flock`. Meant for testing. |

### Old names
These still work, from before pmb-task was renamed. If both the old and new name are set, the new one is used.

| Old name        | New name         |
|-----------------|------------------|
| `TASKMAN_DIR`   | `PMB_TASK_DIR`   |
| `TASKMAN_USER`  | `PMB_TASK_USER`  |

When `PMB_TASK_DIR` or `TASKMAN_DIR` is set, nothing is moved or created in your home folder.

## Examples
Keep everything for work apart from everything at home:

```bash
alias pmb-work='PMB_HOME=~/work/.pmb pmb'
```

Keep only a separate task list:

```bash
alias work-tasks='PMB_TASK_DIR=~/work/tasks pmb task'
```

Use your first name instead of your login name:

```bash
export PMB_TASK_USER=Henrik
```

Turn colors off:

```bash
NO_COLOR=1 pmb
```

Colors are also off automatically whenever the output is not a terminal.

Skip the splash screen every time:

```bash
export PMB_NO_SPLASH=1
```

## Planned settings
The notification daemon (pmb-task v1.5) will read settings from `~/.pmb/task/config`: how often to check, and how many days ahead to warn about deadlines.
