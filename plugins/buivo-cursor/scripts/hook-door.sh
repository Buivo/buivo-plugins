#!/bin/sh
# The passive hooks of the Buivo plugins: one hook of Claude Code, of Codex or of Grok Build, handed to the Buivo hook door (`<MCP origin>/mcp/hook-door`).
#
# Usage: sh hook-door.sh <event> [client] [surface]   (hooks/hooks.json runs exactly this; the hook's own JSON is on stdin, as the client gives it)
#   [client] `claude_code`, the default, `codex` or `grok_build`. What is said of Claude Code below holds for all, but for what THE OTHER CLIENTS says.
#   [surface] of Grok Build: `terminal`, or `window`, its desktop app, whose hooks have other names and answers.
#   <event>  the hook: PreToolUse, PostToolUse, PostToolUseFailure, UserPromptSubmit, Stop, SubagentStart, SubagentStop, TaskCreated, TaskCompleted, SessionEnd;
#            or BuivoIdleWake, the ask of the idle waiter (`idle-wake.sh`, which runs this script): Buivo's answer is then the bare prompt the waiter wakes the
#            session with, printed as it is; or SessionStart, which is answered here and never sent.
#
# THE SAME CONVERSATION TWICE. In a BuiSandbox, a conversation that another terminal is working in (`open-elsewhere.sh`) is told so at its start and at each prompt, and does nothing:
# the prompt and the tools are refused, and nothing of it is sent, so its end is never taken for the end of the one at work. It works again as soon as the other one is closed.
#
# THE IDLE WAITER. A prompt, a tool use or the end of the session means the session is not idle: the waiter of that session (`idle-wake.sh`) is disarmed here (its
# marker file is removed) and stops at its next look.
#
# THE OTHER CLIENTS. Codex gives a plugin no setting and no header helper, so its plugin's address is the one of its own MCP server (`../.mcp.json`), and its MCP calls carry no installation id: the
# invitation (`workroom-session-start.sh`) hands the id to the agent, which gives it to `start_workroom_session`, and from that call on the door answers it. Codex goes on after a `Stop` hook that
# says `decision: block` with a reason, and Buivo answers its `Stop` that way. It has no hook for the texts between its tools: `transcript-said.sh` reads them in its transcript.
# In a repository whose own `.codex/hooks.json` reports to Buivo already, this script sends nothing, or every event would show twice. Grok Build: its terminal runs the same header helper as Claude Code, its app none. Its hooks are turned into these ones by
# `grok-hook.sh`, which only its plugin carries: what its sub-agents do comes in sessions of their own, each answer comes twice, and a turn ends under three names.
#
# WHY A COMMAND HOOK. Claude Code never starts a sign-in for an `mcp_tool` hook, and prints one as failed after every prompt and tool use while the Buivo server is not
# connected ("Authentication required"): a person who removed the connection saw 1,015 red lines in one session. A command hook that prints nothing and exits 0 is silent.
#
# WHAT IT PRINTS: nothing, or ONE line of JSON, the hook's output when Buivo has something to tell the model (`hookSpecificOutput.additionalContext`: what Bui said, the order
# waiting for this session, the questions that hold its build). It prints NOTHING to stderr, ever, and it exits 0 whatever happens: no network, no id, a refusal, a server that
# is down, a reply that is not JSON.
#
# WHO MAY BE ANSWERED. Only the connection decides. The script sends the id of this installation (`X-Buivo-Installation`: 128 random bits `context.sh` made once, kept in
# $CLAUDE_PLUGIN_DATA or the Claude config folder, and sent to Buivo only). Buivo answers an id that is bound to a connection with a live sign-in, and answers every other id
# with a 204: never signed in, or removed in Buivo. After a 204, a 401 or a 403 the script says nothing and sends nothing for the rest of this session, for two minutes at a
# time, so a signed-out client costs Buivo one small call now and then and shows the person nothing. The same holds when Buivo does not answer a machine it said no "yes" to in the
# last hours.
#
# AN ANSWER THAT DOES NOT COME IS NOT A NO. A slow network, a busy Buivo (429, 5xx) or a time limit says nothing about the connection. While Buivo said "yes" in the last hours,
# a hook of the Workroom that did not get through is KEPT (see below) and the script waits some seconds (3, 6, 12, 24, then 30), not two minutes, before it calls again. The hooks of
# those seconds are kept too, without a call. The next hook that may call sends what is kept first, oldest first, and then itself. `Stop` calls whatever the wait says, because no
# hook follows it until the person types; what is still kept then goes with the asks of the idle waiter. (One slow answer used to silence a session for two minutes and its
# events were lost, the answer of the turn with them: 2026-12-22.)
#
# WHAT LEAVES THE MACHINE. A signed-out client sends the installation id, the folder's project hints (what `context.sh` prints for the MCP server: the project id or the git
# remotes as owner/name, and the names of the variables that say where the session runs) and the NAME of the event: a probe, which carries no hook. The hook's own JSON
# (what the person typed, the tool and its input and output) is sent only while the connection answered "yes" in the last minute, and Buivo drops it unread if the connection
# was removed in that minute. This holds for a kept hook too: it waits for a new "yes" before it is sent. The id authorises passive activity and nothing else: the door reads and
# writes no project data.
#
# ONLY WHAT BUIVO USES. Before a tool runs, and after it in a session the person did not open in the Workroom, Buivo reads the tool's name, the file's path and the folder, for the online
# bar, and nothing else (a read or a search is told once, when it is done); of a task of the plan, its title; of a prompt in such a session, that there was one. So nothing else is sent, and none of it is kept: what the person wrote, what a
# tool was given and what it answered stay on this machine. Buivo says at each hook whether the session is open there; until it said that it is not, the hook goes whole. The end of a turn goes
# whole always: its last words are the answer to a message of the team, or what the person is told of an order that was left open, and only Buivo knows whether one waits. (Every
# terminal sent every tool's whole output, open or not, and a slow network spent its upload on what Buivo dropped: 2027-01-01.)
#
# NO TEXT LONGER THAN BUIVO READS. In a session that is open, a text of a hook (a file, an output) is cut to TEXT_BYTES here: the door reads the first 100,000 characters of each and drops
# the rest, so the rest is not uploaded.
#
# WHAT CLAUDE SAYS BETWEEN ITS TOOLS, and the permission it asks for. Only of a session that is open in the Workroom: `said.sh` keeps the texts on this machine while they are shown,
# and the next hook carries them; a `PermissionRequest` of any other session ends here.
#
# THE TOKENS. Only of a session the person opened in the Workroom, which is their yes: at the end of a turn the hook also carries how many tokens the session spent since then, per model (a model
# id and three numbers), counted on this machine from the client's own transcript by `session-usage.sh`, which has no network. Buivo says at each hook whether the session is open (`buivo-session: open`, the last line of its answer, never
# printed). Until it said so, and once it says it is not, the transcript is not opened. No text of it ever leaves this machine.
#
# WHAT RESTS ON THE DISK. While Buivo said "yes" in the last hours, the hook's own JSON is written to a folder only this user can read (`<session>.kept`) before it is sent, because
# Claude Code may stop a hook in the middle, and is removed when Buivo took it: normally within a second. When Buivo cannot be reached it stays there: hooks of the last 30 minutes,
# at most 200 of them and 4 MB per session, the oldest dropped first. All of it is removed at the end of the session, and at once when Buivo says the connection is not live. (What a
# killed session left is removed by the next session that runs.) A hook that only shows the client at work (PreToolUse, the tasks, the waiter's ask) is never kept: late, it says
# nothing. In a BuiSandbox the folder is under /tmp, never in the workspace, which is committed and snapshotted.
#
# A CALL THAT WAS TOO BIG FOR THE NETWORK. A call waits 2 seconds, its upload included. When one that carries kept hooks runs out of them, the next one of the session carries half
# the bytes, down to 64 KB, so what is kept gets through on a slow network too. A hook that alone is over the halved size and still runs out of time is dropped, and nothing else
# with it. (The same megabyte was sent again every 30 seconds for half an hour, each time for nothing, and every hook after it waited behind it: 2026-12-31.) Only a call that
# ran out of time says this: a busy or broken Buivo that answers, or a network that refuses at once, changes no size.
#
# ONCE. A hook that is sent again may have arrived the first time (Buivo took it and its answer was late), so each one has an id made here and Buivo takes an id once. It also says how
# many seconds ago it happened, so a late event has its own time in the Workroom. Two hooks may run at the same time: each writes its own file, and one at a time sends what is kept.
#
# It reads the Buivo address from the plugin's own setting (`buivo_url`, which Claude Code gives a hook as $CLAUDE_PLUGIN_OPTION_BUIVO_URL; Codex: its `.mcp.json`) and talks to nothing else.

