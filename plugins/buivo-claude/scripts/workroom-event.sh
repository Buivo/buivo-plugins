#!/bin/sh
# Forwards what the client does to the Buivo helper running on this computer, so the session shows up live on its Workroom canvas.
#
# Usage: sh workroom-event.sh <event> [client] [json]
#   <event>  the hook event (UserPromptSubmit, PostToolUse, PermissionRequest, Stop, SubagentStart, SubagentStop, Notification, SessionStart, SessionEnd), or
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

# The event goes to the helper with curl, else with Node.js (wget speaks no unix socket): a machine may lack curl (BuiSandbox's image has none on purpose), and Node.js
# is there wherever an npm-installed client runs. Each waits 2 seconds at most; with neither, the event is not sent, and nothing is printed either way.
forward_node_program='const [socketPath,path]=process.argv.slice(1);const c=[];process.stdin.on("data",(d)=>c.push(d));process.stdin.on("end",()=>{setTimeout(()=>process.exit(0),2000).unref();const r=require("http").request({socketPath,path,method:"POST",headers:{"Content-Type":"application/json"}},(s)=>{s.resume();s.on("end",()=>process.exit(0));});r.on("error",()=>process.exit(0));r.end(Buffer.concat(c));});'
forward() {
  if command -v curl >/dev/null; then
    curl --silent --max-time 2 --unix-socket "$BUIVO_WORKROOM_SOCKET" -X POST -H "Content-Type: application/json" --data-binary @- "http://workroom/hook?client=$client&event=$event"
  elif command -v node >/dev/null; then
    node -e "$forward_node_program" "$BUIVO_WORKROOM_SOCKET" "/hook?client=$client&event=$event"
  fi
}

# What Claude said since the last event goes with this one (`said.sh`; the Codex plugin has no such file).
said="$(dirname "$0")/said.sh"
if [ "$#" -ge 3 ]; then
  printf '%s' "$3" | forward
elif [ -f "$said" ]; then
  case $event in
    UserPromptSubmit | PostToolUse | PostToolUseFailure | PermissionRequest | Stop) sh "$said" take "$event" | forward ;;
    *) forward ;;
  esac
else
  forward
fi
exit 0
