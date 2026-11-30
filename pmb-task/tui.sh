#!/usr/bin/env bash

# pmb-task's full screen (pmb-task v3).
#
# Opened from the pmb home screen, it runs inside pmb's full screen. Started on
# its own (pmb task, or bash tui.sh) it switches the full screen on and off
# itself. Everything pmb-task can do is here: the list with filter and sort,
# a task's details and history, creating tasks and subtasks, and changing
# state, priority, deadline and assignee, with the same rules as the line menu.
#
# Storage and rules come from lib/storage.sh, the list logic from lib/view.sh
# (both shared with pmb-task.sh), and drawing and dialogs from pmb-tui's
# lib/screen.sh.

SCRIPT_PATH=${BASH_SOURCE[0]}
while [[ -L $SCRIPT_PATH ]]; do
	SCRIPT_DIR=$(cd -P "$(dirname "$SCRIPT_PATH")" && pwd)
	SCRIPT_PATH=$(readlink "$SCRIPT_PATH")
	[[ $SCRIPT_PATH == /* ]] || SCRIPT_PATH=$SCRIPT_DIR/$SCRIPT_PATH
done
SCRIPT_DIR=$(cd -P "$(dirname "$SCRIPT_PATH")" && pwd)
TUI_LIB=${PMB_TUI_LIB:-$(dirname "$SCRIPT_DIR")/pmb-tui/lib}

for lib in "$SCRIPT_DIR/lib/storage.sh" "$SCRIPT_DIR/lib/view.sh" "$TUI_LIB/screen.sh"; do
	# shellcheck source=/dev/null
	source "$lib" || {
		echo "Cannot load $lib" >&2
		exit 1
	}
done

# Screen state
VIEW_MODE="list"   # list | detail
SEL=0              # selected row of VIEW (list)
TOP=0              # first row of VIEW shown (list)
DETAIL_ID=""       # the task shown (detail)
DETAIL_TOP=0       # first line shown (detail)
MESSAGE=""
MESSAGE_COLOR=""
MIN_TASK_COLS=64
MIN_TASK_ROWS=16

# say COLOR TEXT: put TEXT on the message line
say() {
	MESSAGE_COLOR=$1
	MESSAGE=$2
}

# ---------- Data ----------

# reload [ID]: read every task again and rebuild the list, keeping the
# selection on ID (default: the task selected now) when it is still shown
reload() {
	local keep=${1:-} i
	[[ -n $keep ]] || keep=$(selected_id)
	load_rows
	build_view
	if [[ -n $keep ]]; then
		for i in "${!VIEW[@]}"; do
			if [[ ${R_ID[${VIEW[i]}]} == "$keep" ]]; then
				SEL=$i
				return
			fi
		done
	fi
	((SEL >= ${#VIEW[@]})) && SEL=$((${#VIEW[@]} - 1))
	((SEL < 0)) && SEL=0
	return 0
}

# selected_id: the task the actions apply to (the shown task in detail, the
# selected row in the list); nothing when the list is empty
selected_id() {
	if [[ $VIEW_MODE == detail && -n $DETAIL_ID ]]; then
		printf '%s' "$DETAIL_ID"
	elif ((${#VIEW[@]} > 0 && SEL < ${#VIEW[@]})); then
		printf '%s' "${R_ID[${VIEW[SEL]}]}"
	fi
}

# row_colors STATUS PRIORITY: ST_COLOR and PR_COLOR, without subshells
row_colors() {
	ST_COLOR="" PR_COLOR=""
	case $1 in
		"In progress") ST_COLOR=$C_BLUE ;;
		Complete) ST_COLOR=$C_GREEN ;;
		Cancelled | Archived) ST_COLOR=$C_GREY PR_COLOR=$C_GREY; return ;;
	esac
	[[ $1 == Complete ]] && return
	case $2 in
		High) PR_COLOR=$C_RED ;;
		Medium) PR_COLOR=$C_YELLOW ;;
	esac
}

# ---------- Drawing ----------

# frame_top TITLE: the first three lines of a screen, into LINES
frame_top() {
	local iw=$((COLS - 4)) title=$1 today pad
	today=$(date +%F)
	HR="+$(repeat_char - $((COLS - 2)))+"
	LINES_OUT=("$HR")
	if ((iw >= ${#title} + 1 + ${#today})); then
		printf -v pad '%*s' $((iw - ${#title} - ${#today})) ""
		LINES_OUT+=("| $C_BLUE$title$C_RESET$pad$today |")
	else
		fit_to pad "$title" "$iw"
		LINES_OUT+=("| $C_BLUE$pad$C_RESET |")
	fi
	LINES_OUT+=("$HR")
}

# frame_row TEXT [COLOR]: one framed line; TEXT is fitted to the width
frame_row() {
	local t
	fit_to t "$1" $((COLS - 4))
	LINES_OUT+=("| ${2:+$2}$t${2:+$C_RESET} |")
}

# frame_bottom KEYS: message line, keys, bottom border; then print it all
frame_bottom() {
	frame_row "$MESSAGE" "$MESSAGE_COLOR"
	LINES_OUT+=("$HR")
	frame_row "$1" "$C_BLUE"
	LINES_OUT+=("$HR")
	local IFS=$'\n'
	printf '%s' "${LINES_OUT[*]}"
}

too_small() {
	local i text=("Terminal too small for tasks." "Need ${MIN_TASK_COLS}x$MIN_TASK_ROWS, have ${COLS}x$ROWS." "Resize, or q to go back.") t
	for ((i = 0; i < ROWS; i++)); do
		((i > 0)) && printf '\n'
		fit_to t "${text[i]:-}" "$COLS"
		printf '%s' "$t"
	done
}

# render_list COLS ROWS: the task list screen, exactly ROWS lines of COLS
render_list() {
	COLS=$1 ROWS=$2
	if ((COLS < MIN_TASK_COLS || ROWS < MIN_TASK_ROWS)); then
		too_small
		return
	fi
	local iw=$((COLS - 4)) n=${#VIEW[@]} shown=0 kind i idx

	frame_top "Plan my Bash > Task"
	for kind in "${VIEW_KIND[@]}"; do [[ $kind == context ]] || shown=$((shown + 1)); done
	frame_row "Showing $shown of ${#R_ID[@]} tasks | Filter: $(filter_label) | Sort: $SORT_KEY" "$C_BLUE"

	# Columns: marker, ID, Name, Status, Priority, Deadline [, Assignee] [, Created]
	local id_w=9 st_w=11 pr_w=8 dl_w=10 asg_w=0 cr_w=10 name_w show_asg=0 show_cr=0 any_asg=0 fixed
	for idx in "${!R_ID[@]}"; do [[ -n ${R_ASSIGNEE[idx]} ]] && { any_asg=1; break; }; done
	for idx in "${VIEW[@]}"; do ((${#R_ASSIGNEE[idx]} > asg_w)) && asg_w=${#R_ASSIGNEE[idx]}; done
	fixed=$((2 + id_w + 2 + 2 + st_w + 2 + pr_w + 2 + dl_w))
	if ((any_asg)); then
		((asg_w < 8)) && asg_w=8
		((asg_w > 14)) && asg_w=14
		# Names come first: Assignee only when Name keeps 22 characters, Created
		# only when it keeps 30 (both are always in the details below the list)
		if ((iw - fixed - asg_w - 2 >= 22)); then show_asg=1; fixed=$((fixed + asg_w + 2)); fi
	fi
	if ((iw - fixed - cr_w - 2 >= 30)); then show_cr=1; fixed=$((fixed + cr_w + 2)); fi
	name_w=$((iw - fixed))

	local c1 c2 c3 c4 c5 c6 c7 hdr
	fit_to c1 ID "$id_w"; fit_to c2 Name "$name_w"; fit_to c3 Status "$st_w"
	fit_to c4 Priority "$pr_w"; fit_to c5 Deadline "$dl_w"
	hdr="  $c1  $c2  $c3  $c4  $c5"
	((show_asg)) && { fit_to c6 Assignee "$asg_w"; hdr+="  $c6"; }
	((show_cr)) && { fit_to c7 Created "$cr_w"; hdr+="  $c7"; }
	frame_row "$hdr" "$C_BLUE"

	# Rows, scrolled so the selection is visible
	local list_h=$((ROWS - 13)) r status base name_col dl_col plain colored mark
	((SEL < TOP)) && TOP=$SEL
	((SEL >= TOP + list_h)) && TOP=$((SEL - list_h + 1))
	((TOP > 0 && TOP > n - list_h)) && TOP=$((n - list_h))
	((TOP < 0)) && TOP=0
	refresh_today
	for ((r = 0; r < list_h; r++)); do
		i=$((TOP + r))
		if ((i >= n)); then
			if ((n == 0 && r == 1)); then
				if ((${#R_ID[@]} == 0)); then
					frame_row "  No tasks yet. Press n to create one."
				else
					frame_row "  No tasks match the filter. Press f to change it."
				fi
			else
				frame_row ""
			fi
			continue
		fi
		idx=${VIEW[i]}
		status=${R_STATUS[idx]}
		mark="  "
		((i == SEL)) && mark="> "
		fit_to c1 "${R_ID[idx]}" "$id_w"
		fit_to c2 "$(view_name "$i" "$name_w")" "$name_w"
		fit_to c3 "$status" "$st_w"
		fit_to c4 "${R_PRIO[idx]}" "$pr_w"
		fit_to c5 "${R_DEADLINE[idx]:--}" "$dl_w"
		plain="$mark$c1  $c2  $c3  $c4  $c5"
		((show_asg)) && { fit_to c6 "${R_ASSIGNEE[idx]:--}" "$asg_w"; plain+="  $c6"; }
		((show_cr)) && { fit_to c7 "${R_CREATED[idx]}" "$cr_w"; plain+="  $c7"; }
		fit_to plain "$plain" "$iw"

		if ((i == SEL)) && [[ -n $C_REVERSE ]]; then
			LINES_OUT+=("| $C_REVERSE$plain$C_RESET |")
			continue
		fi
		row_colors "$status" "${R_PRIO[idx]}"
		base=""
		case $status in Cancelled | Archived) base=$C_GREY ;; esac
		name_col=$base
		[[ $status == Complete ]] && name_col=$C_GREEN
		deadline_info "${R_DEADLINE[idx]}" "$status"
		dl_col=${DL_COLOR:-$base}
		if [[ ${VIEW_KIND[i]} == context ]]; then
			LINES_OUT+=("| ${C_GREY:+$C_GREY}$plain${C_GREY:+$C_RESET} |")
			continue
		fi
		colored="$mark$(paint "$base" "$c1")  $(paint "$name_col" "$c2")  $(paint "$ST_COLOR" "$c3")"
		colored+="  $(paint "$PR_COLOR" "$c4")  $(paint "$dl_col" "$c5")"
		((show_asg)) && colored+="  $(paint "$base" "$c6")"
		((show_cr)) && colored+="  $(paint "$base" "$c7")"
		# The row was fitted to the width as plain text; pad the colored one the same
		local used=$((2 + id_w + 2 + name_w + 2 + st_w + 2 + pr_w + 2 + dl_w))
		((show_asg)) && used=$((used + 2 + asg_w))
		((show_cr)) && used=$((used + 2 + cr_w))
		((used < iw)) && colored+=$(printf '%*s' $((iw - used)) "")
		LINES_OUT+=("| $colored |")
	done

	# Details of the selected task
	LINES_OUT+=("$HR")
	if ((n > 0)); then
		idx=${VIEW[SEL]}
		local line2 body
		frame_row "${R_ID[idx]} - ${R_NAME[idx]}" "$C_BLUE"
		deadline_info "${R_DEADLINE[idx]}" "${R_STATUS[idx]}"
		line2="Deadline: ${R_DEADLINE[idx]:-none}${DL_NOTE:+ ($DL_NOTE)}   Assignee: ${R_ASSIGNEE[idx]:-unassigned}"
		[[ -n ${R_PARENT[idx]} ]] && line2+="   Subtask of ${R_PARENT[idx]}"
		frame_row "$line2"
		body=$(task_body "$TASK_DIR/${R_ID[idx]}.txt")
		body=${body//$'\n'/ }
		frame_row "$body" "$C_PURPLE"
	else
		frame_row ""; frame_row ""; frame_row ""
	fi
	frame_bottom "j/k move  Enter open  n new  s state  f filter  o sort  ? all keys  q back"
}

# detail_lines ID: the detail screen's content, as parallel arrays DL_LABELS,
# DL_TEXTS and DL_COLORS (one entry per line)
detail_lines() {
	local id=$1 file="$TASK_DIR/$1.txt" line i pname dl
	DL_LABELS=() DL_TEXTS=() DL_COLORS=()
	dl_add() { DL_LABELS+=("$1"); DL_TEXTS+=("$2"); DL_COLORS+=("${3:-}"); }

	load_task "$file"
	local parent=$T_PARENT
	refresh_today
	deadline_info "$T_DEADLINE" "$T_STATUS"
	dl=${T_DEADLINE:-none}
	[[ -n $DL_NOTE ]] && dl+=" ($DL_NOTE)"
	row_colors "$T_STATUS" "$T_PRIORITY"
	dl_add "Name:" "$T_NAME"
	dl_add "Status:" "$T_STATUS" "$ST_COLOR"
	dl_add "Priority:" "$T_PRIORITY" "$PR_COLOR"
	dl_add "Created:" "${T_CREATED:-unknown}"
	dl_add "Deadline:" "$dl" "$DL_COLOR"
	if [[ -n $T_ASSIGNEE ]]; then dl_add "Assignee:" "$T_ASSIGNEE"; else dl_add "Assignee:" "unassigned" "$C_GREY"; fi
	[[ -n $T_PROJECT ]] && dl_add "Project:" "$T_PROJECT"
	if [[ -n $parent ]]; then
		if pname=$(name_of "$parent"); then dl_add "Parent:" "$parent - $pname"; else dl_add "Parent:" "$parent (not found)" "$C_GREY"; fi
	fi
	dl_add "" ""
	dl_add "Description:" ""
	while IFS= read -r line; do
		wrap "$line" $((COLS - 8))
		((${#WRAPPED[@]} > 0)) || WRAPPED=("")
		for line in "${WRAPPED[@]}"; do dl_add "" "  $line" "$C_PURPLE"; done
	done < <(task_body "$file")

	if [[ -z $parent ]]; then
		load_subtasks "$id"
		if ((${#SUB_IDS[@]} > 0)); then
			dl_add "" ""
			if ((SUB_COUNTED > 0)); then dl_add "Subtasks:" "$SUB_DONE/$SUB_COUNTED complete"; else dl_add "Subtasks:" ""; fi
			for i in "${!SUB_IDS[@]}"; do
				row_colors "${SUB_STATUSES[i]}" ""
				dl_add "" "  ${SUB_IDS[i]}  $(fit "${SUB_STATUSES[i]}" 11)  ${SUB_NAMES[i]}${SUB_DEADLINES[i]:+  (${SUB_DEADLINES[i]})}" "$ST_COLOR"
			done
		fi
	fi

	dl_add "" ""
	dl_add "History:" ""
	local events text
	events=$(task_history "$id")
	if [[ -z $events ]]; then
		dl_add "" "  No history recorded (the task was created before the event log existed)." "$C_GREY"
	else
		while IFS= read -r line; do
			parse_event "$line"
			if [[ $EV_EVENT == created ]]; then text="Created: $EV_NEW"
			elif [[ $EV_EVENT == description ]]; then text="description changed"
			elif [[ -z $EV_OLD ]]; then text="$EV_EVENT set to $EV_NEW"
			elif [[ -z $EV_NEW ]]; then text="$EV_EVENT removed (was $EV_OLD)"
			else text="$EV_EVENT: $EV_OLD -> $EV_NEW"; fi
			dl_add "" "  $EV_TS  $text"
		done <<< "$events"
	fi
}

# render_detail COLS ROWS: one task, its subtasks and its history
render_detail() {
	COLS=$1 ROWS=$2
	if ((COLS < MIN_TASK_COLS || ROWS < MIN_TASK_ROWS)); then
		too_small
		return
	fi
	local iw=$((COLS - 4)) body_h r i label text t
	frame_top "Plan my Bash > Task > $DETAIL_ID"
	if [[ ! -f $TASK_DIR/$DETAIL_ID.txt ]]; then
		VIEW_MODE=list
		render_list "$COLS" "$ROWS"
		return
	fi
	detail_lines "$DETAIL_ID"
	body_h=$((ROWS - 7))
	local total=${#DL_TEXTS[@]}
	((DETAIL_TOP > total - body_h)) && DETAIL_TOP=$((total - body_h))
	((DETAIL_TOP < 0)) && DETAIL_TOP=0
	for ((r = 0; r < body_h; r++)); do
		i=$((DETAIL_TOP + r))
		if ((r == body_h - 1 && i < total - 1)); then
			frame_row "  v more below (j)" "$C_BLUE"
			continue
		fi
		if ((i >= total)); then frame_row ""; continue; fi
		label=${DL_LABELS[i]} text=${DL_TEXTS[i]}
		if [[ -n $label ]]; then
			local lab
			fit_to lab "$label" 13
			fit_to t "$text" $((iw - 13))
			LINES_OUT+=("| $C_BLUE$lab$C_RESET$(paint "${DL_COLORS[i]}" "$t") |")
		else
			frame_row "$text" "${DL_COLORS[i]}"
		fi
	done
	frame_bottom "j/k scroll  e edit  s state  p priority  d deadline  ? all keys  q back"
}

render() {
	if [[ $VIEW_MODE == detail ]]; then
		render_detail "$TERM_COLS" "$TERM_ROWS"
	else
		render_list "$TERM_COLS" "$TERM_ROWS"
	fi
}

# draw: the whole screen from the top-left corner (also the dialogs' backdrop)
draw() {
	printf '\e[H'
	render
}
DIALOG_BACKDROP=draw

# ---------- Actions ----------

# ask_deadline TITLE PROMPT DEFAULT: a valid date, "" or "-" in DEADLINE_INPUT
ask_deadline() {
	local hint=""
	INPUT=$3
	while dialog_input "$1" "$2" "$INPUT" "$hint"; do
		INPUT=$(trim "$INPUT")
		if [[ -z $INPUT || $INPUT == "-" ]] || valid_date "$INPUT"; then
			DEADLINE_INPUT=$INPUT
			return 0
		fi
		hint="Invalid date. Use YYYY-MM-DD, for example 2026-12-20."
	done
	return 1
}

# pick_assignee_tui DEFAULT: like pmb-task.sh's pick_assignee, as a dialog.
# Sets PICKED (empty = unassigned). Returns 1 when cancelled.
pick_assignee_tui() {
	local default="$1" i def_idx=0 name opts hint=""
	load_users
	for i in "${!KNOWN_USERS[@]}"; do
		[[ ${KNOWN_USERS[i]} == "$default" ]] && def_idx=$((i + 1))
	done
	if [[ -n $default ]] && ((def_idx == 0)); then
		KNOWN_USERS=("$default" "${KNOWN_USERS[@]}")
		def_idx=1
	fi
	opts=("${KNOWN_USERS[@]}" "Unassigned" "Someone new")
	((def_idx > 0)) || def_idx=$((${#KNOWN_USERS[@]} + 1))

	dialog_choose "Assignee" "$def_idx" "${opts[@]}" || return 1
	if ((SELECTED_INDEX < ${#KNOWN_USERS[@]})); then
		PICKED=${KNOWN_USERS[SELECTED_INDEX]}
		return 0
	elif ((SELECTED_INDEX == ${#KNOWN_USERS[@]})); then
		PICKED=""
		return 0
	fi
	INPUT=""
	while dialog_input "Someone new" "Name" "$INPUT" "$hint"; do
		name=$(trim "$(one_line "${INPUT//$'\t'/ }")")
		if [[ -n $name ]]; then
			add_user "$name" || say "$C_YELLOW" "Could not save $name to the list of users."
			PICKED=$name
			return 0
		fi
		hint="Name cannot be empty."
	done
	return 1
}

# act_create [PARENT_ID]: a new task, or a subtask of PARENT_ID
act_create() {
	local parent=${1:-} parent_deadline="" title="New task" default_assignee name desc prio deadline rc
	default_assignee=$(current_user)
	if [[ -n $parent ]]; then
		load_task "$TASK_DIR/$parent.txt"
		if [[ -n $T_PARENT ]]; then
			say "$C_YELLOW" "$parent is a subtask itself, and subtasks cannot have subtasks."
			return
		fi
		if [[ $T_STATUS == Complete ]]; then
			say "$C_YELLOW" "$parent is Complete. Set it back to Open or In progress before adding subtasks."
			return
		fi
		parent_deadline=$T_DEADLINE
		default_assignee=$T_ASSIGNEE
		title="New subtask of $parent - $T_NAME"
	fi

	local hint=""
	INPUT=""
	while true; do
		dialog_input "$title" "Name" "$INPUT" "$hint" || return
		name=$(trim "$INPUT")
		[[ -n $name ]] && break
		hint="Task name cannot be empty."
	done
	dialog_input "$title" "Description (optional)" "" || return
	desc=$INPUT
	dialog_choose "Priority" 2 "${PRIORITIES[@]}" || return
	prio=$SELECTED
	ask_deadline "$title" "Deadline YYYY-MM-DD (empty for none)" "" || return
	deadline=$DEADLINE_INPUT
	[[ $deadline == "-" ]] && deadline=""
	pick_assignee_tui "$default_assignee" || return

	if [[ -z $parent ]]; then
		if ! add_task "$name" "$desc" "$prio" "$deadline" "" "$PICKED"; then
			say "$C_RED" "Could not save the task."
			return
		fi
		say "$C_GREEN" "Created $NEW_TASK_ID - $name"
	else
		add_subtask "$parent" "$name" "$desc" "$prio" "$deadline" "$PICKED"
		rc=$?
		case $rc in
			0) say "$C_GREEN" "Created $NEW_TASK_ID - $name (subtask of $parent)" ;;
			2) say "$C_YELLOW" "Task $parent not found."; return ;;
			3) say "$C_YELLOW" "$parent is a subtask itself, and subtasks cannot have subtasks."; return ;;
			4) say "$C_YELLOW" "$parent is Complete. Set it back to Open or In progress before adding subtasks."; return ;;
			*) say "$C_RED" "Could not save the task."; return ;;
		esac
		if deadline_after "$deadline" "$parent_deadline"; then
			say "$C_YELLOW" "Created $NEW_TASK_ID. Warning: its deadline is after the deadline of $parent ($parent_deadline)."
		fi
	fi
	# A new task is shown selected in the list; a new subtask keeps the parent
	# on screen when it was open
	[[ -z $parent ]] && VIEW_MODE=list
	reload "$NEW_TASK_ID"
}

# act_add_subtask ID
act_add_subtask() {
	load_task "$TASK_DIR/$1.txt"
	if [[ -n $T_PARENT ]]; then
		say "$C_YELLOW" "Subtasks cannot have subtasks."
		return
	fi
	act_create "$1"
}

# choose_cascade_tui ID NEW_STATE: like pmb-task.sh's choose_cascade. Sets
# CASCADE; returns 1 if the change should not be made.
choose_cascade_tui() {
	local id="$1" new="$2" i verb noun
	CASCADE=()
	load_subtasks "$id"
	for i in "${!SUB_IDS[@]}"; do
		if [[ $new == Cancelled ]]; then
			is_open_status "${SUB_STATUSES[i]}" && CASCADE+=("${SUB_IDS[i]}")
		else
			[[ ${SUB_STATUSES[i]} != Archived ]] && CASCADE+=("${SUB_IDS[i]}")
		fi
	done
	((${#CASCADE[@]} > 0)) || return 0
	if [[ $new == Cancelled ]]; then verb="Cancel"; noun="open"; else verb="Archive"; noun="unarchived"; fi
	dialog_choose "$id has ${#CASCADE[@]} $noun subtask(s)" 1 \
		"$verb them too" "Leave them as they are" "Don't change $id" || return 1
	case $SELECTED_INDEX in
		0) ;;
		1) CASCADE=() ;;
		*) return 1 ;;
	esac
}

# act_state ID: change the state, with the subtask rules
act_state() {
	local id=$1 file="$TASK_DIR/$1.txt" i current=1 old new parent rc sub pname done_msg lines=()
	load_task "$file"
	old=$T_STATUS parent=$T_PARENT
	for i in "${!STATUSES[@]}"; do [[ ${STATUSES[i]} == "$old" ]] && current=$((i + 1)); done
	dialog_choose "State of $id" "$current" "${STATUSES[@]}" || return
	new=$SELECTED

	CASCADE=()
	if [[ -z $parent && $new != "$old" && ($new == Cancelled || $new == Archived) ]]; then
		if ! choose_cascade_tui "$id" "$new"; then
			say "$C_BLUE" "State not changed."
			return
		fi
	fi

	update_task "$file" status "$new"
	rc=$?
	if ((rc == 2)); then
		for sub in "${BLOCKERS[@]}"; do
			load_task "$TASK_DIR/$sub.txt"
			lines+=("$sub  $(fit "$T_STATUS" 11)  $T_NAME")
		done
		dialog_message "$id cannot be completed" "These subtasks are still open:" "" "${lines[@]}"
		say "$C_YELLOW" "$id cannot be completed while ${#BLOCKERS[@]} subtask(s) are still open."
		return
	elif ((rc != 0)); then
		say "$C_RED" "Could not save the change."
		return
	fi
	done_msg="State changed to $new."
	for sub in "${CASCADE[@]}"; do
		update_task "$TASK_DIR/$sub.txt" status "$new"
	done
	((${#CASCADE[@]} > 0)) && done_msg+=" ${#CASCADE[@]} subtask(s) too."
	say "$C_GREEN" "$done_msg"

	# A subtask changed: keep the parent in step
	[[ -n $parent && -f $TASK_DIR/$parent.txt ]] || return
	pname=$(name_of "$parent")
	if is_open_status "$old" && ! is_open_status "$new"; then
		load_subtasks "$parent"
		load_task "$TASK_DIR/$parent.txt"
		if ((${#SUB_OPEN[@]} == 0)) && is_open_status "$T_STATUS"; then
			draw
			if dialog_confirm "All subtasks finished" "All subtasks of $parent - $pname are finished. Complete $parent too?"; then
				update_task "$TASK_DIR/$parent.txt" status Complete && say "$C_GREEN" "$done_msg $parent changed to Complete."
			fi
		fi
	elif ! is_open_status "$old" && is_open_status "$new"; then
		load_task "$TASK_DIR/$parent.txt"
		if [[ $T_STATUS == Complete ]]; then
			draw
			if dialog_confirm "Parent is Complete" "$parent - $pname is Complete, but this subtask is open again. Set $parent back to In progress?"; then
				update_task "$TASK_DIR/$parent.txt" status "In progress" && say "$C_GREEN" "$done_msg $parent changed to In progress."
			fi
		fi
	fi
}

act_priority() {
	local file="$TASK_DIR/$1.txt" i current=2
	load_task "$file"
	for i in "${!PRIORITIES[@]}"; do [[ ${PRIORITIES[i]} == "$T_PRIORITY" ]] && current=$((i + 1)); done
	dialog_choose "Priority of $1" "$current" "${PRIORITIES[@]}" || return
	update_task "$file" priority "$SELECTED" && say "$C_GREEN" "Priority changed to $SELECTED."
}

# act_deadline ID: set, change or remove (empty or "-") the deadline
act_deadline() {
	local id=$1 file="$TASK_DIR/$1.txt" new parent pdl i late=()
	load_task "$file"
	ask_deadline "Deadline of $id" "YYYY-MM-DD, empty or - to remove" "$T_DEADLINE" || return
	new=$DEADLINE_INPUT
	[[ $new == "-" ]] && new=""
	update_task "$file" deadline "$new" || { say "$C_RED" "Could not save the change."; return; }
	if [[ -z $new ]]; then
		say "$C_GREEN" "Deadline removed."
		return
	fi
	say "$C_GREEN" "Deadline set to $new."
	# A subtask due after its parent is only a warning
	load_task "$file"
	parent=$T_PARENT
	if [[ -n $parent ]]; then
		[[ -f $TASK_DIR/$parent.txt ]] || return
		load_task "$TASK_DIR/$parent.txt"
		pdl=$T_DEADLINE
		deadline_after "$new" "$pdl" && say "$C_YELLOW" "Deadline set to $new. Warning: it is after the deadline of $parent ($pdl)."
		return
	fi
	load_subtasks "$id"
	for i in "${!SUB_IDS[@]}"; do
		is_open_status "${SUB_STATUSES[i]}" || continue
		deadline_after "${SUB_DEADLINES[i]}" "$new" && late+=("${SUB_IDS[i]} (${SUB_DEADLINES[i]})")
	done
	if ((${#late[@]} > 0)); then
		local joined
		printf -v joined '%s, ' "${late[@]}"
		say "$C_YELLOW" "Deadline set to $new. Warning: these subtasks are due after it: ${joined%, }"
	fi
}

# run_editor FILE: open FILE in $EDITOR, outside the full screen, and come back.
# Works both on its own and inside pmb, whose full screen is already on.
run_editor() {
	local saved rc
	saved=$(stty -g 2>/dev/null)
	printf '\e[?25h\e[?1049l'
	stty sane 2>/dev/null
	# $EDITOR may hold options ("code --wait"), so it is split on purpose
	# shellcheck disable=SC2086
	$EDITOR "$1"
	rc=$?
	[[ -n $saved ]] && stty "$saved" 2>/dev/null
	printf '\e[?1049h\e[?25l\e[2J\e[H'
	return "$rc"
}

# act_edit ID: change the name, then the description (in $EDITOR when set)
act_edit() {
	local id=$1 file="$TASK_DIR/$1.txt" name old_name desc tmp hint="" changed=""
	load_task "$file"
	old_name=$T_NAME
	INPUT=$old_name
	while true; do
		dialog_input "Edit $id" "Name" "$INPUT" "$hint" || return
		name=$(trim "$INPUT")
		[[ -n $name ]] && break
		hint="Task name cannot be empty."
	done
	update_task "$file" name "$name" || { say "$C_RED" "Could not save the name."; return; }
	load_task "$file"
	[[ $T_NAME != "$old_name" ]] && changed="Renamed to $T_NAME."
	draw

	if [[ -n ${EDITOR:-} ]]; then
		if ! dialog_confirm "Edit $id" "Edit the description in $EDITOR?"; then
			say "$C_GREEN" "${changed:-Nothing changed.}"
			return
		fi
		tmp=$(mktemp "${TMPDIR:-/tmp}/pmb-task.XXXXXX") || {
			say "$C_RED" "Could not create a temporary file for the editor."
			return
		}
		task_body "$file" > "$tmp"
		if ! run_editor "$tmp"; then
			rm -f "$tmp"
			say "$C_YELLOW" "${changed:+$changed }The editor failed; the description is unchanged."
			return
		fi
		desc=$(<"$tmp")
		rm -f "$tmp"
	else
		dialog_input "Edit $id" "Description: empty keeps it, - removes it" "" || {
			say "$C_GREEN" "${changed:-Nothing changed.}"
			return
		}
		desc=$INPUT
		if [[ -z $desc ]]; then
			say "$C_GREEN" "${changed:-Nothing changed.}"
			return
		fi
		[[ $desc == "-" ]] && desc=""
	fi

	if [[ $desc == "$(task_body "$file")" ]]; then
		say "$C_GREEN" "${changed:-Nothing changed.}"
		return
	fi
	update_task "$file" description "$desc" || { say "$C_RED" "Could not save the description."; return; }
	say "$C_GREEN" "${changed:+$changed }Description changed."
}

act_assignee() {
	local file="$TASK_DIR/$1.txt"
	load_task "$file"
	pick_assignee_tui "$T_ASSIGNEE" || return
	update_task "$file" assignee "$PICKED" || { say "$C_RED" "Could not save the change."; return; }
	if [[ -n $PICKED ]]; then say "$C_GREEN" "Assigned to $PICKED."; else say "$C_GREEN" "Unassigned."; fi
}

act_filter() {
	local opts i cur others=() seen name
	opts=("Everything except Archived" "All states" "${STATUSES[@]}")
	case $FILTER_STATUS in
		default) cur=1 ;;
		all) cur=2 ;;
		*) for i in "${!STATUSES[@]}"; do [[ ${STATUSES[i]} == "$FILTER_STATUS" ]] && cur=$((i + 3)); done ;;
	esac
	if dialog_choose "Filter by state" "$cur" "${opts[@]}"; then
		case $SELECTED_INDEX in
			0) FILTER_STATUS="default" ;;
			1) FILTER_STATUS="all" ;;
			*) FILTER_STATUS=$SELECTED ;;
		esac
	fi
	draw
	cur=1
	for i in "${!PRIORITIES[@]}"; do [[ ${PRIORITIES[i]} == "$FILTER_PRIORITY" ]] && cur=$((i + 2)); done
	if dialog_choose "Filter by priority" "$cur" "Any priority" "${PRIORITIES[@]}"; then
		if ((SELECTED_INDEX == 0)); then FILTER_PRIORITY=""; else FILTER_PRIORITY=$SELECTED; fi
	fi
	draw
	seen=$'\n'"$ME"$'\n'
	load_users
	for name in "${KNOWN_USERS[@]}" "${R_ASSIGNEE[@]}"; do
		[[ -n $name && $seen != *$'\n'"$name"$'\n'* ]] || continue
		others+=("$name")
		seen+="$name"$'\n'
	done
	case $FILTER_ASSIGNEE in
		mine) cur=2 ;;
		none) cur=3 ;;
		name) cur=1; for i in "${!others[@]}"; do [[ ${others[i]} == "$FILTER_ASSIGNEE_NAME" ]] && cur=$((i + 4)); done ;;
		*) cur=1 ;;
	esac
	if dialog_choose "Filter by assignee" "$cur" "Anyone" "Mine ($ME)" "Unassigned" "${others[@]}"; then
		case $SELECTED_INDEX in
			0) FILTER_ASSIGNEE="any" ;;
			1) FILTER_ASSIGNEE="mine" ;;
			2) FILTER_ASSIGNEE="none" ;;
			*) FILTER_ASSIGNEE="name"; FILTER_ASSIGNEE_NAME=${others[SELECTED_INDEX - 3]} ;;
		esac
	fi
	reload
}

act_sort() {
	local keys=(id priority status deadline assignee created) i cur=1
	for i in "${!keys[@]}"; do [[ ${keys[i]} == "$SORT_KEY" ]] && cur=$((i + 1)); done
	dialog_choose "Sort by" "$cur" "ID" "Priority" "State" "Deadline" "Assignee" "Created (newest first)" || return
	SORT_KEY=${keys[SELECTED_INDEX]}
	reload
}

act_help() {
	dialog_message "Task keys" \
		"j/k or arrows   move (scroll in a task)" \
		"g / G           first / last" \
		"Enter           open the selected task" \
		"n               new task" \
		"a               add a subtask" \
		"e               edit the name and description" \
		"s               change the state" \
		"p               change the priority" \
		"d               set or remove the deadline" \
		"u               assign or unassign" \
		"f               filter the list" \
		"o               sort the list" \
		"q / Esc         back (to the list, then out)"
}

# ---------- Main loop ----------

# handle_key: act on KEY. Returns 1 to leave the screen.
handle_key() {
	local id n=${#VIEW[@]}
	id=$(selected_id)
	MESSAGE=""
	case $KEY in
		q | Q | ESC)
			if [[ $VIEW_MODE == detail ]]; then
				VIEW_MODE=list
				reload "$DETAIL_ID"
			else
				return 1
			fi
			return 0
			;;
		"?") act_help; return 0 ;;
		n) act_create; return 0 ;;
	esac
	if [[ $VIEW_MODE == detail ]]; then
		case $KEY in
			j | DOWN) DETAIL_TOP=$((DETAIL_TOP + 1)) ;;
			k | UP) ((DETAIL_TOP > 0)) && DETAIL_TOP=$((DETAIL_TOP - 1)) ;;
			g) DETAIL_TOP=0 ;;
			G) DETAIL_TOP=99999 ;;
		esac
	else
		case $KEY in
			j | DOWN) ((SEL < n - 1)) && SEL=$((SEL + 1)) ;;
			k | UP) ((SEL > 0)) && SEL=$((SEL - 1)) ;;
			g) SEL=0 ;;
			G) ((n > 0)) && SEL=$((n - 1)) ;;
			ENTER | l | h)
				if [[ -n $id ]]; then
					VIEW_MODE=detail DETAIL_ID=$id DETAIL_TOP=0
				fi
				;;
			f) act_filter ;;
			o) act_sort ;;
		esac
	fi
	[[ -n $id ]] || {
		case $KEY in e | s | p | d | u | a) say "$C_YELLOW" "No task selected. Press n to create one." ;; esac
		return 0
	}
	case $KEY in
		e) act_edit "$id" ;;
		s) act_state "$id" ;;
		p) act_priority "$id" ;;
		d) act_deadline "$id" ;;
		u) act_assignee "$id" ;;
		a) act_add_subtask "$id"; return 0 ;; # selects the new subtask itself
		*) return 0 ;;
	esac
	reload "$id"
	return 0
}

task_screen() {
	local rc last_size=""
	if ! storage_init; then
		echo "Cannot use the task directory." >&2
		exit 1
	fi
	ME=$(current_user)
	[[ -n $DIR_MOVED_FROM ]] && say "$C_BLUE" "Moved your tasks from $DIR_MOVED_FROM to $TASK_DIR."
	[[ -n $OLD_DIR_LEFT ]] && say "$C_YELLOW" "Note: $OLD_DIR_LEFT still exists but is not used."
	((MIGRATED_COUNT > 0)) && say "$C_BLUE" "Migrated $MIGRATED_COUNT task(s) to the new format."

	init_colors
	# Colors decided by init_colors also serve the shared list code (view.sh)
	trap 'screen_stop' EXIT
	trap 'exit 130' INT
	trap 'exit 143' TERM
	screen_start
	reload
	while true; do
		term_size
		if [[ $last_size != "${TERM_COLS}x$TERM_ROWS" ]]; then
			printf '\e[2J'
			last_size="${TERM_COLS}x$TERM_ROWS"
		fi
		draw
		read_key 1
		rc=$?
		((rc == 1)) && continue
		((rc == 2)) && break
		handle_key || break
		# No clearing here: every frame covers the whole screen (each line is
		# padded to the full width), so the next draw also covers anything a
		# dialog drew. Clearing after every key made the screen flicker
		# (ISSUE00001). It is only cleared after a resize, above.
	done
	screen_stop
}

# Run the screen, unless this file is being sourced (the tests do that)
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
	if [[ ! -t 0 || ! -t 1 ]]; then
		echo "The task screen needs a terminal. Use pmb-task.sh for the line menu." >&2
		exit 2
	fi
	task_screen
fi