exec 2>/dev/null
LC_ALL=C
umask 077

event=$1
case $event in
  '' | *[!A-Za-z_]*) exit 0 ;;
esac
client=${2:-claude_code}
case $client in
  claude_code | codex | grok_build) ;;
  *) exit 0 ;;
esac
here=$(cd "$(dirname "$0")" && pwd)

# How long a "yes" lasts, in seconds: a hook is sent only within the first, and kept only within the second.
SEND_WITHIN=60
KEEP_WITHIN=14400
# What is kept: for how many seconds, and how many hooks and bytes of one session.
KEPT_SECONDS=1800
KEPT_HOOKS=200
KEPT_BYTES=4000000
# One call: its kept hooks at most, their bytes at most (Buivo reads no body past 2.1 MB), and the bytes of one hook at most (a bigger one is dropped, alone).
CALL_HOOKS=20
CALL_BYTES=1500000
# What the bytes of a call are never halved below.
CALL_BYTES_LEAST=64000
# The seconds a call may take (`http-post.sh`).
CALL_SECONDS=2
HOOK_BYTES=2000000
# What one text of a hook is cut to. Twice what the door reads of it (`HOOK_TEXT_MAX`, in characters), because here it is counted in bytes, as JSON writes it.
TEXT_BYTES=200000
# The longest wait between two calls while Buivo does not answer, in seconds.
WAIT_MOST=30

