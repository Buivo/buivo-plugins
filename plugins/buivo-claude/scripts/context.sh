#!/bin/sh
# The `headersHelper` of the Buivo plugin's MCP server: Claude Code runs it on every connection attempt and adds what it prints to the
# request headers, so the server learns which Buivo project this working directory belongs to. One MCP server serves a whole person, never
# one per project; this is how a call without a `project` argument still finds its project.
#
# Usage: sh context.sh                     (the plugin's .mcp.json runs exactly this)
#        sh context.sh "<project directory>"  (the folder is given: how the tests and the bridge call it)
#
# Claude Code runs a plugin's headersHelper with the PLUGIN's folder as its working directory and passes the helper no project folder
# (CLAUDE_PROJECT_DIR is not in its environment, and the directory's pre-submission checklist allows no variable but CLAUDE_PLUGIN_ROOT in the
# command). So, with no argument, the project folder is the working directory of the process that started the helper: Claude Code itself.
# It is found by walking up from the helper's parent, at most 4 steps, to the first process whose working directory is not the helper's own
# (a shell that Claude Code puts in between shares the helper's directory, so it is skipped). The folder is read with /proc/<pid>/cwd where
# that exists (Linux) and with `lsof -d cwd` otherwise (macOS). Nothing else of those processes is read: not their environment, not their
# arguments. When it cannot be found, the answer is `{}`.
#
# Prints ONE flat JSON object of strings and always exits 0. What it says about the project is one of:
#   "X-Buivo-Project":"<id>"                 when <dir>/.buivo/project holds a valid project id (this wins over everything)
#   "X-Buivo-Repo":"owner/name,owner/name"   the git remotes of <dir>: every remote, as owner/name, lowercase, no duplicates, 8 at most
#   (nothing)                                anything else: no folder found, a garbled argument, no file, no repository, no usable remote
# and, ALWAYS, a report of where this session runs (the environment of the session: a fact read live, never configured, never an authority):
#   "X-Buivo-Environment":"{\"markers\":[\"SSH_TTY\"],\"os\":\"linux\",\"hostname\":\"dev-box\"}"   compact JSON: `markers`, `os` and `hostname` when they have a safe shape
#   and, in a BuiSandbox, `slot`: the sandbox slot id buisandbox-api set as BUIVO_SANDBOX_SLOT (a UUID, nothing else): which of a person's sandboxes this session is in
# `markers` are the NAMES (never the values) of the environment variables from a fixed list that are set and not empty in this very process:
# BUIVO_WORKSPACE, BUIVO_DESKTOP (Buivo Desktop sets it in the clients it opens), CLAUDE_CODE_REMOTE and CLAUDE_CODE_REMOTE_SESSION_ID (Claude Code on the
# web; documented at https://code.claude.com/docs/en/env-vars), CODESPACES and CODESPACE_NAME (GitHub Codespaces; documented by GitHub), SSH_CONNECTION and
# SSH_TTY (the OpenSSH convention). `os` is `uname -s` lowercased and `hostname` is `uname -n` and leaves the machine ONLY when BuiSandbox gave it (`bsb-…`): the name of a person's own computer can carry their name. Each only when it is letters, digits and `. _ -`. Buivo
# maps the report to a place with ONE fixed table on its side (`environmentFromReport` of @buivo/buiport-contract: for instance BUIVO_WORKSPACE with a
# `bsb-` host name is BuiSandbox) and shows it as "reported by the agent": a hint of where the work can land, never an authority. Claude Code runs this
# helper on every connection attempt, so the report goes with the first call of a session and with every call after it, beats included.
#
# and, beside either, how the session stands with the Buivo Workroom (`workroom-hook.ts` of the contract):
#   "X-Buivo-Workroom":"helper"              Claude Code runs under Buivo's helper: BUIVO_WORKROOM_SOCKET, in the environment Claude Code gives this
#                                            script, names a socket. The helper feeds the Workroom, so the plugin's own hook calls record nothing there
#   "X-Buivo-Workroom":"declined"            <dir>/.buivo/declined is there: the person chose "Not in this project", so the invitation is not shown here
#
#
# and, when it can be made and kept, the id of this installation:
#   "X-Buivo-Installation":"<32 lowercase hex characters>"   128 random bits, made ONCE on this machine and read back on every later connection
# It is what lets Buivo put a reconnected sign-in of THIS Claude Code back in the connection it was (its name, its colour, the project it builds), when it
# cannot be told apart from another Claude Code of the same person by anything else. It is random: never derived from the hardware, the host name, the user or
# anything else of the machine (`od` reads `/dev/urandom`), and it is sent to Buivo only. Buivo uses it to group the SAME person's own sign-ins of Claude Code and
# nobody else's. Where it is kept, in this order:
#   - in a BuiSandbox ($BUIVO_WORKSPACE set: the home folder is the workspace), in the person's own login folder when the terminal gave one ($CLAUDE_CONFIG_DIR under
#     /tmp/buivo-logins/: `placeLoginLines` of the contract), as $CLAUDE_CONFIG_DIR/buivo/installation-id: every person of a project works in the SAME sandbox
#     as the same user, and one id held by two people's sign-ins is answered to neither, so each person's Claude Code is its own installation. With no login
#     folder, under /tmp/buivo-installation-<uid>/. This is never in the workspace, which is committed or snapshotted, and a sandbox that is rebuilt is a new installation
#     (a new connection) by design;
#   - in $CLAUDE_PLUGIN_DATA when Claude Code exports it (the plugin's persistent folder, kept across updates: https://code.claude.com/docs/en/plugins/components);
#   - in that same folder, found from $CLAUDE_PLUGIN_ROOT when it is a marketplace copy (`<plugins root>/cache/<marketplace>/<plugin>/<version>`, the layout of
#     https://code.claude.com/docs/en/plugins/loading) and the folder is `<plugins root>/data/<plugin>-<marketplace>`;
#   - else under $CLAUDE_CONFIG_DIR (default ~/.claude) in buivo/installation-id.
# A plugin of another client runs this script for its own hooks (`hook-door.sh`) and names its client in BUIVO_HOOK_CLIENT: `codex` keeps its id in its own places
# ($CODEX_HOME, default ~/.codex, where the list above says $CLAUDE_CONFIG_DIR), because an id is of one client: two clients under one id would be taken for each other. `grok_build` the same
# ($GROK_HOME, default ~/.grok), for the hooks of Grok Build and for the header helper of its terminal.
# Deleting that file makes a new id on the next connection, which Buivo reads as a new connection (the person can reconnect the old one on the consent page).
# Nothing is printed when the id cannot be made or read (no /dev/urandom, a folder that cannot be written): the connection then works as before.
#
# and, when its manifest says it, the version of this plugin:
#   "X-Buivo-Plugin-Version":"X.Y.Z"         `version` of ../.claude-plugin/plugin.json, so Buivo can say when a newer plugin is out and how to update it
#
# It reads nothing but <dir>/.buivo/project, whether <dir>/.buivo/declined exists, the git remotes of <dir>, whether BUIVO_WORKROOM_SOCKET is a socket, the markers above, BUIVO_SANDBOX_SLOT, the file of the id and the version in its own manifest. It never prints the userinfo of a remote (a user, a password or
# a token before the @ of a URL): the host part of every URL is discarded, never parsed. Limit of the argument form: a project path with a
# literal `$`, a backtick or a double quote in it is changed by the shell before this script sees it; it then names no directory, or another
# one, and the answer is `{}` or a wrong hint that the server checks against the person's grant.

