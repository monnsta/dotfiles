#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
repo_root=$(CDPATH= cd -- "$install_root/.." && pwd -P)
. "$script_dir/lib/assertions.sh"
registry=$install_root/tests/suites.tsv

awk -F '\t' '
	$0 ~ /^[[:space:]]*#/ || NF == 0 { next }
	NF != 4 { printf "Malformed test registry row %d\n", NR > "/dev/stderr"; failed=1; next }
	$2 == "main" { printf "Generic main case is not allowed (row %d)\n", NR > "/dev/stderr"; failed=1 }
	{
		id=$1 "." $2
		if (seen[id]++) { printf "Duplicate test case ID: %s\n", id > "/dev/stderr"; failed=1 }
		count++
	}
	END { if (count == 0) failed=1; exit failed }
' "$registry"

while IFS="$(printf '\t')" read -r suite case_id script description; do
	case "$suite" in ''|'#'*) continue ;; esac
	test_assert_file "$repo_root/$script" || {
		printf 'Missing registered test script: %s\n' "$script" >&2
		exit 1
	}
done < "$registry"
printf 'Test registry structure tests passed.\n'
