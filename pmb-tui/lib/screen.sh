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
		C_RED=$'\e[31m' C_YELLOW=$'\e[33m' C_GREEN=$'\e[32m' C_GREY=$'\e[90m'
		C_BLUE=$'\e[94m' C_PURPLE=$'\e[35m' C_REVERSE=$'\e[7m' C_RESET=$'\e[0m'
	else
		C_RED="" C_YELLOW="" C_GREEN="" C_GREY="" C_BLUE="" C_PURPLE="" C_REVERSE="" C_RESET=""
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

# fit_to VAR TEXT WIDTH: like fit, but into the variable VAR. No subshell, so
# drawing many cells stays fast.
fit_to() {
	local -n _out=$1
	local s="$2" w="$3"
	if ((w <= 0)); then
		_out=""
		return
	fi
	if ((${#s} > w)); then
		if ((w > 3)); then s="${s:0:w-3}..."; else s=${s:0:w}; fi
	fi
	printf -v _out '%s%*s' "$s" $((w - ${#s})) ""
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

# screen_start / screen_stop: for a product's full screen. Inside pmb (which
# sets PMB_IN_TUI) the full screen is already on and stays on when the product
# returns; started on its own, the product switches it on and off itself.
screen_start() {
	if [[ -n ${PMB_IN_TUI:-} ]]; then
		printf '\e[?25l\e[2J'
		stty -echo 2>/dev/null
	else
		term_enter
	fi
}
screen_stop() {
	[[ -n ${PMB_IN_TUI:-} ]] || term_leave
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

# ---------- Dialogs ----------
#
# A dialog is a box drawn over the current screen, waiting for an answer:
#
#   dialog_choose   pick one of several options      (sets SELECTED, SELECTED_INDEX)
#   dialog_input    type a line of text              (sets INPUT)
#   dialog_confirm  answer yes or no
#   dialog_message  read something, press any key
#
# Each returns 1 when cancelled with Esc (or at end of input). After a dialog,
# the caller redraws its screen. DIALOG_BACKDROP may name a function that draws
# the screen behind the dialog; it is called when the terminal is resized while
# a dialog is open. Dialogs use TERM_COLS and TERM_ROWS (see term_size).

DIALOG_BACKDROP=""

# draw_box TITLE HIGHLIGHT LINE...: a box in the middle of the screen. Line
# number HIGHLIGHT (0-based; -1 for none) is shown in reverse. Lines longer
# than the screen allows are shortened; lines that don't fit are left out.
draw_box() {
	local title=$1 hl=$2 l i w=0 max top left inner row text
	shift 2
	local lines=("$@")
	for l in "$title" "${lines[@]}"; do ((${#l} > w)) && w=${#l}; done
	max=$((TERM_COLS - 6))
	((max > 72)) && max=72
	((w < 30)) && w=30
	((w > max)) && w=$max
	((${#lines[@]} > TERM_ROWS - 4)) && lines=("${lines[@]:0:TERM_ROWS-4}")
	top=$(((TERM_ROWS - ${#lines[@]} - 4) / 2 + 1))
	((top < 1)) && top=1
	left=$(((TERM_COLS - w - 4) / 2 + 1))
	((left < 1)) && left=1
	local hr
	hr="+$(repeat_char - $((w + 2)))+"

	fit_to text "$title" "$w"
	printf '\e[%d;%dH%s' "$top" "$left" "$hr"
	printf '\e[%d;%dH| %s |' $((top + 1)) "$left" "$C_BLUE$text$C_RESET"
	printf '\e[%d;%dH%s' $((top + 2)) "$left" "$hr"
	row=$((top + 3))
	for i in "${!lines[@]}"; do
		fit_to text "${lines[i]}" "$w"
		((i == hl)) && [[ -n $C_REVERSE ]] && text="$C_REVERSE$text$C_RESET"
		printf '\e[%d;%dH| %s |' "$row" "$left" "$text"
		row=$((row + 1))
	done
	printf '\e[%d;%dH%s' "$row" "$left" "$hr"
}

# dialog_wait: wait for a key for a dialog, redrawing the backdrop after a
# resize. Sets KEY. Returns 1 if the dialog should redraw (timeout), 2 at end
# of input, 0 for a key.
dialog_wait() {
	local before="$TERM_COLS x $TERM_ROWS" rc
	read_key 1
	rc=$?
	if ((rc == 1)); then
		term_size
		if [[ $before != "$TERM_COLS x $TERM_ROWS" ]]; then
			printf '\e[2J\e[H'
			[[ -n $DIALOG_BACKDROP ]] && "$DIALOG_BACKDROP"
		fi
	fi
	return "$rc"
}

# dialog_choose TITLE DEFAULT OPTION...: DEFAULT is the option selected at the
# start (1-based; 0 means the first). j/k or arrows move, Enter chooses, a
# number chooses that option, Esc or q cancels.
dialog_choose() {
	local title=$1 sel=$2 i rc mark
	shift 2
	local opts=("$@") lines n=$#
	((sel >= 1 && sel <= n)) && sel=$((sel - 1)) || sel=0
	while true; do
		lines=()
		for i in "${!opts[@]}"; do
			mark="  "
			((i == sel)) && mark="> "
			if ((i < 9)); then lines+=("$mark$((i + 1))) ${opts[i]}"); else lines+=("$mark   ${opts[i]}"); fi
		done
		lines+=("" "Enter choose  Esc cancel")
		draw_box "$title" "$sel" "${lines[@]}"
		dialog_wait
		rc=$?
		((rc == 1)) && continue
		((rc == 2)) && return 1
		case $KEY in
			j | DOWN) ((sel < n - 1)) && sel=$((sel + 1)) ;;
			k | UP) ((sel > 0)) && sel=$((sel - 1)) ;;
			ENTER | l) break ;;
			[1-9])
				if ((KEY <= n)); then
					sel=$((KEY - 1))
					break
				fi
				;;
			ESC | q | Q) return 1 ;;
		esac
	done
	SELECTED=${opts[sel]}
	SELECTED_INDEX=$sel
}

# dialog_input TITLE PROMPT [DEFAULT [HINT]]: type a line, starting from
# DEFAULT. Like selected text, DEFAULT is replaced by the first character typed;
# Backspace edits it instead. Backspace deletes, Ctrl-U clears, Enter accepts,
# Esc cancels. HINT is shown under the text, e.g. why the last answer was not
# accepted.
dialog_input() {
	local title=$1 prompt=$2 text=${3:-} hint=${4:-} rc shown w fresh=0
	[[ -n $text ]] && fresh=1
	while true; do
		w=$((TERM_COLS - 6))
		((w > 72)) && w=72
		shown="> $text"
		((${#shown} + 1 > w)) && shown="> ...${text: -$((w - 6))}"
		draw_box "$title" -1 "$prompt" "$shown"_ "${hint:-}" "Enter accept  Esc cancel"
		dialog_wait
		rc=$?
		((rc == 1)) && continue
		((rc == 2)) && return 1
		case $KEY in
			ENTER) break ;;
			ESC) return 1 ;;
			$'\x7f' | $'\b') text=${text%?}; fresh=0 ;;
			$'\x15') text=""; fresh=0 ;;
			UP | DOWN | OTHER) ;;
			*)
				[[ $KEY == [[:cntrl:]] ]] && continue
				((fresh)) && text=""
				fresh=0
				text+=$KEY
				;;
		esac
	done
	INPUT=$text
}

# dialog_confirm TITLE QUESTION: true for y; n, Enter and Esc mean no
dialog_confirm() {
	local title=$1 rc
	wrap "$2" 60
	local lines=("${WRAPPED[@]}" "" "y yes   n no")
	while true; do
		draw_box "$title" -1 "${lines[@]}"
		dialog_wait
		rc=$?
		((rc == 1)) && continue
		((rc == 2)) && return 1
		case $KEY in
			y | Y) return 0 ;;
			n | N | ENTER | ESC | q) return 1 ;;
		esac
	done
}

# dialog_message TITLE LINE...: show the lines until a key is pressed
dialog_message() {
	local title=$1 rc
	shift
	while true; do
		draw_box "$title" -1 "$@" "" "Press any key"
		dialog_wait
		rc=$?
		((rc == 1)) && continue
		return 0
	done
}
