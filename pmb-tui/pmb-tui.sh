#!/usr/bin/env bash

# pmb-tui (Plan my Bash - TUI): the full-screen home of Plan my Bash.
# Started by the "pmb" command at the root of the repository.
#
#   pmb              open the full-screen home screen
#   pmb task         start a product directly (pmb-task), full screen if it has one
#   pmb --list       list the products, without the full screen
#   pmb --help
#
# The products shown are the folders next to this one that have a product.txt
# (see lib/products.sh), so a new product appears without changing the TUI.

# Find the real script through any symlinks, then the repository root
SCRIPT_PATH=${BASH_SOURCE[0]}
while [[ -L $SCRIPT_PATH ]]; do
	SCRIPT_DIR=$(cd -P "$(dirname "$SCRIPT_PATH")" && pwd)
	SCRIPT_PATH=$(readlink "$SCRIPT_PATH")
	[[ $SCRIPT_PATH == /* ]] || SCRIPT_PATH=$SCRIPT_DIR/$SCRIPT_PATH
done
SCRIPT_DIR=$(cd -P "$(dirname "$SCRIPT_PATH")" && pwd)
PMB_ROOT=${PMB_ROOT:-$(dirname "$SCRIPT_DIR")}

for lib in records products screen splash; do
	# shellcheck source=/dev/null
	source "$SCRIPT_DIR/lib/$lib.sh" || {
		echo "Cannot load $SCRIPT_DIR/lib/$lib.sh" >&2
		exit 1
	}
done

# All Plan my Bash tools keep their data under one folder
export PMB_HOME=${PMB_HOME:-$HOME/.pmb}

usage() {
	cat <<-EOF
	Usage: pmb [PRODUCT | --list | --help]

	  pmb            Open Plan my Bash, full screen
	  pmb PRODUCT    Start a product directly, e.g. "pmb task" (full screen
	                 on a terminal when the product has one)
	  pmb --list     List the products and whether they are available
	  pmb --help     Show this help

	Data is kept in \$PMB_HOME (now $PMB_HOME).
	Documentation: $PMB_ROOT/pmb-docs/README.md
	EOF
}

list_products() {
	local i w=0 state
	for i in "${!P_SHORT[@]}"; do ((${#P_SHORT[i]} > w)) && w=${#P_SHORT[i]}; done
	for i in "${!P_NAME[@]}"; do
		state=${P_STATUS[i]}
		[[ $state == available ]] && ((!P_AVAILABLE[i])) && state="missing"
		printf '%-*s  %-9s  %s\n' "$w" "${P_SHORT[i]}" "$state" "${P_SUMMARY[i]}"
	done
}

# run_product INDEX [ARG...]: run a product's entry script in a child Bash
run_product() {
	local i=$1
	shift
	bash "${P_ENTRY[i]}" "$@"
}

# run_screen INDEX: run a product's full screen in a child Bash, inside the
# full screen pmb already has on. The child shares the terminal but not pmb's
# variables, so a product can't break the home screen.
run_screen() {
	PMB_IN_TUI=1 PMB_TUI_LIB="$SCRIPT_DIR/lib" bash "${P_SCREEN[$1]}"
}

# open_product INDEX: open a product. One with a screen runs inside the full
# screen; one without gets the normal terminal until it exits. Then back home.
open_product() {
	local i=$1
	if ((!P_AVAILABLE[i])); then
		if [[ ${P_STATUS[i]} == available ]]; then
			MESSAGE="${P_NAME[i]} cannot be started: ${P_ENTRY[i]:-no entry script} is missing."
		else
			MESSAGE="${P_NAME[i]} is ${P_STATUS[i]} and not available yet."
		fi
		return
	fi
	# Ctrl-C belongs to the product while it runs. A handler, not an ignore,
	# so the child gets the normal Ctrl-C behaviour.
	trap ':' INT
	if [[ -n ${P_SCREEN[i]} ]]; then
		run_screen "$i"
		term_enter # whatever the product left behind, the home screen is set up again
	else
		term_leave
		run_product "$i"
		term_enter
	fi
	trap 'exit 130' INT
	MESSAGE="Back from ${P_NAME[i]}."
}

# play_splash: play the splash screen (FEAT00001) in the full screen. Any key
# ends it, and is swallowed. Left out with PMB_NO_SPLASH, or when the terminal
# is too small for it; it stops if the terminal is resized to too small.
play_splash() {
	local step last_size=""
	[[ -z ${PMB_NO_SPLASH:-} ]] || return 0
	for ((step = 0; step < SPLASH_LENGTH; step++)); do
		term_size
		splash_fits "$TERM_COLS" "$TERM_ROWS" || return 0
		if [[ $last_size != "${TERM_COLS}x$TERM_ROWS" ]]; then
			printf '\e[2J'
			last_size="${TERM_COLS}x$TERM_ROWS"
		fi
		printf '\e[H'
		render_splash "$TERM_COLS" "$TERM_ROWS" "$step"
		# The wait between frames is also the wait for a key: only a timeout
		# goes on; a key, or the end of input, ends the splash
		read_key "$SPLASH_DELAY"
		(($? == 1)) || return 0
	done
}

home_screen() {
	local sel=0 n=${#P_NAME[@]} i rc last_size=""
	for i in "${!P_AVAILABLE[@]}"; do
		if ((P_AVAILABLE[i])); then sel=$i; break; fi
	done
	MESSAGE=""

	trap 'term_leave' EXIT
	trap 'exit 130' INT
	trap 'exit 143' TERM
	trap 'RESIZED=1' WINCH
	init_colors
	term_enter
	play_splash

	while true; do
		term_size
		if [[ $last_size != "${TERM_COLS}x$TERM_ROWS" || -n ${RESIZED:-} ]]; then
			printf '\e[2J'
			last_size="${TERM_COLS}x$TERM_ROWS"
			RESIZED=""
		fi
		printf '\e[H'
		render_home "$TERM_COLS" "$TERM_ROWS" "$sel" "$MESSAGE"

		read_key 1
		rc=$?
		((rc == 1)) && continue # timeout: redraw, e.g. after a resize
		((rc == 2)) && break    # end of input
		MESSAGE=""
		case $KEY in
			q | Q | ESC) break ;;
			j | DOWN)    ((sel < n - 1)) && sel=$((sel + 1)) ;;
			k | UP)      ((sel > 0)) && sel=$((sel - 1)) ;;
			g)           sel=0 ;;
			G)           ((n > 0)) && sel=$((n - 1)) ;;
			ENTER | l)   ((n > 0)) && open_product "$sel" ;;
			[1-9])
				if ((KEY <= n)); then
					sel=$((KEY - 1))
					open_product "$sel"
				fi
				;;
			"?") MESSAGE=$HELP_TEXT ;;
		esac
	done
	term_leave
}

main() {
	discover_products "$PMB_ROOT"
	case ${1:-} in
		-h | --help)
			usage
			;;
		-l | --list)
			list_products
			;;
		"")
			if [[ ! -t 0 || ! -t 1 ]]; then
				echo "pmb needs a terminal for the full screen. Try 'pmb --list', or 'pmb PRODUCT'." >&2
				exit 2
			fi
			home_screen
			;;
		-*)
			echo "Unknown option: $1" >&2
			usage >&2
			exit 1
			;;
		*)
			if ! find_product "$1"; then
				echo "No product called '$1'. 'pmb --list' shows them all." >&2
				exit 1
			fi
			if ((!P_AVAILABLE[FOUND])); then
				echo "${P_NAME[FOUND]} is ${P_STATUS[FOUND]} and not available yet." >&2
				exit 1
			fi
			shift
			# On a terminal, a product with a screen opens full screen. Otherwise,
			# or with arguments, its entry script runs as usual.
			if [[ -n ${P_SCREEN[FOUND]} && $# -eq 0 && -t 0 && -t 1 ]]; then
				bash "${P_SCREEN[FOUND]}"
			else
				run_product "$FOUND" "$@"
			fi
			;;
	esac
}

main "$@"
