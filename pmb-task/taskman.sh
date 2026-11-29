#!/usr/bin/env bash

generate_task_id() {

	# Hidden directory ~/$TASK_DIR/.counter
	# Adds the latest generated TASK ID to the folder
	# Reads the folder to find next TASK ID
}

create_task() {
	local task_name
	local task_description
	local next_task_id=generate_task_id
	
	read -rp " Task name " task_name
	read -rp " Task description " task_description
	
	local new_task="$next_task_id - $task_name.txt"
	echo "$task_description" > "$new_task"
	
	mv "$new_task" "$TASK_DIR"	
	echo "Created $new_task"
	exit 0
}

open_task() {
	echo "Open something"
	exit 0
}

see_tasks() {
	echo "See something"
	exit 0
}


main_menu() {
	local choice
	while true; do
		echo "|======================|"
		echo "|===  Plan My Bash  ===|"
		echo "|=========Task=========|"
		echo "|=== 1.  Create     ===|"
		echo "|=== 2.   Open      ===|"
		echo "|=== 3.   List      ===|"
		echo "|=== 4.   Exit      ===|"
		echo "|======================|"
		read -rp "Choose an option [1-4]: " choice

		case $choice in
			1) 
				create_task 
				;;
			2) 
				open_task 
				;;
			3) 
				see_tasks 
				;;
			4) 
				echo "Goodbye!"
				exit 0 
				;;
			*) 
				echo "Invalid option." 
				;;
		esac
	done
}

# We make sure the task directory exists
TASK_DIR=~/.taskman
mkdir -p "$TASK_DIR"

# We launch the menu
main_menu
