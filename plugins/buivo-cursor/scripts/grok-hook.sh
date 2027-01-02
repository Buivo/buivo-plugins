# One hook of Grok Build, as `hook-door.sh` reads a hook of Claude Code. That script runs this one inside itself (`.`), with `event`, `hook`, `session`, `state_dir` and `have_state` set.
#
# It sets `hook`, `session` and `event` anew, or ends the script when the hook says nothing to Buivo. It prints nothing and uses no network.
#
# THE TERMINAL (`grok`). It names its hooks as Claude Code does. What is its own (run with `grok` 1.0.122, 2027-01-01):
#   - Each field comes twice, `toolInput` and `tool_input`, and what a tool printed comes a third time as a list of bytes. The second names stay; the rest would only be uploaded.
#   - A sub-agent runs in a session of its own. `SubagentStart`, in the session that launched it, says which (`agent_id`): it is written down here, and what comes from the sub-agent's session
#     afterwards is sent as the launching session's, with the sub-agent's name. What a sub-agent was asked and the end of its session are not the person's: they stop here.
#   - A turn ends with `Stop`, `StopCancelled` or `StopFailure`, and closing the program runs `Stop` once more, after `SessionEnd`: that one would open the session again, so it stops here.
#   - The notice that it waits for a permission does not say for what. The tool is the one the hook before it named, which is kept on this machine until the next one.
# THE APP (the third argument of `hook-door.sh` is `window`). Its hooks are the ones of docs.grok.com/build/agents-window/hooks: other names, a conversation and no session, and other answers.

# Removes the fields that come twice and the lists of numbers. A JSON text is split at its quotes: a part is outside a text or inside one, and a text goes on past a quote that is escaped.
grok_fields() {
  printf '%s' "$hook" | LC_ALL=C awk '
    function escapes(part) { return match(part, /\\+$/) ? RLENGTH % 2 : 0 }
    function out(part) { if (depth > 0 && !naming && kept) printf "%s", part }
    function wanted(name) {
      if (name == "session_id" || name == "timestamp" || name == "level") return 0
      return name == "backgroundTasks" || name == "sessionCrons" || name !~ /[a-z][A-Z]/
    }
    BEGIN { RS = "\"" }
    !inside {
      part = $0
      gsub(/\[[0-9][0-9, \n]*\]/, "[]", part)
      while (match(part, /[][{},]/)) {
        out(substr(part, 1, RSTART - 1))
        mark = substr(part, RSTART, 1)
        part = substr(part, RSTART + 1)
        if (mark == ",") { if (depth == 1) naming = 1; else out(mark) }
        else if (mark == "{" || mark == "[") { if (depth == 0) { depth = 1; naming = 1 } else { depth++; out(mark) } }
        else { if (depth > 1) out(mark); depth-- }
      }
      out(part)
      inside = 1
      name = ""
      next
    }
    {
      last = !escapes($0)
      if (naming && depth == 1) {
        name = name $0
        if (last) { kept = wanted(name); naming = 0; if (kept) printf ",\"%s\"", name }
      } else if (kept) printf "\"%s%s", $0, (last ? "\"" : "")
      if (last) inside = 0
    }'
}

# The first text named `$1`, without its quotes.
grok_text() {
  printf '%s' "$hook" | grep -oE "\"$1\" *: *\"[^\"\\\\]*\"" | head -n 1 | sed 's/^[^:]*: *"\(.*\)"$/\1/'
}

grok_open() {
  [ "$have_state" = 1 ] && [ -f "$state_dir/$session.open" ]
}

# `$1` is the name of the sub-agent whose hook this is, or nothing.
grok_rewrite() {
  hook="{\"session_id\":\"$session\"${1:+,\"agent_id\":\"$1\"}$(grok_fields)}"
  # Read by the online bar, which shows the file (`file_path` of the same tool in Claude Code).
  case $(grok_text tool_name) in
    read_file) hook=$(printf '%s' "$hook" | sed 's/"target_file":/"file_path":/') ;;
  esac
}

