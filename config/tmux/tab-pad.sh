#!/bin/sh
width="$1"
count="$2"
name="$3"
index="${5:-1}"

avail=$((width - 8 - count))
[ "$avail" -lt 10 ] && avail=10

[ "$count" -lt 1 ] && count=1
slot=$((avail / count))
rem=$((avail % count))

if [ "$index" -le "$rem" ]; then
	slot=$((slot + 1))
fi

inner=$((slot - ${#name}))
[ "$inner" -lt 2 ] && inner=2

left=$((inner / 2))
right=$((inner - left))

printf '%*s' "$left" ''
printf '%s' "$name"
printf '%*s' "$right" ''
