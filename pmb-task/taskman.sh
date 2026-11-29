#!/usr/bin/env bash

# Plan My Bash: an interactive task manager in plain Bash.
# Tasks live as plain text files in ~/.taskman (override with TASKMAN_DIR).

STATUSES=("Open" "In progress" "Complete" "Cancelled" "Archived")
PRIORITIES=("Low" "Medium" "High")

# View settings for the task list
FILTER_STATUS="default"   # default (hide Archived) | all | one of STATUSES
FILTER_PRIORITY=""        # empty (any) | one of PRIORITIES
SORT_KEY="id"             # id | priority | status | deadline

# ---------- Colors ----------
# Design manual:
#   Red = Urgent, Yellow = Important, Green = Good/Approved,
#   Grey = Expired/Disabled, Blue = Information, Purple = Descriptive text
# Colors are only used on a terminal, and never when NO_COLOR is set.

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
	C_RED=$'\e[31m'
	C_YELLOW=$'\e[33m'
	C_GREEN=$'\e[32m'
	C_GREY=$'\e[90m'
	C_BLUE=$'\e[94m'
	C_PURPLE=$'\e[35m'
	C_RESET=$'\e[0m'
else
	C_RED="" C_YELLOW="" C_GREEN="" C_GREY="" C_BLUE="" C_PURPLE="" C_RESET=""
fi

# paint COLOR TEXT
paint() {
	printf '%s%s%s' "$1" "$2" "${1:+$C_RESET}"
}

paintln() {
	paint "$1" "$2"
	echo
}

status_color() {
	case $1 in
		"In progress")       printf '%s' "$C_BLUE" ;;
		Complete)            printf '%s' "$C_GREEN" ;;
		Cancelled | Archived) printf '%s' "$C_GREY" ;;
	esac
}

# priority_color PRIORITY STATUS: finished and disabled tasks don't shout
priority_color() {
	case $2 in
		Complete) return ;;
		Cancelled | Archived) printf '%s' "$C_GREY"; return ;;
	esac
	case $1 in
		High)   printf '%s' "$C_RED" ;;
		Medium) printf '%s' "$C_YELLOW" ;;
	esac
}

# ---------- Text helpers ----------