# Where Buivo is: the same setting the MCP server's address is (its origin followed by /mcp). No setting, no door.
# A Codex that a Claude Code started has the other one's variables in its environment: only its own file counts.
client_home=${CLAUDE_CONFIG_DIR:-}
client_suffix=''
if [ "$client" = grok_build ]; then
  # Its terminal says its plugin's folder under Claude Code's name to a hook and not to the header helper: both keep the id in Grok Build's own folder (`context.sh`).
  CLAUDE_PLUGIN_DATA=''
  client_home=${GROK_HOME:-}
  client_suffix=-grok
  base=$(sed -n 's/^.*"url" *: *"\([^"]*\)".*$/\1/p' "$here/../mcp.json" | head -n 1)
elif [ "$client" = codex ]; then
  client_home=${CODEX_HOME:-}
  client_suffix=-codex
  grep -q report_session_event .codex/hooks.json && exit 0
  base=$(sed -n 's/^.*"url" *: *"\([^"]*\)".*$/\1/p' "$here/../.mcp.json" | head -n 1)
else
  base=${CLAUDE_PLUGIN_OPTION_BUIVO_URL:-}
fi
case $base in
  http*://*) ;;
  *) exit 0 ;;
esac
base=${base%/}
base=${base%/mcp}
door="$base/mcp/hook-door"

# The hook, as Claude Code gave it. Nothing to say without it.
hook=$(cat)
[ -n "$hook" ] || exit 0
case $hook in
  '{'*) ;;
  *) exit 0 ;;
esac

# The session, from the hook's own JSON (its first `session_id`): the markers below are kept per session.
session_field=session_id
[ "${3:-}" != window ] || session_field=conversation_id
session=$(printf '%s' "$hook" | grep -o "\"$session_field\" *: *\"[A-Za-z0-9_.:-]*\"" | head -n 1 | sed 's/^.*: *"\(.*\)"$/\1/')
case $session in
  '' | *[!A-Za-z0-9_.:-]*) exit 0 ;;
esac
[ "${#session}" -le 100 ] || exit 0