grok_terminal() {
  child=''
  steps=0
  while [ "$have_state" = 1 ] && [ -f "$state_dir/$session.parent" ] && [ "$steps" -lt 4 ]; do
    [ -n "$child" ] || child=$session
    read -r session <"$state_dir/$session.parent"
    steps=$((steps + 1))
  done
  case $session in
    '' | *[!A-Za-z0-9_.:-]*) exit 0 ;;
  esac
  if [ -n "$child" ]; then
    case $event in
      PreToolUse | PostToolUse | PostToolUseFailure | SubagentStart | SubagentStop | Notification) ;;
      *) exit 0 ;;
    esac
  fi
  case $event in
    SubagentStart)
      child=$(grok_text agent_id)
      case $child in
        '' | *[!A-Za-z0-9_.:-]*) exit 0 ;;
      esac
      [ "$child" != "$session" ] || exit 0
      [ "$have_state" = 0 ] || printf '%s\n' "$session" >"$state_dir/$child.parent"
      ;;
    Stop) [ "$(grok_text reason)" = end_turn ] || exit 0 ;;
    # The turn is over and nothing answers it: what Codex says with its `Interrupt`.
    StopCancelled | StopFailure) event=Interrupt ;;
    Notification)
      # The tool was named by the hook before this one.
      [ "$(grok_text notification_type)" = permission_prompt ] && [ -f "$state_dir/$session.tool" ] || exit 0
      event=PermissionRequest
      hook=$(cat "$state_dir/$session.tool")
      return 0
      ;;
  esac
  # The name of the sub-agent is in some of its hooks already.
  case $hook in
    *'"agent_id":"'*) grok_rewrite '' ;;
    *) grok_rewrite "$child" ;;
  esac
  case $event in
    PreToolUse) ! grok_open || printf '%s' "$hook" >"$state_dir/$session.tool" ;;
    SessionEnd) [ "$have_state" = 0 ] || rm -f "${state_dir:?}/${session:?}.tool" ;;
  esac
}

grok_window() {
  case $event in
    beforeSubmitPrompt) event=UserPromptSubmit ;;
    postToolUse) event=PostToolUse ;;
    postToolUseFailure) event=PostToolUseFailure ;;
    stop) event=Stop ;;
    sessionEnd) event=SessionEnd ;;
    # These two say what a tool did, and of a session that is not in the Workroom nobody reads it.
    afterFileEdit | afterShellExecution) grok_open || exit 0 ;;
    afterAgentResponse)
      grok_open || exit 0
      # Said again at the end of the turn: it is the answer to what the team asked.
      printf '%s' "$hook" | grep -oE '"text" *: *"([^"\\]|\\.)*"' | head -n 1 | sed 's/^"text" *: *//' >"$state_dir/$session.answer"
      ;;
    *) exit 0 ;;
  esac
  hook="{\"session_id\":\"$session\",${hook#?}"
  if [ "$event" = Stop ] && [ -s "$state_dir/$session.answer" ]; then
    hook="{\"last_assistant_message\":$(cat "$state_dir/$session.answer"),${hook#?}"
  fi
  case $event in
    Stop | SessionEnd) [ "$have_state" = 0 ] || rm -f "${state_dir:?}/${session:?}.answer" ;;
  esac
}

# What Buivo answered (`answer`), in the words the app reads. It hears nothing at a prompt.
say_to_window() {
  case $event in
    PostToolUse | PostToolUseFailure) printf '%s\n' "$answer" | sed -n 's/^{"hookSpecificOutput":{"hookEventName":"[A-Za-z]*","additionalContext":\(.*\)}}$/{"additional_context":\1}/p' ;;
    Stop) printf '%s\n' "$answer" | sed -n 's/^{"decision":"block","reason":\(.*\)}$/{"followup_message":\1}/p' ;;
  esac
}

case ${3:-} in
  window) grok_window ;;
  *) grok_terminal ;;
esac
