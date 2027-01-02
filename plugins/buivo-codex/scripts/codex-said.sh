#!/bin/sh
# What Codex says between its tools, for the Workroom.
#
# Usage: sh codex-said.sh <transcript> <from file> <read file>     (`hook-door.sh` runs it, and only of a session the person opened in the Workroom)
#
#   <from file>  holds how long the transcript was, in bytes, when the session was opened: what came before is never read
#   <read file>  where this script keeps how far it has read, so each text is said once
#
# Codex has no hook for these texts (Claude Code has one: `said.sh`), and its hooks name the session's transcript. Each line of it is one JSON object; the texts on the way are the
# assistant's messages of the phase `commentary`. The answer that ends the turn is of another phase and is left out: the `Stop` hook says it.
#
# It prints one JSON list of texts, as they are written in the transcript, or nothing: no such lines (the format is the client's own and may change), a transcript that is not there, another
# hook reading it at this moment (the next one says them). It uses no network, writes only the read file, prints nothing to stderr and always exits 0.

exec 2>/dev/null
LC_ALL=C
export LC_ALL
umask 077

transcript=$1
from_file=$2
read_file=$3
[ -n "$transcript" ] && [ -f "$transcript" ] && [ -f "$from_file" ] && [ -n "$read_file" ] || exit 0

# Two hooks may run at once. A lock older than a minute is of a hook that was stopped in the middle.
lock="$read_file.lock"
if ! mkdir "$lock"; then
  [ -n "$(find "$lock" -maxdepth 0 -mmin +1)" ] || exit 0
fi
trap 'rmdir "$lock"' EXIT

at=''
if [ -f "$read_file" ]; then
  read -r at <"$read_file"
else
  read -r at <"$from_file"
fi
case $at in
  '' | *[!0-9]*) exit 0 ;;
esac
size=$(($(wc -c <"$transcript")))
[ "$size" -gt "$at" ] || exit 0
# A long way behind: only the end is read, and the hook keeps its time.
if [ $((size - at)) -gt 50000000 ]; then
  at=$((size - 50000000))
fi

# The first line of what it prints is how many bytes were read: whole lines only, a line that is still being written waits for the next hook.
found=$(tail -c "+$((at + 1))" "$transcript" | head -c "$((size - at))" | awk -v most="$((size - at))" '
  {
    if (taken + length($0) + 1 > most) next
    taken += length($0) + 1
  }
  /"type":"response_item"/ && /"role":"assistant"/ && /"phase":"commentary"/ {
    rest = $0
    while (match(rest, /"text":"([^"\\]|\\.)*"/)) {
      text = substr(rest, RSTART + 7, RLENGTH - 7)
      if (text != "\"\"") said = said (said == "" ? "" : ",") text
      rest = substr(rest, RSTART + RLENGTH)
    }
  }
  END { printf "%d\n%s", taken, said }')
taken=$(printf '%s\n' "$found" | head -n 1)
case $taken in
  '' | *[!0-9]*) exit 0 ;;
esac
printf '%s\n' "$((at + taken))" >"$read_file"
said=$(printf '%s\n' "$found" | sed 1d)
[ -z "$said" ] || printf '[%s]\n' "$said"
exit 0