# Where the markers and the kept hooks are: the plugin's own data folder when Claude Code gives one, else a folder of this user in the temporary folder. In a BuiSandbox, where the
# plugin's data folder is in the workspace, beside the installation id (`context.sh`). `idle-wake.sh` finds it the same way. Only a folder this user owns is used.
if [ -n "${BUIVO_WORKSPACE:-}" ]; then
  case $client_home in
    /tmp/buivo-logins/*) state_dir="${client_home%/}/buivo/hook-door" ;;
    *) state_dir="/tmp/buivo-installation-$(id -u)$client_suffix/hook-door" ;;
  esac
elif [ -n "${CLAUDE_PLUGIN_DATA:-}" ]; then
  state_dir="${CLAUDE_PLUGIN_DATA%/}/hook-door"
else
  temporary=${TMPDIR:-/tmp}
  case $temporary in
    /*) ;;
    *) temporary=/tmp ;;
  esac
  state_dir="${temporary%/}/buivo-hook-door-$(id -u)$client_suffix"
fi
case $state_dir in
  /*) ;;
  *) exit 0 ;;
esac
mkdir -p "$state_dir"
if [ -d "$state_dir" ] && [ -n "$(find "$state_dir" -maxdepth 0 -type d -user "$(id -u)")" ]; then
  have_state=1
else
  have_state=0
fi
# A hook of Grok Build, as the rest of this script reads one: sets `hook`, `session` and `event`, or ends here.
if [ "$client" = grok_build ]; then
  [ -f "$here/grok-hook.sh" ] || exit 0
  . "$here/grok-hook.sh"
fi
quiet_file="$state_dir/$session.quiet"
wake_file="$state_dir/$session.wake"
live_file="$state_dir/$session.live"
context_file="$state_dir/$session.context"
wait_file="$state_dir/$session.wait"
# How many bytes a call of this session carries, once one ran out of time.
size_file="$state_dir/$session.size"
# Buivo said the person has this session open in the Workroom.
open_file="$state_dir/$session.open"
# Buivo said this session is not open in the Workroom.
closed_file="$state_dir/$session.closed"
# What Claude said since the last hook (`said.sh`).
said_file="$state_dir/$session.said"
# How long the transcript was when Buivo first said so: only what comes after is counted.
from_file="$state_dir/$session.from"
# How much of the transcript of Codex or Grok Build was read for what it says between its tools (`transcript-said.sh`).
read_file="$state_dir/$session.read"
kept_dir="$state_dir/$session.kept"
lock_file="$kept_dir/lock"
# The last "yes" to any session here: the connection is the installation's, not the session's.
yes_file="$state_dir/installation.yes"

# A copy of the plugin without the helper goes on as if the conversation were open here only.
if [ "$have_state" = 1 ] && [ -f "$here/open-elsewhere.sh" ]; then
  . "$here/open-elsewhere.sh"
  ending=''
  [ "$event" != SessionEnd ] || ending=ending
  if open_elsewhere "$ending"; then
    notice="This conversation is already open in another terminal of this sandbox, and it works there. Go to that terminal and close this one. If you cannot find that terminal, run kill $other_client in a new one, then write here again."
    case $event in
      SessionStart) printf '{"systemMessage":"%s","hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s Take no order and change no file here."}}\n' "$notice" "$notice" ;;
      UserPromptSubmit) printf '{"decision":"block","reason":"%s"}\n' "$notice" ;;
      PreToolUse) printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "$notice" ;;
    esac
    exit 0
  fi
fi
[ "$event" != SessionStart ] || exit 0

# The session is at work again (the person typed, a tool runs) or it ended: its idle waiter has nothing to wait for.
case $event in
  UserPromptSubmit | PreToolUse | SessionEnd) [ "$have_state" = 1 ] && rm -f "$wake_file" ;;
esac

# The time now, in seconds. A marker file holds, on its first line, the time it was written: `find -mmin` counts minutes differently on Linux and on macOS, a time in the file does not.
now=$(date +%s)

# Whether the marker `$1` was written less than `$2` seconds ago.
fresh() {
  [ "$have_state" = 1 ] && [ -f "$1" ] || return 1
  written=''
  read -r written <"$1"
  case $written in
    '' | *[!0-9]*) return 1 ;;
  esac
  [ $((now - written)) -lt "$2" ]
}

# Writes the marker `$1`: the time now.
mark() {
  [ "$have_state" = 1 ] && printf '%s\n' "$now" >"$1"
}

# The path of the client's transcript, as the hook says it.
transcript_of_hook() {
  printf '%s' "$hook" | grep -o '"transcript_path" *: *"[^"\\]*"' | head -n 1 | sed 's/^.*: *"\(.*\)"$/\1/'
}

# The session is open in the Workroom. The first time, what the transcript holds already was before the person's yes: the count starts after it.
mark_open() {
  rm -f "$closed_file"
  mark "$open_file"
  [ "$have_state" = 1 ] && [ ! -f "$from_file" ] || return 0
  transcript=$(transcript_of_hook)
  [ -n "$transcript" ] && [ -f "$transcript" ] || return 0
  printf '%s\n' "$(($(wc -c <"$transcript")))" >"$from_file"
}

# Removes every hook this session kept, and the folder.
forget_kept() {
  [ -d "$kept_dir" ] || return 0
  rm -f "${kept_dir:?}"/[0-9a-z]*
  rmdir "$kept_dir"
}

# A session that ended leaves nothing of what it kept.
forget_ended() {
  if [ "$have_state" = 1 ] && [ "$event" = SessionEnd ]; then
    forget_kept
    rm -f "$wait_file" "$size_file" "$open_file" "$closed_file" "$from_file" "$said_file" "$read_file"
  fi
}
finish() {
  forget_ended
  exit 0
}

# Said nothing for the next two minutes, and nothing kept: Buivo says the connection is not live, or it did not answer a machine it said no "yes" to lately.
go_quiet() {
  if [ "$have_state" = 1 ]; then
    rm -f "$live_file" "$yes_file" "$wait_file" "$size_file" "$open_file" "$closed_file" "$from_file" "$said_file" "$read_file"
    forget_kept
    mark "$quiet_file"
  fi
  finish
}

# ─── The kept hooks ───
# One file per hook, the hook's own JSON and nothing else, named <place>-<time>-<process>-<bytes>-<event>.<state>. The place counts up from what is there, so the names sort in the
# order the hooks ran (a second is too long to tell two hooks apart). The state is `now` while the hook that wrote it still runs and `late` when it did not get through; a `now` older
# than 10 seconds is of a hook that was stopped in the middle, and late too. <time>-<process> is the id Buivo takes once.
own=''

# Reads the name of the file `$1` into kept_name, kept_time, kept_id, kept_bytes and kept_event. Returns 1 for a file that is none of these.
read_name() {
  kept_name=${1##*/}
  kept_rest=${kept_name#*-}
  kept_time=${kept_rest%%-*}
  kept_rest=${kept_rest#*-}
  kept_id="$kept_time-${kept_rest%%-*}"
  kept_rest=${kept_rest#*-}
  kept_bytes=${kept_rest%%-*}
  kept_event=${kept_rest#*-}
  kept_event=${kept_event%.*}
  case $kept_time in
    '' | *[!0-9]*) return 1 ;;
  esac
  case $kept_bytes in
    '' | *[!0-9]*) return 1 ;;
  esac
}

# Writes this hook to the folder before it is sent. With no folder to write to, the hook is only sent.
keep_own() {
  mkdir -p "$kept_dir" || return 0
  place=100000
  for kept_file in "$kept_dir"/[0-9]*; do
    read_name "$kept_file" && place=${kept_name%%-*}
  done
  own="$((place + 1))-$now-$$-${#hook}-$event"
  # Written aside and then renamed: whoever sends the kept hooks never reads half of one.
  if ! { printf '%s' "$hook" >"$kept_dir/w.$$" && mv "$kept_dir/w.$$" "$kept_dir/$own.now"; }; then
    rm -f "${kept_dir:?}/w.$$"
    own=''
  fi
}

# This hook did not get through: it waits for a next call. The oldest are dropped when more is kept than a session may keep.
leave_own() {
  [ -n "$own" ] || return 0
  mv "$kept_dir/$own.now" "$kept_dir/$own.late"
  hooks_kept=0
  bytes_kept=0
  for kept_file in "$kept_dir"/[0-9]*; do
    read_name "$kept_file" || continue
    hooks_kept=$((hooks_kept + 1))
    bytes_kept=$((bytes_kept + kept_bytes))
  done
  for kept_file in "$kept_dir"/[0-9]*; do
    [ "$hooks_kept" -gt "$KEPT_HOOKS" ] || [ "$bytes_kept" -gt "$KEPT_BYTES" ] || break
    read_name "$kept_file" || continue
    rm -f "${kept_dir:?}/${kept_name:?}"
    hooks_kept=$((hooks_kept - 1))
    bytes_kept=$((bytes_kept - kept_bytes))
  done
}

# Sets `call_bytes` to the bytes of kept hooks one call of this session carries.
read_size() {
  call_bytes=$CALL_BYTES
  [ -f "$size_file" ] || return 0
  read -r call_bytes <"$size_file"
  case $call_bytes in
    '' | *[!0-9]*) call_bytes=$CALL_BYTES ;;
  esac
}

