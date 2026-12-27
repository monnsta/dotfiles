#!/bin/sh

width="${1:-0}"
count="${2:-1}"
name="${3:-}"
index="${5:-1}"

case "$width" in
    ''|*[!0-9]*) width=0 ;;
esac

case "$count" in
    ''|*[!0-9]*) count=1 ;;
esac

case "$index" in
    ''|*[!0-9]*) index=1 ;;
esac

[ "$count" -lt 1 ] && count=1
[ "$index" -lt 1 ] && index=1

avail=$((width - 11 - count))
[ "$avail" -lt 0 ] && avail=0

slot=$((avail / count))
rem=$((avail % count))

[ "$index" -le "$rem" ] && slot=$((slot + 1))

inner=$((slot - ${#name}))

[ "$inner" -lt 2 ] && inner=2

left=$((inner / 2))
right=$((inner - left))

printf '%*s%s%*s' "$left" '' "$name" "$right" ''
