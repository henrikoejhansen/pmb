#!/usr/bin/env bash

# Tests for the event log (.history) and the storage library (lib/storage.sh).
# Every test uses its own temporary directory, never your real ~/.pmb-task.
#
#   tests/events.sh
#   PMB_TASK_BIN=/path/to/pmb-task.sh tests/events.sh   test another copy

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
BIN=${PMB_TASK_BIN:-$ROOT/pmb-task.sh}
LIB=$ROOT/lib/storage.sh
PASS=0
FAIL=0
TAB=$'\t'

export LANG=C.UTF-8 TERM=xterm PMB_TASK_USER=tester
unset NO_COLOR EDITOR

# ---------- Helpers ----------

day() {
	local n=$1
	if date -d "$n days" +%F 2>/dev/null; then return; fi
	if ((n >= 0)); then date -v+"${n}"d +%F; else date -v"${n}"d +%F; fi
}

pass() {
	PASS=$((PASS + 1))
	echo "PASS  $1"
}

fail() {
	FAIL=$((FAIL + 1))
	echo "FAIL  $1"
	[[ -n ${2:-} ]] && printf '%s\n' "$2" | sed 's/^/        /'
}

# assert_eq NAME EXPECTED ACTUAL
assert_eq() {
	if [[ $2 == "$3" ]]; then
		pass "$1"
	else
		fail "$1" "expected: $(printf '%s' "$2" | cat -A | tr '\n' '|')
actual:   $(printf '%s' "$3" | cat -A | tr '\n' '|')"
	fi
}

# assert_contains NAME TEXT NEEDLE
assert_contains() {
	if [[ $2 == *"$3"* ]]; then pass "$1"; else fail "$1" "missing: $3"; fi
}

# assert_not_contains NAME TEXT NEEDLE
assert_not_contains() {
	if [[ $2 != *"$3"* ]]; then pass "$1"; else fail "$1" "should not contain: $3"; fi
}

# run_app DIR LINE...: feed lines to pmb-task.sh as typed input
run_app() {
	local dir=$1
	shift
	printf '%s\n' "$@" | PMB_TASK_DIR=$dir COLUMNS=100 timeout 30 bash "$BIN" 2>&1
}

# ---------- 1. A full session logs exactly the real changes ----------

D5=$(day 5)
D9=$(day 9)
dir=$(mktemp -d)
out=$(run_app "$dir" \
	1 "Buy presents" "For the kids" 3 "$D5" "" \
	2 1 \
	s 2 \
	s 2 \
	p 1 \
	d - \
	d "$D9" \
	h "" "" 3)

expected=$(printf '%s\n' \
	"TASK00001${TAB}created${TAB}${TAB}Buy presents" \
	"TASK00001${TAB}priority${TAB}${TAB}High" \
	"TASK00001${TAB}deadline${TAB}${TAB}$D5" \
	"TASK00001${TAB}assignee${TAB}${TAB}tester" \
	"TASK00001${TAB}status${TAB}Open${TAB}In progress" \
	"TASK00001${TAB}priority${TAB}High${TAB}Low" \
	"TASK00001${TAB}deadline${TAB}$D5${TAB}" \
	"TASK00001${TAB}deadline${TAB}${TAB}$D9")
assert_eq "session: log holds exactly the real changes (re-selecting a state logs nothing)" \
	"$expected" "$(cut -f2-5 "$dir/.history")"
assert_eq "session: every timestamp is YYYY-MM-DD HH:MM:SS" \
	"0" "$(cut -f1 "$dir/.history" | grep -Evc '^[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}$')"
assert_eq "session: every line has exactly 5 fields" \
	"0" "$(awk -F'\t' 'NF != 5' "$dir/.history" | wc -l | tr -d ' ')"

assert_contains "history view: created" "$out" "Created: Buy presents"
assert_contains "history view: starting priority" "$out" "priority set to High"
assert_contains "history view: state change" "$out" "status: Open -> In progress"
assert_contains "history view: priority change" "$out" "priority: High -> Low"
assert_contains "history view: deadline removed" "$out" "deadline removed (was $D5)"
assert_contains "history view: deadline set again" "$out" "deadline set to $D9"
assert_not_contains "history view: no event for the no-op state change" "$out" "In progress -> In progress"
rm -rf "$dir"

# ---------- 2. Tabs in names cannot break the log ----------

