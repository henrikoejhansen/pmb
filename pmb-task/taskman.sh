#!/usr/bin/env bash

# Plan My Bash: an interactive task manager in plain Bash.
# Tasks live as plain text files in ~/.taskman (override with TASKMAN_DIR).
# This file is the menu and every screen. Reading and writing tasks lives in
# lib/storage.sh.

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=lib/storage.sh
source "$SCRIPT_DIR/lib/storage.sh" || {
	echo "Cannot load $SCRIPT_DIR/lib/storage.sh" >&2
	exit 1
}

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

# ---------- Deadlines ----------

# deadline_info DEADLINE STATUS: sets DL_COLOR and DL_NOTE from the library's rule
#   overdue / due today = red, due within 3 days = yellow,
#   cancelled or archived = grey, complete = no highlighting
deadline_info() {
	DL_COLOR=""
	DL_NOTE=""
	deadline_level "$1" "$2"
	case $DL_LEVEL in
		inactive) DL_COLOR=$C_GREY ;;
		overdue)
			DL_COLOR=$C_RED
			DL_NOTE="overdue by $(fmt_days $((-DL_DIFF)))"
			;;
		today)
			DL_COLOR=$C_RED
			DL_NOTE="due today"
			;;
		soon)
			DL_COLOR=$C_YELLOW
			DL_NOTE="due in $(fmt_days "$DL_DIFF")"
			;;
		later) DL_NOTE="in $(fmt_days "$DL_DIFF")" ;;
	esac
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

# ---------- Features ----------

create_task() {
	local task_name task_description priority deadline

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

	if ! add_task "$task_name" "$task_description" "$priority" "$deadline"; then
		paintln "$C_RED" "Could not save the task."
		return
	fi

	paintln "$C_GREEN" "Created $NEW_TASK_ID - $task_name"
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

# show_history TASK_ID: the task's timeline from the event log
show_history() {
	local id="$1" events line text
	events=$(task_history "$id")
	echo
	paintln "$C_BLUE" "History:"
	if [[ -z $events ]]; then
		echo "  No history recorded (the task was created before the event log existed)."
		echo
		return
	fi
	while IFS= read -r line; do
		parse_event "$line"
		if [[ $EV_EVENT == "created" ]]; then
			text="Created: $EV_NEW"
		elif [[ -z $EV_OLD ]]; then
			text="$EV_EVENT set to $EV_NEW"
		elif [[ -z $EV_NEW ]]; then
			text="$EV_EVENT removed (was $EV_OLD)"
		else
			text="$EV_EVENT: $EV_OLD -> $EV_NEW"
		fi
		printf '  %s  %s\n' "$(paint "$C_BLUE" "$EV_TS")" "$text"
	done <<< "$events"
	echo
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
		read -rp "$(paint "$C_BLUE" "[s] State  [p] Priority  [d] Deadline  [h] History  [Enter] Back: ")" action || return
		case $action in
			"")        return ;;
			s | S)     change_state "$file" ;;
			p | P)     change_priority "$file" ;;
			d | D)     change_deadline "$file" ;;
			h | H)     show_history "$id" ;;
			*)         paintln "$C_YELLOW" "Invalid option." ;;
		esac
	done
}

# ---------- Task list ----------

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

storage_init || {
	echo "Cannot use the task directory." >&2
	exit 1
}
((MIGRATED_COUNT > 0)) && paintln "$C_BLUE" "Migrated $MIGRATED_COUNT task(s) to the new format."

main_menu