# Strip leading and trailing whitespace
trim() {
	local s="$1"
	s="${s#"${s%%[![:space:]]*}"}"
	s="${s%"${s##*[![:space:]]}"}"
	printf '%s' "$s"
}

# Repeat a character N times: repeat_char "=" 10
repeat_char() {
	local out="" i
	for ((i = 0; i < $2; i++)); do out+="$1"; done
	printf '%s' "$out"
}

# Shorten text to a maximum width, ending with "..." when cut
truncate() {
	local s="$1" w="$2"
	if ((${#s} > w)); then
		printf '%s...' "${s:0:w-3}"
	else
		printf '%s' "$s"
	fi
}

# cell TEXT WIDTH [COLOR]: text padded to WIDTH characters (so å/æ/ø align),
# colored AFTER padding so escape codes never disturb the layout
cell() {
	local pad=$(($2 - ${#1}))
	((pad < 0)) && pad=0
	printf '%s%s%*s%s' "$3" "$1" "$pad" "" "${3:+$C_RESET}"
}

# border WIDTH...: +----+------+
border() {
	local w out="+"
	for w in "$@"; do
		out+="$(repeat_char - $((w + 2)))+"
	done
	printf '%s' "$out"
}

# select_option PROMPT DEFAULT_INDEX OPTION...
# Sets SELECTED. Returns 1 if cancelled (Enter without a default).
select_option() {
	local prompt="$1" default="$2" i choice hint=""
	shift 2
	local opts=("$@")

	paintln "$C_BLUE" "$prompt"
	for i in "${!opts[@]}"; do
		printf '  %d) %s\n' $((i + 1)) "${opts[i]}"
	done
	((default > 0)) && hint=" (Enter = $default)"

	while true; do
		read -rp "Choose [1-${#opts[@]}]$hint: " choice || return 1
		choice=$(trim "$choice")
		if [[ -z $choice ]]; then
			((default > 0)) || return 1
			choice=$default
		fi
		if [[ $choice =~ ^[0-9]+$ ]] && ((choice >= 1 && choice <= ${#opts[@]})); then
			SELECTED="${opts[choice - 1]}"
			return 0
		fi
		paintln "$C_YELLOW" "Invalid choice."
	done
}

# ---------- Dates ----------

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

# deadline_info DEADLINE STATUS: sets DL_COLOR and DL_NOTE
#   overdue / due today = red, due within 3 days = yellow,
#   cancelled or archived = grey, complete = no highlighting
deadline_info() {
	DL_COLOR=""
	DL_NOTE=""
	local deadline="$1" status="$2" diff
	[[ -z $deadline ]] && return
	case $status in
		Cancelled | Archived) DL_COLOR=$C_GREY; return ;;
		Complete) return ;;
	esac
	diff=$(($(date_to_days "$deadline") - TODAY_DAYS))
	if ((diff < 0)); then
		DL_COLOR=$C_RED
		DL_NOTE="overdue by $(fmt_days $((-diff)))"
	elif ((diff == 0)); then
		DL_COLOR=$C_RED
		DL_NOTE="due today"
	elif ((diff <= 3)); then
		DL_COLOR=$C_YELLOW
		DL_NOTE="due in $(fmt_days "$diff")"
	else
		DL_NOTE="in $(fmt_days "$diff")"
	fi
}

# read_deadline PROMPT: sets DEADLINE_INPUT to a valid date, "-" or "" (blank).
# Asks again on invalid input.
read_deadline() {
	local input
	while true; do
		read -rp "$1" input || { DEADLINE_INPUT=""; return; }
		input=$(trim "$input")
		if [[ -z $input || $input == "-" ]] || valid_date "$input"; then
			DEADLINE_INPUT=$input
			return
		fi
		paintln "$C_YELLOW" "Invalid date. Use YYYY-MM-DD, for example 2026-12-20."
	done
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
update_task() {
	local file="$1" key="$2" value="$3" body
	load_task "$file"
	body=$(task_body "$file")
	case $key in
		status)   T_STATUS=$value ;;
		priority) T_PRIORITY=$value ;;
		deadline) T_DEADLINE=$value ;;
	esac
	write_task "$file" "$T_NAME" "$T_STATUS" "$T_PRIORITY" "$T_CREATED" "$T_DEADLINE" "$body"
}

# Convert tasks from the old format ("TASK00001 - name.txt", body only)
migrate_old_tasks() {
	local f base id name created body new count=0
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
			count=$((count + 1))
		fi
	done
	((count > 0)) && paintln "$C_BLUE" "Migrated $count task(s) to the new format."
}

# ---------- Features ----------

create_task() {
	local task_name task_description task_id priority deadline created

	read -rp "Task name: " task_name || return
	task_name=$(trim "$task_name")
	if [[ -z "$task_name" ]]; then
		paintln "$C_YELLOW" "Task name cannot be empty."
		return
	fi

	read -rp "Task description: " task_description || return

	select_option "Priority" 2 "${PRIORITIES[@]}"
	priority=$SELECTED

	read_deadline "Deadline YYYY-MM-DD (Enter for none): "
	deadline=$DEADLINE_INPUT
	[[ $deadline == "-" ]] && deadline=""

	task_id=$(generate_task_id)
	created=$(date '+%Y-%m-%d %H:%M:%S')
	write_task "$TASK_DIR/$task_id.txt" "$task_name" "Open" "$priority" "$created" "$deadline" "$task_description"

	paintln "$C_GREEN" "Created $task_id - $task_name"
}

# field LABEL VALUE [COLOR]
field() {
	printf '%s%-13s%s%s%s%s\n' "$C_BLUE" "$1" "$C_RESET" "$3" "$2" "${3:+$C_RESET}"
}

show_task() {
	local file="$1" line deadline_text
	load_task "$file"
	refresh_today
	deadline_info "$T_DEADLINE" "$T_STATUS"

	deadline_text=${T_DEADLINE:-none}
	[[ -n $DL_NOTE ]] && deadline_text+=" ($DL_NOTE)"

	echo
	field "ID:" "$T_ID"
	field "Name:" "$T_NAME"
	field "Status:" "$T_STATUS" "$(status_color "$T_STATUS")"
	field "Priority:" "$T_PRIORITY" "$(priority_color "$T_PRIORITY" "$T_STATUS")"
	field "Created:" "${T_CREATED:-unknown}"
	field "Deadline:" "$deadline_text" "$DL_COLOR"
	paintln "$C_BLUE" "Description:"
	task_body "$file" | while IFS= read -r line; do
		printf '  %s\n' "$(paint "$C_PURPLE" "$line")"
	done
	echo
}

change_state() {
	local file="$1" i current=1
	load_task "$file"
	for i in "${!STATUSES[@]}"; do
		[[ ${STATUSES[i]} == "$T_STATUS" ]] && current=$((i + 1))
	done
	if select_option "New state" "$current" "${STATUSES[@]}"; then
		update_task "$file" status "$SELECTED"
		paintln "$C_GREEN" "State changed to $SELECTED."
	fi
}

change_priority() {
	local file="$1" i current=2
	load_task "$file"
	for i in "${!PRIORITIES[@]}"; do
		[[ ${PRIORITIES[i]} == "$T_PRIORITY" ]] && current=$((i + 1))
	done
	if select_option "New priority" "$current" "${PRIORITIES[@]}"; then
		update_task "$file" priority "$SELECTED"
		paintln "$C_GREEN" "Priority changed to $SELECTED."
	fi
}

change_deadline() {
	local file="$1"
	read_deadline "New deadline (YYYY-MM-DD, '-' to remove, Enter to cancel): "
	case $DEADLINE_INPUT in
		"") return ;;
		"-")
			update_task "$file" deadline ""
			paintln "$C_GREEN" "Deadline removed."
			;;
		*)
			update_task "$file" deadline "$DEADLINE_INPUT"
			paintln "$C_GREEN" "Deadline set to $DEADLINE_INPUT."
			;;
	esac
}

# Usage: open_task TASK00001
open_task() {
	local id="$1" file="$TASK_DIR/$1.txt" action

	if [[ ! -f "$file" ]]; then
		paintln "$C_YELLOW" "Task $id not found."
		return
	fi

	while true; do
		show_task "$file"
		read -rp "$(paint "$C_BLUE" "[s] State  [p] Priority  [d] Deadline  [Enter] Back: ")" action || return
		case $action in
			"")        return ;;
			s | S)     change_state "$file" ;;
			p | P)     change_priority "$file" ;;
			d | D)     change_deadline "$file" ;;
			*)         paintln "$C_YELLOW" "Invalid option." ;;
		esac
	done
}