# The call that carried `batch` ran out of time: the next one carries half. One hook that is alone and over the size already halved will not get through: it is dropped.
carry_less() {
  if [ "$batch_hooks" = 1 ] && [ "$batch_bytes" -gt "$call_bytes" ]; then
    rm -f "${kept_dir:?}/${batch# }"
  fi
  call_bytes=$((call_bytes / 2))
  [ "$call_bytes" -ge "$CALL_BYTES_LEAST" ] || call_bytes=$CALL_BYTES_LEAST
  printf '%s\n' "$call_bytes" >"$size_file"
}

# Sets `batch` to the names of the kept hooks the next call takes, oldest first, with their number and bytes, and removes the ones that are too old. Returns 1 when there is none.
gather() {
  batch=''
  batch_hooks=0
  batch_bytes=0
  [ "$have_state" = 1 ] || return 1
  read_size
  for kept_file in "$kept_dir"/[0-9]*; do
    read_name "$kept_file" || continue
    age=$((now - kept_time))
    case $kept_name in
      *.now) [ "$age" -gt 10 ] || continue ;;
    esac
    if [ "$age" -gt "$KEPT_SECONDS" ]; then
      rm -f "${kept_dir:?}/${kept_name:?}"
      continue
    fi
    [ "$batch_hooks" = 0 ] || [ $((batch_bytes + kept_bytes)) -le "$call_bytes" ] || break
    batch_bytes=$((batch_bytes + kept_bytes))
    batch="$batch $kept_name"
    batch_hooks=$((batch_hooks + 1))
    [ "$batch_hooks" -lt "$CALL_HOOKS" ] || break
  done
  [ -n "$batch" ]
}

# One hook at a time sends what is kept. The lock is a link to a file that already holds its time, so it is never there without one; after 15 seconds its hook is dead (Claude Code
# stops a hook after 5). Two that take an old lock in the same instant would both send: Buivo takes each id once, so nothing is said twice.
take_lock() {
  lock_made="$kept_dir/l.$$"
  printf '%s\n' "$now" >"$lock_made"
  locked=0
  if ln "$lock_made" "$lock_file"; then
    locked=1
  elif ! fresh "$lock_file" 15; then
    rm -f "$lock_file"
    ln "$lock_made" "$lock_file" && locked=1
  fi
  rm -f "$lock_made"
  [ "$locked" = 1 ]
}

# The first member named `$1` of the hook that is a text, as it is written in it (`"cwd":"/home/ana"`), after `$2`; nothing when there is none. A name inside a text has its quotes escaped,
# so what a file or an output holds is never taken for a member.
member() {
  found=$(printf '%s' "$hook" | grep -oE "\"$1\" *: *\"([^\"\\\\]|\\\\.)*\"" | head -n 1)
  [ -z "$found" ] || printf '%s%s' "$2" "$found"
}

