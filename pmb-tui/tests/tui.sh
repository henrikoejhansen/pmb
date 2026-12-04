#!/usr/bin/env bash

# Tests for pmb-tui and the "pmb" command. Nothing here touches your real
# ~/.pmb: every test that starts a product uses a temporary folder.
#
#   pmb-tui/tests/tui.sh
#
# The full-screen tests run in a pseudo-terminal through tests/pty_drive.py and
# are skipped when python3 is missing.

HERE=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
TUI=$(dirname "$HERE")
ROOT=$(dirname "$TUI")
PMB=$ROOT/pmb
PASS=0
FAIL=0
SKIP=0

# No splash screen, except in the tests for it, which unset PMB_NO_SPLASH
export LANG=C.UTF-8 TERM=xterm PMB_TASK_USER=tester PMB_NO_SPLASH=1
unset NO_COLOR PMB_ROOT

pass() { PASS=$((PASS + 1)); echo "PASS  $1"; }
fail() {
	FAIL=$((FAIL + 1))
	echo "FAIL  $1"
	[[ -n ${2:-} ]] && printf '%s\n' "$2" | sed 's/^/        /'
}
skip() { SKIP=$((SKIP + 1)); echo "SKIP  $1"; }
assert_eq() {
	if [[ $2 == "$3" ]]; then pass "$1"; else fail "$1" "expected: $2
actual:   $3"; fi
}
assert_contains() {
	if [[ $2 == *"$3"* ]]; then pass "$1"; else fail "$1" "missing: $3"; fi
}
assert_not_contains() {
	if [[ $2 != *"$3"* ]]; then pass "$1"; else fail "$1" "should not contain: $3"; fi
}

# lib CODE [ARG...]: run Bash CODE with the TUI libraries loaded; ARGs are $1, $2, ...
lib() {
	bash -c 'tui=$1 code=$2; shift 2; for l in records products screen splash; do source "$tui/lib/$l.sh"; done; eval "$code"' _ "$TUI" "$@"
}

# ---------- 1. Records ----------

