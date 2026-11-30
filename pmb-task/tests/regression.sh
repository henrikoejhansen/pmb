#!/usr/bin/env bash

# Regression tests: run scripted sessions against pmb-task.sh and compare the
# output with saved "golden" output. Nothing here touches your real ~/.pmb-task.
#
#   tests/regression.sh            compare against tests/golden/
#   tests/regression.sh --record   (re)write tests/golden/ from the current output
#   PMB_TASK_BIN=/path/to/pmb-task.sh tests/regression.sh   test another copy
#
# Dates are made relative to today ({D+3} = three days from now) and then
# normalized, so the saved output does not go stale from one day to the next.

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
BIN=${PMB_TASK_BIN:-$ROOT/pmb-task.sh}
HERE=$ROOT/tests
RECORD=0
[[ ${1:-} == "--record" ]] && RECORD=1
FAILS=0

export LANG=C.UTF-8 TERM=xterm PMB_TASK_USER=tester
unset NO_COLOR EDITOR

# day N: the date N days from today (negative = past); works with GNU and BSD date
day() {
	local n=$1
	if date -d "$n days" +%F 2>/dev/null; then return; fi
	if ((n >= 0)); then date -v+"${n}"d +%F; else date -v"${n}"d +%F; fi
}

# Replace {D+3}, {D-5}, ... in a session file with real dates
substitute_dates() {
	local expr="" n sign
	for n in -30 -5 -2 -1 0 1 2 3 5 10 30 100; do
		if ((n >= 0)); then sign="+"; else sign=""; fi
		expr+="s/{D${sign}${n}}/$(day "$n")/g;"
	done
	sed -e "$expr" "$1"
}

# Turn timestamps and dates into fixed markers
normalize() {
	sed -E 's/[0-9]{4}-[0-9]{2}-[0-9]{2} [0-9]{2}:[0-9]{2}:[0-9]{2}/<TS>/g; s/[0-9]{4}-[0-9]{2}-[0-9]{2}/<DATE>/g'
}

# setup_migrate DIR: tasks in the old format, to test migration
setup_migrate() {
	printf 'Hele stuen skal ryddes op så der kan dekoreres.\n' > "$1/TASK00001 - Ryd op i stuen.txt"
	printf 'Til børnene\n' > "$1/TASK00002 - Køb gaver.txt"
	echo 2 > "$1/.counter"
}

# check NAME FILE: compare FILE with the golden file (or record it)
check() {
	local name=$1 out=$2 golden="$HERE/golden/$1.out"
	if ((RECORD)); then
		cp "$out" "$golden"
		echo "recorded  $name"
	elif diff -q "$out" "$golden" >/dev/null 2>&1; then
		echo "PASS      $name"
	else
		echo "FAIL      $name"
		diff "$golden" "$out" | head -20
		FAILS=$((FAILS + 1))
	fi
}

# run_plain NAME SESSION COLUMNS [SETUP_FUNCTION]
run_plain() {
	local name=$1 session=$2 cols=$3 setup=${4:-}
	local dir out
	dir=$(mktemp -d)
	out=$(mktemp)
	[[ -n $setup ]] && "$setup" "$dir"
	substitute_dates "$HERE/sessions/$session.in" |
		PMB_TASK_DIR=$dir COLUMNS=$cols bash "$BIN" 2>&1 | normalize > "$out"
	check "$name" "$out"
	rm -rf "$dir" "$out"
}

# run_pty NAME SESSION: run inside a pseudo-terminal so colors are on
run_pty() {
	local name=$1 session=$2 dir in out
	if ! command -v script >/dev/null; then
		echo "SKIP      $name (the 'script' command is not available)"
		return
	fi
	dir=$(mktemp -d)
	in=$(mktemp)
	out=$(mktemp)
	substitute_dates "$HERE/sessions/$session.in" > "$in"
	# The input is delayed one second so "stty -echo" has run before any keystroke
	# arrives; otherwise the terminal would echo a random amount of it.
	(sleep 1; cat "$in") | PMB_TASK_DIR=$dir timeout 60 script -qec "stty -echo cols 100; bash '$BIN'" /dev/null \
		2>&1 | tr -d '\r' | normalize > "$out"
	check "$name" "$out"
	rm -rf "$dir" "$in" "$out"
}

run_plain basic-100 basic 100
run_plain basic-60 basic 60
run_plain migrate migrate 100 setup_migrate
run_plain subtasks-100 subtasks 100
run_plain subtasks-60 subtasks 60
run_plain assign-100 assign 100
run_plain assign-60 assign 60
run_plain edit-100 edit 100
run_pty color-pty color

if ((RECORD)); then
	exit 0
fi
if ((FAILS > 0)); then
	echo "$FAILS test(s) failed."
	exit 1
fi
echo "All regression tests passed."