exec 2>/dev/null
LC_ALL=C
export LC_ALL
GIT_TERMINAL_PROMPT=0
export GIT_TERMINAL_PROMPT
set -f

MAX_REPOSITORIES=8
MAX_REMOTES_READ=32
GIT_SECONDS=3
ID_CHARACTERS_MAX=64
ANCESTORS_READ=4

# Where this session runs: see the usage note above. Names only, from a fixed list; a value is never read into the report.
markers=''
for marker_name in BUIVO_WORKSPACE BUIVO_DESKTOP CLAUDE_CODE_REMOTE CLAUDE_CODE_REMOTE_SESSION_ID CODESPACES CODESPACE_NAME SSH_CONNECTION SSH_TTY; do
  eval "marker_value=\${$marker_name:-}"
  if [ -n "$marker_value" ]; then
    markers=${markers:+$markers,}\\\"$marker_name\\\"
  fi
done
marker_value=''
report_os=$(uname -s | tr 'A-Z' 'a-z')
case $report_os in
  mingw* | msys* | cygwin*) report_os=windows ;;
esac
case $report_os in
  '' | *[!a-z0-9_-]*) report_os='' ;;
esac
[ "${#report_os}" -le 20 ] || report_os=''
report_host=$(uname -n)
case $report_host in
  '' | [!A-Za-z0-9]* | *[!A-Za-z0-9._-]*) report_host='' ;;
