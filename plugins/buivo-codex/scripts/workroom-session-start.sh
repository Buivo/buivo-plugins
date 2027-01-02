#!/bin/sh
# The SessionStart hook that invites the person, once, to open this session in the Buivo Workroom, as a question with three options.
#
# Usage: sh workroom-session-start.sh [client] [event]     (`claude_code`, the default, `codex` or `grok_build`; the hook JSON arrives on stdin)
#   [event]  of Grok Build only. Its terminal gives the model nothing a hook says at the start of the session or at a prompt, so the invitation goes with the first of `PostToolUse` and `Stop`,
#            once per session, as the JSON those hooks answer. Its app takes it at the start: `sessionStart`.
#
# It prints plain text, which the client adds to the session's context: the invitation in English (the client translates it into the person's
# language), how to ask it (Claude Code: its AskUserQuestion tool; a client with no question tool: a numbered list answered with one digit) and
# what to do with each answer. No session opens by itself, whatever folder it runs in, so it prints in a folder tied to a Buivo project
# (`.buivo/project`) too: there the project is known, and the question is only whether to open this session. It prints nothing when the folder has
# `.buivo/declined` (the person chose "Not in this project" before), nor when the session is already in a Workroom (the helper that Buivo Desktop
# starts puts its socket in BUIVO_WORKROOM_SOCKET and opens the session itself, so asking again would make a second page). It takes the session id from the hook JSON, so the client can hand it to `start_workroom_session` as `clientSessionId`: the same id
# the hooks send, which is how Buivo ties the events to the session. For Codex and the app of Grok Build it also says the id of this installation (`context.sh`). It reads nothing else, uses no network and always exits 0.

exec 2>/dev/null
client=${1:-claude_code}
counted=''
installation=''
when='When the person sends their first message, before you act on it, ask them'
case $client in
  claude_code)
    # Only Claude Code's door script counts them (`hook-door.sh`), and only once the person opened the session.
    counted=' While it is open, Buivo also counts how many tokens each model uses in it, so your agents keep getting better at work like yours: only the numbers, never your words.'
    how='Ask it with the AskUserQuestion tool: header Workroom, the heading and the text as the question, the three options as its options with their descriptions, one choice. That tool waits for the answer, so read no file and run no other tool before it. If you do not have that tool, write the heading and the text, then the options as a numbered list from 1 to 3, ask the person to answer with one digit, and end your turn there.'
    ;;
  codex)
    how='If you have a tool that asks the person a question with choices, ask it with that tool, the three options as its choices, and read no file and run no other tool before the answer. Otherwise write the heading and the text, then the options as a numbered list from 1 to 3, ask the person to answer with one digit, and end your turn there.'
    ;;
  grok_build)
    when='Before you go on with what the person asked, ask them'
    how='Ask it with the ask_user_question tool: header Workroom, the heading and the text as the question, the three options as its options with their descriptions, one choice. If you do not have that tool, write the heading and the text, then the options as a numbered list from 1 to 3, ask the person to answer with one digit, and end your turn there.'
    ;;
  *) exit 0 ;;
esac
event=${2:-}
[ ! -e .buivo/declined ] || exit 0
[ ! -S "${BUIVO_WORKROOM_SOCKET:-}" ] || exit 0
# Buivo started this client for a build: the person may not be looking at its terminal, and a question here would hold the build.
[ -z "${BUIVO_STARTED_CLIENT:-}" ] || exit 0

if [ "$client" = grok_build ]; then
  # A hook after a tool may be megabytes, with the session at either end of it.
  body=$(cat)
  session_id=$(printf '%s' "$body" | grep -oE '"(session_id|conversation_id)" *: *"[A-Za-z0-9_.:-]*"' | head -n 1 | sed 's/^.*: *"\(.*\)"$/\1/')
else
  session_id=$(head -c 65536 | sed -n 's/.*"session_id" *: *"\([A-Za-z0-9_.:-]*\)".*/\1/p' | head -n 1)
fi
[ -n "$session_id" ] || exit 0

# Said once per session, and never to a sub-agent, whose hooks name it: the person talks to the main conversation.
if [ "$client" = grok_build ] && [ "$event" != sessionStart ]; then
  case $body in
    *'"agent_type":"'* | *'"reason":"shutdown"'* | *'"reason":"channel_closed"'*) exit 0 ;;
  esac
  asked_dir="/tmp/buivo-asked-$(id -u)"
  (umask 077 && mkdir -p "$asked_dir")
  [ -n "$(find "$asked_dir" -maxdepth 0 -type d -user "$(id -u)")" ] || exit 0
  find "$asked_dir" -type d -name '*.asked' -mtime +2 -exec rmdir {} \;
  mkdir "$asked_dir/$session_id.asked" || exit 0
