title: pmb-task user guide
attached: pmb-task

# pmb-task

**Plan my Bash - Task** is an interactive task manager for the terminal. It handles tasks and subtasks, priorities, deadlines, assignees and a full change history, and stores everything as plain text in `~/.pmb/task`.

New to pmb-task? Start with [Getting started](../getting-started.md).

## Two ways to use it

| How                                   | You get                                                       |
|---------------------------------------|---------------------------------------------------------------|
| Task on the `pmb` home screen, or `pmb task` | **The full screen**: the list, a task's details and every action, with dialogs |
| `pmb-task.sh`                         | **The line menu**: numbered menus and typed answers, one screen after another. Works without a full-screen terminal and can be scripted. |

Both do the same things, follow the same rules and work on the same files. Use whichever you like, even both at once.

## The full screen

```
+------------------------------------------------------------------------------+
| Plan my Bash > Task                                               2026-11-29 |
+------------------------------------------------------------------------------+
| Showing 3 of 3 tasks | Filter: all except Archived, any priority | Sort: id  |
|   ID         Name                          Status       Priority  Deadline   |
| > TASK00001  Decorate the Christ... (0/2)  Open         Medium    2026-12-20 |
|   TASK00002  └ Buy lights                  Open         Low       -          |
|   TASK00003  └ Find the decorations        Open         Medium    -          |
|                                                                              |
+------------------------------------------------------------------------------+
| TASK00001 - Decorate the Christmas tree                                      |
| Deadline: 2026-12-20 (in 21 days)   Assignee: henrik                         |
| The whole family helps.                                                      |
| Created TASK00003 - Find the decorations (subtask of TASK00001)              |
+------------------------------------------------------------------------------+
| j/k move  Enter open  n new  s state  f filter  o sort  ? all keys  q back   |
+------------------------------------------------------------------------------+
```

From top to bottom: the filter and sort in use, the list, the selected task, a message line saying what just happened, and the main keys.

**The list.** Actions work on the selected task right away; there is no need to open it first.

