#!/bin/sh
# The PreToolUse hook of the Buivo plugin on Write, Edit and MultiEdit: before Claude Code changes a file that a person holds, it asks the
# person. Buivo writes the held files, one per line, to <project>/.buivo/held-paths.txt; this hook reads that file and nothing else.
#
# Claude Code passes the call as JSON on stdin (the plugin's hooks.json runs: sh "${CLAUDE_PLUGIN_ROOT}/scripts/held-paths.sh").
# It takes the project folder from CLAUDE_PROJECT_DIR (Claude Code exports it to hook processes) and from the working folder when that is
# not set.
#
# Prints ONE line of JSON, {"hookSpecificOutput":{... "permissionDecision":"ask" ...}}, when the file is held, and nothing otherwise
# (no fence file, empty or non-JSON input, a file the fence does not name). It never denies and always exits 0: the person decides.
# A held line is a file (`src/a.ts`), a folder (`docs/`) or a folder and everything below it (`tests/**`); `./` and a trailing CR are ignored.
# It names no path in what it prints, and it reads nothing but the fence file and the call on stdin.

f=$(sed -nE 's/.*"file_path" *: *"(([^"\\]|\\.)*)".*/\1/p')
r="$CLAUDE_PROJECT_DIR"
[ -n "$r" ] || r=$PWD
h="$r/.buivo/held-paths.txt"
[ -f "$h" ] || exit 0
f=$(printf '%s' "$f" | awk -v r="$r/" 'index($0,r)==1{print substr($0,length(r)+1);next}{print}')
awk -v f="$f" '{sub(/\r$/,"");sub(/^\.\//,"");sub(/\/(\*\*)?$/,"")} $0!=""&&(f==$0||index(f,$0"/")==1){m=1} END{exit !m}' "$h" \
  && printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"Buivo says a person holds this file. Ask the person before you change it."}}'
exit 0
