#!/bin/sh
# upload-bundle.sh <file> <url>: sends the code file of a Buivo work order (a `git bundle <baseCommit>..HEAD`, or the order's patch) to the order's single-use
# upload address (`workspace.transfer.uploadUrl`), so no byte of code passes through the model. Buivo measures the file itself and answers the id the delivery
# names. It prints ONE line and nothing else:
#
#   stored <bundleId> <sha256> <bytes>     exit 0: submit_work with code {"transport": "bundle" (or "patch"), "bundleId": "<bundleId>"}
#   refused <reason>: <what to do>         exit 1: Buivo's own words (a used or expired address: ask get_work_order again for a fresh one)
#
# It never prints the address: it carries the order's credential.
set -u
here=$(cd "$(dirname "$0")" && pwd)

say_refused() {
  printf 'refused %s: %s\n' "$1" "$2"
  exit 1
}

[ $# -eq 2 ] || say_refused usage 'run upload-bundle.sh <file> <the order'\''s workspace.transfer.uploadUrl>'
file=$1
url=$2
[ -f "$file" ] || say_refused no_file "there is no file $file: make the bundle (or the patch) first"
[ -s "$file" ] || say_refused empty "the file $file is empty: make the bundle (or the patch) again"
case $url in
  http:/* | https:/*) ;;
  *) say_refused usage 'the second argument is not the upload address: copy workspace.transfer.uploadUrl of the order exactly' ;;
esac

. "$here/http-file.sh"
buivo_has_file_client || say_refused no_http_client 'this machine has no curl, wget or node to upload with: push your commits to a branch of your own instead when the order lists git'
answer=$(buivo_send_file "$file" "$url")
status=$(printf '%s\n' "$answer" | tail -n 1)
# curl says 000 for a call that got no answer at all.
[ "$status" = 000 ] && status=''
line=$(printf '%s\n' "$answer" | sed '$d' | head -n 1)

case $line in
  'stored '*)
    [ "$status" = 200 ] && { printf '%s\n' "$line"; exit 0; }
    ;;
  'refused '*)
    printf '%s\n' "$line"
    exit 1
    ;;
esac
[ -n "$status" ] || say_refused unreachable 'Buivo did not answer: check the network of this machine, then ask get_work_order for a fresh address and upload again, or push your commits to a branch of your own when the order lists git'
say_refused unavailable "Buivo answered HTTP $status with no answer of its own: ask get_work_order for a fresh address and upload again in a moment"
