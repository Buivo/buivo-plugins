#!/bin/sh
# run-tests.sh <testProof.url> [folder...]: runs the tests of a Buivo build order where the code and its services are, and sends Buivo the RAW report of the
# project's own runner with the git tree that ran. Buivo never runs them: without this report nothing of the order counts as proven. A folder is a path
# from the root of the repository (default `.`); Buivo's plan says which command each one runs.
#
#   exit 0   the report is stored and every run exited 0
#   exit 1   the report is stored and something failed
#   exit 2   nothing is stored; the last line says why and what to do
#
# It stands alone: Buivo also serves this one file to a client with no plugin, so it sources nothing. It never prints the address (it carries the order's
# credential) and never touches the person's index or objects.
set -u

http_seconds=120
plan_runs_max=20
# A folder's file names travel in the query string, so their list is cut.
files_max_chars=3000

nothing() {
  printf 'Nothing was stored: %s\n' "$*"
  exit 2
}

[ $# -ge 1 ] || nothing 'run it as: sh run-tests.sh <the order'\''s testProof.url> [folder...]'
buivo_url=${1%/}
shift
[ $# -gt 0 ] || set -- .
case $buivo_url in
  http:/* | https:/*) ;;
  *) nothing 'the first argument is not the address: copy testProof.url of the order exactly (get_work_order gives it)' ;;
esac

command -v git >/dev/null || nothing 'this machine has no git, which says what code the tests ran on: install git, or say so in testsNotRun'
root=$(git rev-parse --show-toplevel 2>/dev/null) || root=''
[ -n "$root" ] || nothing 'this folder is not in a git checkout: run it inside the checkout of the code you hand in'

# curl, else GNU wget, else Node.js, else a smaller wget (busybox): only GNU wget keeps the words of a refusal, which say what to do.
client=''
if command -v curl >/dev/null; then
  client=curl
elif command -v wget >/dev/null && wget --help 2>&1 | grep -q content-on-error; then
  client=gnu_wget
elif command -v node >/dev/null; then
  client=node
elif command -v wget >/dev/null; then
  client=wget
fi
[ -n "$client" ] || nothing 'this machine has no curl, wget or node to reach Buivo with: say so in testsNotRun'

cd "$root" || nothing "cannot enter the root of the checkout"
root=$(pwd -P)
work=$(mktemp -d) || nothing 'cannot make a temporary folder'
# A temporary folder inside the checkout would change the very content being measured.
case $(cd "$work" && pwd -P) in
  "$root"/*)
    rm -rf "$work"
    work=$(mktemp -d /tmp/buivo-tests.XXXXXX) || nothing 'cannot make a temporary folder outside the checkout'
    ;;
esac
trap 'rm -rf "$work"' EXIT
trap 'exit 2' HUP INT TERM

node_post='const fs=require("fs");const u=new URL(process.argv[1]);const m=require(u.protocol==="https:"?"https":"http");const b=fs.readFileSync(process.argv[2]);setTimeout(()=>process.exit(0),Number(process.argv[4])*1000).unref();const r=m.request(u,{method:"POST",headers:{"Content-Type":"application/octet-stream","Content-Length":b.length}},(s)=>{const c=[];s.on("data",(d)=>c.push(d));s.on("end",()=>{fs.writeFileSync(process.argv[3],Buffer.concat(c));process.stdout.write(String(s.statusCode));});});r.on("error",()=>process.exit(0));r.end(b);'

wget_limit=''
command -v timeout >/dev/null && wget_limit="timeout $http_seconds"

# post <body file> <reply file> <url>: sets `status` (empty when nothing answered).
post() {
  : >"$2"
  case $client in
    curl)
      status=$(curl --silent --max-time "$http_seconds" -X POST -H 'Content-Type: application/octet-stream' --data-binary "@$1" -o "$2" -w '%{http_code}' "$3" 2>/dev/null)
      ;;
    gnu_wget)
      headers=$($wget_limit wget --quiet --server-response --content-on-error --timeout="$http_seconds" --tries=1 --max-redirect=0 \
        --header='Content-Type: application/octet-stream' --post-file="$1" --output-document="$2" "$3" 2>&1)
      status=$(printf '%s\n' "$headers" | sed -n 's/^ *HTTP\/[0-9.]* \([0-9][0-9][0-9]\).*$/\1/p' | tail -n 1)
      ;;
    node)
      status=$(node -e "$node_post" "$3" "$1" "$2" "$http_seconds" 2>/dev/null)
      ;;
    wget)
      headers=$($wget_limit wget -q -S -T "$http_seconds" --header 'Content-Type: application/octet-stream' --post-file "$1" -O "$2" "$3" 2>&1)
      status=$(printf '%s\n' "$headers" | sed -n 's/^.*HTTP\/[0-9.]* \([0-9][0-9][0-9]\).*$/\1/p' | tail -n 1)
      ;;
  esac
  # curl says 000 for a call that got no answer at all.
  [ "$status" = 000 ] && status=''
  return 0
}

# Ends the run for an answer that is not the one asked for: Buivo's own line when it gave one.
refuse_answer() {
  answer=$(head -n 1 "$1")
  case $answer in
    'refused credential_'*) nothing "$answer Ask get_work_order again (same sessionId) for a fresh testProof.url, then run this again." ;;
    'refused '*) nothing "$answer" ;;
  esac
  host=${buivo_url#*://}
  host=${host%%/*}
  [ -n "$status" ] || nothing "Buivo did not answer at $host. Check the network of this machine and run this again. A hosted agent often blocks it: the person allows $host (GET and POST) in the environment's network settings; until then say so in testsNotRun."
  nothing "Buivo answered HTTP $status with no answer of its own. Run this again in a moment; when it goes on, ask get_work_order for a fresh testProof.url."
}

# ─── What will run: HEAD, and the tree of the content of the working tree ───

commit=$(git rev-parse --verify -q HEAD) || nothing 'the repository has no commit yet: commit your work, then run this again'
real_objects=$(cd "$(git rev-parse --git-path objects)" && pwd) || nothing 'cannot find the objects of the repository'
mkdir "$work/objects" || nothing 'cannot write a temporary folder'

# Git with an index and an object folder of its own, per call and never exported: the person's stay as they are, and the tests see their own git.
own_git() (
  GIT_INDEX_FILE=$work/index
  GIT_OBJECT_DIRECTORY=$work/objects
  GIT_ALTERNATE_OBJECT_DIRECTORIES=$real_objects
  export GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES
  exec git "$@"
)

# The tree a commit of this content would have. `.buivo` and `node.patch` are the client's own notes and are never handed in: they stay as HEAD has them.
tree_now() {
  rm -f "$work/index"
  own_git read-tree HEAD || return 1
  # A sparse checkout has files that are not on disk and not deleted.
  git ls-files -t | sed -n 's/^S //p' >"$work/sparse"
  [ ! -s "$work/sparse" ] || own_git update-index --skip-worktree --stdin <"$work/sparse" || return 1
  own_git add -A >/dev/null || return 1
  own_git rm -r -f -q --cached --ignore-unmatch -- .buivo node.patch >/dev/null || return 1
  own_git ls-tree -r -z HEAD -- .buivo node.patch | own_git update-index -z --index-info || return 1
  own_git write-tree
}

tree=$(tree_now) || nothing 'git could not read the working tree (see above): solve that and run this again'
head_tree=$(git rev-parse 'HEAD^{tree}')

# ─── The plan of every folder, before anything runs ───

percent() {
  printf '%s' "$1" | od -An -v -tx1 | tr -d '\n' | sed 's/  */ /g; s/ $//; s/ /%/g'
}

# The names of the folder's files, what says which runner it uses first. Names that need more than `+` encoded are left out.
file_names() (
  LC_ALL=C
  list=''
  for pass in manifests others; do
    for path in "$1"/* "$1"/.*; do
      [ -f "$path" ] || continue
      name=${path##*/}
      case $name in
        *[!A-Za-z0-9._@+-]*) continue ;;
      esac
      case $name in
        package.json | *.config.* | vitest.* | jest.* | playwright.* | bunfig.toml | bun.lock* | pyproject.toml | pytest.ini | setup.cfg | tox.ini | conftest.py | requirements*.txt | go.mod) kind=manifests ;;
        *) kind=others ;;
      esac
      [ "$kind" = "$pass" ] || continue
      [ $((${#list} + ${#name})) -lt "$files_max_chars" ] || continue
      list=${list:+$list,}$name
    done
  done
  printf '%s' "$list" | sed 's/+/%2B/g'
)

runs=0
for folder in "$@"; do
  dir=$folder
  while :; do
    case $dir in
      ./*) dir=${dir#./} ;;
      */) dir=${dir%/} ;;
      *) break ;;
    esac
  done
  [ -n "$dir" ] || dir=.
  case /$dir/ in
    //* | */../*) nothing "the folder '$folder' is not a path from the root of the repository" ;;
  esac
  [ "$(printf '%s' "$dir" | tr -d '[:cntrl:]')" = "$dir" ] || nothing 'a folder name holds a control character'
  [ -d "./$dir" ] || nothing "there is no folder '$dir' from the root of the repository ($root)"

  if [ -f "./$dir/package.json" ]; then
    cat "./$dir/package.json" >"$work/manifest"
  else
    : >"$work/manifest"
  fi
  post "$work/manifest" "$work/plan" "$buivo_url/plan?dir=$(percent "$dir")&files=$(file_names "./$dir")"
  [ "$status" = 200 ] || refuse_answer "$work/plan"

  runner=''
  format=''
  planned=$runs
  while IFS= read -r line || [ -n "$line" ]; do
    case $line in
      'run '*)
        line=${line#run }
        runner=${line%% *}
        format=${line#* }
        case $runner$format in
          *[!a-z0-9_]*) nothing 'the plan Buivo answered cannot be read: get the program again from testProof.url' ;;
        esac
        ;;
      'command '*)
        [ -n "$runner" ] || nothing 'the plan Buivo answered cannot be read: get the program again from testProof.url'
        runs=$((runs + 1))
        [ "$runs" -le "$plan_runs_max" ] || nothing "more than $plan_runs_max test runs: name fewer folders"
        printf '%s\n' "$dir" >"$work/run.$runs.dir"
        printf '%s %s\n' "$runner" "$format" >"$work/run.$runs.runner"
        printf '%s\n' "${line#command }" >"$work/run.$runs.command"
        runner=''
        ;;
      'refused '*) nothing "$line" ;;
    esac
  done <"$work/plan"
  [ "$runs" -gt "$planned" ] || nothing "Buivo named no test command for the folder '$dir'"