# ---------- Task list ----------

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

task_visible() {
	local status="$1" priority="$2"
	case $FILTER_STATUS in
		default) [[ $status != "Archived" ]] || return 1 ;;
		all) ;;
		*) [[ $status == "$FILTER_STATUS" ]] || return 1 ;;
	esac
	[[ -z $FILTER_PRIORITY || $priority == "$FILTER_PRIORITY" ]]
}

priority_rank() {
	case $1 in High) echo 0 ;; Medium) echo 1 ;; *) echo 2 ;; esac
}

status_rank() {
	case $1 in
		Open) echo 0 ;; "In progress") echo 1 ;; Complete) echo 2 ;;
		Cancelled) echo 3 ;; *) echo 4 ;;
	esac
}

# Apply filter and sort. VIEW holds indexes into the R_* arrays, in display order.
build_view() {
	local i key lines=()
	VIEW=()
	for i in "${!R_ID[@]}"; do
		task_visible "${R_STATUS[i]}" "${R_PRIO[i]}" || continue
		case $SORT_KEY in
			priority) key=$(priority_rank "${R_PRIO[i]}") ;;
			status)   key=$(status_rank "${R_STATUS[i]}") ;;
			deadline) key=${R_DEADLINE[i]:-9999-99-99} ;;
			*)        key=0 ;;
		esac
		lines+=("$key|${R_ID[i]}|$i")
	done
	((${#lines[@]} > 0)) || return
	while IFS='|' read -r _ _ i; do
		VIEW+=("$i")
	done < <(printf '%s\n' "${lines[@]}" | LC_ALL=C sort)
}

filter_label() {
	local s p="any priority"
	case $FILTER_STATUS in
		default) s="all except Archived" ;;
		all)     s="all states" ;;
		*)       s=$FILTER_STATUS ;;
	esac
	[[ -n $FILTER_PRIORITY ]] && p="$FILTER_PRIORITY priority"
	printf '%s, %s' "$s" "$p"
}

