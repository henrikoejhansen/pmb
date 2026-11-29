#!/usr/bin/env bash

# pmb-task (Plan my Bash - Task): an interactive task manager in plain Bash.
# Tasks live as plain text files in ~/.pmb/task (override with PMB_HOME or PMB_TASK_DIR).
# This file is the menu and every screen. Reading and writing tasks lives in
# lib/storage.sh.

# Find the real script, following symlinks (e.g. ~/bin/pmb-task), so lib/ is
# found next to it. Plain readlink, since macOS has no readlink -f.
SCRIPT_PATH=${BASH_SOURCE[0]}
while [[ -L $SCRIPT_PATH ]]; do
	SCRIPT_DIR=$(cd -P "$(dirname "$SCRIPT_PATH")" && pwd)
	SCRIPT_PATH=$(readlink "$SCRIPT_PATH")
	[[ $SCRIPT_PATH == /* ]] || SCRIPT_PATH=$SCRIPT_DIR/$SCRIPT_PATH
done
SCRIPT_DIR=$(cd -P "$(dirname "$SCRIPT_PATH")" && pwd)
# shellcheck source=lib/storage.sh
source "$SCRIPT_DIR/lib/storage.sh" || {
	echo "Cannot load $SCRIPT_DIR/lib/storage.sh" >&2
	exit 1
}

# View settings for the task list
FILTER_STATUS="default"   # default (hide Archived) | all | one of STATUSES
FILTER_PRIORITY=""        # empty (any) | one of PRIORITIES
FILTER_ASSIGNEE="any"     # any | mine | none | name (then FILTER_ASSIGNEE_NAME)
FILTER_ASSIGNEE_NAME=""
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
			SELECTED_INDEX=$((choice - 1))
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

# ask_yes_no PROMPT: true only for an answer starting with y (Enter means no)
ask_yes_no() {
	local answer
	read -rp "$(paint "$C_BLUE" "$1 [y/N]: ")" answer || return 1
	[[ $answer == [yY]* ]]
}

# name_of ID: a task's name, without touching the T_* of the caller
name_of() {
	[[ -f $TASK_DIR/$1.txt ]] || return 1
	(load_task "$TASK_DIR/$1.txt" && printf '%s' "$T_NAME")
}

# pick_assignee DEFAULT: choose a known user, nobody, or a new name. Enter keeps
# DEFAULT (an empty DEFAULT means Unassigned). Sets PICKED (empty = unassigned).
# A new name is remembered in the users file. Returns 1 at end of input.
pick_assignee() {
	local default="$1" i def_idx=0 name opts
	load_users
	opts=("${KNOWN_USERS[@]}" "Unassigned" "Someone new")
	for i in "${!KNOWN_USERS[@]}"; do
		[[ ${KNOWN_USERS[i]} == "$default" ]] && def_idx=$((i + 1))
	done
	# A default that is not in the list (e.g. an old name) goes in front of it
	if [[ -n $default ]] && ((def_idx == 0)); then
		opts=("$default" "${opts[@]}")
		KNOWN_USERS=("$default" "${KNOWN_USERS[@]}")
		def_idx=1
	fi
	((def_idx > 0)) || def_idx=$((${#KNOWN_USERS[@]} + 1))

	while true; do
		select_option "Assignee" "$def_idx" "${opts[@]}" || return 1
		if ((SELECTED_INDEX < ${#KNOWN_USERS[@]})); then
			PICKED=${KNOWN_USERS[SELECTED_INDEX]}
			return 0
		elif ((SELECTED_INDEX == ${#KNOWN_USERS[@]})); then
			PICKED=""
			return 0
		fi
		read -rp "Name: " name || return 1
		name=$(trim "$(one_line "${name//$'\t'/ }")")
		if [[ -z $name ]]; then
			paintln "$C_YELLOW" "Name cannot be empty."
			continue
		fi
		add_user "$name" || paintln "$C_YELLOW" "Could not save $name to the list of users."
		PICKED=$name
		return 0
	done
}

# create_task [PARENT_ID]: ask for a new task; with PARENT_ID it becomes a subtask
create_task() {
	local parent="${1:-}" parent_deadline="" task_name task_description priority deadline rc
	local default_assignee assignee

	default_assignee=$(current_user)
	if [[ -n $parent ]]; then
		load_task "$TASK_DIR/$parent.txt"
		if [[ $T_STATUS == "Complete" ]]; then
			paintln "$C_YELLOW" "$parent is Complete. Set it back to Open or In progress before adding subtasks."
			return
		fi
		parent_deadline=$T_DEADLINE
		default_assignee=$T_ASSIGNEE
		paintln "$C_BLUE" "New subtask of $parent - $T_NAME"
	fi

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

	pick_assignee "$default_assignee" || return
	assignee=$PICKED

	if [[ -z $parent ]]; then
		if ! add_task "$task_name" "$task_description" "$priority" "$deadline" "" "$assignee"; then
			paintln "$C_RED" "Could not save the task."
			return
		fi
		paintln "$C_GREEN" "Created $NEW_TASK_ID - $task_name"
		return
	fi

	add_subtask "$parent" "$task_name" "$task_description" "$priority" "$deadline" "$assignee"
	rc=$?
	case $rc in
		0) ;;
		2) paintln "$C_YELLOW" "Task $parent not found."; return ;;
		3) paintln "$C_YELLOW" "$parent is a subtask itself, and subtasks cannot have subtasks."; return ;;
		4) paintln "$C_YELLOW" "$parent is Complete. Set it back to Open or In progress before adding subtasks."; return ;;
		*) paintln "$C_RED" "Could not save the task."; return ;;
	esac
	paintln "$C_GREEN" "Created $NEW_TASK_ID - $task_name (subtask of $parent)"
	if deadline_after "$deadline" "$parent_deadline"; then
		paintln "$C_YELLOW" "Warning: the deadline is after the deadline of $parent ($parent_deadline)."
	fi
}

# field LABEL VALUE [COLOR]
field() {
	printf '%s%-13s%s%s%s%s\n' "$C_BLUE" "$1" "$C_RESET" "$3" "$2" "${3:+$C_RESET}"
}

show_task() {
	local file="$1" line deadline_text id parent pname i dl
	load_task "$file"
	id=$T_ID
	parent=$T_PARENT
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
	if [[ -n $T_ASSIGNEE ]]; then
		field "Assignee:" "$T_ASSIGNEE"
	else
		field "Assignee:" "unassigned" "$C_GREY"
	fi
	if [[ -n $parent ]]; then
		if pname=$(name_of "$parent"); then
			field "Parent:" "$parent - $pname"
		else
			field "Parent:" "$parent (not found)" "$C_GREY"
		fi
	fi
	paintln "$C_BLUE" "Description:"
	task_body "$file" | while IFS= read -r line; do
		printf '  %s\n' "$(paint "$C_PURPLE" "$line")"
	done
	echo

	[[ -z $parent ]] || return 0
	load_subtasks "$id"
	((${#SUB_IDS[@]} > 0)) || return 0
	if ((SUB_COUNTED > 0)); then
		paintln "$C_BLUE" "Subtasks: $SUB_DONE/$SUB_COUNTED complete"
	else
		paintln "$C_BLUE" "Subtasks:"
	fi
	for i in "${!SUB_IDS[@]}"; do
		deadline_info "${SUB_DEADLINES[i]}" "${SUB_STATUSES[i]}"
		dl=${SUB_DEADLINES[i]:+  $(paint "$DL_COLOR" "${SUB_DEADLINES[i]}")}
		printf '  %s  %s  %s%s\n' "${SUB_IDS[i]}" "$(cell "${SUB_STATUSES[i]}" 11 "$(status_color "${SUB_STATUSES[i]}")")" \
			"${SUB_NAMES[i]}" "$dl"
	done
	echo
}

# list_blockers: print the subtasks in BLOCKERS with their state
list_blockers() {
	local b
	for b in "${BLOCKERS[@]}"; do
		load_task "$TASK_DIR/$b.txt"
		printf '  %s  %s  %s\n' "$b" "$(cell "$T_STATUS" 11 "$(status_color "$T_STATUS")")" "$T_NAME"
	done
}

# choose_cascade ID NEW_STATE: when a parent is cancelled or archived, ask what
# happens to its subtasks. Sets CASCADE to the subtasks to change along with it
# (Cancelled: those still open; Archived: all not yet archived).
# Returns 1 if the person backs out, and then nothing should change.
choose_cascade() {
	local id="$1" new="$2" i verb noun
	CASCADE=()
	load_subtasks "$id"
	for i in "${!SUB_IDS[@]}"; do
		if [[ $new == "Cancelled" ]]; then
			is_open_status "${SUB_STATUSES[i]}" && CASCADE+=("${SUB_IDS[i]}")
		else
			[[ ${SUB_STATUSES[i]} != "Archived" ]] && CASCADE+=("${SUB_IDS[i]}")
		fi
	done
	((${#CASCADE[@]} > 0)) || return 0

	if [[ $new == "Cancelled" ]]; then verb="Cancel"; noun="open"; else verb="Archive"; noun="unarchived"; fi
	if ! select_option "$id has ${#CASCADE[@]} $noun subtask(s). What should happen to them?" 0 \
		"$verb them too" "Leave them as they are" "Don't change $id"; then
		return 1
	fi
	case $SELECTED in
		"$verb them too") ;;
		"Leave them as they are") CASCADE=() ;;
		*) return 1 ;;
	esac
}

change_state() {
	local file="$1" i current=1 id old new parent rc sub pname
	load_task "$file"
	id=$T_ID
	old=$T_STATUS
	parent=$T_PARENT
	for i in "${!STATUSES[@]}"; do
		[[ ${STATUSES[i]} == "$T_STATUS" ]] && current=$((i + 1))
	done
	select_option "New state" "$current" "${STATUSES[@]}" || return
	new=$SELECTED

	CASCADE=()
	if [[ -z $parent && $new != "$old" && ($new == "Cancelled" || $new == "Archived") ]]; then
		if ! choose_cascade "$id" "$new"; then
			paintln "$C_BLUE" "State not changed."
			return
		fi
	fi

	update_task "$file" status "$new"
	rc=$?
	if ((rc == 2)); then
		paintln "$C_YELLOW" "$id cannot be completed while these subtasks are still open:"
		list_blockers
		return
	elif ((rc != 0)); then
		paintln "$C_RED" "Could not save the change."
		return
	fi
	paintln "$C_GREEN" "State changed to $new."

	for sub in "${CASCADE[@]}"; do
		update_task "$TASK_DIR/$sub.txt" status "$new" && paintln "$C_GREEN" "$sub changed to $new."
	done

	# A subtask changed: keep the parent in step
	[[ -n $parent && -f $TASK_DIR/$parent.txt ]] || return
	pname=$(name_of "$parent")
	if is_open_status "$old" && ! is_open_status "$new"; then
		load_subtasks "$parent"
		load_task "$TASK_DIR/$parent.txt"
		if ((${#SUB_OPEN[@]} == 0)) && is_open_status "$T_STATUS"; then
			if ask_yes_no "All subtasks of $parent - $pname are finished. Complete $parent too?"; then
				update_task "$TASK_DIR/$parent.txt" status Complete && paintln "$C_GREEN" "$parent changed to Complete."
			fi
		fi
	elif ! is_open_status "$old" && is_open_status "$new"; then
		load_task "$TASK_DIR/$parent.txt"
		if [[ $T_STATUS == "Complete" ]]; then
			if ask_yes_no "$parent - $pname is Complete, but this subtask is open again. Set $parent back to In progress?"; then
				update_task "$TASK_DIR/$parent.txt" status "In progress" && paintln "$C_GREEN" "$parent changed to In progress."
			fi
		fi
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
			deadline_warnings "$file" "$DEADLINE_INPUT"
			;;
	esac
}

# change_assignee FILE: assign, reassign or unassign a task
change_assignee() {
	local file="$1"
	load_task "$file"
	pick_assignee "$T_ASSIGNEE" || return
	update_task "$file" assignee "$PICKED" || {
		paintln "$C_RED" "Could not save the change."
		return
	}
	if [[ -n $PICKED ]]; then
		paintln "$C_GREEN" "Assigned to $PICKED."
	else
		paintln "$C_GREEN" "Unassigned."
	fi
}

# deadline_warnings FILE DEADLINE: a subtask due after its parent is only a warning
deadline_warnings() {
	local file="$1" deadline="$2" id parent pdl i late=()
	load_task "$file"
	id=$T_ID
	parent=$T_PARENT
	if [[ -n $parent ]]; then
		[[ -f $TASK_DIR/$parent.txt ]] || return
		load_task "$TASK_DIR/$parent.txt"
		pdl=$T_DEADLINE
		if deadline_after "$deadline" "$pdl"; then
			paintln "$C_YELLOW" "Warning: the deadline is after the deadline of $parent ($pdl)."
		fi
		return
	fi
	load_subtasks "$id"
	for i in "${!SUB_IDS[@]}"; do
		is_open_status "${SUB_STATUSES[i]}" || continue
		deadline_after "${SUB_DEADLINES[i]}" "$deadline" && late+=("${SUB_IDS[i]} (${SUB_DEADLINES[i]})")
	done
	((${#late[@]} > 0)) || return
	paintln "$C_YELLOW" "Warning: these subtasks are due after the new deadline:"
	printf '  %s\n' "${late[@]}"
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

	local is_sub prompt
	while true; do
		show_task "$file"
		load_task "$file"
		is_sub=0
		[[ -n $T_PARENT ]] && is_sub=1
		prompt="[s] State  [p] Priority  [d] Deadline  [u] Assignee  "
		((is_sub)) || prompt+="[a] Add subtask  "
		prompt+="[h] History  [Enter] Back: "
		read -rp "$(paint "$C_BLUE" "$prompt")" action || return
		case $action in
			"")        return ;;
			s | S)     change_state "$file" ;;
			p | P)     change_priority "$file" ;;
			d | D)     change_deadline "$file" ;;
			h | H)     show_history "$id" ;;
			u | U)     change_assignee "$file" ;;
			a | A)
				if ((is_sub)); then
					paintln "$C_YELLOW" "Subtasks cannot have subtasks."
				else
					create_task "$id"
				fi
				;;
			*)         paintln "$C_YELLOW" "Invalid option." ;;
		esac
	done
}

# ---------- Task list ----------

# task_visible STATUS PRIORITY ASSIGNEE: does a task match the current filter?
task_visible() {
	local status="$1" priority="$2" assignee="$3"
	case $FILTER_STATUS in
		default) [[ $status != "Archived" ]] || return 1 ;;
		all) ;;
		*) [[ $status == "$FILTER_STATUS" ]] || return 1 ;;
	esac
	[[ -z $FILTER_PRIORITY || $priority == "$FILTER_PRIORITY" ]] || return 1
	case $FILTER_ASSIGNEE in
		mine) [[ -n $assignee && $assignee == "$ME" ]] ;;
		none) [[ -z $assignee ]] ;;
		name) [[ $assignee == "$FILTER_ASSIGNEE_NAME" ]] ;;
		*) return 0 ;;
	esac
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

# sort_line INDEX: "KEY|ID|INDEX" for sorting row INDEX by SORT_KEY, then by ID.
# Sorted with LC_ALL=C sort -f, so assignee names compare without regard to case.
sort_line() {
	local i=$1 key ymd num
	case $SORT_KEY in
		priority) key=$(priority_rank "${R_PRIO[i]}") ;;
		status)   key=$(status_rank "${R_STATUS[i]}") ;;
		deadline) key=${R_DEADLINE[i]:-9999-99-99} ;;
		assignee)
			# A to Z, unassigned last ("|" would break the line format)
			key=${R_ASSIGNEE[i]//|/ }
			[[ -n $key ]] || key=$'\xff'
			;;
		created)
			# Newest first: invert the date, and the ID within a day. Unknown dates last.
			ymd=${R_CREATED[i]//-/}
			num=${R_ID[i]#TASK}
			if [[ $ymd =~ ^[0-9]{8}$ && $num =~ ^[0-9]+$ ]]; then
				key=$(printf '%08d-%06d' $((99999999 - 10#$ymd)) $((999999 - 10#$num)))
			else
				key="z"
			fi
			;;
		*)        key=0 ;;
	esac
	printf '%s|%s|%s\n' "$key" "${R_ID[i]}" "$i"
}

# Apply filter and sort, keeping subtasks under their parent.
# VIEW holds indexes into the R_* arrays in display order, and VIEW_KIND says
# what each row is: top (a task without a parent), sub (a subtask) or context
# (a parent that does not match the filter, shown because a subtask does).
# P_DONE and P_COUNT hold each parent's progress, over all of its subtasks.
build_view() {
	local i j n p k show lines=() kid_lines
	local -a at=() pidx=() kids=() match=()
	VIEW=() VIEW_KIND=() P_DONE=() P_COUNT=()

	for i in "${!R_ID[@]}"; do
		[[ ${R_ID[i]} =~ ^TASK[0-9]+$ ]] && at[10#${R_ID[i]#TASK}]=$i
	done
	# A subtask whose parent is missing, or is itself a subtask, is shown as a top-level task
	for i in "${!R_ID[@]}"; do
		pidx[i]=-1
		p=${R_PARENT[i]}
		[[ $p =~ ^TASK[0-9]+$ ]] || continue
		j=${at[10#${p#TASK}]:-}
		[[ -n $j && $j != "$i" && -z ${R_PARENT[j]} ]] || continue
		pidx[i]=$j
		kids[j]+=" $i"
		case ${R_STATUS[i]} in
			Complete) P_DONE[j]=$((${P_DONE[j]:-0} + 1)); P_COUNT[j]=$((${P_COUNT[j]:-0} + 1)) ;;
			Open | "In progress") P_COUNT[j]=$((${P_COUNT[j]:-0} + 1)) ;;
		esac
	done
	for i in "${!R_ID[@]}"; do
		match[i]=0
		task_visible "${R_STATUS[i]}" "${R_PRIO[i]}" "${R_ASSIGNEE[i]}" && match[i]=1
	done

	for i in "${!R_ID[@]}"; do
		((pidx[i] < 0)) || continue
		show=${match[i]}
		for k in ${kids[i]:-}; do ((match[k])) && show=1; done
		((show)) && lines+=("$(sort_line "$i")")
	done
	((${#lines[@]} > 0)) || return

	while IFS='|' read -r _ _ i; do
		VIEW+=("$i")
		if ((match[i])); then VIEW_KIND+=("top"); else VIEW_KIND+=("context"); fi
		[[ -n ${kids[i]:-} ]] || continue
		kid_lines=()
		for k in ${kids[i]}; do
			((match[k])) && kid_lines+=("$(sort_line "$k")")
		done
		((${#kid_lines[@]} > 0)) || continue
		while IFS='|' read -r _ _ n; do
			VIEW+=("$n")
			VIEW_KIND+=("sub")
		done < <(printf '%s\n' "${kid_lines[@]}" | LC_ALL=C sort -f)
	done < <(printf '%s\n' "${lines[@]}" | LC_ALL=C sort -f)
}

# view_name ROW: the Name cell text for VIEW row ROW (0-based), cut to WIDTH.
# Subtasks are indented with "└ "; parents end with their progress, e.g. " (2/5)".
view_name() {
	local row=$1 width=$2 idx=${VIEW[$1]} prefix="" suffix="" avail
	[[ ${VIEW_KIND[row]} == "sub" ]] && prefix="└ "
	((${P_COUNT[idx]:-0} > 0)) && suffix=" (${P_DONE[idx]:-0}/${P_COUNT[idx]})"
	avail=$((width - ${#prefix} - ${#suffix}))
	if ((avail < 6)); then
		suffix=""
		avail=$((width - ${#prefix}))
	fi
	printf '%s%s%s' "$prefix" "$(truncate "${R_NAME[idx]}" "$avail")" "$suffix"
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
	# The assignee is only named when it narrows the list
	case $FILTER_ASSIGNEE in
		mine) printf ', mine' ;;
		none) printf ', unassigned' ;;
		name) printf ', assigned to %s' "$FILTER_ASSIGNEE_NAME" ;;
	esac
}

print_table() {
	local total=${#R_ID[@]} shown=0 rows=${#VIEW[@]} i idx kind full

	for kind in "${VIEW_KIND[@]}"; do
		[[ $kind == "context" ]] || shown=$((shown + 1))
	done
	paintln "$C_BLUE" "Showing $shown of $total tasks | Filter: $(filter_label) | Sort: $SORT_KEY"
	if ((shown == 0)); then
		echo "No tasks match the current filter."
		return
	fi

	# Column widths adapt to the terminal. On narrow terminals Created is dropped
	# first, then Assignee. Assignee is only shown once any task has one, so the
	# columns don't change from one filter to the next.
	local cols num_w id_w=9 status_w=11 prio_w=8 dl_w=10 created_w=10 asg_w=0
	local name_w=4 name_cap show_created=0 show_asg=0 fixed
	cols=$(tput cols 2>/dev/null)
	[[ $cols =~ ^[0-9]+$ ]] || cols=80
	num_w=${#rows}
	fixed=$((num_w + id_w + status_w + prio_w + dl_w + 3 * 6 + 1))
	local any_asg=0
	for idx in "${!R_ID[@]}"; do
		[[ -n ${R_ASSIGNEE[idx]} ]] && any_asg=1 && break
	done
	for idx in "${VIEW[@]}"; do
		((${#R_ASSIGNEE[idx]} > asg_w)) && asg_w=${#R_ASSIGNEE[idx]}
	done
	if ((any_asg)); then
		((asg_w < 8)) && asg_w=8
		((asg_w > 14)) && asg_w=14
		if ((cols - fixed - asg_w - 3 >= 20)); then
			show_asg=1
			fixed=$((fixed + asg_w + 3))
		fi
	fi
	if ((cols - fixed - created_w - 3 >= 20)); then
		show_created=1
		fixed=$((fixed + created_w + 3))
	fi
	name_cap=$((cols - fixed))
	((name_cap > 40)) && name_cap=40
	((name_cap < 10)) && name_cap=10
	for i in "${!VIEW[@]}"; do
		full=$(view_name "$i" 9999)
		((${#full} > name_w)) && name_w=${#full}
	done
	((name_w > name_cap)) && name_w=$name_cap

	local widths=("$num_w" "$id_w" "$name_w" "$status_w" "$prio_w" "$dl_w")
	((show_asg)) && widths+=("$asg_w")
	((show_created)) && widths+=("$created_w")
	local line hdr
	line=$(border "${widths[@]}")

	hdr="| $(cell '#' "$num_w" "$C_BLUE") | $(cell ID "$id_w" "$C_BLUE") | $(cell Name "$name_w" "$C_BLUE")"
	hdr+=" | $(cell Status "$status_w" "$C_BLUE") | $(cell Priority "$prio_w" "$C_BLUE") | $(cell Deadline "$dl_w" "$C_BLUE")"
	((show_asg)) && hdr+=" | $(cell Assignee "$asg_w" "$C_BLUE")"
	((show_created)) && hdr+=" | $(cell Created "$created_w" "$C_BLUE")"
	hdr+=" |"

	refresh_today
	echo "$line"
	echo "$hdr"
	echo "$line"

	local n=0 status base name_color row dl_text st_color pr_color
	for i in "${!VIEW[@]}"; do
		idx=${VIEW[i]}
		n=$((n + 1))
		status=${R_STATUS[idx]}

		base=""
		case $status in Cancelled | Archived) base=$C_GREY ;; esac
		name_color=$base
		[[ $status == "Complete" ]] && name_color=$C_GREEN

		deadline_info "${R_DEADLINE[idx]}" "$status"
		dl_text=${R_DEADLINE[idx]:--}
		st_color=$(status_color "$status")
		pr_color=$(priority_color "${R_PRIO[idx]}" "$status")

		# A parent shown only as context is grey all the way through
		if [[ ${VIEW_KIND[i]} == "context" ]]; then
			base=$C_GREY name_color=$C_GREY st_color=$C_GREY pr_color=$C_GREY DL_COLOR=$C_GREY
		fi

		row="| $(cell "$n" "$num_w" "$base") | $(cell "${R_ID[idx]}" "$id_w" "$base")"
		row+=" | $(cell "$(view_name "$i" "$name_w")" "$name_w" "$name_color")"
		row+=" | $(cell "$status" "$status_w" "$st_color")"
		row+=" | $(cell "${R_PRIO[idx]}" "$prio_w" "$pr_color")"
		row+=" | $(cell "$dl_text" "$dl_w" "${DL_COLOR:-$base}")"
		((show_asg)) && row+=" | $(cell "$(truncate "${R_ASSIGNEE[idx]:--}" "$asg_w")" "$asg_w" "$base")"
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

	# Other people: the users file plus anyone tasks are assigned to
	local others=() seen=$'\n'"$ME"$'\n' name
	load_users
	for name in "${KNOWN_USERS[@]}" "${R_ASSIGNEE[@]}"; do
		[[ -n $name && $seen != *$'\n'"$name"$'\n'* ]] || continue
		others+=("$name")
		seen+="$name"$'\n'
	done
	if select_option "Filter by assignee" 0 "Anyone" "Mine ($ME)" "Unassigned" "${others[@]}"; then
		case $SELECTED_INDEX in
			0) FILTER_ASSIGNEE="any" ;;
			1) FILTER_ASSIGNEE="mine" ;;
			2) FILTER_ASSIGNEE="none" ;;
			*) FILTER_ASSIGNEE="name"; FILTER_ASSIGNEE_NAME=${others[SELECTED_INDEX - 3]} ;;
		esac
	fi
}

choose_sort() {
	if select_option "Sort by" 0 "ID" "Priority" "State" "Deadline" "Assignee" "Created (newest first)"; then
		case $SELECTED_INDEX in
			0) SORT_KEY="id" ;;
			1) SORT_KEY="priority" ;;
			2) SORT_KEY="status" ;;
			3) SORT_KEY="deadline" ;;
			4) SORT_KEY="assignee" ;;
			5) SORT_KEY="created" ;;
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
ME=$(current_user)
[[ -n $DIR_MOVED_FROM ]] && paintln "$C_BLUE" "Moved your tasks from $DIR_MOVED_FROM to $TASK_DIR (Plan my Bash keeps all its data in $PMB_HOME)."
[[ -n $OLD_DIR_LEFT ]] && paintln "$C_YELLOW" "Note: $OLD_DIR_LEFT still exists but is not used. Tasks are read from $TASK_DIR."
((MIGRATED_COUNT > 0)) && paintln "$C_BLUE" "Migrated $MIGRATED_COUNT task(s) to the new format."

main_menu
