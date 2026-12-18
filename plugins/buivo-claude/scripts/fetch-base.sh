#!/bin/sh
# fetch-base.sh <url> <file>: downloads the base of a Buivo work order (a `git bundle` of the history up to the order's baseCommit, on the branch `buivo-base`)
# from the order's address (`workspace.transfer.baseUrl`) into <file>, for a checkout that lacks baseCommit. Then `git fetch --no-tags <file> HEAD`, or with no
# checkout `git clone <file> <folder>`. It prints ONE line and nothing else:
#
#   fetched <bytes>                    exit 0: <file> is the base bundle
#   refused <reason>: <what to do>     exit 1: Buivo's own words; <file> is not written
#
# It never prints the address: it carries the order's credential.
set -u
here=$(cd "$(dirname "$0")" && pwd)

say_refused() {
  printf 'refused %s: %s\n' "$1" "$2"
  exit 1
}

[ $# -eq 2 ] || say_refused usage 'run fetch-base.sh <the order'\''s workspace.transfer.baseUrl> <file>'
url=$1
file=$2
case $url in
  http:/* | https:/*) ;;
  *) say_refused usage 'the first argument is not the base address: copy workspace.transfer.baseUrl of the order exactly' ;;
esac

. "$here/http-file.sh"
part="$file.part"
buivo_has_file_client || say_refused no_http_client 'this machine has no curl, wget or node to download with: clone the project'\''s repository and fetch workspace.branch instead'
status=$(buivo_fetch_file "$url" "$part")
# curl says 000 for a call that got no answer at all.
[ "$status" = 000 ] && status=''

if [ "$status" = 200 ] && [ -s "$part" ]; then
  mv "$part" "$file"
  printf 'fetched %s\n' "$(wc -c < "$file" | tr -d ' ')"
  exit 0
fi
line=$(head -n 1 "$part" 2>/dev/null)
rm -f "$part"
case $line in
  'refused '*)
    printf '%s\n' "$line"
    exit 1
    ;;
esac
[ -n "$status" ] || say_refused unreachable 'Buivo did not answer: check the network of this machine, or clone the project'\''s repository and fetch workspace.branch instead'
say_refused unavailable "Buivo answered HTTP $status with no answer of its own: ask get_work_order for a fresh address and try again in a moment"
