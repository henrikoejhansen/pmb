#!/usr/bin/env bash

# lib/splash.sh: the splash screen shown when pmb starts (FEAT00001).
#
# "Plan my Bash" in ASCII art fades in on a field of twinkling stars. This file
# only draws frames: render_splash builds the frame for a given size and step
# and prints it, so it can be tested without a terminal. Playing the frames is
# up to the caller (play_splash in pmb-tui.sh). Only defines functions and
# settings; it needs screen.sh (for the C_* colors).
#
# The picture is the same every time for a given size: where the stars are,
# and when each letter and star appears, come from a hash of its position, not
# from $RANDOM. Each letter fades in as "." then ":" then itself, so the fade
# also shows without color. With color, letters are grey while they fade in and
# blue once they are in; stars are grey, and white at the peak of a twinkle.

SPLASH_ART=(
	$' ___  _                               ___            _    '
	$'| _ \\| | __ _  _ _     _ __   _  _   | _ ) __ _  ___| |_  '
	$'|  _/| |/ _` || \' \\   | \'  \\ | || |  | _ \\/ _` |(_-<| \' \\ '
	$'|_|  |_|\\__,_||_||_|  |_|_|_| \\_, |  |___/\\__,_|/__/|_||_|'
	$'                              |__/                        '
)
SPLASH_ART_WIDTH=58
SPLASH_FADE=3       # steps a letter takes to fade in: ".", ":", then grey
SPLASH_STEPS=40     # the step from which the picture is complete: about 3 seconds
SPLASH_STAR_RARITY=37 # about one cell in this many, outside the art, is a star
SPLASH_TWINKLE=6    # steps in one twinkle: "*", "+", ".", ".", ".", "+"
SPLASH_LENGTH=66    # steps the splash plays: the fade, then about 2 seconds of twinkle
SPLASH_DELAY=0.07   # seconds between steps; with drawing, a step takes about 0.075,
                    # so the splash lasts about five seconds (FEAT00022)

# splash_fits COLS ROWS: true when the art fits, with a margin of 2 all round
splash_fits() {
	(($1 >= SPLASH_ART_WIDTH + 4 && $2 >= ${#SPLASH_ART[@]} + 4))
}

# splash_hash VAR X Y SALT: a number from 0 to 2^31-1 into VAR, always the same
# for the same arguments
splash_hash() {
	local -n _h=$1
	local _v=$(($2 * 73856093 ^ $3 * 19349663 ^ $4 * 83492791))
	_v=$(((_v ^ (_v >> 13)) * 1274126177 & 0x7fffffff))
	_h=$((_v ^ (_v >> 16)))
}

# splash_prepare COLS ROWS: work out every visible cell of the splash for this
# size, in reading order, into the SPLASH_* cell arrays:
#   SPLASH_X, SPLASH_Y  position (from 0)
#   SPLASH_CH           the letter, or "" for a star
#   SPLASH_T            the step at which it starts to appear
#   SPLASH_P            a star's twinkle phase
# Done once per size; render_splash calls it when the size changes.
splash_prepare() {
	local cols=$1 rows=$2 ah=${#SPLASH_ART[@]} x y ch h ox oy
	ox=$(((cols - SPLASH_ART_WIDTH) / 2))
	oy=$(((rows - ah) / 2))
	SPLASH_X=() SPLASH_Y=() SPLASH_CH=() SPLASH_T=() SPLASH_P=()
	SPLASH_SIZE="${cols}x$rows"
	for ((y = 0; y < rows; y++)); do
		for ((x = 0; x < cols; x++)); do
			if ((y >= oy && y < oy + ah && x >= ox && x < ox + SPLASH_ART_WIDTH)); then
				ch=${SPLASH_ART[y - oy]:x - ox:1}
				[[ $ch == " " ]] && continue
				splash_hash h "$x" "$y" 1
				SPLASH_X+=("$x") SPLASH_Y+=("$y") SPLASH_CH+=("$ch") SPLASH_P+=(0)
				SPLASH_T+=($((h % (SPLASH_STEPS - SPLASH_FADE))))
			elif ((y < oy - 1 || y > oy + ah || x < ox - 2 || x > ox + SPLASH_ART_WIDTH + 1)); then
				# Stars keep a little distance from the letters
				splash_hash h "$x" "$y" 2
				((h % SPLASH_STAR_RARITY == 0)) || continue
				SPLASH_X+=("$x") SPLASH_Y+=("$y") SPLASH_CH+=("")
				splash_hash h "$x" "$y" 3
				SPLASH_T+=($((h % SPLASH_STEPS)))
				splash_hash h "$x" "$y" 4
				SPLASH_P+=($((h % SPLASH_TWINKLE)))
			fi
		done
	done
}

# render_splash COLS ROWS STEP: print the splash at STEP (0 = empty sky, from
# SPLASH_STEPS on = the complete picture, with the stars still twinkling):
# exactly ROWS lines of exactly COLS characters (escape codes aside), with no
# final newline. Returns 1, printing nothing, when the art doesn't fit.
render_splash() {
	local cols=$1 rows=$2 step=$3 i n y=0 x=0 age ch color cur="" line="" gap out=()
	splash_fits "$cols" "$rows" || return 1
	[[ ${SPLASH_SIZE:-} == "${cols}x$rows" ]] || splash_prepare "$cols" "$rows"
	n=${#SPLASH_X[@]}

	# end_line: pad the line to the full width and start the next one
	end_line() {
		printf -v gap '%*s' $((cols - x)) ""
		[[ -n $cur ]] && line+=$C_RESET
		out+=("$line$gap")
		line="" x=0 cur="" y=$((y + 1))
	}

	for ((i = 0; i < n; i++)); do
		age=$((step - SPLASH_T[i]))
		((age >= 0)) || continue
		ch=${SPLASH_CH[i]}
		if [[ -n $ch ]]; then
			color=$C_GREY
			((age == 0)) && ch="."
			((age == 1)) && ch=":"
			((age >= SPLASH_FADE)) && color=$C_BLUE
		else
			case $(((SPLASH_P[i] + step) % SPLASH_TWINKLE)) in
				0) ch="*" color="" ;;
				1 | 5) ch="+" color=$C_GREY ;;
				*) ch="." color=$C_GREY ;;
			esac
		fi
		while ((y < SPLASH_Y[i])); do end_line; done
		printf -v gap '%*s' $((SPLASH_X[i] - x)) ""
		line+=$gap
		if [[ $color != "$cur" ]]; then
			[[ -n $cur ]] && line+=$C_RESET
			line+=$color
			cur=$color
		fi
		line+=$ch
		x=$((SPLASH_X[i] + 1))
	done
	while ((y < rows)); do end_line; done

	local IFS=$'\n'
	printf '%s' "${out[*]}"
}