dir=$(mktemp -d)
run_app "$dir" 1 $'Tab\tName' "desc" "" "" "" 3 >/dev/null
assert_eq "tab in a task name: log line still has 5 fields" \
	"0" "$(awk -F'\t' 'NF != 5' "$dir/.history" | wc -l | tr -d ' ')"
assert_eq "tab in a task name: stored with a space" \
	"Tab Name" "$(awk -F'\t' '$3 == "created" {print $5}' "$dir/.history")"
rm -rf "$dir"

# ---------- 3. Migrated tasks have no invented history ----------

dir=$(mktemp -d)
printf 'Hele stuen skal ryddes op.\n' > "$dir/TASK00001 - Ryd op i stuen.txt"
echo 1 > "$dir/.counter"
out=$(run_app "$dir" 2 1 h "" "" 3)
assert_contains "migration: task shows 'no history'" "$out" "No history recorded"
if [[ ! -s $dir/.history ]]; then
	pass "migration: writes no events"
else
	fail "migration: writes no events" "$(cat "$dir/.history")"
fi
run_app "$dir" 2 1 s 3 "" "" 3 >/dev/null
assert_eq "migration: the first real change is the only event" \
	"TASK00001${TAB}status${TAB}Open${TAB}Complete" "$(cut -f2-5 "$dir/.history")"
rm -rf "$dir"

# ---------- 4. The library works without the menu ----------