esac
[ "${#report_host}" -le 100 ] || report_host=''
# Only a BuiSandbox host name leaves the machine: the name of a person's own computer can carry their name, and the team would read it.
case $report_host in
  bsb-*) ;;
  *) report_host='' ;;
esac
# The BuiSandbox slot this session runs in: buisandbox-api sets BUIVO_SANDBOX_SLOT on every sandbox (its slot id, a UUID). Only a UUID leaves the sandbox.
report_slot=${BUIVO_SANDBOX_SLOT:-}
case $report_slot in
  [0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f]-[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]) ;;
  *) report_slot='' ;;
esac
report="{\\\"markers\\\":[$markers]${report_os:+,\\\"os\\\":\\\"$report_os\\\"}${report_host:+,\\\"hostname\\\":\\\"$report_host\\\"}${report_slot:+,\\\"slot\\\":\\\"$report_slot\\\"}}"
environment_member="\"X-Buivo-Environment\":\"$report\""

# The id of this installation: read from its file, or made once (see the usage note above). Sets `installation_id` to 32 lowercase hex characters, or to nothing.
installation_id=''
client_home=${CLAUDE_CONFIG_DIR:-}
client_home_name=.claude
client_suffix=''
plugin_manifest=.claude-plugin/plugin.json
if [ "${BUIVO_HOOK_CLIENT:-}" = codex ]; then
  client_home=${CODEX_HOME:-}
  client_home_name=.codex
  client_suffix=-codex
elif [ "${BUIVO_HOOK_CLIENT:-}" = grok_build ]; then
  client_home=${GROK_HOME:-}
  client_home_name=.grok
  client_suffix=-grok
  plugin_manifest=.grok-plugin/plugin.json
  # Its terminal gives these two names to a hook and not to the header helper: with them the two would keep two ids.
  CLAUDE_PLUGIN_DATA=''
  CLAUDE_PLUGIN_ROOT=''
fi
installation_folder() {
  if [ -n "${BUIVO_WORKSPACE:-}" ]; then
    case $client_home in
      /tmp/buivo-logins/*) installation_dir="${client_home%/}/buivo" ;;
      *) installation_dir="/tmp/buivo-installation-$(id -u)$client_suffix" ;;
    esac
  elif [ -n "${CLAUDE_PLUGIN_DATA:-}" ]; then
    installation_dir=$CLAUDE_PLUGIN_DATA
  else
    installation_dir=''
    case ${CLAUDE_PLUGIN_ROOT:-} in
      */cache/*/*/*)
        plugin_version_dir=${CLAUDE_PLUGIN_ROOT%/}
        plugin_dir=${plugin_version_dir%/*}
        marketplace_dir=${plugin_dir%/*}
        cache_dir=${marketplace_dir%/*}
        if [ "${cache_dir##*/}" = cache ]; then
          plugin_id=$(printf '%s-%s' "${plugin_dir##*/}" "${marketplace_dir##*/}" | tr -c 'A-Za-z0-9_\n-' '-' | tr -d '\n')
          installation_dir="${cache_dir%/cache}/data/$plugin_id"
        fi
        ;;
    esac
    if [ -z "$installation_dir" ]; then
      [ -n "$client_home" ] || [ -n "${HOME:-}" ] || return 1
      installation_dir="${client_home:-$HOME/$client_home_name}/buivo"
    fi
  fi
  [ -n "$installation_dir" ]
}
read_installation_id() {
  candidate=$(head -c 64 "$1" | tr -d ' \n\r')
  case $candidate in
    *[!0-9a-f]*) return 1 ;;
  esac
  [ "${#candidate}" -eq 32 ] || return 1
  installation_id=$candidate
}
if installation_folder; then
  installation_file="$installation_dir/installation-id"
  if [ -f "$installation_file" ]; then
    read_installation_id "$installation_file" || installation_id=''
  elif [ -r /dev/urandom ] && (umask 077 && mkdir -p "$installation_dir") && [ -d "$installation_dir" ]; then
    made=$(od -An -N16 -tx1 /dev/urandom | tr -d ' \n')
    case $made in
      *[!0-9a-f]*) made='' ;;
    esac
    if [ "${#made}" -eq 32 ]; then
      # First writer wins: a link is refused when the file exists, so two helpers started together end with one id.
      installation_temp="$installation_dir/.installation-id.$$"
      if (umask 077 && printf '%s\n' "$made" >"$installation_temp") && { ln "$installation_temp" "$installation_file" || [ -f "$installation_file" ]; }; then
        read_installation_id "$installation_file" || installation_id=''
      fi
      rm -f "$installation_temp"
    fi
  fi
