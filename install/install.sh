#!/bin/sh
set -eu

repo_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
. "$repo_root/install/tasks/registry.sh"

dry_run=0
list_only=0
platform=
selected_task=
selected_group=
skip_list=' '
backup_replace=0
non_interactive=0
skip_tpm=0

usage() {
	cat <<'EOF'
Usage: sh install/install.sh [options]

Run setup tasks individually or by group.

Selection:
  --list                    List available tasks and groups
  --all                     Run every available task (the default)
  --task ID                 Run one task (repeatable)
  --group ID                Run every task in a group
  --skip ID                 Skip a task or an entire group (repeatable)

Execution:
  --dry-run                 Preview actions without changing files
  --platform NAME           Select termux or linux (auto-detected)
  --backup-and-replace      Back up unmanaged config conflicts
  --non-interactive         Stop on conflicts unless backup is explicit
  --skip-tpm                Skip TPM bootstrap during the tmux task
  --help                    Show this help

Examples:
  sh install/install.sh
  sh install/install.sh --group environment
  sh install/install.sh --group config
  sh install/install.sh --task environment.set-shell
  sh install/install.sh --task config.fish
  sh install/install.sh --task config.tmux --dry-run
  sh install/install.sh --group config --skip config.tmux
EOF
}

die() {
	printf 'dotfiles: %s\n' "$*" >&2
	exit 2
}

while [ "$#" -gt 0 ]; do
	case "$1" in
		--list|list) list_only=1 ;;
		--all) selected_task=; selected_group= ;;
		--dry-run) dry_run=1 ;;
		--task|--only)
			[ "$#" -ge 2 ] || die "$1 requires a task ID"
			case " $(task_ids) " in
				*" $2 "*) ;;
				*) die "unknown task: $2" ;;
			esac
			selected_task="$selected_task $2 "
			shift
			;;
		--group)
			[ "$#" -ge 2 ] || die "--group requires a group ID"
			case " $(task_group_ids) " in
				*" $2 "*) ;;
				*) die "unknown task group: $2" ;;
			esac
			[ -z "$selected_group" ] || die "choose either --task or --group"
			selected_group=$2
			shift
			;;
		--skip)
			[ "$#" -ge 2 ] || die "--skip requires a task or group ID"
			case " $(task_ids) $(task_group_ids) " in
				*" $2 "*) ;;
				*) die "unknown task or group: $2" ;;
			esac
			skip_list="$skip_list$2 "
			shift
			;;
		--platform)
			[ "$#" -ge 2 ] || die "--platform requires a value"
			platform=$2
			shift
			;;
		--backup-and-replace) backup_replace=1 ;;
		--non-interactive) non_interactive=1 ;;
		--skip-tpm) skip_tpm=1 ;;
		--help|-h) usage; exit 0 ;;
		*) die "unknown option: $1" ;;
	esac
	shift
done

if [ "$list_only" -eq 1 ]; then
	printf 'Available task groups and tasks:\n'
	for group in $(task_group_ids); do
		printf '\n%s  %s\n' "$group" "$(task_description "$group")"
		for task in $(task_ids); do
			[ "$(task_parent "$task")" = "$group" ] || continue
			printf '  %-26s %s\n' "$task" "$(task_description "$task")"
			for dependency in $(task_dependencies "$task"); do
				printf '    requires: %s\n' "$dependency"
			done
		done
	done
	exit 0
fi

[ -z "$selected_group" ] || [ -z "$selected_task" ] || die "choose either --task or --group"

deploy_config() {
	component=$1
	shift
	set -- --component "$component"
	[ "$dry_run" -eq 0 ] || set -- "$@" --dry-run
	[ -z "$platform" ] || set -- "$@" --platform "$platform"
	[ "$backup_replace" -eq 0 ] || set -- "$@" --backup-and-replace
	[ "$non_interactive" -eq 0 ] || set -- "$@" --non-interactive
	[ "$skip_tpm" -eq 0 ] || set -- "$@" --skip-tpm
	sh "$repo_root/install/deploy-config.sh" "$@"
}

is_skipped() {
	case "$skip_list" in
		*" $1 "*) return 0 ;;
	esac
	if [ -n "$2" ]; then
		case "$skip_list" in
			*" $2 "*) return 0 ;;
		esac
	fi
	return 1
}

should_run() {
	task=$1
	if [ -n "$selected_task" ]; then
		case "$selected_task" in
			*" $task "*) ;;
			*) return 1 ;;
		esac
	elif [ -n "$selected_group" ]; then
		[ "$(task_parent "$task")" = "$selected_group" ] || return 1
	fi
	parent=$(task_parent "$task")
	is_skipped "$task" "$parent" && return 1
	return 0
}

resolved_tasks=
resolving_tasks=

resolve_task() {
	task=$1
	case " $resolved_tasks " in
		*" $task "*) return 0 ;;
	esac
	case " $resolving_tasks " in
		*" $task "*) die "dependency cycle detected at $task" ;;
	esac
	resolving_tasks="$resolving_tasks$task "

	for dependency in $(task_dependencies "$task"); do
		case " $(task_ids) " in
			*" $dependency "*) ;;
			*) die "task $task declares unknown dependency: $dependency" ;;
		esac
		dependency_parent=$(task_parent "$dependency")
		if is_skipped "$dependency" "$dependency_parent"; then
			die "task $task requires skipped dependency $dependency"
		fi
		resolve_task "$dependency"
	done

	resolving_tasks=${resolving_tasks%"$task "}
	resolved_tasks="$resolved_tasks$task "
}

for task in $(task_ids); do
	if should_run "$task"; then
		resolve_task "$task"
	fi
done

set -- $resolved_tasks
selected_count=$#
[ "$selected_count" -gt 0 ] || die "no tasks selected"

printf 'dotfiles setup | platform: %s\n' "${platform:-auto-detect}"
printf 'Selected tasks: %s\n\n' "$selected_count"
completed=0
failed=0
skipped=0
failed_tasks=' '
step=0
for task in $resolved_tasks; do
	step=$((step + 1))
	description=$(task_description "$task")
	blocked_dependency=
	for dependency in $(task_dependencies "$task"); do
		case "$failed_tasks" in
			*" $dependency "*) blocked_dependency=$dependency; break ;;
		esac
	done
	if [ -n "$blocked_dependency" ]; then
		skipped=$((skipped + 1))
		failed_tasks="$failed_tasks$task "
		printf '[%s/%s] SKIP %s (dependency failed: %s)\n\n' "$step" "$selected_count" "$task" "$blocked_dependency"
		continue
	fi
	printf '[%s/%s] %s\n' "$step" "$selected_count" "$description"
	if task_run "$task"; then
		completed=$((completed + 1))
		printf '  OK  %s\n\n' "$task"
	else
		failed=$((failed + 1))
		failed_tasks="$failed_tasks$task "
		printf '  FAIL %s\n\n' "$task" >&2
	fi
done

printf 'Summary: %s completed, %s failed, %s blocked.\n' "$completed" "$failed" "$skipped"
[ "$failed" -eq 0 ]
