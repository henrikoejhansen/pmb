#!/usr/bin/env bash

# lib/storage.sh: storage and rules for pmb-task (Plan my Bash - Task).
#
# Everything that reads or writes tasks, plus the date and deadline rules.
# This file only defines functions: no output, no prompts and no exit, so the
# menu, the notification daemon and the report can all source it safely.
#
# Usage:
#   source lib/storage.sh
#   storage_init            # sets TASK_DIR, creates the directory, migrates old tasks

STATUSES=("Open" "In progress" "Complete" "Cancelled" "Archived")
PRIORITIES=("Low" "Medium" "High")

# ---------- Text ----------

# Strip leading and trailing whitespace
trim() {
	local s="$1"
	s="${s#"${s%%[![:space:]]*}"}"
	s="${s%"${s##*[![:space:]]}"}"
	printf '%s' "$s"
}

# ---------- Dates and deadlines ----------

# valid_date YYYY-MM-DD (checks month lengths and leap years)
valid_date() {
	[[ $1 =~ ^([0-9]{4})-([0-9]{2})-([0-9]{2})$ ]] || return 1
	local y=$((10#${BASH_REMATCH[1]}))
	local m=$((10#${BASH_REMATCH[2]}))
	local d=$((10#${BASH_REMATCH[3]}))
	local dim
	((m >= 1 && m <= 12 && d >= 1)) || return 1
	case $m in
		2)
			dim=28
			((y % 4 == 0 && (y % 100 != 0 || y % 400 == 0))) && dim=29
			;;
		4 | 6 | 9 | 11) dim=30 ;;
		*) dim=31 ;;
	esac
	((d <= dim))
}

# date_to_days YYYY-MM-DD: days since 1970-01-01 (pure Bash, works on Linux and macOS)
date_to_days() {
	local y=$((10#${1:0:4})) m=$((10#${1:5:2})) d=$((10#${1:8:2}))
	y=$((y - (m <= 2 ? 1 : 0)))
	local era=$(((y >= 0 ? y : y - 399) / 400))
	local yoe=$((y - era * 400))
	local doy=$(((153 * ((m + 9) % 12) + 2) / 5 + d - 1))
	local doe=$((yoe * 365 + yoe / 4 - yoe / 100 + doy))
	echo $((era * 146097 + doe - 719468))
}

refresh_today() {
	TODAY_DAYS=$(date_to_days "$(date +%F)")
}

fmt_days() {
	if (($1 == 1)); then echo "1 day"; else echo "$1 days"; fi
}

# deadline_level DEADLINE STATUS: sets DL_LEVEL and DL_DIFF (days until the deadline)
#   none      no deadline
#   inactive  the task is Cancelled or Archived
#   done      the task is Complete
#   overdue   the deadline has passed
#   today     due today
#   soon      due within 3 days
#   later     more than 3 days away
# Call refresh_today first. The menu maps levels to colors; the daemon will map
# them to notifications, so the rule lives in exactly one place.
deadline_level() {
	DL_LEVEL="none"
	DL_DIFF=0
	local deadline="$1" status="$2"
	[[ -z $deadline ]] && return
	case $status in
		Cancelled | Archived) DL_LEVEL="inactive"; return ;;
		Complete) DL_LEVEL="done"; return ;;
	esac
	DL_DIFF=$(($(date_to_days "$deadline") - TODAY_DAYS))
	if ((DL_DIFF < 0)); then
		DL_LEVEL="overdue"
	elif ((DL_DIFF == 0)); then
		DL_LEVEL="today"
	elif ((DL_DIFF <= 3)); then
		DL_LEVEL="soon"
	else
		DL_LEVEL="later"
	fi
}

# ---------- Storage ----------
#
# One file per task: ~/.pmb/task/TASK00001.txt
#
#   name: Clean the living room
#   status: Open
#   priority: Medium
#   created: 2026-11-29 14:05:00
#   deadline: 2026-12-20
#   parent: TASK00002          (optional)
#   assignee: Henrik           (optional)
#   project: PROJ00001          (optional)
#
#   Free-form description below the blank line.
#
# The optional fields are only written when they have a value, and a missing
# field means "none", so v1 files stay valid and unchanged. Header lines with a
# key this version does not know are kept as they are when a task is rewritten.
#
# Event log: ~/.pmb/task/.history, append-only, one event per line, tab-separated:
#
#   TIMESTAMP  TASK_ID  EVENT  OLD  NEW
#   2026-11-29 14:05:12  TASK00003  status  Open  In progress
#
# EVENT is created (NEW = the name), status, priority or deadline. A new task
# logs created plus its starting priority and deadline (OLD empty); its starting
# status is always Open and is not logged. Tasks that pre-date the log have no
# events, and migration does not invent any.

# ---------- Locking ----------
#
# The menu, and later the daemon, can run at the same time, so anything that
# reads, changes and writes back shared state (the ID counter) holds a lock.
# flock where available; otherwise (macOS) a lock directory, since mkdir is
# atomic. A lock directory left behind by a process that died is removed.
# PMB_TASK_LOCK=mkdir forces the fallback, so the tests can cover it on Linux.

LOCK_TIMEOUT=10 # seconds

# with_lock LOCKFILE COMMAND [ARG...]: run COMMAND while holding the lock.
# Returns COMMAND's status, or 1 if the lock could not be taken in time.
with_lock() {
	local lock="$1"
	shift
	if [[ ${PMB_TASK_LOCK:-} != "mkdir" ]] && command -v flock >/dev/null 2>&1; then
		(
			flock -w "$LOCK_TIMEOUT" 9 || exit 1
			"$@"
		) 9>"$lock"
		return
	fi

	local dir="$lock.d" tries=$((LOCK_TIMEOUT * 20)) owner rc
	until mkdir "$dir" 2>/dev/null; do
		owner=$(cat "$dir/pid" 2>/dev/null)
		if [[ -n $owner ]] && ! kill -0 "$owner" 2>/dev/null; then
			rm -rf "$dir" # stale: its owner is gone
			continue
		fi
		((--tries > 0)) || return 1
		sleep 0.05
	done
	echo "$$" > "$dir/pid"
	"$@"
	rc=$?
	rm -rf "$dir"
	return "$rc"
}

# next_id: the counter step itself; call it only through with_lock.
# Skips any ID whose file already exists, so a damaged or reset counter can
# never overwrite a task.
next_id() {
	local id
	id=$(cat "$COUNTER_FILE" 2>/dev/null)
	[[ $id =~ ^[0-9]+$ ]] || id=0
	id=$((10#$id + 1))
	while [[ -e $TASK_DIR/$(printf 'TASK%05d' "$id").txt ]]; do
		id=$((id + 1))
	done
	echo "$id" > "$COUNTER_FILE.tmp" && mv "$COUNTER_FILE.tmp" "$COUNTER_FILE" || return 1
	printf 'TASK%05d' "$id"
}

# generate_task_id: print the next free task ID (safe to call from parallel processes)
generate_task_id() {
	with_lock "$COUNTER_FILE.lock" next_id
}

# ---------- Task files ----------

# save_task FILE BODY: write the header from T_NAME, T_STATUS, ... (and T_EXTRA),
# then BODY. Written to a temporary file and moved into place, so a reader never
# sees half a task.
save_task() {
	local file="$1" body="$2" tmp="$1.$$.$RANDOM.tmp"
	{
		header_line name "$T_NAME"
		header_line status "$T_STATUS"
		header_line priority "$T_PRIORITY"
		header_line created "$T_CREATED"
		printf 'deadline:%s\n' "${T_DEADLINE:+ $(one_line "$T_DEADLINE")}"
		[[ -n $T_PARENT ]] && header_line parent "$T_PARENT"
		[[ -n $T_ASSIGNEE ]] && header_line assignee "$T_ASSIGNEE"
		[[ -n $T_PROJECT ]] && header_line project "$T_PROJECT"
		[[ -n $T_EXTRA ]] && printf '%s\n' "$T_EXTRA"
		printf '\n%s\n' "$body"
	} > "$tmp" && mv "$tmp" "$file" || {
		rm -f "$tmp"
		return 1
	}
}

# one_line TEXT: newlines and carriage returns become spaces (header values are one line)
one_line() {
	local s=${1//[$'\n\r']/ }
	printf '%s' "$s"
}

header_line() {
	printf '%s: %s\n' "$1" "$(one_line "$2")"
}

# write_task FILE NAME STATUS PRIORITY CREATED DEADLINE BODY [PARENT ASSIGNEE PROJECT]
write_task() {
	T_NAME=$2 T_STATUS=$3 T_PRIORITY=$4 T_CREATED=$5 T_DEADLINE=$6
	T_PARENT=${8:-} T_ASSIGNEE=${9:-} T_PROJECT=${10:-} T_EXTRA=""
	save_task "$1" "$7"
}

# load_task FILE: reads the header into T_ID, T_NAME, T_STATUS, T_PRIORITY,
# T_CREATED, T_DEADLINE, T_PARENT, T_ASSIGNEE and T_PROJECT. A missing field is
# empty (or the default state and priority). Unknown header lines go to T_EXTRA.
load_task() {
	local file="$1" line key val
	T_ID=${file##*/}
	T_ID=${T_ID%.txt}
	T_NAME=""
	T_STATUS="Open"
	T_PRIORITY="Medium"
	T_CREATED=""
	T_DEADLINE=""
	T_PARENT=""
	T_ASSIGNEE=""
	T_PROJECT=""
	T_EXTRA=""

	while IFS= read -r line || [[ -n $line ]]; do
		[[ -z $line ]] && break
		key=${line%%:*}
		val=${line#*:}
		val=${val# }
		case $key in
			name)     T_NAME=$val ;;
			status)   T_STATUS=$val ;;
			priority) T_PRIORITY=$val ;;
			created)  T_CREATED=$val ;;
			deadline) T_DEADLINE=$val ;;
			parent)   T_PARENT=$val ;;
			assignee) T_ASSIGNEE=$val ;;
			project)  T_PROJECT=$val ;;
			*)        T_EXTRA+=${T_EXTRA:+$'\n'}$line ;;
		esac
	done < "$file"
}

# task_body FILE: everything below the header
task_body() {
	sed '1,/^$/d' "$1"
}

# update_task FILE KEY VALUE
# KEY: status | priority | deadline | parent | assignee | project (empty VALUE
# clears it) | name | description.
# Writes the change and logs it; every other field, and the body, is kept.
# Setting the value a task already has does nothing.
# name is trimmed, like a new task's name; description is the body, kept as
# typed (lines included).
# Returns 2, and changes nothing, when VALUE is Complete for a task that still
# has open subtasks; BLOCKERS then holds their IDs (the completion rule).
# Returns 3, and changes nothing, when the name would be empty.
update_task() {
	local file="$1" key="$2" value body old="" id
	if [[ $key == description ]]; then
		value=$3
	else
		value=$(one_line "$3")
	fi
	if [[ $key == name ]]; then
		value=$(trim "${value//$'\t'/ }")
		[[ -n $value ]] || return 3
	fi
	id=${file##*/}
	id=${id%.txt}
	BLOCKERS=()
	if [[ $key == status && $value == Complete ]]; then
		load_subtasks "$id"
		if ((${#SUB_OPEN[@]} > 0)); then
			BLOCKERS=("${SUB_OPEN[@]}")
			return 2
		fi
	fi
	load_task "$file"
	body=$(task_body "$file")
	case $key in
		status)   old=$T_STATUS;   T_STATUS=$value ;;
		priority) old=$T_PRIORITY; T_PRIORITY=$value ;;
		deadline) old=$T_DEADLINE; T_DEADLINE=$value ;;
		parent)   old=$T_PARENT;   T_PARENT=$value ;;
		assignee) old=$T_ASSIGNEE; T_ASSIGNEE=$value ;;
		project)  old=$T_PROJECT;  T_PROJECT=$value ;;
		name)     old=$T_NAME;     T_NAME=$value ;;
		description)
			# The file keeps the body without trailing newlines ($(...) drops them)
			value=$(printf '%s' "$value")
			old=$body; body=$value ;;
		*) return 1 ;;
	esac
	[[ $old == "$value" ]] && return 0
	save_task "$file" "$body" || return 1
	log_event "$T_ID" "$key" "$old" "$value"
}

