#!/bin/sh
# Counts the tokens a session has spent since the person opened it in the Workroom, per model, from the client's own transcript on this machine.
#
# Usage: sh session-usage.sh <transcript> <from>     (`hook-door.sh` runs it at the end of a turn, and only of a session the person opened in the Workroom: opening it is their yes)
#
# `<from>` is how long the transcript was, in bytes, when the session was opened: what came before is not counted.
#
# It prints one JSON array, `[{"model":"<id>","input":n,"output":n,"cache":n}, ...]`, eight models at most: model ids and numbers, never a word of the transcript. It prints
# nothing for a transcript that is not there, is very long or has no such lines (the format is the client's own and may change). It uses no network, writes nothing, reads no
# other file and always exits 0. Buivo keeps the family of the model only, and only if the person lets it measure their use.

exec 2>/dev/null
transcript=$1
[ -n "$transcript" ] && [ -f "$transcript" ] || exit 0
case $2 in
  '' | *[!0-9]*) exit 0 ;;
esac
# Claude Code stops a hook after 5 seconds, and the words of the turn matter more (125 MB take a tenth of a second).
[ $(($(wc -c <"$transcript") - $2)) -le 500000000 ] || exit 0

tail -c "+$(($2 + 1))" "$transcript" | awk '
  function num(key, found) {
    if (!match($0, "\"" key "\":[0-9]+")) return 0
    found = substr($0, RSTART, RLENGTH); sub(/.*:/, "", found); return found + 0
  }
  /"type":"assistant"/ {
    if (!match($0, /"id":"msg_[A-Za-z0-9_]+"/)) next
    id = substr($0, RSTART + 6, RLENGTH - 7)
    if (!match($0, /"model":"[A-Za-z0-9_.:-]+"/)) next
    name = substr($0, RSTART + 9, RLENGTH - 10)
    # The totals come after the words of the message: the input of a tool, before them, may use the same names.
    at = 0
    while (next_at = index(substr($0, at + 1), "\"usage\":{")) at += next_at
    if (!at) next
    $0 = substr($0, at)
    # One message is written once per block of it, each time with its totals: the last line of an id is the one that counts.
    model[id] = name
    # What was written to the cache was sent too: only what was read back from it is counted apart.
    input[id] = num("input_tokens") + num("cache_creation_input_tokens"); output[id] = num("output_tokens"); cache[id] = num("cache_read_input_tokens")
  }
  END {
    for (id in model) { m = model[id]; i[m] += input[id]; o[m] += output[id]; c[m] += cache[id] }
    for (m in i) {
      printf "%s{\"model\":\"%s\",\"input\":%.0f,\"output\":%.0f,\"cache\":%.0f}", (n++ ? "," : "["), m, i[m], o[m], c[m]
      if (n == 8) break
    }
    if (n) printf "]"
  }
'
exit 0
