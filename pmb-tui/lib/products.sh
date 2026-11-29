#!/usr/bin/env bash

# lib/products.sh: find the Plan my Bash products.
#
# Each product folder (pmb-*/) describes itself in product.txt, a record in
# the shared format (see records.sh):
#
#   name: pmb-task                 the product's name (default: the folder name)
#   title: Task                    short name shown in the TUI (default: the name)
#   summary: Tasks, subtasks, ...  one line
#   status: available              available | planned
#   entry: pmb-task.sh             the script to run, relative to the folder
#   screen: tui.sh                 optional: the product's full screen, run inside pmb
#   order: 1                       position in the list (lowest first)
#
#   Body: a longer description.
#
# A product is available when its status is "available" and its entry script
# exists. A product with a screen opens inside pmb's full screen; one without is
# run in the normal terminal. Adding a product to the TUI means adding a folder
# with a product.txt.
# This file only defines functions; it needs records.sh.

# discover_products ROOT: every ROOT/pmb-*/product.txt, sorted by order, then
# name. Sets the parallel arrays P_NAME, P_SHORT (the name without "pmb-"),
# P_TITLE, P_SUMMARY, P_STATUS, P_ABOUT (the body), P_DIR, P_ENTRY (full path,
# empty if none), P_SCREEN (full path, empty if none or missing) and
# P_AVAILABLE (1 or 0).
discover_products() {
	local root="$1" f i n dir entry screen order lines=()
	local -a name title summary status about dirs entries screens
	P_NAME=() P_SHORT=() P_TITLE=() P_SUMMARY=() P_STATUS=() P_ABOUT=()
	P_DIR=() P_ENTRY=() P_SCREEN=() P_AVAILABLE=()

	for f in "$root"/pmb-*/product.txt; do
		read_record "$f" || continue
		dir=${f%/product.txt}
		n=${#name[@]}
		name[n]=$(header_value name) || name[n]=${dir##*/}
		[[ -n ${name[n]} ]] || name[n]=${dir##*/}
		title[n]=$(header_value title)
		[[ -n ${title[n]} ]] || title[n]=${name[n]}
		summary[n]=$(header_value summary)
		status[n]=$(header_value status)
		[[ -n ${status[n]} ]] || status[n]=planned
		about[n]=$H_BODY
		dirs[n]=$dir
		entry=$(header_value entry)
		entries[n]=${entry:+$dir/$entry}
		screen=$(header_value screen)
		screens[n]=""
		[[ -n $screen && -f $dir/$screen ]] && screens[n]=$dir/$screen
		order=$(header_value order)
		[[ $order =~ ^[0-9]+$ ]] || order=99999
		lines+=("$(printf '%05d|%s|%d' "$((10#$order))" "${name[n]}" "$n")")
	done
	((${#lines[@]} > 0)) || return 0

	while IFS='|' read -r _ _ i; do
		P_NAME+=("${name[i]}")
		P_SHORT+=("${name[i]#pmb-}")
		P_TITLE+=("${title[i]}")
		P_SUMMARY+=("${summary[i]}")
		P_STATUS+=("${status[i]}")
		P_ABOUT+=("${about[i]}")
		P_DIR+=("${dirs[i]}")
		P_ENTRY+=("${entries[i]}")
		P_SCREEN+=("${screens[i]}")
		if [[ ${status[i]} == available && -n ${entries[i]} && -f ${entries[i]} ]]; then
			P_AVAILABLE+=(1)
		else
			P_AVAILABLE+=(0)
		fi
	done < <(printf '%s\n' "${lines[@]}" | LC_ALL=C sort -t'|' -k1,1 -k2,2)
}

# find_product WORD: the index of the product named WORD ("pmb-task") or
# WORD without the prefix ("task"), ignoring case. Sets FOUND; returns 1 if none.
find_product() {
	local want i
	want=$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')
	for i in "${!P_NAME[@]}"; do
		if [[ $want == "${P_NAME[i],,}" || $want == "${P_SHORT[i],,}" ]]; then
			FOUND=$i
			return 0
		fi
	done
	return 1
}
