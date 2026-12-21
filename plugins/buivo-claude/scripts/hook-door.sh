#!/bin/sh
# The passive hooks of the Buivo plugin: one hook of Claude Code, handed to the Buivo hook door (`<MCP origin>/mcp/hook-door`).
#
# Usage: sh hook-door.sh <event>        (hooks/hooks.json runs exactly this; the hook's own JSON is on stdin, as Claude Code gives it)
#   <event>  the hook: PreToolUse, PostToolUse, PostToolUseFailure, UserPromptSubmit, Stop, SubagentStart, SubagentStop, TaskCreated, TaskCompleted, SessionEnd;
#            or BuivoIdleWake, the ask of the idle waiter (`idle-wake.sh`, which runs this script): Buivo's answer is then the bare prompt the waiter wakes the
#            session with, printed as it is.
#
# THE IDLE WAITER. A prompt, a tool use or the end of the session means the session is not idle: the waiter of that session (`idle-wake.sh`) is disarmed here (its
# marker file is removed) and stops at its next look.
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
# with a 204: never signed in, or removed in Buivo. After a 204 (or any refusal, or no answer) the script says nothing and sends nothing for the rest of this session, for
# two minutes at a time, so a signed-out client costs Buivo one small call now and then and shows the person nothing.
#
# WHAT LEAVES THE MACHINE. A signed-out client sends the installation id, the folder's project hints (what `context.sh` prints for the MCP server: the project id or the git
# remotes as owner/name, and the names of the variables that say where the session runs) and the NAME of the event: a probe, which carries no hook. The hook's own JSON
# (what the person typed, the tool and its input and output) is sent only while the connection answered "yes" in the last minute, and Buivo drops it unread if the connection
# was removed in that minute. The id authorises passive activity and nothing else: the door reads and writes no project data.
#
# It reads the Buivo address from the plugin's own setting (`buivo_url`, which Claude Code gives a hook as $CLAUDE_PLUGIN_OPTION_BUIVO_URL) and talks to nothing else.

exec 2>/dev/null
LC_ALL=C

event=$1
case $event in
  '' | *[!A-Za-z_]*) exit 0 ;;
esac

# Where Buivo is: the same setting the MCP server's address is (its origin followed by /mcp). No setting, no door.
base=${CLAUDE_PLUGIN_OPTION_BUIVO_URL:-}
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
session=$(printf '%s' "$hook" | grep -o '"session_id" *: *"[A-Za-z0-9_.:-]*"' | head -n 1 | sed 's/^.*: *"\(.*\)"$/\1/')
case $session in
  '' | *[!A-Za-z0-9_.:-]*) exit 0 ;;
esac
[ "${#session}" -le 100 ] || exit 0

# Where the markers are kept: the plugin's own data folder when Claude Code gives one, else a folder of this user in the temporary folder. Only a folder this user owns is used.
if [ -n "${CLAUDE_PLUGIN_DATA:-}" ]; then
  state_dir="${CLAUDE_PLUGIN_DATA%/}/hook-door"
else
  temporary=${TMPDIR:-/tmp}
  case $temporary in
    /*) ;;
    *) temporary=/tmp ;;
  esac
  state_dir="${temporary%/}/buivo-hook-door-$(id -u)"
fi
case $state_dir in
  /*) ;;
  *) exit 0 ;;
esac
(umask 077 && mkdir -p "$state_dir")
if [ -d "$state_dir" ] && [ -n "$(find "$state_dir" -maxdepth 0 -type d -user "$(id -u)")" ]; then
  have_state=1
else
  have_state=0
fi
quiet_file="$state_dir/$session.quiet"
wake_file="$state_dir/$session.wake"

# The session is at work again (the person typed, a tool runs) or it ended: its idle waiter has nothing to wait for.
case $event in
  UserPromptSubmit | PreToolUse | SessionEnd) [ "$have_state" = 1 ] && rm -f "$wake_file" ;;
esac
live_file="$state_dir/$session.live"
context_file="$state_dir/$session.context"

# The time now, in seconds. A marker file holds, on its first line, the time it was written: `find -mmin` counts minutes differently on Linux and on macOS, a time in the file does not.
now=$(date +%s)

# Whether the marker `$1` was written less than `$2` seconds ago.
fresh() {
  [ "$have_state" = 1 ] || return 1
  written=$(head -n 1 "$1")
  case $written in
    '' | *[!0-9]*) return 1 ;;
  esac
  [ $((now - written)) -lt "$2" ]
}

# Writes the marker `$1`: the time now.
mark() {
  [ "$have_state" = 1 ] && printf '%s\n' "$now" >"$1"
}

# Said nothing for the next two minutes: Buivo did not say yes, or did not answer.
go_quiet() {
  if [ "$have_state" = 1 ]; then
    rm -f "$live_file"
    mark "$quiet_file"
  fi
  exit 0
}

fresh "$quiet_file" 120 && exit 0

# The scripts beside this one: the context helper and the HTTP helper. A copy of the plugin without the helper says nothing (a missing sourced file would end the shell
# with an error).
here=$(cd "$(dirname "$0")" && pwd)
[ -f "$here/http-post.sh" ] || exit 0
. "$here/http-post.sh"

# The context of the MCP server's own requests (`context.sh`): the installation id, the project hints, where the session runs. Kept five minutes, on the second line of its file.
context=''
if fresh "$context_file" 300; then
  context=$(sed -n 2p "$context_file")
else
  project_dir=${CLAUDE_PROJECT_DIR:-$PWD}
  context=$(sh "$here/context.sh" "$project_dir")
  if [ "$have_state" = 1 ]; then
    printf '%s\n%s\n' "$now" "$context" >"$context_file"
    find "$state_dir" -type f -mmin +720 -exec rm -f {} +
  fi
fi
case $context in
  '{'*'"X-Buivo-Installation":"'*'}') ;;
  *) exit 0 ;;
esac

# The one call to Buivo: the request on stdin, the reply and then its status on stdout, with the first HTTP client the machine has (curl, else wget, else Node.js:
# `http-post.sh`, the one way the plugin's scripts post to Buivo). With none of them there is no call, and the script goes quiet as for no answer.
send() {
  buivo_post "$door"
}

# Sends the request `$1` and sets `status` and `answer` from the reply. Returns 1 when nothing came back.
status=''
answer=''
ask() {
  reply=$(printf '%s' "$1" | send) || return 1
  status=$(printf '%s\n' "$reply" | tail -n 1)
  answer=$(printf '%s\n' "$reply" | sed '$d')
  return 0
}

# No "yes" in the last minute: ask with no hook first, so a client that is not signed in sends Buivo its installation id and the name of an event and nothing else.
if ! fresh "$live_file" 60; then
  ask "$(printf '{"context":%s,"event":"%s","probe":true}' "$context" "$event")" || go_quiet
  [ "$status" = 200 ] || go_quiet
  mark "$live_file"
fi

ask "$(printf '{"context":%s,"event":"%s","hook":%s}' "$context" "$event" "$hook")" || go_quiet
[ "$status" = 200 ] || go_quiet
mark "$live_file"

# What Buivo has to tell the model: one JSON line, or nothing. To the idle waiter, the bare prompt.
if [ "$event" = BuivoIdleWake ]; then
  [ -n "$answer" ] && printf '%s\n' "$answer"
  exit 0
fi
case $answer in
  '{'*) printf '%s\n' "$answer" ;;
esac
exit 0
