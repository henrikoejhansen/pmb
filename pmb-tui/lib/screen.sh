#!/usr/bin/env bash

# lib/screen.sh: the full-screen ASCII interface.
#
# Drawing is separate from the terminal: render_home only builds the frame for a
# given size and prints it, so it can be tested without a terminal. The term_*
# functions switch the real terminal in and out of full-screen mode.
# This file only defines functions; it needs products.sh.

# ---------- Colors ----------
# The Plan my Bash color design manual: Red = Urgent, Yellow = Important,
# Green = Good/Approved, Grey = Expired/Disabled, Blue = Information,
# Purple = Descriptive text. Only on a terminal, never when NO_COLOR is set.

# init_colors: set the C_* variables (empty when colors are off)
init_colors() {
	if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
		C_YELLOW=$'\e[33m' C_GREEN=$'\e[32m' C_GREY=$'\e[90m'
		C_BLUE=$'\e[94m' C_PURPLE=$'\e[35m' C_REVERSE=$'\e[7m' C_RESET=$'\e[0m'
	else
		C_YELLOW="" C_GREEN="" C_GREY="" C_BLUE="" C_PURPLE="" C_REVERSE="" C_RESET=""
	fi
}

# ---------- Text helpers ----------

repeat_char() {
	local out="" i
	for ((i = 0; i < $2; i++)); do out+="$1"; done
	printf '%s' "$out"
}

