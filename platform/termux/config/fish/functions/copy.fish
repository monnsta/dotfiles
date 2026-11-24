function copy
    if test (count $argv) -eq 0
        termux-clipboard-set
        return
    end

    python3 -c '
import sys, os, glob, fnmatch

args = sys.argv[1:]
exclude_patterns = []
paths = []

i = 0
while i < len(args):
	if args[i] in ("-x", "--exclude"):
		i += 1
		while i < len(args) and not args[i].startswith("-"):
			exclude_patterns.append(args[i])
			i += 1
	else:
		paths.append(args[i])
		i += 1

def is_excluded(filepath):
	rel_path = os.path.relpath(filepath)
	filename = os.path.basename(filepath)
	for pat in exclude_patterns:
		if fnmatch.fnmatch(filename, pat) or fnmatch.fnmatch(rel_path, pat) or fnmatch.fnmatch(filepath, pat):
			return True
	return False

def collect_files(target):
	collected = []
	if os.path.isfile(target):
		if not is_excluded(target):
			collected.append(target)
	elif os.path.isdir(target):
		for root, dirs, files in os.walk(target):
			for file in files:
				full_path = os.path.join(root, file)
				if not is_excluded(full_path):
					collected.append(full_path)
	return collected

all_files = []
for p in paths:
	all_files.extend(collect_files(p))

output = []
for file_path in all_files:
	try:
		with open(file_path, "r", encoding="utf-8", errors="ignore") as f:
			content = f.read()
	except Exception:
		continue

	ext = os.path.splitext(file_path)[1].lstrip(".") or "txt"
	safe_content = content.replace("```", "\\\\`\\\\`\\\\`")

	output.append(f"{file_path}\n```{ext}\n{safe_content}\\n```")

final_str = "\\n\\n".join(output)

import subprocess
process = subprocess.Popen(["termux-clipboard-set"], stdin=subprocess.PIPE, text=True)
process.communicate(input=final_str)
' $argv
end