done

if [ "$tree" != "$head_tree" ]; then
  printf 'Warning: the working tree differs from HEAD. A commit you hand in must have exactly this content, or the report proves nothing.\n'
fi

# ─── The runs: the runner's own output reaches the terminal, its report goes to a file outside the checkout ───

failed_runs=0
n=1
while [ "$n" -le "$runs" ]; do
  IFS= read -r dir <"$work/run.$n.dir"
  IFS= read -r command_line <"$work/run.$n.command"
  report=$work/run.$n.report
  printf 'Running in %s: %s\n' "$dir" "$command_line"
  start=$(date +%s)
  (
    cd "./$dir" || exit 127
    BUIVO_TEST_REPORT=$report
    export BUIVO_TEST_REPORT
    exec sh -c "$command_line"
  ) </dev/null
  code=$?
  end=$(date +%s)
  [ "$code" -eq 0 ] || failed_runs=$((failed_runs + 1))
  # Above 128 a signal stopped it: it did not finish.
  [ "$code" -le 128 ] || code=-
  printf '%s %s\n' "$code" "$(((end - start) * 1000))" >"$work/run.$n.result"
  n=$((n + 1))
done

commit_after=$(git rev-parse --verify -q HEAD) || commit_after=''
tree_after=$(tree_now) || nothing 'git could not read the working tree after the tests (see above)'
if [ "$commit_after" != "$commit" ]; then
  nothing 'HEAD changed while the tests ran: run this again and leave the checkout alone until it ends'