# fit TEXT WIDTH: TEXT cut to WIDTH (ending in "..." when cut) and padded to WIDTH
fit() {
	local s="$1" w="$2"
	((w > 0)) || return 0
	if ((${#s} > w)); then
		if ((w > 3)); then s="${s:0:w-3}..."; else s=${s:0:w}; fi
	fi
	printf '%s%*s' "$s" $((w - ${#s})) ""
}

# paint COLOR TEXT: TEXT in COLOR, reset after (nothing added when COLOR is empty)
paint() {
	printf '%s%s%s' "$1" "$2" "${1:+$C_RESET}"
}

# wrap TEXT WIDTH: TEXT broken into lines of at most WIDTH, at spaces. Sets
# WRAPPED. Newlines in TEXT are treated as spaces; long words are cut.
wrap() {
	local text=${1//$'\n'/ } width=$2 word line=""
	WRAPPED=()
	for word in $text; do
		while ((${#word} > width)); do
			[[ -n $line ]] && { WRAPPED+=("$line"); line=""; }
			WRAPPED+=("${word:0:width}")
			word=${word:width}
		done
		[[ -n $word ]] || continue
		if [[ -z $line ]]; then
			line=$word
		elif ((${#line} + 1 + ${#word} <= width)); then
			line+=" $word"
		else
			WRAPPED+=("$line")
			line=$word
		fi
	done
	[[ -n $line ]] && WRAPPED+=("$line")
	return 0
}

# ---------- The home screen ----------

MIN_COLS=40
HELP_TEXT="j/k or arrows: move   Enter or l: open   1-9: open that product   g/G: first/last   q: quit"

# render_home COLS ROWS SELECTED MESSAGE: print the home screen, exactly ROWS
# lines of exactly COLS characters (escape codes aside), with no final newline.
#
#   +--------------------------------------+
#   | Plan my Bash              2026-11-29 |
#   +--------------------------------------+
#   |                                      |
#   | > 1  Task     Tasks, subtasks...  available |
#   |   2  Project  Projects for ...    planned   |
#   |                                      |
#   +--------------------------------------+
#   | Task                                 |
#   | Break your work into tasks ...       |
#   | message                              |
#   +--------------------------------------+
#   | j/k move  Enter open  ? help  q quit |
#   +--------------------------------------+
render_home() {
	local cols=$1 rows=$2 sel=$3 msg=$4
	local iw=$((cols - 4)) n=${#P_NAME[@]} i lines=() hr
	local need=$((3 + n + 2 + 1 + 2 + 1 + 3))

	if ((cols < MIN_COLS || rows < need)); then
		render_too_small "$cols" "$rows" "$need"
		return
	fi

	hr="+$(repeat_char - $((cols - 2)))+"
	# row PLAIN [COLORED]: one framed line; PLAIN must already be exactly iw wide
	row() { lines+=("| ${2:-$1} |"); }

	# Header
	local title="Plan my Bash" today
	today=$(date +%F)
	lines+=("$hr")
	if ((iw >= ${#title} + 1 + ${#today})); then
		row "" "$(paint "$C_BLUE" "$title")$(printf '%*s' $((iw - ${#title} - ${#today})) "")$today"
	else
		row "" "$(paint "$C_BLUE" "$(fit "$title" "$iw")")"
	fi
	lines+=("$hr")

	# Product list: "> 1  Title    Summary    status"
	local tw=0 sw=9 sumw plain mark num t s st
	for i in "${!P_TITLE[@]}"; do ((${#P_TITLE[i]} > tw)) && tw=${#P_TITLE[i]}; done
	sumw=$((iw - 5 - tw - 2 - 2 - sw))
	row "$(fit "" "$iw")"
	for ((i = 0; i < n; i++)); do
		mark=" "
		((i == sel)) && mark=">"
		num=" "
		((i < 9)) && num=$((i + 1))
		t=$(fit "${P_TITLE[i]}" "$tw")
		st=$(fit "${P_STATUS[i]}" "$sw")
		if ((sumw >= 8)); then
			s="  $(fit "${P_SUMMARY[i]}" "$sumw")  "
		else
			s=$(fit "" $((iw - 5 - tw - sw)))
		fi
		plain="$mark $num  $t$s$st"
		if ((i == sel)) && [[ -n $C_REVERSE ]]; then
			row "$plain" "$C_REVERSE$plain$C_RESET"
		elif ((P_AVAILABLE[i])); then
			row "$plain" "$mark $num  $(paint "$C_BLUE" "$t")$s$(paint "$C_GREEN" "$st")"
		else
			row "$plain" "$(paint "$C_GREY" "$plain")"
		fi
	done
	((n > 0)) || row "$(fit "No products found." "$iw")"
	row "$(fit "" "$iw")"

	# Detail pane for the selected product, then the message line
	local about=() fill used max_about
	if ((n > 0)); then
		wrap "${P_ABOUT[sel]:-${P_SUMMARY[sel]}}" "$iw"
		about=("${WRAPPED[@]}")
	fi
	used=$((${#lines[@]} + 1 + 1 + 1 + 3)) # hr, detail title, message, footer
	max_about=$((rows - used))
	((max_about > 6)) && max_about=6
	((${#about[@]} > max_about)) && about=("${about[@]:0:max_about}")
	fill=$((rows - used - ${#about[@]}))

	for ((i = 0; i < fill; i++)); do row "$(fit "" "$iw")"; done
	lines+=("$hr")
	if ((n > 0)); then
		t="${P_TITLE[sel]} (${P_NAME[sel]})"
		row "" "$(paint "$C_BLUE" "$(fit "$t" "$iw")")"
	else
		row "$(fit "" "$iw")"
	fi
	for s in "${about[@]}"; do row "" "$(paint "$C_PURPLE" "$(fit "$s" "$iw")")"; done
	row "" "$(paint "$C_YELLOW" "$(fit "$msg" "$iw")")"

	# Footer
	lines+=("$hr")
	row "" "$(paint "$C_BLUE" "$(fit "j/k move  Enter open  ? help  q quit" "$iw")")"
	lines+=("$hr")

	local IFS=$'\n'
	printf '%s' "${lines[*]}"
}

# render_too_small COLS ROWS NEED_ROWS: a plain message, sized to the terminal
render_too_small() {
	local cols=$1 rows=$2 need=$3 i
	local text=("Terminal too small." "Need ${MIN_COLS}x$need," "have ${cols}x$rows." "Resize, or q to quit.")
	for ((i = 0; i < rows; i++)); do
		((i > 0)) && printf '\n'
		fit "${text[i]:-}" "$cols"
	done
}

# ---------- The terminal ----------

# term_size: set TERM_COLS and TERM_ROWS from the terminal (80x24 if unknown)
term_size() {
	local size
	size=$(stty size 2>/dev/null)
	TERM_ROWS=${size% *}
	TERM_COLS=${size#* }
	[[ $TERM_ROWS =~ ^[0-9]+$ && $TERM_ROWS -gt 0 ]] || TERM_ROWS=$(tput lines 2>/dev/null)
	[[ $TERM_COLS =~ ^[0-9]+$ && $TERM_COLS -gt 0 ]] || TERM_COLS=$(tput cols 2>/dev/null)
	[[ $TERM_ROWS =~ ^[0-9]+$ ]] || TERM_ROWS=24
	[[ $TERM_COLS =~ ^[0-9]+$ ]] || TERM_COLS=80
}

# term_enter: alternate screen, hidden cursor, no echo
term_enter() {
	[[ -n ${TERM_SAVED:-} ]] || TERM_SAVED=$(stty -g 2>/dev/null)
	printf '\e[?1049h\e[?25l\e[2J\e[H'
	stty -echo 2>/dev/null
	IN_SCREEN=1
}

# term_leave: back to the normal screen, exactly as it was
term_leave() {
	((${IN_SCREEN:-0})) || return 0
	printf '\e[?25h\e[?1049l'
	[[ -n ${TERM_SAVED:-} ]] && stty "$TERM_SAVED" 2>/dev/null
	IN_SCREEN=0
}

# read_key [TIMEOUT]: wait for one key and set KEY to it, or to UP, DOWN, ENTER
# or ESC. Returns 1 on timeout, 2 at end of input.
read_key() {
	local k rest rc
	IFS= read -rsn1 -t "${1:-1}" k
	rc=$?
	if ((rc > 128)); then return 1; fi
	if ((rc != 0)); then return 2; fi
	if [[ $k == $'\e' ]]; then
		IFS= read -rsn2 -t 0.05 rest
		case $rest in
			"[A" | "OA") k=UP ;;
			"[B" | "OB") k=DOWN ;;
			"") k=ESC ;;
			*) k=OTHER ;;
		esac
	elif [[ -z $k ]]; then
		k=ENTER
	fi
	KEY=$k
}