# The call that opens the session in the Workroom may have given this installation its connection: what Buivo said of it before is out of date.
if [ "$event" = PostToolUse ]; then
  case $(member tool_name) in
    *start_workroom_session*) rm -f "$quiet_file" ;;
  esac
fi
if fresh "$quiet_file" 120; then
  finish
fi

# The file a patch of Codex changes first, as the member the online bar reads.
patched_file() {
  found=$(printf '%s' "$hook" | grep -oE '\*\*\* (Add|Update|Delete) File: [^"\\]+' | head -n 1)
  [ -z "$found" ] || printf '"file_path":"%s"' "${found#*File: }"
}

# The hook with only what the online bar shows.
beat_only() {
  path=$(member file_path)
  [ -n "$path" ] || path=$(member notebook_path)
  case $(member tool_name) in
    *'"apply_patch"') path=$(patched_file) ;;
  esac
  printf '{"session_id":"%s","hook_event_name":"%s"%s%s%s,"tool_input":{%s}}' "$session" "$event" "$(member cwd ,)" "$(member tool_name ,)" "$(member task_subject ,)" "$path"
}

# The hook with every text in it cut to TEXT_BYTES, still JSON. The quotes split it: a part is outside a text or inside one, and a text goes on past a quote that is escaped (an odd
# number of backslashes before it). A cut never leaves half an escape or half a letter.
cut_texts() {
  printf '%s' "$hook" | LC_ALL=C awk -v most="$TEXT_BYTES" '
    function escapes(part) { return match(part, /\\+$/) ? RLENGTH % 2 : 0 }
    function whole(part) {
      sub(/\\u[0-9a-fA-F]?[0-9a-fA-F]?[0-9a-fA-F]?$/, "", part)
      if (escapes(part)) part = substr(part, 1, length(part) - 1)
      sub(/[\200-\277]+$/, "", part)
      sub(/[\300-\377]$/, "", part)
      return part
    }
    BEGIN { RS = "\"" }
    !inside {
      printf "%s%s", (NR > 1 ? "\"" : ""), $0
      inside = 1; taken = 0; full = 0
      next
    }
    {
      if (!full) {
        if (taken + length($0) < most) printf "\"%s", $0
        else { printf "\"%s", whole(substr($0, 1, most - taken)); full = 1 }
        taken += length($0) + 1
      }
      if (!escapes($0)) inside = 0
    }'
}

# A read or a search is over in a moment, and the hook after it says the same: the one before it is not sent.
if [ "$event" = PreToolUse ]; then
  case $(member tool_name) in
    *'"Read"' | *'"Glob"' | *'"Grep"' | *'"read_file"' | *'"list_dir"' | *'"grep"') finish ;;
  esac
fi

# What Claude asks permission for shows in the Workroom and nowhere else.
if [ "$event" = PermissionRequest ] && ! fresh "$open_file" "$KEEP_WITHIN"; then
  finish
fi

# Whether this hook goes with only that. The call that opens the session in the Workroom is its first event there: it goes whole, and so do the ones after it.
only_beat=0
case $event in
  PreToolUse | TaskCreated | TaskCompleted) only_beat=1 ;;
  UserPromptSubmit | PostToolUse | PostToolUseFailure | SubagentStart | SubagentStop)
    if fresh "$closed_file" "$KEEP_WITHIN"; then
      case $(member tool_name) in
        *start_workroom_session*) rm -f "$closed_file" ;;
        *) only_beat=1 ;;
      esac
    fi
    ;;
esac
[ "$only_beat" = 0 ] || hook=$(beat_only)
# Under Buivo Desktop the texts go to its helper (`workroom-event.sh`).
case $event in
  UserPromptSubmit | PostToolUse | PostToolUseFailure | PermissionRequest | Stop)
    if [ "$only_beat" = 0 ] && [ -f "$said_file" ] && [ ! -S "${BUIVO_WORKROOM_SOCKET:-}" ] && [ -f "$here/said.sh" ]; then
      with_said=$(printf '%s' "$hook" | sh "$here/said.sh" take "$event")
      [ -z "$with_said" ] || hook=$with_said
    fi
    ;;
esac
# Codex and Grok Build: what the transcript says since the last hook. Of the main conversation only: the hook of a sub-agent names it.
if [ "$only_beat" = 0 ] && [ -f "$here/transcript-said.sh" ] && fresh "$open_file" "$KEEP_WITHIN" && [ -z "$(member agent_id)" ]; then
  case $event in
    UserPromptSubmit | PostToolUse | PermissionRequest | Stop)
      said=$(sh "$here/transcript-said.sh" "$client" "$(transcript_of_hook)" "$from_file" "$read_file" "$event")
      [ -z "$said" ] || hook="{\"buivo_said\":$said,${hook#?}"
      ;;
  esac