# Convert tasks from the old format ("TASK00001 - name.txt", body only). Sets MIGRATED_COUNT; prints nothing.
migrate_old_tasks() {
	local f base id name created body new
	MIGRATED_COUNT=0
	for f in "$TASK_DIR"/TASK*" - "*.txt; do
		[[ -f $f ]] || continue
		base=${f##*/}
		id=${base%% - *}
		name=${base#* - }
		name=${name%.txt}
		new="$TASK_DIR/$id.txt"
		[[ -e $new ]] && continue
		created=$(date -r "$f" '+%Y-%m-%d %H:%M:%S')
		body=$(<"$f")
		if write_task "$new" "$name" "Open" "Medium" "$created" "" "$body"; then
			rm "$f"
			MIGRATED_COUNT=$((MIGRATED_COUNT + 1))
		fi
	done
}

# Read every task into parallel arrays R_ID, R_NAME, ...
load_rows() {
	R_ID=() R_NAME=() R_STATUS=() R_PRIO=() R_DEADLINE=() R_CREATED=()
	R_PARENT=() R_ASSIGNEE=() R_PROJECT=()
	local f
	for f in "$TASK_DIR"/TASK*.txt; do
		[[ -f $f ]] || continue
		load_task "$f"
		R_ID+=("$T_ID")
		R_NAME+=("$T_NAME")
		R_STATUS+=("$T_STATUS")
		R_PRIO+=("$T_PRIORITY")
		R_DEADLINE+=("$T_DEADLINE")
		R_CREATED+=("${T_CREATED:0:10}")
		R_PARENT+=("$T_PARENT")
		R_ASSIGNEE+=("$T_ASSIGNEE")
		R_PROJECT+=("$T_PROJECT")
	done
}

# ---------- Event log ----------

# log_event TASK_ID EVENT OLD NEW [TIMESTAMP]: append one line to the event log.
# Tabs and newlines in values become spaces so every event stays on one line.
# A failure to write only warns: the change the person made is never lost.
log_event() {
	local id="$1" event="$2" old="$3" new="$4" ts="${5:-}"
	[[ -n $ts ]] || ts=$(date '+%Y-%m-%d %H:%M:%S')
	old=${old//[$'\t\n\r']/ }
	new=${new//[$'\t\n\r']/ }
	printf '%s\t%s\t%s\t%s\t%s\n' "$ts" "$id" "$event" "$old" "$new" 2>/dev/null >> "$HISTORY_FILE" ||
		echo "Warning: could not write to the event log ($HISTORY_FILE)" >&2
}

# task_history TASK_ID: print that task's events, oldest first (nothing if none)
task_history() {
	[[ -f $HISTORY_FILE ]] || return 0
	awk -F'\t' -v id="$1" '$2 == id' "$HISTORY_FILE"
}

# parse_event LINE: split an event line into EV_TS, EV_ID, EV_EVENT, EV_OLD, EV_NEW.
# Plain parameter expansion, because `read` with a tab IFS would collapse empty fields.
parse_event() {
	local line="$1" rest
	EV_TS=${line%%$'\t'*};    rest=${line#*$'\t'}
	EV_ID=${rest%%$'\t'*};    rest=${rest#*$'\t'}
	EV_EVENT=${rest%%$'\t'*}; rest=${rest#*$'\t'}
	EV_OLD=${rest%%$'\t'*};   EV_NEW=${rest#*$'\t'}
}

# add_task NAME DESCRIPTION PRIORITY DEADLINE [PARENT ASSIGNEE PROJECT]: create a
# task and log it. Sets NEW_TASK_ID. The state is always Open. Optional fields
# that are set are logged like the deadline (OLD empty).
add_task() {
	local name="$1" description="$2" priority="$3" deadline="$4" created key
	local parent=${5:-} assignee=${6:-} project=${7:-}
	NEW_TASK_ID=$(generate_task_id) || return 1
	created=$(date '+%Y-%m-%d %H:%M:%S')
	write_task "$TASK_DIR/$NEW_TASK_ID.txt" "$name" "Open" "$priority" "$created" "$deadline" "$description" \
		"$parent" "$assignee" "$project" || return 1
	log_event "$NEW_TASK_ID" created "" "$name" "$created"
	log_event "$NEW_TASK_ID" priority "" "$priority" "$created"
	for key in deadline parent assignee project; do
		[[ -n ${!key} ]] && log_event "$NEW_TASK_ID" "$key" "" "${!key}" "$created"
	done
	return 0
}

# ---------- Subtasks ----------
#
# A subtask is a task whose header has "parent: TASK00001". One level only: a
# subtask's parent is always a top-level task. A parent can only become
# Complete when none of its subtasks is still Open or In progress (update_task
# enforces it). Functions here call load_task, so they overwrite T_*.

# is_open_status STATUS: true for Open and In progress (work still to do)
is_open_status() {
	[[ $1 == "Open" || $1 == "In progress" ]]
}

# subtask_ids PARENT_ID: print the IDs of its subtasks, one per line, in ID order.
# Only the header is searched, so a description mentioning "parent:" never counts.
subtask_ids() {
	local files=("$TASK_DIR"/TASK*.txt)
	[[ -e ${files[0]} ]] || return 0
	awk -v want="parent: $1" '
		FNR == 1 { header = 1 }
		header && $0 == "" { header = 0 }
		header && $0 == want { f = FILENAME; sub(/.*\//, "", f); sub(/\.txt$/, "", f); print f }
	' "${files[@]}"
}

# load_subtasks PARENT_ID: its subtasks, in ID order, as SUB_IDS, SUB_NAMES,
# SUB_STATUSES and SUB_DEADLINES; SUB_OPEN holds the IDs still Open or In
# progress. Progress (e.g. 2/5) is SUB_DONE (Complete) of SUB_COUNTED (every
# subtask except Cancelled and Archived ones).
load_subtasks() {
	SUB_IDS=() SUB_NAMES=() SUB_STATUSES=() SUB_DEADLINES=() SUB_OPEN=()
	SUB_DONE=0 SUB_COUNTED=0
	local id
	while IFS= read -r id; do
		[[ -n $id ]] || continue
		load_task "$TASK_DIR/$id.txt"
		SUB_IDS+=("$id")
		SUB_NAMES+=("$T_NAME")
		SUB_STATUSES+=("$T_STATUS")
		SUB_DEADLINES+=("$T_DEADLINE")
		case $T_STATUS in
			Open | "In progress") SUB_OPEN+=("$id"); SUB_COUNTED=$((SUB_COUNTED + 1)) ;;
			Complete) SUB_DONE=$((SUB_DONE + 1)); SUB_COUNTED=$((SUB_COUNTED + 1)) ;;
		esac
	done < <(subtask_ids "$1")
}

# add_subtask PARENT_ID NAME DESCRIPTION PRIORITY DEADLINE [ASSIGNEE]: create a
# subtask. It inherits the parent's project, and the parent's assignee unless
# ASSIGNEE is given (an empty ASSIGNEE means unassigned). Sets NEW_TASK_ID.
# Returns 2 if the parent does not exist, 3 if the parent is itself a subtask
# (one level only), 4 if the parent is Complete, 1 if saving failed.
add_subtask() {
	local parent="$1" pfile="$TASK_DIR/$1.txt" assignee
	[[ -f $pfile ]] || return 2
	load_task "$pfile"
	[[ -z $T_PARENT ]] || return 3
	[[ $T_STATUS != "Complete" ]] || return 4
	assignee=$T_ASSIGNEE
	[[ ${6+set} ]] && assignee=$6
	add_task "$2" "$3" "$4" "$5" "$parent" "$assignee" "$T_PROJECT"
}

# ---------- Users ----------
#
# Assignees are plain names, not OS accounts. Known names live in
# ~/.pmb/task/users, one per line, so they can be picked instead of typed.

# current_user: PMB_TASK_USER (or the old name TASKMAN_USER), else the login name
current_user() {
	local u=${PMB_TASK_USER:-${TASKMAN_USER:-${USER:-}}}
	[[ -n $u ]] || u=$(id -un 2>/dev/null)
	one_line "$(trim "$u")"
}

# load_users: KNOWN_USERS holds the current user first, then the users file in
# its own order, without duplicates or blank lines
load_users() {
	local me name seen=$'\n'
	me=$(current_user)
	KNOWN_USERS=()
	if [[ -n $me ]]; then
		KNOWN_USERS+=("$me")
		seen+="$me"$'\n'
	fi
	[[ -f $USERS_FILE ]] || return 0
	while IFS= read -r name || [[ -n $name ]]; do
		name=$(trim "$name")
		[[ -n $name && $seen != *$'\n'"$name"$'\n'* ]] || continue
		KNOWN_USERS+=("$name")
		seen+="$name"$'\n'
	done < "$USERS_FILE"
}

# add_user NAME: remember a name in the users file (once). Returns 1 for an
# empty name. Tabs and newlines become spaces, as everywhere else.
add_user() {
	local name
	name=$(trim "$(one_line "${1//$'\t'/ }")")
	[[ -n $name ]] || return 1
	if [[ -f $USERS_FILE ]] && grep -Fqx -- "$name" "$USERS_FILE"; then
		return 0
	fi
	# A file edited by hand may lack its final newline; never glue names together
	if [[ -s $USERS_FILE && -n $(tail -c 1 "$USERS_FILE") ]]; then
		echo >> "$USERS_FILE"
	fi
	printf '%s\n' "$name" >> "$USERS_FILE"
}

# deadline_after A B: true when both are set and A is later than B
deadline_after() {
	[[ -n $1 && -n $2 && $1 > $2 ]]
}

# storage_init: set the paths, make sure the directory and counter exist, and
# migrate old-format tasks (MIGRATED_COUNT says how many). Prints nothing.
#
# Plan my Bash keeps all its data in one folder, PMB_HOME (default ~/.pmb),
# with a subfolder per tool. Tasks live in $PMB_HOME/task.
#
# The task directory is PMB_TASK_DIR, else TASKMAN_DIR (the name before the
# rename to pmb-task), else $PMB_HOME/task. In that last case, tasks from an
# older location are moved there once: ~/.pmb-task (v1.5) or ~/.taskman (before
# the rename), newest first. DIR_MOVED_FROM then names the folder that moved.
# An older folder that is not moved, because tasks already exist in the new
# place, is named in OLD_DIR_LEFT (the first one found).
storage_init() {
	local old
	DIR_MOVED_FROM=""
	OLD_DIR_LEFT=""
	PMB_HOME=${PMB_HOME:-$HOME/.pmb}
	TASK_DIR=${PMB_TASK_DIR:-${TASKMAN_DIR:-}}
	if [[ -z $TASK_DIR ]]; then
		TASK_DIR=$PMB_HOME/task
		for old in "$HOME/.pmb-task" "$HOME/.taskman"; do
			[[ -d $old && ! -L $old ]] || continue
			if [[ -n $DIR_MOVED_FROM || -e $TASK_DIR || -L $TASK_DIR ]]; then
				[[ -n $OLD_DIR_LEFT ]] || OLD_DIR_LEFT=$old
			elif mkdir -p "$PMB_HOME" 2>/dev/null && mv "$old" "$TASK_DIR" 2>/dev/null; then
				DIR_MOVED_FROM=$old
			else
				TASK_DIR=$old # could not move it: keep using it where it is
				break
			fi
		done
	fi
	COUNTER_FILE="$TASK_DIR/.counter"
	HISTORY_FILE="$TASK_DIR/.history"
	USERS_FILE="$TASK_DIR/users"

	mkdir -p "$TASK_DIR" || return 1
	[[ -f "$COUNTER_FILE" ]] || echo 0 > "$COUNTER_FILE"
	migrate_old_tasks
}