fi
[ -z "$installation_id" ] || environment_member="$environment_member,\"X-Buivo-Installation\":\"$installation_id\""

# The version of this plugin: `version` of its own manifest, beside this script (`../.claude-plugin/plugin.json`, Grok Build's `../.grok-plugin/plugin.json`), held to X.Y.Z. Buivo compares it with the
# latest release and tells the person and this session when an update is there (`plugin-update.ts` of the contract). Nothing is printed when it cannot be read.
# Read with shell builtins only (no sed, dirname or head), so the version goes out even where the PATH holds no tools, as the other headers do.
case $0 in
  */*) plugin_scripts=${0%/*} ;;
  *) plugin_scripts=. ;;
esac
plugin_version=''
if [ -r "$plugin_scripts/../$plugin_manifest" ]; then
  while IFS= read -r plugin_line || [ -n "$plugin_line" ]; do
    case $plugin_line in
      *'"version"'*:*'"'*'"'*)
        plugin_line=${plugin_line#*'"version"'}
        plugin_line=${plugin_line#*:}
        plugin_line=${plugin_line#*'"'}
        plugin_version=${plugin_line%%'"'*}
        break
        ;;
    esac
  done <"$plugin_scripts/../$plugin_manifest"
fi
case $plugin_version in
  '' | *[!0-9.]* | .* | *. | *..*) plugin_version='' ;;
  *.*.*.*) plugin_version='' ;;
  *.*.*) ;;
  *) plugin_version='' ;;
esac
[ "${#plugin_version}" -le 20 ] || plugin_version=''
[ -z "$plugin_version" ] || environment_member="$environment_member,\"X-Buivo-Plugin-Version\":\"$plugin_version\""
# Another client's plugin says whose it is: the way to update it is that client's.
[ "${BUIVO_HOOK_CLIENT:-}" != grok_build ] || environment_member="$environment_member,\"X-Buivo-Plugin-Client\":\"grok_build\""

# The Workroom pair, with its leading comma, or nothing: the helper first (it holds whatever the folder says), then the person's "Not in this project".
workroom_pair() {
  if [ -S "${BUIVO_WORKROOM_SOCKET:-}" ]; then
    printf ',"X-Buivo-Workroom":"helper"'
  elif [ -n "${project_dir:-}" ] && [ -e "$project_dir/.buivo/declined" ]; then
    printf ',"X-Buivo-Workroom":"declined"'
  fi
}

# Prints the answer: `$1` is the project member (`"X-Buivo-Project":"<id>"` or `"X-Buivo-Repo":"<list>"`) or empty; the environment member and the Workroom pair follow. Exits 0.
answer() {
  members="${1:+$1,}$environment_member$(workroom_pair)"
  printf '{%s}\n' "$members"
  exit 0
}

none() {
  answer ''
}

# Sets `repository` to the lowercase owner/name of a remote URL, or returns 1 when the URL names no hosted repository.
# Accepted: scheme://[userinfo@]host[:port]/.../owner/name[.git][/] (https, http, ssh, git) and [userinfo@]host:owner/name[.git] (scp style).
# Refused: a local path, file://, and any owner or name outside [A-Za-z0-9_.-].
repository_of() {
  remote_url=$1
  [ -n "$remote_url" ] && [ "${#remote_url}" -le 512 ] || return 1
  case $remote_url in
    *://*)
      [ "${remote_url%%://*}" != file ] || return 1
      after_scheme=${remote_url#*://}
      case $after_scheme in
        */*) repository_path=${after_scheme#*/} ;;
        *) return 1 ;;
      esac
      ;;
    *:*)
      case ${remote_url%%:*} in
        */*) return 1 ;;
      esac
      repository_path=${remote_url#*:}
      ;;
    *) return 1 ;;
  esac
  while :; do
    case $repository_path in
      */) repository_path=${repository_path%/} ;;
      *) break ;;
    esac
  done
  repository_path=${repository_path%.git}
  case $repository_path in
    */*) ;;
    *) return 1 ;;
  esac
  name_part=${repository_path##*/}
  owner_part=${repository_path%/*}
  owner_part=${owner_part##*/}
  for part in "$owner_part" "$name_part"; do
    case $part in
      '' | . | .. | *[!A-Za-z0-9_.-]*) return 1 ;;
    esac
    [ "${#part}" -le 100 ] || return 1
  done
  repository=$(printf '%s/%s' "$owner_part" "$name_part" | tr 'A-Z' 'a-z')
}

