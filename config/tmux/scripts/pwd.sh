#!/bin/sh
set -eu

path="${1:-}"
[ -n "$path" ] || exit 0

case "$HOME" in
    '')
        ;;
    *)
        case "$path" in
            "$HOME"|"$HOME"/*)
                path="~${path#"$HOME"}"
                ;;
        esac
        ;;
esac

case "$path" in
    /|~)
        printf '%s\n' "$path"
        exit 0
        ;;
esac

prefix=
case "$path" in
    /*)
        prefix=/
        path=${path#/}
        ;;
esac

result=
while [ -n "$path" ]; do
    case "$path" in
        */*)
            segment=${path%%/*}
            path=${path#*/}
            shorten=1
            ;;
        *)
            segment=$path
            path=
            shorten=0
            ;;
    esac

    if [ "$shorten" -eq 1 ]; then
        case "$segment" in
            .*)
                segment=$(printf '%.2s' "$segment")
                ;;
            *)
                segment=$(printf '%.1s' "$segment")
                ;;
        esac
    fi

    if [ -n "$result" ]; then
        result="$result/$segment"
    else
        result=$segment
    fi
done

printf '%s%s\n' "$prefix" "$result"
