# The plugin's one way to move a FILE to or from Buivo, for the scripts that source it (`. "$here/http-file.sh"`): the code file of a work order up
# (`upload-bundle.sh`) and the base of an order down (`fetch-base.sh`). It is the file-sized sibling of `http-post.sh`, which posts one small JSON body
# and waits 2 seconds at most: a bundle is up to 4 MiB and may take a minute on a slow link, and its body is bytes, not JSON.
#
#   buivo_send_file <file> <url>   POSTs the file as it is (application/octet-stream) and prints the reply, a new line and the HTTP status.
#   buivo_fetch_file <url> <file>  GETs the address into the file and prints the HTTP status. On a status other than 200 the file holds the reply.
#
# It uses the first HTTP client the machine has: curl, else wget, else Node.js (BuiSandbox's image has no curl on purpose, and has wget and Node.js). Each
# waits `http_file_seconds` at most, follows no redirect and sends no header of the environment. With none of them it returns 1 and prints nothing; a call
# that gets no answer prints an empty status. It never prints the address: it carries the order's credential.

http_file_seconds=120

http_file_wget_limit=''
command -v timeout >/dev/null && http_file_wget_limit="timeout $http_file_seconds"

# wget says the status only among the headers it prints (`--server-response`); `--content-on-error` keeps the body of a refusal, which says what to do.
http_file_status_of() {
  printf '%s\n' "$1" | sed -n 's/^ *HTTP\/[0-9.]* \([0-9][0-9][0-9]\).*$/\1/p' | tail -n 1
}

http_file_send_node='const fs=require("fs");const u=new URL(process.argv[1]);const m=require(u.protocol==="https:"?"https":"http");const b=fs.readFileSync(process.argv[2]);setTimeout(()=>process.exit(0),Number(process.argv[3])*1000).unref();const r=m.request(u,{method:"POST",headers:{"Content-Type":"application/octet-stream","Content-Length":b.length}},(s)=>{const c=[];s.on("data",(d)=>c.push(d));s.on("end",()=>process.stdout.write(Buffer.concat(c).toString()+"\n"+s.statusCode));});r.on("error",()=>process.exit(0));r.end(b);'
http_file_fetch_node='const fs=require("fs");const u=new URL(process.argv[1]);const m=require(u.protocol==="https:"?"https":"http");setTimeout(()=>process.exit(0),Number(process.argv[3])*1000).unref();m.get(u,(s)=>{const o=fs.createWriteStream(process.argv[2]);s.pipe(o);o.on("finish",()=>process.stdout.write(String(s.statusCode)));}).on("error",()=>process.exit(0));'

# Whether the machine has a client to move a file with: a script says "no client" only when this is false, never when a call got no answer.
buivo_has_file_client() {
  command -v curl >/dev/null || command -v wget >/dev/null || command -v node >/dev/null
}

buivo_send_file() {
  http_file_path=$1
  http_file_url=$2
  case $http_file_url in
    http:/* | https:/*) ;;
    *) return 1 ;;
  esac
  if command -v curl >/dev/null; then
    curl --silent --max-time "$http_file_seconds" -X POST -H "Content-Type: application/octet-stream" --data-binary "@$http_file_path" -w '\n%{http_code}' "$http_file_url"
  elif command -v wget >/dev/null; then
    http_file_reply=$(mktemp) || return 1
    http_file_headers=$($http_file_wget_limit wget --quiet --server-response --content-on-error --timeout="$http_file_seconds" --tries=1 --max-redirect=0 \
      --header="Content-Type: application/octet-stream" --post-file="$http_file_path" --output-document="$http_file_reply" "$http_file_url" 2>&1)
    cat "$http_file_reply"
    rm -f "$http_file_reply"
    printf '\n%s' "$(http_file_status_of "$http_file_headers")"
  elif command -v node >/dev/null; then
    node -e "$http_file_send_node" "$http_file_url" "$http_file_path" "$http_file_seconds"
  else
    return 1
  fi
}

buivo_fetch_file() {
  http_file_url=$1
  http_file_path=$2
  case $http_file_url in
    http:/* | https:/*) ;;
    *) return 1 ;;
  esac
  if command -v curl >/dev/null; then
    curl --silent --max-time "$http_file_seconds" -o "$http_file_path" -w '%{http_code}' "$http_file_url"
  elif command -v wget >/dev/null; then
    http_file_headers=$($http_file_wget_limit wget --quiet --server-response --content-on-error --timeout="$http_file_seconds" --tries=1 --max-redirect=0 \
      --output-document="$http_file_path" "$http_file_url" 2>&1)
    http_file_status_of "$http_file_headers"
  elif command -v node >/dev/null; then
    node -e "$http_file_fetch_node" "$http_file_url" "$http_file_path" "$http_file_seconds"
  else
    return 1
  fi
}
