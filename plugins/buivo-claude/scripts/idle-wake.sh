#!/bin/sh
# The idle waiter of the Buivo plugin: wakes a Claude Code session that sits idle at its prompt when Buivo has an order (or questions) for it.
#
# Usage: sh idle-wake.sh        (hooks/hooks.json runs exactly this on Stop and on SessionStart, as an `asyncRewake` hook; the hook's own JSON is on stdin)
#
# WHY. A session that finished its turn fires no hook until a person types, so an order filed after its last `Stop` reached it by nothing: the person pressed Build
# and the build waited on a client that would never ask (2026-12-21). Claude Code runs an `asyncRewake` hook in the background and "wakes Claude on exit code 2. The
# hook's stderr, or stdout if stderr is empty, is shown to Claude" (code.claude.com/docs/en/hooks; "An asyncRewake hook that exits with code 2 wakes an idle session
# immediately"). This is that hook. It works wherever the plugin runs: a laptop, BuiSandbox, another provider's sandbox, Buivo Desktop.
#
# A SESSION THAT JUST OPENED (SessionStart: startup, resume, clear) sits at its prompt too, and no `Stop` ever armed a waiter for it: Buivo said it was offline while it was
# open (2026-12-22). The waiter of a start marks itself at once (a session started WITH a prompt disarms it on that prompt), asks Buivo a moment later, which is also what shows the
# session online, and goes on waiting only when Buivo said "yes" and the folder names a project (a BuiSandbox, `.buivo/project`, a repository). Checked with Claude Code
# 2.1.355: exit 2 wakes a session that has had no prompt yet.
#
# WHEN IT WAITS AT ALL. Only in a session whose connection Buivo answered "yes" lately (`<session>.live`, written by `hook-door.sh`): a folder that is
# not a Buivo project, or a client that is not signed in, gets no waiter (the plugin is user-scope). A session whose last hooks did not get through waits too
# (`<session>.kept` holds them): no hook follows the end of a turn, so the asks of the waiter are what takes the turn's answer to Buivo.
#
# WHAT IT DOES. It marks itself as THE waiter of its session (`<session>.wake` holds its own id), then every 15 seconds (`IDLE_WAKE_POLL_SECONDS` of the contract):
#   - stops (exit 0) when Claude Code is gone (the process that ran it was killed without a `SessionEnd`: its parent changed), so a dead session never looks armed;
#   - stops (exit 0, nothing shown) when its marker is gone or holds another waiter's id: the session is at work again (`hook-door.sh` removes the marker on a
#     prompt, a tool use or the end of the session) or a newer turn armed a newer waiter;
#   - asks the hook door through `hook-door.sh BuivoIdleWake` (the one way the plugin posts to Buivo, with all its promises: nothing is sent for an installation
#     that is not signed in, it goes quiet on any refusal). Buivo answers the prompt of the order waiting for this session, or nothing;
#   - on an answer: prints it and exits 2, which wakes the session with it.
# Claude Code ends it at its timeout (eight hours, a day at work, `IDLE_WAKE_TIMEOUT_SECONDS` of `src/rules.ts`) without waking anything; the next turn's `Stop` arms a new one.
#
# WHAT LEAVES THE MACHINE. The session id and the name of the event, through `hook-door.sh`, which first sends the hooks it kept while Buivo did not answer.

exec 2>/dev/null
LC_ALL=C

hook=$(cat)
case $hook in
  '{'*) ;;
  *) exit 0 ;;
esac

# The session, from the hook's own JSON (its first `session_id`), checked as `hook-door.sh` checks it.
session=$(printf '%s' "$hook" | grep -o '"session_id" *: *"[A-Za-z0-9_.:-]*"' | head -n 1 | sed 's/^.*: *"\(.*\)"$/\1/')
case $session in
  '' | *[!A-Za-z0-9_.:-]*) exit 0 ;;
esac
[ "${#session}" -le 100 ] || exit 0

