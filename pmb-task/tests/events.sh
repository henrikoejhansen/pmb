#!/usr/bin/env bash

# Tests for the event log (.history) and the storage library (lib/storage.sh).
# Every test uses its own temporary directory, never your real ~/.taskman.
#
#   tests/events.sh
#   TASKMAN_BIN=/path/to/taskman.sh tests/events.sh   test another copy

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
BIN=${TASKMAN_BIN:-$ROOT/taskman.sh}
LIB=$ROOT/lib/storage.sh
PASS=0
FAIL=0
TAB=$'\t'

export LANG=C.UTF-8 TERM=xterm
unset NO_COLOR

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

# run_app DIR LINE...: feed lines to taskman.sh as typed input
run_app() {
	local dir=$1
	shift
	printf '%s\n' "$@" | TASKMAN_DIR=$dir COLUMNS=100 timeout 30 bash "$BIN" 2>&1
}

# ---------- 1. A full session logs exactly the real changes ----------

D5=$(day 5)
D9=$(day 9)
dir=$(mktemp -d)
out=$(run_app "$dir" \
	1 "Buy presents" "For the kids" 3 "$D5" \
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
run_app "$dir" 1 $'Tab\tName' "desc" "" "" 3 >/dev/null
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
res=$(TASKMAN_DIR=$dir bash -c '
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
res=$(TASKMAN_DIR=$dir bash -c '
	source "$1"; storage_init
	add_task "First" "a" Low "2030-01-01"
	add_task "Second" "b" Medium ""
	update_task "$TASK_DIR/TASK00002.txt" priority High
	echo "first=$(task_history TASK00001 | wc -l | tr -d " ") second=$(task_history TASK00002 | wc -l | tr -d " ")"
' _ "$LIB" 2>&1)
assert_eq "task_history only returns the requested task" "first=3 second=3" "$res"
rm -rf "$dir"

dir=$(mktemp -d)
res=$(TASKMAN_DIR=$dir bash -c 'source "$1"; storage_init; echo "migrated=$MIGRATED_COUNT"' _ "$LIB" 2>&1)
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
res=$(TASKMAN_DIR=$dir bash -c '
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
TASKMAN_DIR=$dir bash -c '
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
res=$(TASKMAN_DIR=$dir bash -c '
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
res=$(TASKMAN_DIR=$dir bash -c '
	source "$1"; storage_init
	add_task "Parent" "p" Medium ""
	add_task "Child" "c" Low "" TASK00001 "Henrik" PROJ0001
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
project: PROJ0001
[In progress][TASK00001][Anna][][c]
created${TAB}${TAB}Child
priority${TAB}${TAB}Low
parent${TAB}${TAB}TASK00001
assignee${TAB}${TAB}Henrik
project${TAB}${TAB}PROJ0001
status${TAB}Open${TAB}In progress
assignee${TAB}Henrik${TAB}Anna
project${TAB}PROJ0001${TAB}
unknown key: 1" "$res"
rm -rf "$dir"

dir=$(mktemp -d)
printf 'name: From the future\nstatus: Open\npriority: Low\ncreated: 2026-01-01 10:00:00\ndeadline:\ncolor: teal\n\nBody\n' > "$dir/TASK00001.txt"
echo 1 > "$dir/.counter"
TASKMAN_DIR=$dir bash -c 'source "$1"; storage_init; update_task "$TASK_DIR/TASK00001.txt" assignee "Anna"' _ "$LIB"
assert_contains "unknown header lines are kept when a task is rewritten" "$(cat "$dir/TASK00001.txt")" "color: teal"
rm -rf "$dir"

dir=$(mktemp -d)
res=$(TASKMAN_DIR=$dir bash -c '
	source "$1"; storage_init
	add_task "Name" "d" Low "" "" $'"'"'Two\nlines'"'"' ""
	load_task "$TASK_DIR/TASK00001.txt"; echo "[$T_ASSIGNEE]"
	task_body "$TASK_DIR/TASK00001.txt"
' _ "$LIB" 2>&1)
assert_eq "a newline in a header value cannot break the header" "[Two lines]
d" "$res"
rm -rf "$dir"

dir=$(mktemp -d)
TASKMAN_DIR=$dir bash -c 'source "$1"; storage_init
	add_task "A" d Low "" TASK00009 "Anna" PROJ0002; add_task "B" d Low ""
	load_rows; printf "%s|%s|%s\n" "${R_PARENT[0]}" "${R_ASSIGNEE[0]}" "${R_PROJECT[0]}" "${R_PARENT[1]}" "${R_ASSIGNEE[1]}" "${R_PROJECT[1]}"
' _ "$LIB" > "$dir/out" 2>&1
assert_eq "load_rows: R_PARENT, R_ASSIGNEE and R_PROJECT line up with R_ID" "TASK00009|Anna|PROJ0002
||" "$(cat "$dir/out")"
rm -rf "$dir"

# ---------- 8. Locking around the ID counter ----------

for mode in flock mkdir; do
	if [[ $mode == flock ]] && ! command -v flock >/dev/null; then
		echo "SKIP  30 parallel creates with flock (flock is not available)"
		continue
	fi
	dir=$(mktemp -d)
	TASKMAN_LOCK=$([[ $mode == mkdir ]] && echo mkdir) TASKMAN_DIR=$dir bash -c '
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
res=$(TASKMAN_LOCK=mkdir TASKMAN_DIR=$dir timeout 10 bash -c 'source "$1"; storage_init; generate_task_id' _ "$LIB" 2>&1)
assert_eq "mkdir lock: a lock left by a dead process is taken over" "TASK00001" "$res"
rm -rf "$dir"

dir=$(mktemp -d)
mkdir "$dir/.counter.lock.d"
echo $$ > "$dir/.counter.lock.d/pid" # held by a live process (this test)
res=$(TASKMAN_LOCK=mkdir TASKMAN_DIR=$dir timeout 10 bash -c 'source "$1"; LOCK_TIMEOUT=1; storage_init
	add_task "Blocked" d Low ""; echo "status=$?"; ls "$TASK_DIR"' _ "$LIB" 2>&1)
assert_eq "mkdir lock: a held lock times out, and add_task fails without writing a task" "status=1" "$res"
rm -rf "$dir"

dir=$(mktemp -d)
printf 'name: Existing\nstatus: Open\npriority: Low\ncreated: 2026-01-01 10:00:00\ndeadline:\n\nKeep me\n' > "$dir/TASK00001.txt"
echo 0 > "$dir/.counter" # counter reset or damaged
res=$(TASKMAN_DIR=$dir bash -c 'source "$1"; storage_init; add_task "New" d Low ""; echo "$NEW_TASK_ID"' _ "$LIB" 2>&1)
assert_eq "a reset counter skips IDs that are taken" "TASK00002" "$res"
assert_contains "a reset counter never overwrites a task" "$(cat "$dir/TASK00001.txt")" "Keep me"
echo "garbage" > "$dir/.counter"
res=$(TASKMAN_DIR=$dir bash -c 'source "$1"; storage_init; generate_task_id' _ "$LIB" 2>&1)
assert_eq "a damaged counter still gives a free ID" "TASK00003" "$res"
rm -rf "$dir"

# ---------- 9. Launching ----------

dir=$(mktemp -d)
out=$(cd / && printf '3\n' | TASKMAN_DIR=$dir bash "$BIN" 2>&1)
assert_contains "works when started from another directory" "$out" "Goodbye!"

printf '1\nHalf-typed task\n' | TASKMAN_DIR=$dir timeout 10 bash "$BIN" >/dev/null 2>&1
assert_eq "end of input (Ctrl-D) exits cleanly, no hang" "0" "$?"
rm -rf "$dir"

# ---------- Result ----------

echo
echo "$PASS passed, $FAIL failed."
((FAIL == 0))