# Prints the working directory of the process $1, or nothing.
process_directory() {
  if [ -d "/proc/$1/cwd" ]; then
    readlink "/proc/$1/cwd"
  elif command -v lsof >/dev/null; then
    lsof -a -p "$1" -d cwd -Fn | sed -n 's/^n//p' | head -n 1
  elif [ -x /usr/sbin/lsof ]; then
    /usr/sbin/lsof -a -p "$1" -d cwd -Fn | sed -n 's/^n//p' | head -n 1
  fi
}

# Sets `project_dir` to the working directory of the process that started this helper (see the usage note above), or returns 1.
starter_directory() {
  own_directory=$(pwd -P) || return 1
  candidate_process=$PPID
  steps=0
  while [ "$steps" -lt "$ANCESTORS_READ" ]; do
    case $candidate_process in
      '' | *[!0-9]* | 0 | 1) return 1 ;;
    esac
    candidate_directory=$(process_directory "$candidate_process")
    if [ -n "$candidate_directory" ] && [ "$candidate_directory" != "$own_directory" ] && [ -d "$candidate_directory" ]; then
      project_dir=$candidate_directory
      return 0
    fi
    candidate_process=$(ps -o ppid= -p "$candidate_process" | tr -d ' ')
    steps=$((steps + 1))
  done
  return 1
}

case $# in
  0) starter_directory || none ;;
  1) project_dir=$1 ;;
  *) none ;;
esac
[ -n "$project_dir" ] && [ -d "$project_dir" ] || none

# 1. The project the person fixed for this folder.
id_file="$project_dir/.buivo/project"
if [ -f "$id_file" ]; then
  project_id=$(head -c 256 "$id_file" | sed -n '1{s/^[[:space:]]*//;s/[[:space:]]*$//;p;}')
  case $project_id in
    '' | *[!A-Za-z0-9_.:-]*) ;;
    *)
      if [ "${#project_id}" -le "$ID_CHARACTERS_MAX" ]; then
        answer "\"X-Buivo-Project\":\"$project_id\""
      fi
      ;;
  esac
fi

# 2. The repositories of the folder's git remotes.
command -v git >/dev/null || none
if command -v timeout >/dev/null; then
  git_command="timeout $GIT_SECONDS git"
elif command -v gtimeout >/dev/null; then
  git_command="gtimeout $GIT_SECONDS git"
else
  git_command=git
fi

repositories=''
found=0
remote_names=$($git_command -C "$project_dir" remote | head -n "$MAX_REMOTES_READ")
for remote_name in $remote_names; do
  [ "$found" -lt "$MAX_REPOSITORIES" ] || break
  case $remote_name in
    -*) continue ;;
  esac
  remote_url=$($git_command -C "$project_dir" remote get-url "$remote_name" | head -n 1)
  repository_of "$remote_url" || continue
  case ",$repositories," in
    *",$repository,"*) continue ;;
  esac
  repositories=${repositories:+$repositories,}$repository
  found=$((found + 1))
done

[ -n "$repositories" ] || none
answer "\"X-Buivo-Repo\":\"$repositories\""