| Key            | Action                                              |
|----------------|-----------------------------------------------------|
| `j` / `k`, arrows | Move                                             |
| `g` / `G`      | First / last task                                   |
| Enter          | Open the selected task                              |
| `n`            | New task                                            |
| `a`            | Add a subtask to the selected task                  |
| `e`            | Edit the name and the description (see [Editing a task](#editing-a-task)) |
| `s`            | Change the state                                    |
| `p`            | Change the priority                                 |
| `d`            | Set or remove the deadline (empty or `-` removes it) |
| `u`            | Assign, reassign or unassign                        |
| `f`            | Filter                                              |
| `o`            | Sort                                                |
| `?`            | Show every key                                      |
| `q` / Esc      | Back to the home screen                             |

**A task.** Enter shows everything about the task: its fields, description, subtasks and full history. `j`/`k` scroll; `e`, `s`, `p`, `d`, `u` and `a` work here too; `q` goes back to the list.

**Dialogs.** Questions open in a box over the screen. Choose with `j`/`k` and Enter, or press an option's number. Type text and press Enter; a value that is already filled in is replaced by what you type, or edited with Backspace. Esc cancels the whole action, and nothing is changed.

**Columns** adapt to the terminal: Name gets the room first; Assignee and Created appear on wider terminals. The full screen needs at least 64 by 16 characters.

## The line menu

Start it with `pmb-task.sh`.

| Option     | What it does                                   |
|------------|------------------------------------------------|
| 1. Create  | Create a new task                              |
| 2. List    | Show your tasks; open one from here            |
| 3. Exit    | Quit. Ctrl-D quits from anywhere as well.      |

## Tasks
A task has:

| Field       | Notes                                                                            |
|-------------|----------------------------------------------------------------------------------|
| ID          | Given automatically: `TASK00001`, `TASK00002`, ... An ID is never reused, even after a task is gone. |
| Name        | Required. Any characters. Spaces at the start and end are removed.               |
| Description | Optional free text.                                                              |
| Status      | Starts as `Open`. See [States](#states).                                         |
| Priority    | `Low`, `Medium` (default) or `High`.                                             |
| Deadline    | Optional, `YYYY-MM-DD`. Impossible dates such as `2026-02-30` are rejected.      |
| Assignee    | Who the task is for. Defaults to you. See [Assignees](#assignees).               |
| Created     | The date and time the task was created. Set automatically.                       |

### Creating a task
Press **n** in the full screen, or choose **1. Create** in the line menu, and answer each question. Enter takes the default. An empty name is not accepted; Esc (full screen) or a blank name (line menu) cancels.

## The task list
> The full screen always shows the list (see [above](#the-full-screen)). This section shows the line menu's version; filtering, sorting and the subtask tree work the same in both.

Choose **2. List** to see your tasks in a table:

```
Showing 5 of 5 tasks | Filter: all except Archived, any priority | Sort: id
+---+-----------+-----------------------------------+-------------+----------+------------+----------+
| # | ID        | Name                              | Status      | Priority | Deadline   | Assignee |
+---+-----------+-----------------------------------+-------------+----------+------------+----------+
| 1 | TASK00001 | Decorate the Christmas tree (1/3) | Open        | Medium   | 2026-12-20 | henrik   |
| 2 | TASK00003 | └ Buy lights                      | Complete    | Low      | 2026-12-10 | henrik   |
| 3 | TASK00004 | └ Find the decorations            | Open        | Medium   | -          | Anna     |
| 4 | TASK00005 | └ Put the star on top             | Open        | High     | -          | henrik   |
| 5 | TASK00002 | Clean the garage                  | In progress | Low      | -          | -        |
+---+-----------+-----------------------------------+-------------+----------+------------+----------+
Row number or ID to open | [f] filter  [s] sort  [Enter] back:
```

| Type                 | To                                                         |
|----------------------|------------------------------------------------------------|
| A row number (`3`)   | Open the task on that row                                  |
| An ID (`TASK00003`)  | Open that task, even if the current filter hides it. Lower case and short forms work too: `task3`. |
| `f`                  | Filter                                                     |
| `s`                  | Sort                                                       |
| Enter                | Back to the main menu                                      |

Good to know:
- **Row numbers belong to the current view.** They change when you filter or sort. IDs never change.
- **Subtasks are shown under their parent**, indented with `└`. The parent shows its progress, e.g. `(1/3)`.
- **Archived tasks are hidden** unless you filter on "All states" or "Archived".
- **The table fits your terminal.** Long names are shortened with `...`. On narrow terminals the Created column is dropped first, then Assignee. The Assignee column only appears once any task has an assignee.

### Filtering
Press `f`. You are asked three questions in turn. In the full screen each starts on the current choice; in the line menu Enter leaves it as it is.

1. **State:** Everything except Archived (default), All states, or one state
2. **Priority:** Any priority, or one priority
3. **Assignee:** Anyone, Mine, Unassigned, or a name

The line above the table always says which filter is active. When a filter matches a subtask but not its parent, the parent is still shown in grey so you can see where the subtask belongs.

### Sorting
Press `o` in the full screen, or `s` in the line menu's list, and choose:

| Sort by                 | Order                                                   |
|-------------------------|---------------------------------------------------------|
| ID                      | Oldest task first (default)                             |
| Priority                | High, Medium, Low                                       |
| State                   | Open, In progress, Complete, Cancelled, Archived        |
| Deadline                | Soonest first; tasks without a deadline last            |
| Assignee                | A to Z, ignoring case; unassigned last                  |
| Created (newest first)  | Newest first                                            |

Subtasks always stay under their parent and are sorted among themselves the same way. Tasks with the same sort value are ordered by ID.

## Working with a task
> In the full screen, these keys work on the selected task in the list as well as in the task itself, and the task shows its history without pressing `h`.

Open a task from the list to see all its details:

```
ID:          TASK00001
Name:        Decorate the Christmas tree
Status:      Open
Priority:    Medium
Created:     2026-11-29 14:05:00
Deadline:    2026-12-20 (in 21 days)
Assignee:    henrik
Description:
  The whole family helps.

Subtasks: 1/3 complete
  TASK00003  Complete     Buy lights  2026-12-10
  TASK00004  Open         Find the decorations
  TASK00005  Open         Put the star on top

[e] Edit  [s] State  [p] Priority  [d] Deadline  [u] Assignee  [a] Add subtask  [h] History  [Enter] Back:
```

| Key   | Action                                                                     |
|-------|----------------------------------------------------------------------------|
| `e`   | Change the name and the description. See [Editing a task](#editing-a-task). |
| `s`   | Change the state                                                           |
| `p`   | Change the priority                                                        |
| `d`   | Set a new deadline. Type `-` to remove it, or press Enter to keep it.      |
| `u`   | Assign, reassign or unassign                                               |
| `a`   | Add a subtask (not shown on subtasks, since they can't have subtasks)      |
| `h`   | Show the task's history                                                    |
| Enter | Back to the list                                                           |

A subtask shows a `Parent:` line instead of a subtask list.

### Editing a task
`e` asks for a new name first. Press Enter to keep the name; a new one is trimmed, as when you create a task. In the full screen, the dialog starts with the current name: type to replace it, or edit it with Backspace.

Then the description:

- **With `$EDITOR` set,** pmb-task asks whether to edit it in your editor, and opens the current description there. Save and quit to keep your changes. If the editor fails, the description stays as it was. The full screen steps aside while the editor runs and comes back afterwards.
- **Without `$EDITOR`,** type the new description on one line. Press Enter to keep it, or type `-` to remove it.

Both changes go into the history: the name as `name: old -> new`, the description as `description changed`.

## States

```
Open ──► In progress ──► Complete
  │           │
  └───────────┴────────► Cancelled
                                    ──► Archived  (from any state)
```

| State         | Meaning                                                  |
|---------------|----------------------------------------------------------|
| `Open`        | Not started. Every new task starts here.                 |
| `In progress` | Being worked on                                          |
| `Complete`    | Done                                                     |
| `Cancelled`   | Will not be done                                         |
| `Archived`    | Put away. Hidden from the list by default.               |

You can move a task from any state to any other. `Open` and `In progress` count as **open**: work still to do. The rules below only apply to tasks that have subtasks.

## Subtasks
Open a task and press `a` to break it into subtasks. A subtask is an ordinary task with a parent, so it can be opened, filtered and sorted like any other.

**Rules:**
- **One level deep.** A subtask cannot have subtasks of its own.
- **No subtasks on a Complete task.** Set the parent back to Open or In progress first.
- **A parent cannot be completed while a subtask is open.** pmb-task refuses and lists the subtasks that are still `Open` or `In progress`. Complete or cancel them first.
- **Finishing the last open subtask** offers to complete the parent as well.
- **Reopening a subtask of a Complete parent** offers to set the parent back to `In progress`, so a complete task never hides open work.
- **Cancelling a parent** asks what to do with its open subtasks: cancel them too, leave them, or not change the parent after all.
- **Archiving a parent** asks the same about every subtask not yet archived, so the whole group can disappear together.

**What a subtask inherits:**
- The parent's project.
- The parent's assignee, as the default. You can pick someone else when you create it.

**Deadline warnings.** A subtask may be due after its parent, but pmb-task warns you: when you create such a subtask, when you give a subtask a later deadline, and when you give a parent a deadline earlier than one of its open subtasks.

**Progress.** `(2/5)` means 2 of 5 subtasks are Complete. Cancelled and Archived subtasks are not counted. A parent without counted subtasks shows no progress.

## Assignees
Every task can be assigned to one person, or to nobody.

- **New tasks are assigned to you** by default. "You" is your login name, or the name in `PMB_TASK_USER` (see [Configuration](../reference/configuration.md)).
- **The assignee picker** lists you first, then the people you have assigned tasks to before, then *Unassigned* and *Someone new*.
- **Someone new** asks for a name and remembers it for next time, in `~/.pmb/task/users`.
- **Press `u`** on an open task to reassign or unassign it. Reassigning a parent leaves its subtasks as they are.
- Assignees are plain names, not system accounts. A name can contain spaces.

## Deadlines
Deadlines are highlighted in the list and on the task screen, but only on open tasks:

| Deadline                   | Shown as                       |
|----------------------------|--------------------------------|
| Passed                     | Red, "overdue by 5 days"       |
| Today                      | Red, "due today"               |
| Within 3 days              | Yellow, "due in 2 days"        |
| Later                      | Normal, "in 21 days"           |
| Task is Complete           | Not highlighted                |
| Task is Cancelled/Archived | Grey                           |

## History
Press `h` on an open task to see its timeline:

```
History:
  2026-11-29 14:05:00  Created: Decorate the Christmas tree
  2026-11-29 14:05:00  priority set to Medium
  2026-11-29 14:05:00  deadline set to 2026-12-20
  2026-11-29 14:05:00  assignee set to henrik
  2026-12-02 09:12:44  status: Open -> In progress
  2026-12-04 18:30:01  deadline: 2026-12-20 -> 2026-12-18
```

Every change to state, priority, deadline, assignee, parent or project is recorded. Choosing the value a task already has records nothing. Tasks created before the history existed show "No history recorded".

## Colors
Colors follow the Plan my Bash [color design manual](../reference/colors.md): red is urgent, yellow important, green done, grey inactive, blue information and purple descriptions. They only appear in a terminal. Set `NO_COLOR` to turn them off.

## Coming from an older version
Tasks used to live in `~/.pmb-task`, and before pmb-task was renamed from taskman, in `~/.taskman`.

- On the first start, tasks in an older folder are moved to `~/.pmb/task`, and pmb-task tells you. If both older folders exist, `~/.pmb-task` (the newer one) is moved.
- An older folder that is not moved, because `~/.pmb/task` already exists, is left alone, and pmb-task mentions it on every start until you remove it.
- `TASKMAN_DIR` and `TASKMAN_USER` still work. When both old and new names are set, the new ones win.
- Task files from the very first format (`TASK00001 - name.txt`) are converted automatically on startup.

## Limitations
- The name and description cannot be edited in the app yet. Edit the task file in any editor.
- Tasks cannot be deleted in the app. Set them to `Cancelled` or `Archived`, or delete the file.
- Subtasks are one level deep.
- Two people changing *the same task* at the same moment can lose one of the changes. Creating tasks at the same moment is safe.

See the [roadmap](../roadmap.md) for what is coming.

## Troubleshooting

| Problem                                         | Fix                                                                    |
|-------------------------------------------------|------------------------------------------------------------------------|
| `Cannot load .../lib/storage.sh`                | `lib/` is missing next to `pmb-task.sh`. The script was copied on its own instead of linked; keep the folder together and link to it. |
| `Note: ... still exists but is not used.`       | Tasks from an older folder were not moved, because `~/.pmb/task` already has tasks. Move over any you want to keep, then remove the old folder. |
| `Cannot use the task directory.`                | pmb-task could not create its folder. Check the permissions of `~/.pmb/task` or `PMB_TASK_DIR`. |
| Table columns don't line up with å, æ, ø        | Use a UTF-8 locale, e.g. `export LANG=en_US.UTF-8`.                    |
| Strange characters like `[31m` in the output    | Your terminal doesn't support colors. Set `NO_COLOR=1`.                |
| `Warning: could not write to the event log`     | The change was saved, but not recorded in the history. Check that `~/.pmb/task/.history` is writable. |
| A task is missing from the list                 | It may be Archived or hidden by the filter. Press `f` and choose "All states", or type its ID. |