print_table() {
	local total=${#R_ID[@]} shown=${#VIEW[@]} i idx

	paintln "$C_BLUE" "Showing $shown of $total tasks | Filter: $(filter_label) | Sort: $SORT_KEY"
	if ((shown == 0)); then
		echo "No tasks match the current filter."
		return
	fi

	# Column widths adapt to the terminal. Created is dropped on narrow terminals.
	local cols num_w id_w=9 status_w=11 prio_w=8 dl_w=10 created_w=10
	local name_w=4 name_cap show_created=0 fixed
	cols=$(tput cols 2>/dev/null)
	[[ $cols =~ ^[0-9]+$ ]] || cols=80
	num_w=${#shown}
	fixed=$((num_w + id_w + status_w + prio_w + dl_w + 3 * 6 + 1))
	if ((cols - fixed - created_w - 3 >= 20)); then
		show_created=1
		fixed=$((fixed + created_w + 3))
	fi
	name_cap=$((cols - fixed))
	((name_cap > 40)) && name_cap=40
	((name_cap < 10)) && name_cap=10
	for idx in "${VIEW[@]}"; do
		((${#R_NAME[idx]} > name_w)) && name_w=${#R_NAME[idx]}
	done
	((name_w > name_cap)) && name_w=$name_cap

	local widths=("$num_w" "$id_w" "$name_w" "$status_w" "$prio_w" "$dl_w")
	((show_created)) && widths+=("$created_w")
	local line hdr
	line=$(border "${widths[@]}")

	hdr="| $(cell '#' "$num_w" "$C_BLUE") | $(cell ID "$id_w" "$C_BLUE") | $(cell Name "$name_w" "$C_BLUE")"
	hdr+=" | $(cell Status "$status_w" "$C_BLUE") | $(cell Priority "$prio_w" "$C_BLUE") | $(cell Deadline "$dl_w" "$C_BLUE")"
	((show_created)) && hdr+=" | $(cell Created "$created_w" "$C_BLUE")"
	hdr+=" |"

	refresh_today
	echo "$line"
	echo "$hdr"
	echo "$line"

	local n=0 status base name_color row dl_text
	for idx in "${VIEW[@]}"; do
		n=$((n + 1))
		status=${R_STATUS[idx]}

		base=""
		case $status in Cancelled | Archived) base=$C_GREY ;; esac
		name_color=$base
		[[ $status == "Complete" ]] && name_color=$C_GREEN

		deadline_info "${R_DEADLINE[idx]}" "$status"
		dl_text=${R_DEADLINE[idx]:--}

		row="| $(cell "$n" "$num_w" "$base") | $(cell "${R_ID[idx]}" "$id_w" "$base")"
		row+=" | $(cell "$(truncate "${R_NAME[idx]}" "$name_w")" "$name_w" "$name_color")"
		row+=" | $(cell "$status" "$status_w" "$(status_color "$status")")"
		row+=" | $(cell "${R_PRIO[idx]}" "$prio_w" "$(priority_color "${R_PRIO[idx]}" "$status")")"
		row+=" | $(cell "$dl_text" "$dl_w" "${DL_COLOR:-$base}")"
		((show_created)) && row+=" | $(cell "${R_CREATED[idx]}" "$created_w" "$base")"
		row+=" |"
		echo "$row"
	done
	echo "$line"
	echo
}

choose_filter() {
	local status_opts=("Everything except Archived" "All states" "${STATUSES[@]}")
	local prio_opts=("Any priority" "${PRIORITIES[@]}")

	if select_option "Filter by state" 0 "${status_opts[@]}"; then
		case $SELECTED in
			"Everything except Archived") FILTER_STATUS="default" ;;
			"All states")                 FILTER_STATUS="all" ;;
			*)                            FILTER_STATUS=$SELECTED ;;
		esac
	fi
	if select_option "Filter by priority" 0 "${prio_opts[@]}"; then
		if [[ $SELECTED == "Any priority" ]]; then
			FILTER_PRIORITY=""
		else
			FILTER_PRIORITY=$SELECTED
		fi
	fi
}

choose_sort() {
	if select_option "Sort by" 0 "ID" "Priority" "State" "Deadline"; then
		case $SELECTED in
			ID)       SORT_KEY="id" ;;
			Priority) SORT_KEY="priority" ;;
			State)    SORT_KEY="status" ;;
			Deadline) SORT_KEY="deadline" ;;
		esac
	fi
}

