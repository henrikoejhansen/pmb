#!/usr/bin/env bash


function create_task {
	read -rp "Name of task: " task_name
	read -rp "Description of task: " task_description

	local task_priority priority_label
	while true; do
		echo "Select task priority"
		echo " 1. Low"
		echo " 2. Medium"
		echo " 3. High"
		read -rp "Choose priority [1-3]: " task_priority

		case $task_priority in
			1) priority_label="Low" ;;
			2) priority_label="Medium" ;;
			3) priority_label="High" ;;
			*) echo "Invalid priority."; continue ;;
		esac
		break
	done

	local count id new_task
	count=$(ls TASK*.txt 2>/dev/null | wc -l)
	id=$(printf "TASK%05d" $((count + 1)))

	new_task="$id - $task_name - Priority: $priority_label.txt"
	echo "$task_description" > "$new_task"
	echo "Created $new_task"
}


function main_menu {
	local choice
	while true; do
		echo "=== Bash Task ==="
		echo " 1. Create Task"
		echo " 2. Open Task"
		echo " 3. See tasks"
		echo " 4. Exit"
		read -rp "Choose an option [1-4]: " choice

		case $choice in
			1) 
				create_task
				;;
			2)
				echo "TODO: open"
				;;
			3)
				echo "TODO: list"
				;;
			4|q)
				echo "Goodbye!"
				exit 0
				;;
			*)
				echo "Invalid option."
				;;
		esac
	done
}

main_menu
