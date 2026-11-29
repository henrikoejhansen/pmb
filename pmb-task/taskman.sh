#!/usr/bin/env bash

# ---------- Helpers ----------

generate_task_id() {
	local id
	id=$(cat "$COUNTER_FILE" 2>/dev/null || echo 0)
	id=$((id + 1))
	echo "$id" > "$COUNTER_FILE"
	printf 'TASK%05d' "$id"
}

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

# Pad a string with spaces to width N (counts characters, so å/æ/ø are fine)
pad() {
	local s="$1" width="$2"
	printf '%s%*s' "$s" $((width - ${#s})) ""
}

# ---------- Features ----------

create_task() {
	local task_name
	local task_description
	local task_id
	local new_task

	read -rp " Task name " task_name
	task_name=$(trim "$task_name")
	task_name=${task_name//\//-}   # "/" is not allowed in filenames

	if [[ -z "$task_name" ]]; then
		echo "Task name cannot be empty."
		return
	fi

	read -rp " Task description " task_description

	task_id=$(generate_task_id)
	new_task="$task_id - $task_name.txt"
	printf '%s\n' "$task_description" > "$TASK_DIR/$new_task"

	echo "Created $new_task"
}

# Usage: open_task TASK00001
open_task() {
	local id="$1"
	local matches=("$TASK_DIR/$id - "*.txt)
	local file="${matches[0]}"

	if [[ ! -f "$file" ]]; then
		echo "Task $id not found."
		return
	fi

	local base name
	base=$(basename "$file")
	name=${base#* - }
	name=${name%.txt}

	echo
	echo "ID:          $id"
	echo "Name:        $name"
	echo "Created:     $(date -r "$file" '+%Y-%m-%d %H:%M')"
	echo "Description:"
	sed 's/^/  /' "$file"
	echo
	read -rp "Press Enter to go back..." _
}

see_tasks() {
	local files=("$TASK_DIR"/TASK*.txt)

	# With no matches the glob stays literal, so check the first entry exists
	if [[ ! -e "${files[0]}" ]]; then
		echo "No tasks yet."
		return
	fi

	local ids=() names=() dates=()
	local f base id name max_name=4 max_shown=40

	for f in "${files[@]}"; do
		base=$(basename "$f")
		id=${base%% - *}
		name=${base#* - }
		name=${name%.txt}
		# Truncate very long names so the table stays readable
		if ((${#name} > max_shown)); then
			name="${name:0:max_shown-3}..."
		fi
		((${#name} > max_name)) && max_name=${#name}
		ids+=("$id")
		names+=("$name")
		dates+=("$(date -r "$f" '+%Y-%m-%d %H:%M')")
	done

	local id_w=9 date_w=16
	local line
	line="+-$(repeat_char - $id_w)-+-$(repeat_char - "$max_name")-+-$(repeat_char - $date_w)-+"

	echo
	echo "$line"
	echo "| $(pad "ID" $id_w) | $(pad "Name" "$max_name") | $(pad "Created" $date_w) |"
	echo "$line"
	local i
	for i in "${!ids[@]}"; do
		echo "| $(pad "${ids[i]}" $id_w) | $(pad "${names[i]}" "$max_name") | $(pad "${dates[i]}" $date_w) |"
	done
	echo "$line"
	echo

	local sel
	read -rp "Enter a task number to open (blank to go back): " sel
	sel=$(trim "$sel")
	[[ -z "$sel" ]] && return

	# Accept "3", "00003" or "TASK00003"
	sel=${sel#TASK}
	if [[ ! "$sel" =~ ^[0-9]+$ ]]; then
		echo "Invalid task number."
		return
	fi

	open_task "$(printf 'TASK%05d' "$((10#$sel))")"
}

main_menu() {
	local choice
	while true; do
		echo "|======================|"
		echo "|===  Plan My Bash  ===|"
		echo "|=========Task=========|"
		echo "|=== 1.  Create     ===|"
		echo "|=== 2.   List      ===|"
		echo "|=== 3.   Exit      ===|"
		echo "|======================|"
		read -rp "Choose an option [1-3]: " choice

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
				echo "Invalid option."
				;;
		esac
	done
}

# Setup
TASK_DIR=~/.taskman
COUNTER_FILE="$TASK_DIR/.counter"

mkdir -p "$TASK_DIR"
[[ -f "$COUNTER_FILE" ]] || echo 0 > "$COUNTER_FILE"

main_menu