dir=$(mktemp -d)
res=$(PMB_TASK_DIR=$dir bash -c '
	source "$1"; storage_init
	add_task "Lib task" "desc" High ""
	echo "id=$NEW_TASK_ID"
	update_task "$TASK_DIR/$NEW_TASK_ID.txt" status Complete
	update_task "$TASK_DIR/$NEW_TASK_ID.txt" status Complete
	task_history "$NEW_TASK_ID" | cut -f3-5
' _ "$LIB" 2>&1)
assert_eq "library alone: add_task, update_task and task_history" \
	"id=TASK00001
created${TAB}${TAB}Lib task
priority${TAB}${TAB}High
status${TAB}Open${TAB}Complete" "$res"
rm -rf "$dir"

dir=$(mktemp -d)
res=$(PMB_TASK_DIR=$dir bash -c '
	source "$1"; storage_init
	add_task "First" "a" Low "2030-01-01"
	add_task "Second" "b" Medium ""
	update_task "$TASK_DIR/TASK00002.txt" priority High
	echo "first=$(task_history TASK00001 | wc -l | tr -d " ") second=$(task_history TASK00002 | wc -l | tr -d " ")"
' _ "$LIB" 2>&1)
assert_eq "task_history only returns the requested task" "first=3 second=3" "$res"
rm -rf "$dir"

dir=$(mktemp -d)
res=$(PMB_TASK_DIR=$dir bash -c 'source "$1"; storage_init; echo "migrated=$MIGRATED_COUNT"' _ "$LIB" 2>&1)
assert_eq "storage_init prints nothing of its own and migrates nothing in a fresh directory" "migrated=0" "$res"
res=$(bash -c 'source "$1"' _ "$LIB" 2>&1)
assert_eq "sourcing the library prints nothing" "" "$res"
rm -rf "$dir"

# ---------- 5. The deadline rule (one place, shared with the daemon later) ----------

res=$(bash -c '
	source "$1"; refresh_today
	t() { deadline_level "$1" "$2"; echo "$DL_LEVEL:$DL_DIFF"; }
	t "$2" Open; t "$3" Open; t "$4" Open; t "$5" Open; t "" Open
	t "$4" Complete; t "$4" Cancelled; t "$4" Archived
' _ "$LIB" "$(day -1)" "$(day 0)" "$(day 3)" "$(day 4)" 2>&1)
assert_eq "deadline_level: overdue, today, soon, later, none, done, inactive" \
	"overdue:-1
today:0
soon:3
later:4
none:0
done:0
inactive:0
inactive:0" "$res"

# ---------- 6. Failure and concurrency ----------

dir=$(mktemp -d)
mkdir "$dir/.history" # makes the log unwritable
res=$(PMB_TASK_DIR=$dir bash -c '
	source "$1"; storage_init
	add_task "Still saved" d Low ""
	echo "status=$?"
	ls "$TASK_DIR"
' _ "$LIB" 2>&1)
assert_contains "unwritable log: warns" "$res" "Warning: could not write to the event log"
assert_contains "unwritable log: add_task still succeeds" "$res" "status=0"
assert_contains "unwritable log: the task is still saved" "$res" "TASK00001.txt"
rm -rf "$dir"

dir=$(mktemp -d)
PMB_TASK_DIR=$dir bash -c '
	source "$1"; storage_init
	for i in $(seq 1 40); do log_event TASK00001 status "Old $i" "New $i" & done
	wait
' _ "$LIB"
assert_eq "40 parallel appends: 40 intact lines" "40" "$(wc -l < "$dir/.history" | tr -d ' ')"
assert_eq "40 parallel appends: none interleaved" "0" "$(awk -F'\t' 'NF != 5' "$dir/.history" | wc -l | tr -d ' ')"
rm -rf "$dir"

# ---------- 7. Optional header fields: parent, assignee, project ----------

dir=$(mktemp -d)
printf 'name: Old task\nstatus: Open\npriority: Low\ncreated: 2026-01-01 10:00:00\ndeadline:\n\nBody text\n' > "$dir/TASK00001.txt"
cp "$dir/TASK00001.txt" "$dir/v1-copy"
echo 1 > "$dir/.counter"
res=$(PMB_TASK_DIR=$dir bash -c '
	source "$1"; storage_init
	load_task "$TASK_DIR/TASK00001.txt"
	echo "[$T_PARENT][$T_ASSIGNEE][$T_PROJECT][$T_EXTRA]"
	update_task "$TASK_DIR/TASK00001.txt" priority High
' _ "$LIB" 2>&1)
assert_eq "v1 file: new fields read as empty" "[][][][]" "$res"
assert_eq "v1 file: rewriting it adds no new header lines" \
	"$(sed 's/^priority: Low$/priority: High/' "$dir/v1-copy")" "$(cat "$dir/TASK00001.txt")"
rm -rf "$dir"

dir=$(mktemp -d)
res=$(PMB_TASK_DIR=$dir bash -c '
	source "$1"; storage_init
	add_task "Parent" "p" Medium ""
	add_task "Child" "c" Low "" TASK00001 "Henrik" PROJ00001
	f=$TASK_DIR/TASK00002.txt
	sed -n "6,8p" "$f"
	update_task "$f" status "In progress"
	update_task "$f" assignee "Anna"
	update_task "$f" assignee "Anna"
	update_task "$f" project ""
	load_task "$f"
	echo "[$T_STATUS][$T_PARENT][$T_ASSIGNEE][$T_PROJECT][$(task_body "$f")]"
	task_history TASK00002 | cut -f3-5
	update_task "$f" bogus x; echo "unknown key: $?"
' _ "$LIB" 2>&1)
assert_eq "new fields: written, kept through other changes, changed, cleared and logged" \
	"parent: TASK00001
assignee: Henrik
project: PROJ00001
[In progress][TASK00001][Anna][][c]
created${TAB}${TAB}Child
priority${TAB}${TAB}Low
parent${TAB}${TAB}TASK00001
assignee${TAB}${TAB}Henrik
project${TAB}${TAB}PROJ00001
status${TAB}Open${TAB}In progress
assignee${TAB}Henrik${TAB}Anna
project${TAB}PROJ00001${TAB}
unknown key: 1" "$res"
rm -rf "$dir"

dir=$(mktemp -d)
printf 'name: From the future\nstatus: Open\npriority: Low\ncreated: 2026-01-01 10:00:00\ndeadline:\ncolor: teal\n\nBody\n' > "$dir/TASK00001.txt"
echo 1 > "$dir/.counter"
PMB_TASK_DIR=$dir bash -c 'source "$1"; storage_init; update_task "$TASK_DIR/TASK00001.txt" assignee "Anna"' _ "$LIB"
assert_contains "unknown header lines are kept when a task is rewritten" "$(cat "$dir/TASK00001.txt")" "color: teal"
rm -rf "$dir"

# ---------- 7b. Editing a task's name and description ----------

dir=$(mktemp -d)
printf 'name: Old name\nstatus: Open\npriority: Low\ncreated: 2026-01-01 10:00:00\ndeadline: 2026-02-01\nassignee: Anna\ncolor: teal\n\nOld body\n' > "$dir/TASK00001.txt"
echo 1 > "$dir/.counter"
res=$(PMB_TASK_DIR=$dir bash -c '
	source "$1"; storage_init
	f=$TASK_DIR/TASK00001.txt
	update_task "$f" name $'"'"'  New\tname  '"'"'; echo "rename: $?"
	update_task "$f" name "New name"; echo "same name: $?"
	update_task "$f" name "   "; echo "blank name: $?"
	update_task "$f" name ""; echo "empty name: $?"
	update_task "$f" description $'"'"'First line\nSecond line\n\n'"'"'; echo "description: $?"
	update_task "$f" description $'"'"'First line\nSecond line'"'"'; echo "same description: $?"
	cat "$f"
	echo ---
	task_history TASK00001 | cut -f3-5
' _ "$LIB" 2>&1)
assert_eq "name and description: trimmed, never empty, kept the rest, logged once" \
	"rename: 0
same name: 0
blank name: 3
empty name: 3
description: 0
same description: 0
name: New name
status: Open
priority: Low
created: 2026-01-01 10:00:00
deadline: 2026-02-01
assignee: Anna
color: teal

First line
Second line
---
name${TAB}Old name${TAB}New name
description${TAB}Old body${TAB}First line Second line" "$res"

res=$(PMB_TASK_DIR=$dir bash -c '
	source "$1"; storage_init
	f=$TASK_DIR/TASK00001.txt
	update_task "$f" description ""; echo "cleared: $?"
	load_task "$f"; echo "[$T_NAME][$(task_body "$f")]"
	task_history TASK00001 | tail -1 | cut -f3-5
' _ "$LIB" 2>&1)
assert_eq "description: clearing it leaves an empty body, logged with an empty NEW" \
	"cleared: 0
[New name][]
description${TAB}First line Second line${TAB}" "$res"
rm -rf "$dir"

# The line menu's [e] Edit with $EDITOR set: a stand-in editor rewrites the file
dir=$(mktemp -d)
bindir=$(mktemp -d)
printf '#!/usr/bin/env bash\n[[ $(<"$1") == "Old body" ]] || exit 1\nprintf "Line one\\nLine two\\n" > "$1"\n' > "$bindir/fake-editor"
printf '#!/usr/bin/env bash\nexit 1\n' > "$bindir/broken-editor"
chmod +x "$bindir/fake-editor" "$bindir/broken-editor"
run_app "$dir" 1 "Edit me" "Old body" 2 "" "" 3 >/dev/null
out=$(EDITOR="$bindir/broken-editor" run_app "$dir" 2 1 e "" y "" "" 3)
assert_contains "editor: a failing editor leaves the description alone" "$out" "The editor failed; the description is unchanged."
out=$(EDITOR="$bindir/fake-editor" run_app "$dir" 2 1 e "" n "" "" 3)
assert_contains "editor: saying no to the editor changes nothing" "$out" "Nothing changed."
out=$(EDITOR="$bindir/fake-editor" run_app "$dir" 2 1 e "" y "" "" 3)
assert_contains "editor: the edited text becomes the description" "$out" "Description changed."
assert_eq "editor: lines kept, trailing newline dropped" "Line one
Line two" "$(PMB_TASK_DIR=$dir bash -c 'source "$1"; storage_init; task_body "$TASK_DIR/TASK00001.txt"' _ "$LIB")"
assert_eq "editor: logged once" "1" "$(awk -F'\t' '$3 == "description"' "$dir/.history" | wc -l | tr -d ' ')"
rm -rf "$dir" "$bindir"

dir=$(mktemp -d)
res=$(PMB_TASK_DIR=$dir bash -c '
	source "$1"; storage_init
	add_task "Name" "d" Low "" "" $'"'"'Two\nlines'"'"' ""
	load_task "$TASK_DIR/TASK00001.txt"; echo "[$T_ASSIGNEE]"
	task_body "$TASK_DIR/TASK00001.txt"
' _ "$LIB" 2>&1)
assert_eq "a newline in a header value cannot break the header" "[Two lines]
d" "$res"
rm -rf "$dir"

dir=$(mktemp -d)
PMB_TASK_DIR=$dir bash -c 'source "$1"; storage_init
	add_task "A" d Low "" TASK00009 "Anna" PROJ00002; add_task "B" d Low ""
	load_rows; printf "%s|%s|%s\n" "${R_PARENT[0]}" "${R_ASSIGNEE[0]}" "${R_PROJECT[0]}" "${R_PARENT[1]}" "${R_ASSIGNEE[1]}" "${R_PROJECT[1]}"
' _ "$LIB" > "$dir/out" 2>&1
assert_eq "load_rows: R_PARENT, R_ASSIGNEE and R_PROJECT line up with R_ID" "TASK00009|Anna|PROJ00002
||" "$(cat "$dir/out")"
rm -rf "$dir"

# ---------- 8. Subtasks ----------

dir=$(mktemp -d)
res=$(PMB_TASK_DIR=$dir bash -c '
	source "$1"; storage_init
	add_task "Parent" "p" Medium "" "" "Anna" PROJ00001
	add_subtask TASK00001 "Sub A" "a" Low ""; echo "sub=$? $NEW_TASK_ID"
	load_task "$TASK_DIR/TASK00002.txt"; echo "[$T_PARENT][$T_ASSIGNEE][$T_PROJECT]"
	add_subtask TASK00001 "Sub B" "b" Low ""
	add_subtask TASK00002 "Deeper" "" Low ""; echo "nested=$?"
	add_subtask TASK00099 "Orphan" "" Low ""; echo "missing=$?"
	echo "count=$(ls "$TASK_DIR"/TASK*.txt | wc -l | tr -d " ")"
' _ "$LIB" 2>&1)
assert_eq "add_subtask: inherits assignee and project, one level only, parent must exist" "sub=0 TASK00002
[TASK00001][Anna][PROJ00001]
nested=3
missing=2
count=3" "$res"
rm -rf "$dir"

dir=$(mktemp -d)
res=$(PMB_TASK_DIR=$dir bash -c '
	source "$1"; storage_init
	add_task "Parent" "" Medium ""
	add_subtask TASK00001 "A" "" Low ""
	add_subtask TASK00001 "B" "" Low ""
	add_subtask TASK00001 "C" "" Low ""
	p=$TASK_DIR/TASK00001.txt
	update_task "$p" status Complete; echo "blocked=$? [${BLOCKERS[*]}]"
	load_task "$p"; echo "still=$T_STATUS"
	update_task "$TASK_DIR/TASK00002.txt" status Complete
	update_task "$TASK_DIR/TASK00003.txt" status Cancelled
	load_subtasks TASK00001; echo "progress=$SUB_DONE/$SUB_COUNTED open=[${SUB_OPEN[*]}]"
	update_task "$p" status Complete; echo "blocked=$? [${BLOCKERS[*]}]"
	update_task "$TASK_DIR/TASK00004.txt" status Archived
	update_task "$p" status Complete; echo "allowed=$?"
	load_task "$p"; echo "now=$T_STATUS"
	add_subtask TASK00001 "Late" "" Low ""; echo "complete parent=$?"
	grep -c "${2}status${2}Open${2}Complete" "$HISTORY_FILE"
' _ "$LIB" "$TAB" 2>&1)
assert_eq "completion rule: blocked by Open and In progress subtasks only, and a blocked change is not logged" \
	"blocked=2 [TASK00002 TASK00003 TASK00004]
still=Open
progress=1/2 open=[TASK00004]
blocked=2 [TASK00004]
allowed=0
now=Complete
complete parent=4
2" "$res"
rm -rf "$dir"

dir=$(mktemp -d)
res=$(PMB_TASK_DIR=$dir bash -c '
	source "$1"; storage_init
	add_task "Parent" "" Medium ""
	add_task "Mentions it" "parent: TASK00001" Low ""
	add_subtask TASK00001 "Real" "" Low ""
	subtask_ids TASK00001
	update_task "$TASK_DIR/TASK00001.txt" status Complete; echo "rc=$?"
' _ "$LIB" 2>&1)
assert_eq "subtask_ids only reads the header, not the description" "TASK00003
rc=2" "$res"
rm -rf "$dir"

res=$(bash -c 'source "$1"
	deadline_after 2026-12-20 2026-12-10 && echo a
	deadline_after 2026-12-10 2026-12-20 || echo b
	deadline_after 2026-12-20 "" || echo c
	deadline_after "" 2026-12-20 || echo d' _ "$LIB" 2>&1)
assert_eq "deadline_after: only when both are set and the first is later" "a
b
c
d" "$res"

dir=$(mktemp -d)
out=$(run_app "$dir" 1 Parent "" 2 "" "" 2 1 a Sub "" 1 "" "" "" 1 s 3 "" "" 3)
assert_contains "menu: completing a parent with open subtasks is refused" "$out" "TASK00001 cannot be completed while these subtasks are still open:"
assert_contains "menu: the refusal lists the blocking subtask" "$out" "TASK00002  Open"
assert_contains "menu: the list shows progress and the indented subtask" "$out" "Parent (0/1)"
assert_contains "menu: subtask row is indented" "$out" "└ Sub"
rm -rf "$dir"

# ---------- 9. Users and assignees ----------

res=$(env -u PMB_TASK_USER -u TASKMAN_USER USER=alice bash -c '
	source "$1"; current_user; echo
	PMB_TASK_USER="  Bob  " current_user; echo
	TASKMAN_USER=Old current_user; echo
	PMB_TASK_USER=New TASKMAN_USER=Old current_user' _ "$LIB" 2>&1)
assert_eq "current_user: PMB_TASK_USER, then the old TASKMAN_USER, then USER; trimmed" "alice
Bob
Old
New" "$res"

# ---------- 9b. Older locations move to the shared ~/.pmb folder ----------

# old_tasks DIR NAME: a folder holding one task, as an older version left it
old_tasks() {
	mkdir "$1"
	printf 'name: %s\nstatus: Open\npriority: Low\ncreated: 2026-01-01 10:00:00\ndeadline:\n\nBody\n' "$2" > "$1/TASK00001.txt"
	echo 1 > "$1/.counter"
}
# start_in HOME INPUT: run the app with a given HOME and no folder variables set
start_in() {
	(cd / && printf "$2" | env -u PMB_TASK_DIR -u TASKMAN_DIR -u PMB_HOME HOME=$1 bash "$BIN" 2>&1)
}

home=$(mktemp -d)
old_tasks "$home/.taskman" Kept
out=$(start_in "$home" '2\n\n3\n')
assert_contains "move: ~/.taskman is moved to ~/.pmb/task, and the app says so" "$out" "Moved your tasks from $home/.taskman to $home/.pmb/task"
assert_contains "move: the moved tasks are listed" "$out" "TASK00001 | Kept"
assert_eq "move: only ~/.pmb is left" ".pmb" "$(ls -A "$home")"
out=$(start_in "$home" '3\n')
assert_not_contains "move: the move happens only once" "$out" "Moved your tasks"
mkdir "$home/.taskman"
out=$(start_in "$home" '3\n')
assert_contains "move: with an old folder still present, the new one is used and the old one mentioned" "$out" "$home/.taskman still exists but is not used"
rm -rf "$home"

home=$(mktemp -d)
old_tasks "$home/.pmb-task" Newer
old_tasks "$home/.taskman" Older
out=$(start_in "$home" '2\n\n3\n')
assert_contains "move: ~/.pmb-task is preferred over ~/.taskman" "$out" "Moved your tasks from $home/.pmb-task to $home/.pmb/task"
assert_contains "move: the tasks from ~/.pmb-task are listed" "$out" "TASK00001 | Newer"
assert_contains "move: ~/.taskman is left and mentioned" "$out" "$home/.taskman still exists but is not used"
rm -rf "$home"

home=$(mktemp -d)
old_tasks "$home/.pmb-task" Moved
res=$(env -u PMB_TASK_DIR -u TASKMAN_DIR PMB_HOME=$home/elsewhere HOME=$home bash -c 'source "$1"; storage_init; echo "$TASK_DIR"' _ "$LIB" 2>&1)
assert_eq "move: PMB_HOME moves the whole data folder" "$home/elsewhere/task" "$res"
assert_eq "move: old tasks follow PMB_HOME" "name: Moved" "$(head -1 "$home/elsewhere/task/TASK00001.txt")"
rm -rf "$home"

home=$(mktemp -d)
dir=$(mktemp -d)
res=$(env -u PMB_TASK_DIR -u PMB_HOME TASKMAN_DIR=$dir HOME=$home bash -c 'source "$1"; storage_init; echo "$TASK_DIR"' _ "$LIB" 2>&1)
assert_eq "move: the old TASKMAN_DIR still works" "$dir" "$res"
res=$(PMB_TASK_DIR=$dir TASKMAN_DIR=/nonexistent HOME=$home bash -c 'source "$1"; storage_init; echo "$TASK_DIR"' _ "$LIB" 2>&1)
assert_eq "move: PMB_TASK_DIR wins over TASKMAN_DIR" "$dir" "$res"
assert_eq "move: a set directory never moves or creates anything in HOME" "" "$(ls -A "$home")"
rm -rf "$home" "$dir"

dir=$(mktemp -d)
printf 'Anna\n\n  Bo  \ntester\nAnna\nCarl' > "$dir/users" # blank line, spaces, me, duplicate, no final newline
res=$(PMB_TASK_DIR=$dir bash -c '
	source "$1"; storage_init
	load_users; printf "[%s]" "${KNOWN_USERS[@]}"; echo
	add_user "Anna"; add_user "Dana"; add_user $'"'"'Eva\tE'"'"'; add_user "   "; echo "empty=$?"
	cat "$USERS_FILE"
' _ "$LIB" 2>&1)
assert_eq "users: me first, file order, no blanks or duplicates; add_user only adds new names" "[tester][Anna][Bo][Carl]
empty=1
Anna

  Bo  
tester
Anna
Carl
Dana
Eva E" "$res"
rm -rf "$dir"

dir=$(mktemp -d)
res=$(PMB_TASK_DIR=$dir bash -c '
	source "$1"; storage_init
	add_task "Parent" "" Medium "" "" "Anna" PROJ00001
	add_subtask TASK00001 "Inherits" "" Low ""
	add_subtask TASK00001 "Other" "" Low "" "Bo"
	add_subtask TASK00001 "Nobody" "" Low "" ""
	for i in 2 3 4; do load_task "$TASK_DIR/TASK0000$i.txt"; echo "[$T_ASSIGNEE][$T_PROJECT]"; done
	grep -c "^assignee:" "$TASK_DIR/TASK00004.txt"
' _ "$LIB" 2>&1)
assert_eq "add_subtask: inherits the assignee unless one is given; an empty one means unassigned" "[Anna][PROJ00001]
[Bo][PROJ00001]
[][PROJ00001]
0" "$res"
rm -rf "$dir"

dir=$(mktemp -d)
out=$(run_app "$dir" 1 Mine "" "" "" "" 1 Theirs "" "" "" 3 Zoe 2 f "" "" 2 "" 3)
assert_contains "menu: a new name is remembered" "$(cat "$dir/users")" "Zoe"
assert_contains "menu: the 'mine' filter is named in the list header" "$out" "any priority, mine |"
assert_contains "menu: assignee column" "$out" "| Assignee |"
assert_eq "menu: the 'mine' filter shows only my task" "1" "$(printf '%s\n' "$out" | grep -c '^Showing 1 of 2 tasks')"
rm -rf "$dir"

# Sorting by assignee and by creation date
dir=$(mktemp -d)
mk() { # mk N NAME CREATED ASSIGNEE
	printf 'name: %s\nstatus: Open\npriority: Low\ncreated: %s\ndeadline:\n%s\nbody\n' "$2" "$3" \
		"${4:+assignee: $4$'\n'}" > "$dir/TASK0000$1.txt"
}
mk 1 Old "2025-03-01 09:00:00" anna
mk 2 New "2026-11-20 10:00:00" Bo
mk 3 Undated "" ""
mk 4 SameDayA "2026-06-01 08:00:00" "Åse"
mk 5 SameDayB "2026-06-01 09:00:00" bo
mk 6 Pipe "2026-01-01 00:00:00" "x|y"
echo 6 > "$dir/.counter"
out=$(run_app "$dir" 2 s 5 s 6 "" 3)
order() { # the IDs of the table printed after "Sort: $1", in order
	printf '%s\n' "$out" | awk -v want="Sort: $1" 'index($0, want) { on = 1; next } on && /^\| [0-9]/ { printf "%s ", $4 } on && /^$/ { exit }'
}
assert_eq "sort by assignee: A-Z ignoring case, '|' in a name is safe, unassigned last" \
	"TASK00001 TASK00002 TASK00005 TASK00006 TASK00004 TASK00003 " "$(order assignee)"
assert_eq "sort by created: newest first, same day by newest ID, unknown date last" \
	"TASK00002 TASK00005 TASK00004 TASK00006 TASK00001 TASK00003 " "$(order created)"
rm -rf "$dir"

# ---------- 10. Locking around the ID counter ----------

for mode in flock mkdir; do
	if [[ $mode == flock ]] && ! command -v flock >/dev/null; then
		echo "SKIP  30 parallel creates with flock (flock is not available)"
		continue
	fi
	dir=$(mktemp -d)
	PMB_TASK_LOCK=$([[ $mode == mkdir ]] && echo mkdir) PMB_TASK_DIR=$dir bash -c '
		source "$1"; storage_init
		for i in $(seq 1 30); do add_task "Task $i" d Low "" & done
		wait
	' _ "$LIB" 2>&1
	assert_eq "30 parallel creates ($mode): 30 task files, counter 30, 30 created events" "30 30 30" \
		"$(ls "$dir"/TASK*.txt | wc -l | tr -d ' ') $(cat "$dir/.counter") $(grep -c "${TAB}created${TAB}" "$dir/.history")"
	assert_eq "30 parallel creates ($mode): no temporary or lock files left" "" \
		"$(ls -A "$dir" | grep -v -e '^TASK[0-9]*\.txt$' -e '^\.counter$' -e '^\.history$' -e '^\.counter\.lock$')"
	rm -rf "$dir"
done

dir=$(mktemp -d)
mkdir "$dir/.counter.lock.d"
echo 999999 > "$dir/.counter.lock.d/pid" # a process that no longer exists
res=$(PMB_TASK_LOCK=mkdir PMB_TASK_DIR=$dir timeout 10 bash -c 'source "$1"; storage_init; generate_task_id' _ "$LIB" 2>&1)
assert_eq "mkdir lock: a lock left by a dead process is taken over" "TASK00001" "$res"
rm -rf "$dir"

dir=$(mktemp -d)
mkdir "$dir/.counter.lock.d"
echo $$ > "$dir/.counter.lock.d/pid" # held by a live process (this test)
res=$(PMB_TASK_LOCK=mkdir PMB_TASK_DIR=$dir timeout 10 bash -c 'source "$1"; LOCK_TIMEOUT=1; storage_init
	add_task "Blocked" d Low ""; echo "status=$?"; ls "$TASK_DIR"' _ "$LIB" 2>&1)
assert_eq "mkdir lock: a held lock times out, and add_task fails without writing a task" "status=1" "$res"
rm -rf "$dir"

dir=$(mktemp -d)
printf 'name: Existing\nstatus: Open\npriority: Low\ncreated: 2026-01-01 10:00:00\ndeadline:\n\nKeep me\n' > "$dir/TASK00001.txt"
echo 0 > "$dir/.counter" # counter reset or damaged
res=$(PMB_TASK_DIR=$dir bash -c 'source "$1"; storage_init; add_task "New" d Low ""; echo "$NEW_TASK_ID"' _ "$LIB" 2>&1)
assert_eq "a reset counter skips IDs that are taken" "TASK00002" "$res"
assert_contains "a reset counter never overwrites a task" "$(cat "$dir/TASK00001.txt")" "Keep me"
echo "garbage" > "$dir/.counter"
res=$(PMB_TASK_DIR=$dir bash -c 'source "$1"; storage_init; generate_task_id' _ "$LIB" 2>&1)
assert_eq "a damaged counter still gives a free ID" "TASK00003" "$res"
rm -rf "$dir"

# ---------- 11. Launching ----------

dir=$(mktemp -d)
out=$(cd / && printf '3\n' | PMB_TASK_DIR=$dir bash "$BIN" 2>&1)
assert_contains "works when started from another directory" "$out" "Goodbye!"

printf '1\nHalf-typed task\n' | PMB_TASK_DIR=$dir timeout 10 bash "$BIN" >/dev/null 2>&1
assert_eq "end of input (Ctrl-D) exits cleanly, no hang" "0" "$?"

# Started through a symlink (e.g. ~/bin/pmb-task), lib/ is still found next to
# the real script: an absolute link, and a chain of relative links
bindir=$(mktemp -d)
ln -s "$BIN" "$bindir/pmb-task"
out=$(cd / && printf '3\n' | PMB_TASK_DIR=$dir bash "$bindir/pmb-task" 2>&1)
assert_contains "works when started through a symlink" "$out" "Goodbye!"
mkdir "$bindir/sub"
ln -s ../pmb-task "$bindir/sub/hop"
(cd "$bindir" && ln -s sub/hop chained)
out=$(cd / && printf '3\n' | PMB_TASK_DIR=$dir bash "$bindir/chained" 2>&1)
assert_contains "works through a chain of relative symlinks" "$out" "Goodbye!"
rm -rf "$dir" "$bindir"

# ---------- Result ----------

echo
echo "$PASS passed, $FAIL failed."
((FAIL == 0))
