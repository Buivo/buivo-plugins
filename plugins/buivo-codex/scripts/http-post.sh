# The plugin's one way to POST to Buivo, for the scripts that source it (`. "$here/http-post.sh"`): `buivo_post <url>` sends its stdin as JSON and prints the
# reply, a new line and the HTTP status. It is never run by itself and prints nothing of its own.
#
# It uses the first HTTP client the machine has: curl, else wget, else Node.js. BuiSandbox's image has no curl on purpose (the harness reads which tools a sandbox
# lacks) and has wget and Node.js, and a machine may have only one of them. Each one waits 2 seconds at most, sends the one header (`Content-Type: application/json`)
# and follows no redirect. With none of them there is no call and it returns 1; a call that gets no answer prints an empty status, which a caller reads as no answer.
# Only the address the caller gives is reached, and nothing of the environment is read or sent.

http_post_curl() {
  curl --silent --max-time 2 -X POST -H "Content-Type: application/json" -w '\n%{http_code}' --data-binary @- "$url"
}

# wget's whole wait is bounded by `timeout` where the machine has it (its own --timeout bounds each step: the name lookup, the connection, each read).
http_post_wget_limit=''
command -v timeout >/dev/null && http_post_wget_limit='timeout 2'
http_post_wget_call() {
  $http_post_wget_limit wget --quiet --server-response --timeout=2 --tries=1 --max-redirect=0 --header="Content-Type: application/json" --post-file="$1" --output-document="$2" "$url"
}

# wget posts a file and says the status only among the headers it prints (`--server-response`): the request and the reply go through a folder of this user, made for
# this call and removed after it.
http_post_wget() {
  http_post_work=$(mktemp -d) || return 1
  case $http_post_work in
    /*) ;;
    *) return 1 ;;
  esac
  cat >"$http_post_work/request"
  http_post_headers=$(http_post_wget_call "$http_post_work/request" "$http_post_work/reply" 2>&1)
  [ -f "$http_post_work/reply" ] && cat "$http_post_work/reply"
  rm -f "$http_post_work/request" "$http_post_work/reply"
  rmdir "$http_post_work"
  printf '\n%s' "$(printf '%s\n' "$http_post_headers" | sed -n 's/^ *HTTP\/[0-9.]* \([0-9][0-9][0-9]\).*$/\1/p' | tail -n 1)"
}

# The same call in Node.js: the address is its one argument, the request its stdin; the reply, a new line and the status on stdout, or nothing after 2 seconds or on an error.
http_post_node_program='const u=new URL(process.argv[1]);const m=require(u.protocol==="https:"?"https":"http");const c=[];process.stdin.on("data",(d)=>c.push(d));process.stdin.on("end",()=>{setTimeout(()=>process.exit(0),2000).unref();const r=m.request(u,{method:"POST",headers:{"Content-Type":"application/json"}},(s)=>{const b=[];s.on("data",(d)=>b.push(d));s.on("end",()=>process.stdout.write(Buffer.concat(b).toString()+"\n"+s.statusCode));});r.on("error",()=>process.exit(0));r.end(Buffer.concat(c));});'
http_post_node() {
  node -e "$http_post_node_program" "$url"
}

buivo_post() {
  url=$1
  case $url in
    http:/* | https:/*) ;;
    *) return 1 ;;
  esac
  if command -v curl >/dev/null; then
    http_post_curl
  elif command -v wget >/dev/null; then
    http_post_wget
  elif command -v node >/dev/null; then
    http_post_node
  else
    return 1
  fi
}
