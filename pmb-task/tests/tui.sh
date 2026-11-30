#!/usr/bin/env bash

# Tests for pmb-task's full screen (tui.sh). Every test uses its own temporary
# folder, never your real ~/.pmb.
#
#   pmb-task/tests/tui.sh
#
# Drawing is tested without a terminal, by sourcing tui.sh and calling its
# render functions. The interactive tests run it in a pseudo-terminal through
# pmb-tui/tests/pty_drive.py and are skipped when python3 is missing.

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TUI=$ROOT/tui.sh
CLASSIC=$ROOT/pmb-task.sh
DRIVER=$(dirname "$ROOT")/pmb-tui/tests/pty_drive.py
PASS=0
FAIL=0
SKIP=0

export LANG=C.UTF-8 TERM=xterm PMB_TASK_USER=tester
unset NO_COLOR PMB_IN_TUI PMB_TUI_LIB EDITOR

pass() { PASS=$((PASS + 1)); echo "PASS  $1"; }
fail() {
	FAIL=$((FAIL + 1))
	echo "FAIL  $1"
	[[ -n ${2:-} ]] && printf '%s\n' "$2" | sed 's/^/        /'
}
skip() { SKIP=$((SKIP + 1)); echo "SKIP  $1"; }
assert_eq() {
	if [[ $2 == "$3" ]]; then pass "$1"; else fail "$1" "expected: $2
actual:   $3"; fi
}
assert_contains() {
	if [[ $2 == *"$3"* ]]; then pass "$1"; else fail "$1" "missing: $3"; fi
}
assert_not_contains() {
	if [[ $2 != *"$3"* ]]; then pass "$1"; else fail "$1" "should not contain: $3"; fi
}

day() {
	local n=$1
	if date -d "$n days" +%F 2>/dev/null; then return; fi
	if ((n >= 0)); then date -v+"${n}"d +%F; else date -v"${n}"d +%F; fi
}

# classic DIR LINE...: set up tasks through the line menu
classic() {
	local dir=$1
	shift
	printf '%s\n' "$@" | PMB_TASK_DIR=$dir COLUMNS=100 bash "$CLASSIC" >/dev/null 2>&1
}

# screen_code DIR CODE: run CODE with tui.sh sourced and the tasks of DIR loaded
screen_code() {
	PMB_TASK_DIR=$1 bash -c 'source "$1"; storage_init; ME=tester; init_colors; reload; eval "$2"' _ "$TUI" "$2"
}

# ---------- 1. Drawing ----------

dir=$(mktemp -d)
classic "$dir" 1 "Decorate the tree" "The whole family helps." 2 "$(day 2)" "" \
	2 1 a "Buy lights" "" 1 "" "" a "Find decorations" "" 3 "$(day -1)" "" "" "" \
	1 "Clean the garage" "" 1 "" 2 3

for size in "80 24" "64 16" "160 40"; do
	set -- $size
	out=$(screen_code "$dir" "render_list $1 $2; echo")
	assert_eq "list ${1}x$2: $2 lines" "$2" "$(printf '%s\n' "$out" | wc -l | tr -d ' ')"
	assert_eq "list ${1}x$2: every line is $1 wide" "" "$(printf '%s\n' "$out" | awk -v w="$1" 'length($0) != w')"
	out=$(screen_code "$dir" "VIEW_MODE=detail DETAIL_ID=TASK00001; render_detail $1 $2; echo")
	assert_eq "detail ${1}x$2: $2 lines" "$2" "$(printf '%s\n' "$out" | wc -l | tr -d ' ')"
	assert_eq "detail ${1}x$2: every line is $1 wide" "" "$(printf '%s\n' "$out" | awk -v w="$1" 'length($0) != w')"
done

out=$(screen_code "$dir" "SEL=1; render_list 100 30")
assert_contains "list: title" "$out" "| Plan my Bash > Task"
assert_contains "list: filter and sort line" "$out" "Showing 4 of 4 tasks | Filter: all except Archived, any priority | Sort: id"
assert_contains "list: parent with progress" "$out" "TASK00001  Decorate the tree (0/2)"
assert_contains "list: indented subtask, selected" "$out" "> TASK00002  └ Buy lights"
assert_contains "list: details of the selected task" "$out" "| TASK00002 - Buy lights"
assert_contains "list: the selected subtask names its parent" "$out" "Subtask of TASK00001"
assert_contains "list: keys" "$out" "j/k move  Enter open  n new"

out=$(screen_code "$dir" "VIEW_MODE=detail DETAIL_ID=TASK00001; render_detail 100 40")
assert_contains "detail: deadline with days left" "$out" "Deadline:    $(day 2) (due in 2 days)"
assert_contains "detail: description" "$out" "The whole family helps."
assert_contains "detail: subtask progress" "$out" "Subtasks:    0/2 complete"
assert_contains "detail: subtasks listed" "$out" "TASK00003  Open         Find decorations"
assert_contains "detail: history" "$out" "Created: Decorate the tree"

out=$(screen_code "$dir" "VIEW_MODE=detail DETAIL_ID=TASK00001; render_detail 80 16")
assert_contains "detail: more below when it doesn't fit" "$out" "v more below (j)"

