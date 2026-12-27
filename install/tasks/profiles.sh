#!/bin/sh

profile_registry_file=$repo_root/install/data/profiles.tsv

profile_exists() {
	awk -F '\t' -v wanted="$1" '
		$0 !~ /^[[:space:]]*#/ && $1 == wanted { found = 1 }
		END { exit !found }
	' "$profile_registry_file"
}

profile_description() {
	awk -F '\t' -v wanted="$1" '
		$0 !~ /^[[:space:]]*#/ && $1 == wanted { print $2; found = 1; exit }
		END { if (!found) exit 1 }
	' "$profile_registry_file"
}

profile_tasks() {
	awk -F '\t' -v wanted="$1" '
		$0 !~ /^[[:space:]]*#/ && $1 == wanted { print $3; found = 1; exit }
		END { if (!found) exit 1 }
	' "$profile_registry_file"
}

profile_excludes() {
	awk -F '\t' -v wanted="$1" '
		$0 !~ /^[[:space:]]*#/ && $1 == wanted { print $4; found = 1; exit }
		END { if (!found) exit 1 }
	' "$profile_registry_file"
}