fi

if [ "$client" = codex ] || [ "$event" = sessionStart ]; then
  # Codex and the app of Grok Build send no header that says which installation this is, and Buivo answers the hooks of an installation it knows: the agent says it when it opens the session.
  installation=$(BUIVO_HOOK_CLIENT=$client sh "$(dirname "$0")/context.sh" "$PWD" | sed -n 's/^.*"X-Buivo-Installation":"\([0-9a-f]*\)".*$/\1/p')
  [ -z "$installation" ] || installation=", installation $installation (how Buivo knows the hooks of this computer)"
fi

# As the client reads it: plain text, or for Grok Build the JSON of the hook it goes with.
say() {
  if [ "$client" != grok_build ]; then
    cat
    return
  fi
  said=$(printf '%s\n%s\n' 'The hooks of the Buivo plugin run in this session and tell Buivo what you do: do not call report_activity or report_session_event for it yourself.' "$(cat)" |
    sed 's/\\/\\\\/g; s/"/\\"/g' | awk '{ printf "%s%s", (NR > 1 ? "\\n" : ""), $0 }')
  case $event in
    PostToolUse) printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$said" ;;
    Stop) printf '{"decision":"block","reason":"%s"}\n' "$said" ;;
    sessionStart) printf '{"additional_context":"%s"}\n' "$said" ;;
  esac
}

printf '%s\n' \
  "Buivo Workroom invitation. $when the question below. Ask it once and never again in this session. Translate it into the language the person writes in; keep the name Workroom. $how" \
  '' \
  'Heading: Open this session in the Workroom?' \
  "Text: The Workroom is a page of your Buivo project that shows this session as it happens: your prompts, my answers, the commands I run and every file I change. Your teammates can follow it too.$counted For example: you ask for a refactor, and on the board you and your team watch each file it touches as it happens. Nothing of this session goes to the Workroom until you choose to open it, and you can stop it at any time." \
  'Options:' \
  '1. Open in the Workroom: show this session live on a Workroom page of this project.' \
  '2. Not now: keep working here; I will ask again in the next session.' \
  '3. Not in this project: never ask again in this folder.' \
  '' \
  "After the answer, carry out the person's first message right away, as if they had just sent it. An answer that is none of the three options (another digit, or their own words) counts as Not now, and their words are their request." \
  "- Open in the Workroom: call the start_workroom_session tool of the buivo MCP server with client $client and clientSessionId $session_id$installation (optional: name, pageId, private), open the url it returns in the browser (open on macOS, xdg-open on Linux) and give the person the url. When its answer has a nextStep (the project has no repository yet), tell the person that sentence. Tell the person in which project it opened and why, as its answer says. When the tool answers that it does not know the project (this folder has no repository, or one that is of none or of several of the person's projects), nothing is open yet: do not pick one and do not create one. Ask the person which project this session goes to, with the same kind of question as above: the three projects that best match this folder (its name or its git remote) as options, plus Another project, which shows the rest with list_projects; say that the people of that project can follow the session. Then call it again with that project. When the tool refuses (for example, the plan has no agents), tell the person why in one sentence. Then say in one line that the session shows live on that page from now on, that what the person writes there for it (beside one of its cards, or on an arrow from it) reaches you when your turn ends, and that seeing its terminal on the board comes when Buivo Desktop starts the client (its Start task). When you had to ask which project, ask one more question right after, once: Remember this project for this folder? Its options are Only this session (the default) and Remember for this folder. Write the file .buivo/project (the project id on one line; make the folder .buivo first if it is missing) only when they choose Remember for this folder; in a git repository also add the line /.buivo/ to the file that git rev-parse --git-path info/exclude names, so it is not committed; and tell them that the next sessions of this folder will not ask which project again, and that each one still asks before it opens. Never write .buivo/project otherwise." \
  '- Not now: say nothing more about it.' \
  '- Not in this project: create the file .buivo/declined (an empty file; make the folder .buivo first if it is missing) and say nothing more about it.' \
  'Publish artifacts (HTML or React) as live components on the canvas with canvas_draw action component, instead of leaving them only in the chat. Never write a secret.' | say
exit 0
