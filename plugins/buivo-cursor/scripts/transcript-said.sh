#!/bin/sh
# What Codex and Grok Build say between their tools, for the Workroom. One text for both plugins, generated into each (`plugin-assets.ts`).
#
# Usage: sh transcript-said.sh <client> <transcript> <from file> <read file> [event]     (`hook-door.sh` runs it, and only of a session the person opened in the Workroom)
#
#   <client>     `codex` or `grok_build`: whose transcript it is
#   <from file>  holds how long the transcript was, in bytes, when the session was opened: what came before is never read
#   <read file>  where this script keeps how far it has read, so each text is said once
#   [event]      the hook that asks. Of Grok Build, the last text there is at its `Stop` is the answer, which the hook itself says
#
# Neither client has a hook for these texts (Claude Code has one: `said.sh`), and the hooks of both name the session's transcript. Each line of it is one JSON object. Codex: the texts on the
# way are the assistant's messages of the phase `commentary`; the answer that ends the turn is of another phase and is left out: the `Stop` hook says it. Grok Build: each finished text of the
# agent is one line, an `agent_message_chunk`.
#
# It prints one JSON list of texts, as they are written in the transcript, or nothing: no such lines (the format is the client's own and may change), a transcript that is not there, another
# hook reading it at this moment (the next one says them). It uses no network, writes only the read file, prints nothing to stderr and always exits 0.

exec 2>/dev/null
LC_ALL=C
export LC_ALL
umask 077

client=$1
transcript=$2
from_file=$3
read_file=$4
event=${5:-}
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
found=$(tail -c "+$((at + 1))" "$transcript" | head -c "$((size - at))" | awk -v most="$((size - at))" -v client="$client" -v event="$event" '
  {
    if (taken + length($0) + 1 > most) next
    taken += length($0) + 1
  }
  (client == "codex" && /"type":"response_item"/ && /"role":"assistant"/ && /"phase":"commentary"/) || (client == "grok_build" && /"sessionUpdate":"agent_message_chunk"/) {
    rest = $0
    while (match(rest, /"text":"([^"\\]|\\.)*"/)) {
      text = substr(rest, RSTART + 7, RLENGTH - 7)
      if (text != "\"\"") texts[++count] = text
      rest = substr(rest, RSTART + RLENGTH)
    }
  }
  END {
    if (client == "grok_build" && event == "Stop") count--
    for (i = 1; i <= count; i++) said = said (i == 1 ? "" : ",") texts[i]
    printf "%d\n%s", taken, said
  }')
taken=$(printf '%s\n' "$found" | head -n 1)
case $taken in
  '' | *[!0-9]*) exit 0 ;;
esac
printf '%s\n' "$((at + taken))" >"$read_file"
said=$(printf '%s\n' "$found" | sed 1d)
[ -z "$said" ] || printf '[%s]\n' "$said"
exit 0