fi
if [ "$tree_after" != "$tree" ]; then
  changed=$(own_git diff-tree -r --name-only "$tree" "$tree_after" | head -n 10 | tr '\n' ' ')
  nothing "the code changed while the tests ran: $changed- when the tests write these files, add them to .gitignore; then run this again"
fi

# ─── The report: one body, read by its byte counts ───

printf 'buivo-tests 1\ncommit %s\ntree %s\n' "$commit" "$tree" >"$work/body"
n=1
while [ "$n" -le "$runs" ]; do
  IFS= read -r dir <"$work/run.$n.dir"
  IFS= read -r plan <"$work/run.$n.runner"
  IFS=' ' read -r code duration <"$work/run.$n.result"
  report=$work/run.$n.report
  [ -f "$report" ] || : >"$report"
  bytes=$(wc -c <"$report" | tr -d ' ')
  {
    printf 'run %s %s %s %s %s\n' "$plan" "$code" "$duration" "$bytes" "$dir"
    cat "$report"
    printf '\n'
  } >>"$work/body"
  n=$((n + 1))
done

# What the tests printed is in the report and weighs the most: it goes packed when this machine can.
body=$work/body
gzip -c "$work/body" >"$work/packed" 2>/dev/null && body=$work/packed
post "$body" "$work/answer" "$buivo_url"
line=$(head -n 1 "$work/answer")
case $status:$line in
  '200:stored '*) ;;
  *) refuse_answer "$work/answer" ;;
esac
read -r _ report_id _ passed failed skipped <"$work/answer"

if [ "$failed_runs" -eq 0 ] && [ "$failed" = 0 ]; then
  printf 'Stored: %s passed, %s failed, %s skipped (report %s, tree %s).\n' "$passed" "$failed" "$skipped" "$report_id" "$tree"
  exit 0
fi
printf 'Stored, and not all passed: %s passed, %s failed, %s skipped, %s run(s) ended with an error (report %s). Fix it, commit (a patch order: do not commit) and run this again.\n' \
  "$passed" "$failed" "$skipped" "$failed_runs" "$report_id"
exit 1
