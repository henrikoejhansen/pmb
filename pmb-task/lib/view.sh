#!/usr/bin/env bash

# lib/view.sh: how tasks are shown, shared by the line menu (pmb-task.sh) and
# the full screen (tui.sh).
#
# Filtering, sorting, the subtask tree, the deadline notes and the color rules.
# Like storage.sh, this only defines functions and the view settings below; it
# prints nothing on its own. Colors come from the C_* variables, which the
# caller sets (empty strings for no color). Needs storage.sh.

# View settings for the task list (the caller may change them)
FILTER_STATUS="default"   # default (hide Archived) | all | one of STATUSES
FILTER_PRIORITY=""        # empty (any) | one of PRIORITIES
FILTER_ASSIGNEE="any"     # any | mine | none | name (then FILTER_ASSIGNEE_NAME)
FILTER_ASSIGNEE_NAME=""
SORT_KEY="id"             # id | priority | status | deadline | assignee | created

# ---------- Colors ----------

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

# ---------- Text ----------

# Shorten text to a maximum width, ending with "..." when cut
truncate() {
	local s="$1" w="$2"
	if ((${#s} > w)); then
		printf '%s...' "${s:0:w-3}"
	else
		printf '%s' "$s"
	fi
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

# ---------- Tasks ----------

# name_of ID: a task's name, without touching the T_* of the caller
name_of() {
	[[ -f $TASK_DIR/$1.txt ]] || return 1
	(load_task "$TASK_DIR/$1.txt" && printf '%s' "$T_NAME")
}

# ---------- The task list ----------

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
