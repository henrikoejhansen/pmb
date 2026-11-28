#!/usr/bin/env bash

create_task() {
	echo "Create something"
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

	mkdir -p ~/.taskman

	main_menu
