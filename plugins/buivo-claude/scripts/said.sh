#!/bin/sh
# What Claude says between its tools, for the Workroom.
#
#   sh said.sh keep          the MessageDisplay hook: one batch of lines of a text that is being shown (its JSON on stdin) is written to a file of this session
#   sh said.sh take <event>  another hook's JSON on stdin, the same JSON on stdout with the texts kept since the last one (`buivo_said`, a list), which are then removed
#
# WHY A FILE. Claude Code waits for a MessageDisplay hook before it shows the lines, at every batch of them. So `keep` talks to no network and starts no other program: it adds one
# line to a file and ends. The next hook that Buivo is told of (the tool that ran, the end of the turn) carries the texts, so they cost no call of their own.
#
# ONLY OF A SESSION THE PERSON OPENED. Nothing is written unless Buivo said the person has this session open in the Workroom (`hook-door.sh` keeps `<session>.open`), or Buivo Desktop
# runs this client (its socket). The file is readable by this user only, is removed when it is taken and at the end of the session, and is never sent of a session that was closed.
#
# THE LAST WORDS OF A TURN are its answer, and the `Stop` hook says them itself: they are left out there, not sent twice. A sub-agent's hook takes nothing: the texts are the main
# conversation's, and one may be half said.
#
# It prints nothing to stderr and always exits 0. With `take`, whatever goes wrong, what came in goes out.

exec 2>/dev/null
LC_ALL=C
umask 077

helper=0
[ -S "${BUIVO_WORKROOM_SOCKET:-}" ] && helper=1

# Sets `session` from the hook's JSON, and `said_file`. The folder is the one of `hook-door.sh`. Returns 1 when there is no such folder of this user.
find_file() {
  case $hook in
    *'"session_id":"'*) ;;
    *) return 1 ;;
  esac
  session=${hook#*\"session_id\":\"}
  session=${session%%\"*}
  case $session in
    '' | *[!A-Za-z0-9_.:-]*) return 1 ;;
  esac
  if [ -n "${BUIVO_WORKSPACE:-}" ]; then
    case ${CLAUDE_CONFIG_DIR:-} in
      /tmp/buivo-logins/*) state_dir="${CLAUDE_CONFIG_DIR%/}/buivo/hook-door" ;;
      *) state_dir="/tmp/buivo-installation-$(id -u)/hook-door" ;;
    esac
  elif [ -n "${CLAUDE_PLUGIN_DATA:-}" ]; then
    state_dir="${CLAUDE_PLUGIN_DATA%/}/hook-door"
  else
    temporary=${TMPDIR:-/tmp}
    state_dir="${temporary%/}/buivo-hook-door-$(id -u)"
  fi
  [ -O "$state_dir" ] || { [ "$helper" = 1 ] && mkdir -p "$state_dir"; } || return 1
  said_file="$state_dir/$session.said"
  [ "$helper" = 1 ] || [ -f "$state_dir/$session.open" ]
}

case ${1:-} in
  keep)
    # The hook is one line of JSON: `read` takes it without starting a program.
    IFS= read -r hook
    find_file || exit 0
    printf '%s\n' "$hook" >>"$said_file"
    ;;
  take)
    hook=$(cat)
    taken=''
    case $hook in
      *'"agent_id":"'*) ;;
      '{'*)
        # Renamed first: of two hooks that run at the same time, one has the texts.
        if find_file && [ -f "$said_file" ] && mv "$said_file" "$said_file.$$"; then
          taken=$(awk -v ends="$([ "${2:-}" = Stop ] && echo 1)" '
            function text_of(name) {
              if (!match($0, "\"" name "\" *: *\"([^\"\\\\]|\\\\.)*\"")) return ""
              found = substr($0, RSTART, RLENGTH)
              sub(/^"[a-z_]+" *: *"/, "", found)
              return substr(found, 1, length(found) - 1)
            }
            { id = text_of("message_id"); if (id != last) { count++; last = id } said[count] = said[count] text_of("delta") }
            END {
              if (ends) count--
              for (i = 1; i <= count; i++) if (said[i] != "") { printf "%s\"%s\"", comma, said[i]; comma = "," }
            }' "$said_file.$$")
          rm -f "$said_file.$$"
        fi
        ;;
    esac
    if [ -n "$taken" ]; then
      printf '{"buivo_said":[%s],%s' "$taken" "${hook#?}"
    else
      printf '%s' "$hook"
    fi
    ;;
esac
exit 0