# open_from_input INPUT: a row number ("3") or a full ID ("TASK00003")
open_from_input() {
	local sel="$1" id n
	if [[ $sel =~ ^[0-9]+$ ]]; then
		n=$((10#$sel))
		if ((n < 1 || n > ${#VIEW[@]})); then
			paintln "$C_YELLOW" "There is no row $sel in the list."
			return
		fi
		id=${R_ID[${VIEW[n - 1]}]}
	else
		sel=$(printf '%s' "$sel" | tr '[:lower:]' '[:upper:]')
		if [[ $sel =~ ^TASK[0-9]+$ ]]; then
			id=$(printf 'TASK%05d' $((10#${sel#TASK})))
		else
			paintln "$C_YELLOW" "Enter a row number or a task ID such as TASK00003."
			return
		fi
	fi
	open_task "$id"
}

see_tasks() {
	local files=("$TASK_DIR"/TASK*.txt)
	if [[ ! -e "${files[0]}" ]]; then
		paintln "$C_BLUE" "No tasks yet."
		return
	fi

	local sel
	while true; do
		load_rows
		build_view
		echo
		print_table
		read -rp "$(paint "$C_BLUE" "Row number or ID to open | [f] filter  [s] sort  [Enter] back: ")" sel || return
		sel=$(trim "$sel")
		case $sel in
			"")    return ;;
			f | F) choose_filter ;;
			s | S) choose_sort ;;
			*)     open_from_input "$sel" ;;
		esac
	done
}

main_menu() {
	local choice
	while true; do
		paintln "$C_BLUE" "|======================|"
		paintln "$C_BLUE" "|===  Plan My Bash  ===|"
		paintln "$C_BLUE" "|=========Task=========|"
		paintln "$C_BLUE" "|=== 1.  Create     ===|"
		paintln "$C_BLUE" "|=== 2.   List      ===|"
		paintln "$C_BLUE" "|=== 3.   Exit      ===|"
		paintln "$C_BLUE" "|======================|"
		read -rp "Choose an option [1-3]: " choice || { echo; echo "Goodbye!"; exit 0; }

		case $choice in
			1)
				create_task
				;;
			2)
				see_tasks
				;;
			3)
				echo "Goodbye!"
				exit 0
				;;
			*)
				paintln "$C_YELLOW" "Invalid option."
				;;
		esac
	done
}

# ---------- Setup ----------

TASK_DIR="${TASKMAN_DIR:-$HOME/.taskman}"
COUNTER_FILE="$TASK_DIR/.counter"

mkdir -p "$TASK_DIR"
[[ -f "$COUNTER_FILE" ]] || echo 0 > "$COUNTER_FILE"
migrate_old_tasks

main_menu
