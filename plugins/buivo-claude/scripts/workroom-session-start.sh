#!/bin/sh
# The SessionStart hook that asks, once, whether to open this session in Buivo as a shared, visual space (the Workroom).
#
# Usage: sh workroom-session-start.sh [client]     (`claude_code`, the default, or `codex`; the hook JSON arrives on stdin)
#
# It prints one paragraph of plain text, which the client adds to the session's context, and only when the folder has neither
# `.buivo/project` (already tied to a Buivo project) nor `.buivo/declined` (the person said no before). Otherwise it prints nothing. It takes
# the session id from the hook JSON, so the client can hand it to `start_workroom_session` as `clientSessionId`: the same id the hooks
# forward, which is how Buivo ties the events to the session. It reads nothing else, uses no network and always exits 0.

exec 2>/dev/null
client=${1:-claude_code}
case $client in
  claude_code | codex) ;;
  *) exit 0 ;;
esac
[ ! -e .buivo/project ] && [ ! -e .buivo/declined ] || exit 0

session_id=$(head -c 65536 | sed -n 's/.*"session_id" *: *"\([A-Za-z0-9_.:-]*\)".*/\1/p' | head -n 1)
[ -n "$session_id" ] || exit 0

printf '%s\n' "Buivo Workroom. Before anything else, ask the person once, in the chat: Open this session in Buivo as a shared, visual space? Never ask it again in this session. If the answer is yes, call the start_workroom_session tool of the buivo MCP server with client $client and clientSessionId $session_id (optional: name, pageId, private), then open the url it returns in the browser (open on macOS, xdg-open on Linux) and tell the person the url. If the tool says the repository is not connected, tell the person to connect one, or to let Buivo create it, and wait for them. If the answer is no, create the file .buivo/declined (an empty file; make the folder .buivo first if it is missing) and say nothing more about it. Publish artifacts (HTML or React) as live components on the canvas with canvas_draw action component, instead of leaving them only in the chat. Never write a secret."
exit 0