out=$(screen_code "$dir" "render_list 63 30")
assert_contains "list: too small" "$out" "Terminal too small for tasks."

out=$(screen_code "$dir" "FILTER_STATUS=Complete; reload; render_list 80 24")
assert_contains "list: an empty filter says so" "$out" "No tasks match the filter. Press f to change it."
empty=$(mktemp -d)
out=$(screen_code "$empty" "render_list 80 24")
assert_contains "list: no tasks yet" "$out" "No tasks yet. Press n to create one."
rm -rf "$empty"

out=$(PMB_TASK_DIR=$dir bash "$TUI" </dev/null 2>&1)
assert_eq "without a terminal: status 2" "2" "$?"
assert_contains "without a terminal: points to the line menu" "$out" "pmb-task.sh"
rm -rf "$dir"

# ---------- 2. Using it, in a pseudo-terminal ----------

if ! command -v python3 >/dev/null; then
	skip "interactive tests (python3 is not available)"
	echo
	echo "$PASS passed, $FAIL failed, $SKIP skipped."
	((FAIL == 0))
	exit
fi

# drive DIR KEYS: run the task screen in a pseudo-terminal with tasks in DIR
drive() {
	PMB_TASK_DIR=$1 python3 -I "$DRIVER" 100 30 "$2" -- bash "$TUI"
}
plain() { printf '%s' "$1" | sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g'; }
field() { sed -n "s/^$2: //p" "$1"; } # field FILE KEY

D5=$(day 5)
dir=$(mktemp -d)
out=$(drive "$dir" "n TYPE:Buy%20presents ENTER TYPE:For%20the%20kids ENTER 3 TYPE:2026-02-30 ENTER BS BS BS BS BS BS BS BS BS BS TYPE:$D5 ENTER ENTER q")
assert_contains "create: q leaves with status 0" "$out" "EXIT 0"
f=$dir/TASK00001.txt
assert_eq "create: name" "Buy presents" "$(field "$f" name)"
assert_eq "create: priority from the dialog" "High" "$(field "$f" priority)"
assert_eq "create: deadline, after an invalid one was refused" "$D5" "$(field "$f" deadline)"
assert_eq "create: assignee defaults to me" "tester" "$(field "$f" assignee)"
assert_eq "create: description" "For the kids" "$(sed '1,/^$/d' "$f")"
assert_contains "create: the invalid date is explained" "$(plain "$out")" "Invalid date. Use YYYY-MM-DD"
assert_contains "create: confirmed on the message line" "$(plain "$out")" "Created TASK00001 - Buy presents"

out=$(drive "$dir" "s 2 p 1 u 2 d TYPE:- ENTER q")
assert_eq "change: state" "In progress" "$(field "$f" status)"
assert_eq "change: priority" "Low" "$(field "$f" priority)"
assert_eq "change: unassigned" "" "$(field "$f" assignee)"
assert_eq "change: deadline removed" "" "$(field "$f" deadline)"
assert_eq "change: every change is in the history" "status priority assignee deadline" \
	"$(awk -F'\t' '$2 == "TASK00001" && NR > 4 { printf "%s ", $3 }' "$dir/.history" | sed 's/ $//')"

out=$(drive "$dir" "n TYPE:Esc%20test ESC q")
assert_eq "cancel: Esc in a dialog creates nothing" "1" "$(ls "$dir"/TASK*.txt | wc -l | tr -d ' ')"

out=$(drive "$dir" "a TYPE:Wrap%20them ENTER ENTER ENTER ENTER 3 TYPE:Zoe ENTER g s 3 WAIT x q")
assert_eq "subtask: created under the selected task" "TASK00001" "$(field "$dir/TASK00002.txt" parent)"
assert_eq "subtask: someone new is assigned and remembered" "Zoe|Zoe" "$(field "$dir/TASK00002.txt" assignee)|$(cat "$dir/users")"
assert_contains "subtask: completing the parent is refused" "$(plain "$out")" "TASK00001 cannot be completed"
assert_contains "subtask: the open subtask is listed" "$(plain "$out")" "TASK00002  Open"
assert_eq "subtask: the parent is unchanged" "In progress" "$(field "$f" status)"

out=$(drive "$dir" "j s 3 y q")
assert_eq "subtask: finishing the last one completes the parent when asked" "Complete|Complete" \
	"$(field "$dir/TASK00002.txt" status)|$(field "$f" status)"
assert_contains "subtask: the question was asked" "$(plain "$out")" "All subtasks of TASK00001 - Buy presents are finished"

cdir=$(mktemp -d)
classic "$cdir" 1 Parent "" 2 "" "" 2 1 a Sub1 "" 2 "" "" a Sub2 "" 2 "" "" "" "" 3
out=$(drive "$cdir" "s 4 1 q")
assert_contains "cascade: cancelling a parent asks about its open subtasks" "$(plain "$out")" "TASK00001 has 2 open subtask(s)"
assert_eq "cascade: 'Cancel them too' cancels all three" "Cancelled Cancelled Cancelled" \
	"$(for i in 1 2 3; do field "$cdir/TASK0000$i.txt" status; done | tr '\n' ' ' | sed 's/ $//')"
out=$(drive "$cdir" "s 5 2 q")
assert_eq "cascade: 'Leave them' archives only the parent" "Archived Cancelled Cancelled" \
	"$(for i in 1 2 3; do field "$cdir/TASK0000$i.txt" status; done | tr '\n' ' ' | sed 's/ $//')"
rm -rf "$cdir"

out=$(drive "$dir" "f 3 ENTER ENTER q")
assert_contains "filter: by state, shown in the header" "$(plain "$out")" "Filter: Open, any priority"
out=$(drive "$dir" "o 2 q")
assert_contains "sort: by priority" "$(plain "$out")" "Sort: priority"

out=$(drive "$dir" "ENTER j j k q q")
assert_contains "detail: Enter opens the task with its history" "$(plain "$out")" "History:"
assert_contains "detail: and q goes back to the list" "$out" "EXIT 0"

out=$(drive "$dir" "? x q")
assert_contains "help: lists every key" "$(plain "$out")" "set or remove the deadline"

# ISSUE00001: moving through the list must not clear the screen (it flickered).
# The screen is cleared twice when it starts; never again after that.
clears() { grep -o $'\e\[2J' <<< "$1" | wc -l | tr -d ' '; }
start=$(clears "$(drive "$dir" "q")")
out=$(drive "$dir" "j k j k ENTER j k q q")
assert_eq "no flicker: moving and opening a task clear nothing after the start" "$start" "$(clears "$out")"
# last_frame OUT: what the last full redraw printed (frames start at \e[H)
last_frame() { plain "${1##*$'\e[H'}"; }
out=$(drive "$dir" "n ESC s ESC q")
assert_not_contains "no flicker: a closed dialog leaves nothing behind" "$(last_frame "$out")" "Esc cancel"
assert_contains "no flicker: the last frame is the full list" "$(last_frame "$out")" "j/k move  Enter open"
rm -rf "$dir"

# ---------- 3. Editing a task's name and description ----------

dir=$(mktemp -d)
classic "$dir" 1 "Old name" "Old body" 2 "" "" 3
f=$dir/TASK00001.txt

out=$(drive "$dir" "e TYPE:New%20name ENTER TYPE:New%20body ENTER q")
assert_eq "edit: typing replaces the name" "New name" "$(field "$f" name)"
assert_eq "edit: the typed description" "New body" "$(sed '1,/^$/d' "$f")"
assert_contains "edit: both changes confirmed" "$(plain "$out")" "Renamed to New name. Description changed."

out=$(drive "$dir" "e TYPE:%15 ENTER WAIT ESC q")
assert_contains "edit: an empty name is refused" "$(plain "$out")" "Task name cannot be empty."
assert_eq "edit: and Esc keeps the old one" "New name" "$(field "$f" name)"

out=$(drive "$dir" "e ENTER ENTER q")
assert_contains "edit: Enter twice changes nothing" "$(plain "$out")" "Nothing changed."

out=$(drive "$dir" "e ENTER TYPE:- ENTER q")
assert_eq "edit: - removes the description" "" "$(sed '1,/^$/d' "$f")"

bindir=$(mktemp -d)
printf '#!/usr/bin/env bash\nprintf "Line one\\nLine two\\n" > "$1"\n' > "$bindir/fake-editor"
printf '#!/usr/bin/env bash\nexit 1\n' > "$bindir/broken-editor"
chmod +x "$bindir/fake-editor" "$bindir/broken-editor"
out=$(EDITOR="$bindir/broken-editor" drive "$dir" "e ENTER y WAIT q")
assert_contains "edit: a failing editor is reported" "$(plain "$out")" "The editor failed; the description is unchanged."
out=$(EDITOR="$bindir/fake-editor" drive "$dir" "e ENTER n q")
assert_contains "edit: saying no to the editor changes nothing" "$(plain "$out")" "Nothing changed."
out=$(EDITOR="$bindir/fake-editor" drive "$dir" "e ENTER y WAIT q")
assert_eq "edit: the editor's text becomes the description" "Line one
Line two" "$(sed '1,/^$/d' "$f")"
assert_contains "edit: the screen is left for the editor" "$out" $'\e[?1049l'
assert_contains "edit: and the last frame is the list again" "$(last_frame "$out")" "j/k move  Enter open"
assert_contains "edit: still leaves with status 0" "$out" "EXIT 0"
rm -rf "$bindir"

out=$(drive "$dir" "ENTER G q q")
assert_contains "edit: the history shows a renamed task" "$(plain "$out")" "name: Old name -> New name"
assert_contains "edit: and a changed description in a few words" "$(plain "$out")" "description changed"
assert_eq "edit: no history line holds the description's text" "" \
	"$(plain "$out" | grep -E 'description(:| removed| set to)')"
rm -rf "$dir"

# ---------- Result ----------

echo
echo "$PASS passed, $FAIL failed, $SKIP skipped."
((FAIL == 0))
