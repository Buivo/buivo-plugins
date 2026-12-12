#!/bin/sh
# Forwards what the client does to the Buivo helper running on this computer, so the session shows up live on its Workroom canvas.
#
# Usage: sh workroom-event.sh <event> [client] [json]
#   <event>  the hook event (UserPromptSubmit, PostToolUse, Stop, SubagentStart, SubagentStop, Notification, SessionStart, SessionEnd), or
#            `notify` for the program Codex runs when a turn ends
#   [client] `claude_code` (default) or `codex`
#   [json]   the event as an argument, for a client that gives it that way (Codex `notify` appends it); with no third argument the event is read
#            from stdin, which is how hooks give it
#
# The helper (`buivo-session`, which Buivo Desktop's Start task runs the client in) puts the path of its local unix socket in BUIVO_WORKROOM_SOCKET.
# When that variable does not name a socket, the client does not run under the helper: the script returns at once. These hooks run in every folder the person works in, so the script
# prints nothing, never fails and never waits more than two seconds, whatever happens. It talks to the local socket only, never to the network;
# the helper numbers, redacts and uplinks the event.

exec >/dev/null 2>&1
[ -S "${BUIVO_WORKROOM_SOCKET:-}" ] || exit 0

event=$1
client=${2:-claude_code}
case $event in
  '' | *[!A-Za-z_]*) exit 0 ;;
esac
case $client in
  '' | *[!a-z_]*) exit 0 ;;
esac

forward() {
  curl --silent --max-time 2 --unix-socket "$BUIVO_WORKROOM_SOCKET" -X POST -H "Content-Type: application/json" --data-binary @- "http://workroom/hook?client=$client&event=$event"
}

if [ "$#" -ge 3 ]; then
  printf '%s' "$3" | forward
else
  forward
fi
exit 0