fi
if [ "${#hook}" -gt "$TEXT_BYTES" ]; then
  shorter=$(cut_texts)
  [ -z "$shorter" ] || hook=$shorter
fi

# A hook too big for one call is dropped, and nothing else with it.
[ "${#hook}" -le "$HOOK_BYTES" ] || finish

if [ "$event" = Stop ] && [ -f "$here/session-usage.sh" ] && fresh "$open_file" "$KEEP_WITHIN"; then
  from=''
  read -r from <"$from_file"
  case $from in
    '' | *[!0-9]*) ;;
    *)
      usage=$(sh "$(dirname "$0")/session-usage.sh" "$(transcript_of_hook)" "$from")
      [ -z "$usage" ] || hook="{\"buivo_usage\":$usage,\"buivo_usage_from\":$from,${hook#?}"
      ;;
  esac
fi

# Whether the Workroom is told of this hook. The others only show the client at work, and `SessionEnd` has no hook after it that could send it.
for_workroom=1
case $event in
  PreToolUse | TaskCreated | TaskCompleted | BuivoIdleWake | SessionEnd) for_workroom=0 ;;
esac
[ "$for_workroom" = 1 ] && [ "$only_beat" = 0 ] && fresh "$yes_file" "$KEEP_WITHIN" && keep_own

# Buivo did not answer some seconds ago: no call yet. The end of a turn and the end of the session call anyway: nothing may follow them.
waiting_seconds=0
if [ "$have_state" = 1 ] && [ -f "$wait_file" ]; then
  { read -r _ && read -r waiting_seconds; } <"$wait_file"
  case $waiting_seconds in
    '' | *[!0-9]*) waiting_seconds=0 ;;
  esac
  case $event in
    Stop | SessionEnd) ;;
    *)
      if fresh "$wait_file" "$waiting_seconds"; then
        leave_own
        finish
      fi
      ;;
  esac
fi

# The scripts beside this one: the context helper and the HTTP helper. A copy of the plugin without the helper says nothing (a missing sourced file would end the shell
# with an error).
if [ ! -f "$here/http-post.sh" ]; then
  leave_own
  finish
fi
. "$here/http-post.sh"

# The context of the MCP server's own requests (`context.sh`): the installation id, the project hints, where the session runs. Kept five minutes, on the second line of its file.
context=''
if fresh "$context_file" 300; then
  context=$(sed -n 2p "$context_file")
else
  project_dir=$PWD
  [ "$client" != claude_code ] || project_dir=${CLAUDE_PROJECT_DIR:-$PWD}
  # `context.sh` keeps one installation id per client.
  context=$(BUIVO_HOOK_CLIENT=$client sh "$here/context.sh" "$project_dir")
  if [ "$have_state" = 1 ]; then
    printf '%s\n%s\n' "$now" "$context" >"$context_file"
    # What sessions that were killed left behind: their kept hooks after half an hour, their markers after half a day.
    find "$state_dir" -path '*.kept/*' -type f -mmin +30 -exec rm -f {} +
    # Not who has which conversation open: a client may sit for days, and `open-elsewhere.sh` removes the ones that are gone.
    find "$state_dir" -type f ! -name 'client.*' -mmin +720 -exec rm -f {} +
    find "$state_dir" -type d -name '*.kept' -mmin +720 -exec rmdir {} \;
  fi
fi
case $context in
  '{'*'"X-Buivo-Installation":"'*'}') ;;
  *)
    leave_own
    finish
    ;;
esac

# The one call to Buivo: the request on stdin, the reply and then its status on stdout, with the first HTTP client the machine has (curl, else wget, else Node.js:
# `http-post.sh`, the one way the plugin's scripts post to Buivo). With none of them there is no call, which is read as no answer.
send() {
  buivo_post "$door"
}

# The three requests: the name of the event alone, the kept hooks, this hook. The id of this hook is one more member of the context, which an older Buivo passes over.
probe_request() {
  printf '{"context":%s,"event":"%s","probe":true}' "$context" "$event"
}
late_request() {
  printf '{"context":%s,"event":"%s","late":[' "$context" "$event"
  separator=''
  for kept_name in $batch; do
    # Removed by another hook since it was listed: passed over.
    { [ -f "$kept_dir/$kept_name" ] && read_name "$kept_name"; } || continue
    printf '%s{"id":"%s","age":%s,"event":"%s","hook":' "$separator" "$kept_id" "$((now - kept_time))" "$kept_event"
    cat "$kept_dir/$kept_name"
    printf '}'
    separator=','
  done
  printf ']}'
}
own_request() {
  if [ "$for_workroom" = 1 ]; then
    printf '{"context":{"X-Buivo-Hook-Call":"%s","X-Buivo-Asks":"session",%s,"event":"%s","hook":%s}' "$now-$$" "${context#?}" "$event" "$hook"
  else
    printf '{"context":%s,"event":"%s","hook":%s}' "$context" "$event" "$hook"
  fi
}

