#!/usr/bin/env bash

# lib/storage.sh: storage and rules for Plan My Bash.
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
# One file per task: ~/.taskman/TASK00001.txt
#
#   name: Clean the living room
#   status: Open
#   priority: Medium
#   created: 2026-11-29 14:05:00
#   deadline: 2026-12-20
#
#   Free-form description below the blank line.
#
# Event log: ~/.taskman/.history, append-only, one event per line, tab-separated:
#
#   TIMESTAMP  TASK_ID  EVENT  OLD  NEW
#   2026-11-29 14:05:12  TASK00003  status  Open  In progress
#
# EVENT is created (NEW = the name), status, priority or deadline. A new task
# logs created plus its starting priority and deadline (OLD empty); its starting
# status is always Open and is not logged. Tasks that pre-date the log have no
# events, and migration does not invent any.

generate_task_id() {
	local id
	id=$(cat "$COUNTER_FILE" 2>/dev/null || echo 0)
	id=$((id + 1))
	echo "$id" > "$COUNTER_FILE"
	printf 'TASK%05d' "$id"
}

# write_task FILE NAME STATUS PRIORITY CREATED DEADLINE BODY
write_task() {
	{
		printf 'name: %s\n' "$2"
		printf 'status: %s\n' "$3"
		printf 'priority: %s\n' "$4"
		printf 'created: %s\n' "$5"
		printf 'deadline:%s\n' "${6:+ $6}"
		printf '\n%s\n' "$7"
	} > "$1.tmp" && mv "$1.tmp" "$1"
}

# load_task FILE: reads the header into T_ID, T_NAME, T_STATUS, ...
load_task() {
	local file="$1" line key val
	T_ID=${file##*/}
	T_ID=${T_ID%.txt}
	T_NAME=""
	T_STATUS="Open"
	T_PRIORITY="Medium"
	T_CREATED=""
	T_DEADLINE=""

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
		esac
	done < "$file"
}

# task_body FILE: everything below the header
task_body() {
	sed '1,/^$/d' "$1"
}

# update_task FILE KEY VALUE (key: status | priority | deadline)
# Writes the change and logs it. Setting the value a task already has does nothing.
update_task() {
	local file="$1" key="$2" value="$3" body old=""
	load_task "$file"
	body=$(task_body "$file")
	case $key in
		status)   old=$T_STATUS;   T_STATUS=$value ;;
		priority) old=$T_PRIORITY; T_PRIORITY=$value ;;
		deadline) old=$T_DEADLINE; T_DEADLINE=$value ;;
	esac
	[[ $old == "$value" ]] && return 0
	write_task "$file" "$T_NAME" "$T_STATUS" "$T_PRIORITY" "$T_CREATED" "$T_DEADLINE" "$body" || return 1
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

# add_task NAME DESCRIPTION PRIORITY DEADLINE: create a task and log it.
# Sets NEW_TASK_ID. The state is always Open.
add_task() {
	local name="$1" description="$2" priority="$3" deadline="$4" created
	NEW_TASK_ID=$(generate_task_id)
	created=$(date '+%Y-%m-%d %H:%M:%S')
	write_task "$TASK_DIR/$NEW_TASK_ID.txt" "$name" "Open" "$priority" "$created" "$deadline" "$description" || return 1
	log_event "$NEW_TASK_ID" created "" "$name" "$created"
	log_event "$NEW_TASK_ID" priority "" "$priority" "$created"
	if [[ -n $deadline ]]; then
		log_event "$NEW_TASK_ID" deadline "" "$deadline" "$created"
	fi
	return 0
}

# storage_init: set the paths, make sure the directory and counter exist, and
# migrate old-format tasks (MIGRATED_COUNT says how many). Prints nothing.
storage_init() {
	TASK_DIR="${TASKMAN_DIR:-$HOME/.taskman}"
	COUNTER_FILE="$TASK_DIR/.counter"
	HISTORY_FILE="$TASK_DIR/.history"

	mkdir -p "$TASK_DIR" || return 1
	[[ -f "$COUNTER_FILE" ]] || echo 0 > "$COUNTER_FILE"
	migrate_old_tasks
}
