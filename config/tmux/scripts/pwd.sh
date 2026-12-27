#!/bin/sh
p=$1
[ -n "$HOME" ] && case "$p" in "$HOME"|"$HOME"/*) p="~${p#"$HOME"}" ;; esac
case "$p" in
	/|~) printf '%s\n' "$p"; exit 0 ;;
esac
IFS=/ read -r first rest <<EOF
$p
EOF
[ -z "$rest" ] && { printf '%s\n' "$p"; exit 0; }
out=""
old_ifs=$IFS
IFS=/
set -- $rest
IFS=$old_ifs
last_idx=$#
i=1
for seg in "$@"; do
	if [ "$i" -eq "$last_idx" ]; then
		out="$out/$seg"
	else
		case "$seg" in
			.*) out="$out/$(printf '%.2s' "$seg")" ;;
			*)  out="$out/$(printf '%.1s' "$seg")" ;;
		esac
	fi
	i=$((i + 1))
done
case "$p" in
	/*) printf '/%s\n' "${out#/}" ;;
	*)  printf '%s%s\n' "$first" "$out" ;;
esac