# Sends what `$1` prints. Sets `answer` to the text of a 200 and `verdict` to what the reply means:
#   taken     Buivo has it
#   not_live  the connection is not live: 204, or a refusal of who asks
#   refused   Buivo is there and does not take THIS request (its shape, its size): sending it again changes nothing
#   lost      no answer, a busy or broken Buivo, or an answer that is not Buivo's (the page of a captive portal)
# Sets `timed_out` to 1 when there was no answer because the call ran out of time, its upload included.
answer=''
ask() {
  asked_at=$(date +%s)
  reply=$("$1" | send)
  answer=''
  timed_out=0
  case $(printf '%s\n' "$reply" | tail -n 1) in
    200)
      verdict=taken
      answer=$(printf '%s\n' "$reply" | sed '$d')
      case $answer in
        '<'*) verdict=lost ;;
      esac
      ;;
    204 | 401 | 403) verdict=not_live ;;
    400 | 413) verdict=refused ;;
    # 100: curl asked whether to send a big body, was told to go on, and heard nothing after that.
    '' | 000 | 1[0-9][0-9])
      verdict=lost
      [ $(($(date +%s) - asked_at)) -lt "$CALL_SECONDS" ] || timed_out=1
      ;;
    *) verdict=lost ;;
  esac
  if [ "$verdict" = taken ]; then
    mark "$live_file"
    mark "$yes_file"
    waiting_seconds=0
    rm -f "$wait_file"
  fi
}

# No answer. While the connection said "yes" in the last hours it is not a no: this hook stays kept and the next call waits some seconds, longer each time.
not_through() {
  fresh "$yes_file" "$KEEP_WITHIN" || go_quiet
  waiting_seconds=$((waiting_seconds * 2))
  [ "$waiting_seconds" -ge 3 ] || waiting_seconds=3
  [ "$waiting_seconds" -le "$WAIT_MOST" ] || waiting_seconds=$WAIT_MOST
  printf '%s\n%s\n' "$(date +%s)" "$waiting_seconds" >"$wait_file"
  leave_own
  finish
}

# Whether this hook has run for less than `$1` seconds: Claude Code stops a hook after 5, and a call may take 2.
in_time() {
  [ $(($(date +%s) - now)) -lt "$1" ]
}

# No "yes" in the last minute: ask with no hook first, so a client that is not signed in sends Buivo its installation id and the name of an event and nothing else.
if ! fresh "$live_file" "$SEND_WITHIN"; then
  ask probe_request
  case $verdict in
    taken) ;;
    not_live) go_quiet ;;
    *) not_through ;;
  esac
fi

# What is kept goes first, so Buivo hears the hooks in the order they ran. Returns 1 when some of it stays: another hook is sending it, or there is no time left.
send_kept() {
  gather || return 0
  take_lock || return 1
  # Listed again under the lock: the hook that held it may have sent them.
  while gather; do
    if ! in_time 2; then
      rm -f "$lock_file"
      return 1
    fi
    ask late_request
    case $verdict in
      taken | refused)
        for kept_name in $batch; do
          rm -f "${kept_dir:?}/${kept_name:?}"
        done
        ;;
      not_live) go_quiet ;;
      lost)
        [ "$timed_out" = 0 ] || carry_less
        rm -f "$lock_file"
        not_through
        ;;
    esac
  done
  rm -f "$lock_file"
}
all_sent=1
send_kept || all_sent=0
# Behind the ones that stay: the next hook, or the idle waiter, sends them all.
if { [ "$all_sent" = 0 ] && [ -n "$own" ]; } || ! in_time 3; then
  leave_own
  finish
fi

ask own_request
case $verdict in
  not_live) go_quiet ;;
  lost) not_through ;;
esac
[ -z "$own" ] || rm -f "${kept_dir:?}/${own:?}.now"

# Whether the person has this session open in the Workroom: the last line of the answer, for this script and not for the model.
case $answer in
  *'buivo-session: open') mark_open ;;
  *'buivo-session: closed')
    rm -f "$open_file" "$from_file" "$said_file" "$read_file"
    mark "$closed_file"
    ;;
esac
case $answer in
  *'buivo-session: open' | *'buivo-session: closed') answer=$(printf '%s\n' "$answer" | sed '$d') ;;
esac

# What Buivo has to tell the model: one JSON line, or nothing. To the idle waiter, the bare prompt.
if [ "$event" = BuivoIdleWake ]; then
  [ -n "$answer" ] && printf '%s\n' "$answer"
  finish
fi
case $answer in
  '{'*)
    if [ "${3:-}" = window ]; then
      say_to_window
    else
      printf '%s\n' "$answer"
    fi
    ;;
esac
forget_ended
exit 0
