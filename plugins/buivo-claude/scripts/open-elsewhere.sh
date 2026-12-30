#!/bin/sh
# Whether the conversation of this hook is already open in another Claude Code of the same BuiSandbox.
#
# Usage: . "$here/open-elsewhere.sh"; open_elsewhere [ending]        (sourced by `hook-door.sh` and `idle-wake.sh`, which have set `session` and `state_dir`)
#
# WHY. `/resume`, `--resume` and `--continue` open a conversation that another terminal may still be working in. Both then have ONE session id, so to Buivo they were one agent: both
# took the same order and wrote in the same folder, each took the other for an intruder, and closing one ended the other in Buivo (2026-12-30).
#
# HOW IT KNOWS. By the process, which only this machine can see: the Claude Code that ran the hook, its start time (a process id is used again) and since when it has this
# conversation. Each one writes that in a file of its own. The conversation is open elsewhere while ANOTHER one that is alive has had it for longer. A process that died without a word is
# not alive, so it holds nothing; one that went on to another conversation (`/clear`, `/resume`) says so in its own file. Nothing is asked of Buivo and nothing leaves the machine.
#
# WHERE. In a BuiSandbox only. The login folder may be mounted in two sandboxes of one person, whose processes cannot see each other, so the file names the sandbox.
#
# It sets `other_client` to the process id of the other one. When it cannot tell, the answer is no. It prints nothing and never ends the script that sources it.

# The state, the parent and the start time of the process `$1`. Linux says them in /proc (BusyBox's `ps` has no `-p`); macOS in `ps`.
process_facts() {
  if [ -r "/proc/$1/stat" ]; then
    # shellcheck disable=SC2046 # one word per field
    set -- $(sed 's/^.*) //' "/proc/$1/stat")
    [ "$#" -ge 20 ] || return 1
    process_state=$1
    process_parent=$2
    shift 19
    process_start=$1
  else
    # shellcheck disable=SC2046 # one word per field
    set -- $(ps -o state= -o ppid= -o lstart= -p "$1")
    [ "$#" -ge 3 ] || return 1
    process_state=$1
    process_parent=$2
    shift 2
    process_start=$(printf '%s_' "$@")
  fi
}

# The Claude Code that ran this hook: the first process above it that is not a shell running one of the plugin's hooks.
find_client() {
  client=$$
  for _ in 1 2 3 4 5 6; do
    process_facts "$client" || return 1
    client=$process_parent
    if [ -r "/proc/$client/cmdline" ]; then
      command_line=$(tr '\0' ' ' <"/proc/$client/cmdline")
    else
      command_line=$(ps -o command= -p "$client")
    fi
    case $command_line in
      *hook-door.sh* | *idle-wake.sh*) ;;
      *) [ "$client" -gt 1 ] && process_facts "$client" && return 0 || return 1 ;;
    esac
  done
  return 1
}

open_elsewhere() {
  other_client=''
  [ -n "${BUIVO_WORKSPACE:-}" ] && [ -d "$state_dir" ] || return 1
  find_client || return 1
  client_start=$process_start
  clients="$state_dir/client.${BUIVO_SANDBOX_ID:-sandbox}"
  own_file="$clients.$client"
  own_start='' own_session='' own_since=''
  [ -f "$own_file" ] && read -r own_start own_session own_since <"$own_file"
  if [ "$own_start" != "$client_start" ] || [ "$own_session" != "$session" ]; then
    # The end of a conversation this process has left already: it holds another one now.
    [ "${1:-}" != ending ] || return 1
    own_since=$(date +%s)
    # Written aside and then renamed: another one never reads half of it.
    (umask 077 && printf '%s %s %s\n' "$client_start" "$session" "$own_since" >"$state_dir/w.$$" && mv "$state_dir/w.$$" "$own_file") || return 1
  fi
  for other_file in "$clients".*; do
    other=${other_file##*.}
    case $other in
      '' | *[!0-9]* | "$client") continue ;;
    esac
    other_start='' other_session='' other_since=''
    read -r other_start other_session other_since <"$other_file"
    # A process that is gone, one that ended and was not collected (Z), and one the person stopped (Ctrl+Z, T) work on nothing.
    if ! process_facts "$other" || [ "$process_start" != "$other_start" ] || [ "${process_state#[ZT]}" != "$process_state" ]; then
      rm -f "$other_file"
      continue
    fi
    [ "$other_session" = "$session" ] || continue
    case $other_since in
      '' | *[!0-9]*) continue ;;
    esac
    if [ "$other_since" -lt "$own_since" ] || { [ "$other_since" -eq "$own_since" ] && [ "$other" -lt "$client" ]; }; then
      other_client=$other
    fi
  done
  [ "${1:-}" != ending ] || rm -f "$own_file"
  [ -n "$other_client" ]
}
