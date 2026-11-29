#!/usr/bin/env bash

# lib/records.sh: read Plan my Bash records.
#
# Every Plan my Bash file uses the same format: a header of "key: value"
# lines, a blank line, and a free-form body.
#
#   name: pmb-task
#   status: available
#
#   Anything below the blank line is the body.
#
# The key is everything before the first ":". One space after the colon is
# removed; the rest is the value, so values may contain colons. The header
# ends at the first empty line. This file only defines functions.

# read_record FILE: the header into the parallel arrays H_KEYS and H_VALUES (in
# file order), the body into H_BODY. Header lines without a colon are skipped.
# Returns 1 if FILE cannot be read.
read_record() {
	local file="$1" line val in_header=1 body=""
	H_KEYS=() H_VALUES=() H_BODY=""
	[[ -f $file && -r $file ]] || return 1
	while IFS= read -r line || [[ -n $line ]]; do
		if ((in_header)); then
			if [[ -z $line ]]; then
				in_header=0
				continue
			fi
			[[ $line == *:* ]] || continue
			val=${line#*:}
			H_KEYS+=("${line%%:*}")
			H_VALUES+=("${val# }")
		else
			body+=$line$'\n'
		fi
	done < "$file"
	H_BODY=${body%$'\n'}
}

# header_value KEY: print KEY's value from the last read_record (the first one
# if it appears twice). Returns 1, printing nothing, when KEY is missing.
header_value() {
	local i
	for i in "${!H_KEYS[@]}"; do
		if [[ ${H_KEYS[i]} == "$1" ]]; then
			printf '%s' "${H_VALUES[i]}"
			return 0
		fi
	done
	return 1
}
