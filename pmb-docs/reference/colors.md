title: Color design manual
attached: plan-my-bash

# Color design manual

Every Plan my Bash tool uses color the same way, so a color means the same thing wherever you see it.

| Color  | Meaning            | Used for                                                  | ANSI code    |
|--------|--------------------|-----------------------------------------------------------|--------------|
| Red    | Urgent             | Overdue or due-today deadlines, `High` priority           | `\e[31m`     |
| Yellow | Important          | Deadline within 3 days, `Medium` priority, warnings       | `\e[33m`     |
| Green  | Good / Approved    | `Complete` tasks, success messages                        | `\e[32m`     |
| Grey   | Expired / Disabled | `Cancelled` and `Archived` tasks, context rows            | `\e[90m`     |
| Blue   | Information        | Menu, table headers, labels, prompts, `In progress`       | `\e[94m`     |
| Purple | Descriptive text   | Task descriptions                                         | `\e[35m`     |

## Rules
1. **Color is never the only signal.** Everything colored also has text: the state name, "overdue by 2 days", "Warning:". The tools are fully usable without color.
2. **Only on a terminal.** Colors are off when the output is not a terminal (a pipe or a file).
3. **`NO_COLOR` always wins.** When `NO_COLOR` is set to anything, there is no color at all. See [no-color.org](https://no-color.org).
4. **Finished work doesn't shout.** `Complete` tasks are not highlighted for priority or deadline. `Cancelled` and `Archived` tasks are grey throughout.
5. **Deadlines only warn on open work.** Red and yellow deadlines apply to `Open` and `In progress` tasks only.
6. **Context is grey.** A row shown only to give context, such as a parent that doesn't match the filter, is grey all the way across.
7. **Plain text is the default.** Normal text, `Open` tasks and `Low` priority have no color.
8. **Selection is reverse video,** not a color, and is always also marked with `>`. On the pmb home screen, available products are green and planned ones grey.

## For developers
- Define colors once, in one place, as variables (`C_RED`, `C_YELLOW`, ...), and set them all to empty strings when color is off. Then the rest of the code never has to check.
- Pad table cells **before** adding color codes, so escape codes never shift the columns. pmb-task's `cell` function shows how.
- Map meaning to color in one function (`status_color`, `priority_color`), not at every place text is printed.
