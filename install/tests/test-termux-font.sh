#!/bin/sh
set -eu

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd -P)
install_root=$(CDPATH= cd -- "$script_dir/.." && pwd -P)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
HOME=$tmp/home
export HOME
mkdir -p "$HOME/.termux"

UI_WIDTH=200 sh "$install_root/actions/install-termux-font.sh" --dry-run > "$tmp/dry-run"
grep -Fq "JetBrainsMono Nerd Font Regular" "$tmp/dry-run"
grep -Fq "$HOME/.termux/font.ttf" "$tmp/dry-run"
grep -Fq 'SIL Open Font License 1.1' "$tmp/dry-run"
[ ! -e "$HOME/.termux/font.ttf" ]

mock_bin=$tmp/bin
mkdir -p "$mock_bin"
cat > "$mock_bin/git" <<'EOF'
#!/bin/sh
[ "$1" = hash-object ] || exit 1
case "$2" in
	*/font.ttf|*/JetBrainsMonoNerdFont-Regular.ttf)
		printf '%s\n' fb7c2ab39f128f52269e26cf3eaaa11082ceec8d
		;;
	*/JetBrainsMono-Nerd-Font-OFL.txt)
		printf '%s\n' 8bee4148c1d54dbf5dae6d6c117fc80414266abb
		;;
	*) exit 1 ;;
esac
EOF
cat > "$mock_bin/curl" <<'EOF'
#!/bin/sh
output=
url=
while [ "$#" -gt 0 ]; do
	case "$1" in
		--output) output=$2; shift 2 ;;
		https://*) url=$1; shift ;;
		*) shift ;;
	esac
done
[ -n "$output" ] && [ -n "$url" ] || exit 1
case "$url" in
	*JetBrainsMonoNerdFont-Regular.ttf) printf 'font fixture\n' > "$output" ;;
	*/OFL.txt) printf 'license fixture\n' > "$output" ;;
	*) exit 1 ;;
esac
EOF
chmod +x "$mock_bin/git" "$mock_bin/curl"
PATH=$mock_bin:$PATH sh "$install_root/actions/install-termux-font.sh" > "$tmp/install"
grep -Fq 'JetBrainsMono Nerd Font Regular v3.5.1 installed' "$tmp/install"
[ -s "$HOME/.termux/font.ttf" ]
[ -s "$HOME/.termux/JetBrainsMono-Nerd-Font-OFL.txt" ]
grep -qx 'version=v3.5.1' "$HOME/.termux/.dotfiles-font-managed"
grep -qx 'font=1' "$HOME/.termux/.dotfiles-font-managed"
grep -qx 'license=1' "$HOME/.termux/.dotfiles-font-managed"

PATH=$mock_bin:$PATH sh "$install_root/actions/install-termux-font.sh" --remove-managed > "$tmp/remove"
[ ! -e "$HOME/.termux/font.ttf" ]
[ ! -e "$HOME/.termux/JetBrainsMono-Nerd-Font-OFL.txt" ]
[ ! -e "$HOME/.termux/.dotfiles-font-managed" ]

mkdir -p "$HOME/.termux"
printf 'user font\n' > "$HOME/.termux/font.ttf"
if sh "$install_root/actions/install-termux-font.sh" > "$tmp/conflict" 2>&1; then
	printf 'Font installer replaced an unmanaged font without approval.\n' >&2
	exit 1
fi
grep -Fq 'Use --backup y' "$tmp/conflict"
grep -Fq 'user font' "$HOME/.termux/font.ttf"

sh "$install_root/actions/install-termux-font.sh" --remove-managed > "$tmp/remove-unmanaged"
grep -Fq 'No recognized dotfiles-managed Termux font' "$tmp/remove-unmanaged"
grep -Fq 'user font' "$HOME/.termux/font.ttf"

printf 'Termux font installer tests passed.\n'