dir=$(mktemp -d)
printf 'name: pmb-x\nurl: http://example.org\nnot a header line\nname: second\nempty:\n\nBody line 1\n\nBody line 3\n' > "$dir/r.txt"
res=$(lib 'read_record "$1"; header_value name; echo; header_value url; echo; header_value empty; echo "[$?]"
	header_value missing; echo "[$?]"; printf "%s|" "${H_KEYS[@]}"; echo; printf "%s" "$H_BODY"' "$dir/r.txt")
assert_eq "records: first value wins, colons in values, empty values, missing keys, body kept" "pmb-x
http://example.org
[0]
[1]
name|url|name|empty|
Body line 1

Body line 3" "$res"
res=$(lib 'read_record /nonexistent; echo "rc=$?"')
assert_eq "records: a missing file returns 1" "rc=1" "$res"
rm -rf "$dir"

# ---------- 2. Discovering products ----------

res=$(lib 'discover_products "$1"; for i in "${!P_NAME[@]}"; do echo "${P_SHORT[i]} ${P_STATUS[i]} ${P_AVAILABLE[i]}"; done' "$ROOT")
assert_eq "products: the repository's products, in order, only pmb-task available" "task available 1
project planned 0
calendar planned 0
user planned 0
docs planned 0
test planned 0" "$res"

root=$(mktemp -d)
mkdir "$root/pmb-b" "$root/pmb-a" "$root/pmb-gone" "$root/pmb-bare" "$root/pmb-nofile" "$root/other"
printf 'name: pmb-b\ntitle: Bee\nstatus: available\nentry: run.sh\norder: 1\n\nAbout b.\n' > "$root/pmb-b/product.txt"
echo 'echo ran-b "$@"' > "$root/pmb-b/run.sh"
printf 'name: pmb-a\nstatus: available\nentry: run.sh\norder: 1\n' > "$root/pmb-a/product.txt"
echo 'echo ran-a' > "$root/pmb-a/run.sh"
printf 'name: pmb-gone\nstatus: available\nentry: missing.sh\norder: 2\n' > "$root/pmb-gone/product.txt"
printf '\n' > "$root/pmb-bare/product.txt"
printf 'name: other\n' > "$root/other/product.txt"
res=$(lib 'discover_products "$1"; for i in "${!P_NAME[@]}"; do echo "${P_NAME[i]}|${P_TITLE[i]}|${P_STATUS[i]}|${P_AVAILABLE[i]}"; done' "$root")
assert_eq "products: sorted by order then name; defaults; a missing entry is not available; only pmb-* folders" "pmb-a|pmb-a|available|1
pmb-b|Bee|available|1
pmb-gone|pmb-gone|available|0
pmb-bare|pmb-bare|planned|0" "$res"
res=$(lib 'discover_products "$1"; find_product TASK && echo "${P_NAME[FOUND]}"; find_product pmb-task && echo "$FOUND"; find_product nope; echo "rc=$?"' "$ROOT")
assert_eq "products: found by short or full name, ignoring case" "pmb-task
0
rc=1" "$res"

# ---------- 3. Drawing ----------

# check_frame NAME COLS ROWS SEL: the frame is exactly ROWS lines of COLS characters
check_frame() {
	local out
	out=$(lib 'discover_products "$1"; init_colors; render_home "$2" "$3" "$4" "A message"; echo' "$ROOT" "$2" "$3" "$4")
	assert_eq "$1: ${2}x$3 is $3 lines" "$3" "$(printf '%s\n' "$out" | wc -l | tr -d ' ')"
	assert_eq "$1: every line is $2 characters wide" "" "$(printf '%s\n' "$out" | awk -v w="$2" 'length($0) != w')"
	FRAME=$out
}
check_frame "draw" 80 24 0
assert_contains "draw: title" "$FRAME" "| Plan my Bash"
assert_contains "draw: the selected product is marked" "$FRAME" "| > 1  Task"
assert_contains "draw: planned products are listed" "$FRAME" "|   2  Project"
assert_contains "draw: details of the selected product" "$FRAME" "| Task (pmb-task)"
assert_contains "draw: the message line" "$FRAME" "| A message"
assert_contains "draw: the keys" "$FRAME" "| j/k move  Enter open  ? help  q quit"
check_frame "draw narrow" 40 18 4
assert_contains "draw narrow: selection follows" "$FRAME" "| > 5  Docs"
check_frame "draw wide" 200 50 1
check_frame "draw too small" 30 8 0
assert_contains "draw too small: says so" "$FRAME" "Terminal too small."

out=$(lib 'P_NAME=(); init_colors; render_home 60 20 0 ""; echo')
assert_contains "draw: no products" "$out" "No products found."

# ---------- 3b. The splash screen ----------

res=$(lib 'splash_fits 62 9 && echo yes; splash_fits 61 9 || echo no; splash_fits 62 8 || echo no')
assert_eq "splash: fits only with 2 cells to spare around the art" "yes
no
no" "$res"
out=$(lib 'render_splash 61 24 0; echo "rc=$?"')
assert_eq "splash: too small draws nothing and returns 1" "rc=1" "$out"

# The art, as it should show when complete, and its rows in the 80x24 frame
art=$(lib 'printf "%s\n" "${SPLASH_ART[@]}"')
for step in 0 10 20 41; do
	out=$(lib 'init_colors; render_splash 80 24 "$1"; echo' "$step")
	assert_eq "splash step $step: 24 lines" "24" "$(printf '%s\n' "$out" | wc -l | tr -d ' ')"
	assert_eq "splash step $step: every line is 80 characters wide" "" "$(printf '%s\n' "$out" | awk 'length($0) != 80')"
done
assert_not_contains "splash: no color without a terminal" "$out" $'\e'

out=$(lib 'render_splash 80 24 0')
assert_not_contains "splash step 0: no letter is in yet" "$out" "|_|"
out=$(lib 'render_splash 80 24 "$SPLASH_STEPS"')
assert_eq "splash: complete at SPLASH_STEPS, centred" "$art" "$(printf '%s\n' "$out" | sed -n '10,14p' | cut -c12-69)"
assert_eq "splash: the same frame every time" "$out" "$(lib 'render_splash 80 24 "$SPLASH_STEPS"')"

res=$(lib 'render_splash 80 24 0 >/dev/null
	for i in "${!SPLASH_CH[@]}"; do [[ ${SPLASH_CH[i]} == "|" ]] && break; done
	for ((s = SPLASH_T[i]; s < SPLASH_T[i] + 4; s++)); do
		mapfile -t f < <(render_splash 80 24 "$s"); printf "%s" "${f[SPLASH_Y[i]]:SPLASH_X[i]:1}"
	done')
assert_eq "splash: a letter fades in as . then : then itself" ".:||" "$res"

a=$(lib 'render_splash 80 24 40'); b=$(lib 'render_splash 80 24 41')
if [[ $a != "$b" ]]; then pass "splash: stars twinkle after the picture is complete"; else fail "splash: stars twinkle after the picture is complete"; fi
assert_eq "splash: but the letters stay" "$(printf '%s\n' "$a" | sed -n '10,14p' | cut -c12-69)" "$(printf '%s\n' "$b" | sed -n '10,14p' | cut -c12-69)"
# The art with its margin: a blank row above and below, 2 blank columns each side
around=$(printf '%62s\n' ""; printf '%s\n' "$art" | sed 's/.*/  &  /'; printf '%62s' "")
for step in 40 41 42 43 44 45; do
	out=$(lib 'render_splash 80 24 "$1"' "$step")
	assert_eq "splash step $step: no stars on or next to the letters" "$around" "$(printf '%s\n' "$out" | sed -n '9,15p' | cut -c10-71)"
done
out=$(lib 'render_splash 80 24 41')
assert_contains "splash: stars are drawn" "$out" "+"

# The letters come in a few at a time: halfway, some are fading in, some are in
out=$(lib 'render_splash 80 24 $((SPLASH_STEPS / 2))')
half=$(printf '%s\n' "$out" | sed -n '10,14p' | cut -c12-69)
assert_contains "splash halfway: some letters are still fading in" "$half" ":"
assert_contains "splash halfway: some letters are in" "$half" "|"

# stars FRAME: the number of stars, outside the art and its margin (80x24)
stars() {
	printf '%s\n' "$1" | awk '{ for (x = 1; x <= 80; x++)
		if (!(NR >= 9 && NR <= 15 && x >= 10 && x <= 71) && substr($0, x, 1) != " ") n++ }
		END { print n + 0 }'
}
first=$(stars "$(lib 'render_splash 80 24 0')")
all=$(stars "$(lib 'render_splash 80 24 "$SPLASH_STEPS"')")
# 1486 cells are open sky; SPLASH_STAR_RARITY makes about 1 in 37 of them a star
if ((all >= 15 && all <= 90)); then pass "splash: stars are rare ($all in 1486 cells)"; else fail "splash: stars are rare" "expected 15 to 90 stars, got $all"; fi
if ((first < all)); then pass "splash: stars come out over time ($first, then $all)"; else fail "splash: stars come out over time" "step 0 has $first, SPLASH_STEPS has $all"; fi

res=$(lib 'C_GREY="<g>" C_BLUE="<b>" C_RESET="</>"; render_splash 80 24 0; echo; echo ---; render_splash 80 24 "$SPLASH_STEPS"')
assert_not_contains "splash colors: no letter is blue while fading in" "${res%%---*}" "<b>"
assert_contains "splash colors: letters are blue once in" "${res#*---}" "<b>___"
assert_contains "splash colors: stars are grey" "${res#*---}" "<g>.</>"

# The length: the steps times the delay, without the drawing time on top
res=$(lib 'awk -v s="$SPLASH_STEPS" -v l="$SPLASH_LENGTH" -v d="$SPLASH_DELAY" "BEGIN { printf \"%.1f %.1f\", s * d, l * d }"')
read -r fade total <<< "$res"
if awk -v f="$fade" 'BEGIN { exit !(f >= 2.5 && f <= 3.5) }'; then pass "splash: the fade takes about 3 seconds ($fade)"; else fail "splash: the fade takes about 3 seconds" "got $fade"; fi
if awk -v t="$total" 'BEGIN { exit !(t >= 4.5 && t <= 5.5) }'; then pass "splash: it lasts about 5 seconds ($total)"; else fail "splash: it lasts about 5 seconds" "got $total"; fi

# ---------- 4. The pmb command ----------

out=$("$PMB" --list)
assert_contains "pmb --list: available product" "$out" "task      available  Tasks, subtasks"
assert_contains "pmb --list: planned product" "$out" "calendar  planned"
out=$("$PMB" --help)
assert_contains "pmb --help" "$out" "Usage: pmb"
out=$("$PMB" --bogus 2>&1)
assert_eq "pmb: an unknown option fails" "1" "$?"
out=$("$PMB" nothing 2>&1)
assert_contains "pmb: an unknown product is named" "$out" "No product called 'nothing'"
root2=$(mktemp -d)
mkdir "$root2/pmb-s"
printf 'name: pmb-s\nstatus: available\nentry: run.sh\nscreen: screen.sh\n' > "$root2/pmb-s/product.txt"
echo 'echo ran-entry' > "$root2/pmb-s/run.sh"
echo 'echo ran-screen' > "$root2/pmb-s/screen.sh"
out=$(PMB_ROOT=$root2 "$PMB" s </dev/null)
assert_eq "pmb PRODUCT: without a terminal, the entry script runs, not the screen" "ran-entry" "$out"
res=$(lib 'discover_products "$1"; echo "${P_SCREEN[0]##*/}"' "$root2")
assert_eq "products: the screen is found" "screen.sh" "$res"
rm -f "$root2/pmb-s/screen.sh"
res=$(lib 'discover_products "$1"; echo "[${P_SCREEN[0]}]"' "$root2")
assert_eq "products: a missing screen is ignored" "[]" "$res"
rm -rf "$root2"
out=$("$PMB" project 2>&1)
assert_contains "pmb: a planned product cannot be started" "$out" "pmb-project is planned and not available yet."
out=$("$PMB" </dev/null 2>&1)
assert_eq "pmb: without a terminal, the full screen refuses with status 2" "2" "$?"
assert_contains "pmb: and points to --list" "$out" "pmb --list"

dir=$(mktemp -d)
out=$(printf '3\n' | PMB_TASK_DIR=$dir "$PMB" task 2>&1)
assert_contains "pmb task: starts pmb-task directly" "$out" "Goodbye!"
out=$(PMB_ROOT=$root "$PMB" b x y)
assert_eq "pmb PRODUCT ARGS: arguments are passed on" "ran-b x y" "$out"

bindir=$(mktemp -d)
ln -s "$PMB" "$bindir/pmb"
out=$(cd / && "$bindir/pmb" --list)
assert_contains "pmb: works through a symlink" "$out" "task      available"

home=$(mktemp -d)
out=$(env -u PMB_HOME HOME=$home "$PMB" --help)
assert_contains "pmb: PMB_HOME defaults to ~/.pmb" "$out" "now $home/.pmb)"
rm -rf "$dir" "$bindir" "$home" "$root"

# ---------- 5. The full screen, in a pseudo-terminal ----------

if ! command -v python3 >/dev/null; then
	skip "full screen (python3 is not available)"
else
	drive() { # drive COLS ROWS KEYS: run pmb in a pseudo-terminal
		python3 -I "$HERE/pty_drive.py" "$1" "$2" "$3" -- bash "$PMB"
	}
	# screen OUT: OUT without escape codes
	screen() { printf '%s' "$1" | sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g'; }
	C_BLUE_CODE=$'\e[94m'

	dir=$(mktemp -d)
	out=$(PMB_TASK_DIR=$dir drive 80 24 "q")
	assert_contains "screen: q quits with status 0" "$out" "EXIT 0"
	assert_contains "screen: uses the alternate screen" "$out" $'\e[?1049h'
	assert_contains "screen: restores the normal screen" "$out" $'\e[?1049l'
	assert_contains "screen: shows the cursor again" "$out" $'\e[?25h'

	out=$(PMB_TASK_DIR=$dir drive 80 24 "j j ENTER ? q")
	assert_contains "screen: opening a planned product explains why not" "$(screen "$out")" "pmb-calendar is planned and not available yet."
	assert_contains "screen: ? shows the keys" "$(screen "$out")" "j/k or arrows: move"

	out=$(PMB_TASK_DIR=$dir drive 80 24 "DOWN UP ENTER WAIT q q")
	assert_contains "screen: Enter opens pmb-task's own full screen" "$(screen "$out")" "Plan my Bash > Task"
	assert_not_contains "screen: without leaving the full screen for the line menu" "$(screen "$out")" "Plan My Bash  ==="
	assert_eq "screen: the normal screen never comes back while the product runs (left once, at the end)" "1" \
		"$(grep -o $'\e\[?1049l' <<< "$out" | wc -l | tr -d ' ')"
	assert_contains "screen: back on the home screen after the product's q" "$(screen "$out")" "Back from pmb-task."
	assert_contains "screen: then q still quits cleanly" "$out" "EXIT 0"

	out=$(PMB_TASK_DIR=$dir drive 80 24 "1 WAIT q 4 q")
	assert_contains "screen: a number opens that product" "$(screen "$out")" "Back from pmb-task."
	assert_contains "screen: a number of a planned product explains why not" "$(screen "$out")" "pmb-user is planned and not available yet."

	out=$(PMB_TASK_DIR=$dir drive 30 8 "q")
	assert_contains "screen: a tiny terminal gets a message, and q still quits" "$(screen "$out")" "Terminal too small."
	assert_contains "screen: tiny terminal exit status" "$out" "EXIT 0"

	# The splash screen. The driver waits a second before the first key, and
	# each WAIT is another second; the splash lasts about five, so a key sent
	# first arrives during it, and six WAITs let it play to the end.
	art=$(lib 'printf "%s\n" "${SPLASH_ART[@]}"')
	splash() { (unset PMB_NO_SPLASH; PMB_TASK_DIR=$dir drive "$@"); }
	out=$(splash 80 24 "WAIT WAIT WAIT WAIT WAIT WAIT q")
	assert_contains "splash: plays when pmb opens" "$(screen "$out")" "$(sed -n 4p <<< "$art")"
	assert_contains "splash: then the home screen opens" "$(screen "${out#*$'\e[2J'*$'\e[2J'}")" "| > 1  Task"
	assert_contains "splash: and q quits" "$out" "EXIT 0"
	assert_contains "splash: with colors, letters are blue" "$out" "$C_BLUE_CODE|_|"

	out=$(splash 80 24 "j q")
	assert_contains "splash: a key skips it, and q then quits from the home screen" "$out" "EXIT 0"
	assert_contains "splash: the key is swallowed, not passed on (j would select Project)" "$(screen "$out")" "| > 1  Task"
	assert_not_contains "splash: so Project is never selected" "$(screen "$out")" "| > 2  Project"

	out=$(splash 80 24 "WAIT WAIT j q")
	assert_not_contains "splash: still playing after 3 seconds, so j is swallowed (Project is never selected)" "$(screen "$out")" "| > 2  Project"
	assert_contains "splash: after 3 seconds, the key skips it and q quits" "$out" "EXIT 0"

	out=$(splash 80 24 "CTRL-C")
	assert_contains "splash: Ctrl-C exits with status 130" "$out" "EXIT 130"
	assert_contains "splash: Ctrl-C restores the normal screen" "$out" $'\e[?1049l'
	assert_contains "splash: Ctrl-C shows the cursor again" "$out" $'\e[?25h'

	out=$(NO_COLOR=1 splash 80 24 "WAIT WAIT WAIT WAIT WAIT WAIT q")
	assert_contains "splash: plays without colors under NO_COLOR" "$out" "$(sed -n 4p <<< "$art")"
	assert_not_contains "splash: and uses no colors" "$out" $'\e[9'

	out=$(PMB_TASK_DIR=$dir drive 80 24 "q")
	assert_not_contains "splash: PMB_NO_SPLASH=1 turns it off" "$out" "$(sed -n 4p <<< "$art")"
	out=$(splash 61 24 "q")
	assert_not_contains "splash: left out when the terminal is too narrow for it" "$(screen "$out")" "$(sed -n 4p <<< "$art")"
	assert_contains "splash: the home screen opens straight away instead" "$(screen "$out")" "| > 1  Task"
	assert_contains "splash: too narrow, q quits" "$out" "EXIT 0"
	rm -rf "$dir"
fi

# ---------- Result ----------

echo
echo "$PASS passed, $FAIL failed, $SKIP skipped."
((FAIL == 0))