# The same folder of markers as `hook-door.sh`: beside the installation id in a BuiSandbox, else the plugin's data folder, else a folder of this user in the temporary folder. Only a
# folder this user owns.
if [ -n "${BUIVO_WORKSPACE:-}" ]; then
  case ${CLAUDE_CONFIG_DIR:-} in
    /tmp/buivo-logins/*) state_dir="${CLAUDE_CONFIG_DIR%/}/buivo/hook-door" ;;
    *) state_dir="/tmp/buivo-installation-$(id -u)/hook-door" ;;
  esac
elif [ -n "${CLAUDE_PLUGIN_DATA:-}" ]; then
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
[ -d "$state_dir" ] && [ -n "$(find "$state_dir" -maxdepth 0 -type d -user "$(id -u)")" ] || exit 0

here=$(cd "$(dirname "$0")" && pwd)
[ -f "$here/hook-door.sh" ] || exit 0

# The conversation is open in another terminal, whose waiter this one would replace: the order is for that one.
if [ -f "$here/open-elsewhere.sh" ]; then
  . "$here/open-elsewhere.sh"
  open_elsewhere && exit 0
fi

starting=0
case $hook in
  *'"hook_event_name":"SessionStart"'* | *'"hook_event_name": "SessionStart"'*) starting=1 ;;
esac

wake_file="$state_dir/$session.wake"
live_file="$state_dir/$session.live"
me="$$.$(date +%s)"

# Whether Buivo said "yes" to this session in the last two minutes (the marker holds the time it was written, on its first line).
said_yes() {
  written=$(head -n 1 "$live_file")
  case $written in
    '' | *[!0-9]*) return 1 ;;
  esac
  [ $(($(date +%s) - written)) -lt 120 ]
}

# Whether hooks of this session did not get through and wait to be sent.
keeps_hooks() {
  for kept_file in "$state_dir/$session.kept"/[0-9]*; do
    [ -f "$kept_file" ] && return 0
  done
  return 1
}

# A session Buivo said "yes" to lately. Anything else waits for nothing. The `Stop` call of `hook-door.sh` runs beside this hook and renews the marker: it is
# given a moment first. A session that just opened was told nothing yet: it marks itself now, so a prompt it was started with disarms it, and asks below.
if [ "$starting" = 1 ]; then
  printf '%s\n' "$me" >"$wake_file"
else
  sleep 3
  said_yes || keeps_hooks || exit 0
fi

# Who runs this hook: its parent and that one's parent. When Claude Code is killed, one of them is handed to another process (init); a waiter of a session that is gone stops.
# Linux reads it from /proc (BusyBox's `ps` has no `-p`); macOS from `ps`. A machine where neither answers gets an empty id, and the check below never stops the waiter.
ppid_of() {
  if [ -r "/proc/$1/stat" ]; then
    sed 's/^.*) [A-Za-z] \([0-9]*\).*$/\1/' "/proc/$1/stat"
  else
    ps -o ppid= -p "$1" | tr -d ' '
  fi
}
parent=$(ppid_of $$)
grandparent=''
[ -z "$parent" ] || grandparent=$(ppid_of "$parent")

[ "$starting" = 1 ] || printf '%s\n' "$me" >"$wake_file"

# The ask the door takes: the session and the event, nothing of what the person typed or ran.
ask="{\"session_id\":\"$session\",\"hook_event_name\":\"BuivoIdleWake\"}"

# How long between two asks, in seconds (a test sets it shorter). Never under one second.
pause=${BUIVO_IDLE_WAKE_POLL_SECONDS:-15}
case $pause in
  '' | *[!0-9]*) pause=15 ;;
esac
[ "$pause" -ge 1 ] || pause=1

# A session that Buivo itself started has its order in its first prompt: that prompt comes at once and disarms this waiter, so it is given a moment before the first ask.
if [ "$starting" = 1 ]; then
  sleep 3
else
  sleep "$pause"
fi
while :; do
  # Disarmed (the session works again, or ended) or replaced by the waiter of a newer turn: nothing to wake.
  [ "$(head -n 1 "$wake_file")" = "$me" ] || exit 0
  # Claude Code is gone: nothing to wake, and nothing must look armed.
  [ "$(ppid_of $$)" = "$parent" ] || exit 0
  [ -z "$parent" ] || [ "$(ppid_of "$parent")" = "$grandparent" ] || exit 0
  told=$(printf '%s' "$ask" | sh "$here/hook-door.sh" BuivoIdleWake)
  if [ -n "$told" ]; then
    # The person typed while Buivo answered: the session works, and its own hooks carry what waits for it.
    [ "$(head -n 1 "$wake_file")" = "$me" ] || exit 0
    # Woken once: the next turn's Stop arms the next waiter. The prompt goes to stdout: Claude Code shows it when the hook's stderr is empty, and this script's stderr
    # always is (it sends its own errors to /dev/null, so nothing of a failing command ever reaches the model).
    rm -f "$wake_file"
    printf '%s\n' "$told"
    exit 2
  fi
  # The first ask of a session that just opened decides whether it waits: not signed in, or a folder that names no project and no repository, has nothing to wait for.
  if [ "$starting" = 1 ]; then
    starting=0
    names_project=0
    case $(sed -n 2p "$state_dir/$session.context") in
      *X-Buivo-Project* | *X-Buivo-Repo* | *slot*) names_project=1 ;;
    esac
    if [ "$names_project" = 0 ] || { ! said_yes && ! keeps_hooks; }; then
      [ "$(head -n 1 "$wake_file")" != "$me" ] || rm -f "$wake_file"
      # This early ask must not silence the session's own hooks for two minutes: a person who signs in now is heard at their first prompt.
      rm -f "$state_dir/$session.quiet"
      exit 0
    fi
  fi
  sleep "$pause"
done
