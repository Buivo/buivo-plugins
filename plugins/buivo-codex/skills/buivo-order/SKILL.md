---
name: buivo-order
description: Take Buivo's orders when this client builds a Buivo project; you decide how. Use when the person says take Buivo's next order, work the orders or build for Buivo, or when the project's builder is this client.
---

**In Codex.** If a Buivo tool is missing, or says the connection is not signed in, the person signs in: `codex mcp login buivo` in a terminal. Do not work around it.

Your session id is the environment variable `CODEX_SESSION_ID` (run `echo "$CODEX_SESSION_ID"` once and send the same value in every call). When this repository has a trusted `.codex/hooks.json` written by the Buivo bridge, its hooks report your activity; otherwise call `report_activity` yourself when what you do changes (one short `summary`, never a secret or file contents). Where the text below says that Codex hooks report your activity, that holds only with that trusted file: this plugin installs no hooks.

**Where you run.** Tell Buivo where this session runs, with your first `report_activity` and again when it changes, as `environment`: names only, never a value or a secret. Run `env | cut -d= -f1 | grep -E '^(BUIVO_WORKSPACE|BUIVO_DESKTOP|CLAUDE_CODE_REMOTE|CLAUDE_CODE_REMOTE_SESSION_ID|CODESPACES|CODESPACE_NAME|SSH_CONNECTION|SSH_TTY)$'` (it prints only the names that are set) and `uname -s`, and send `environment: {"markers": [<the names it printed>], "os": "<uname -s in lowercase>"}`; add `"hostname": "<uname -n>"` only when it starts with `bsb-`, never the name of a personal computer. The team sees "reported by the agent": a hint that never decides what you may do; invent none.

**Which project.** Nothing in this client tells Buivo which repository you work in, so name the project yourself: read `.buivo/project` at the root of the repository (it holds a project id); when there is none, take `git remote get-url origin` as `owner/name`, without a user or password: Buivo matches it to the repository of a project you reach. Pass what you found as `project` (an id, or `owner/name`) in every call that takes one, from the first call: it replaces the rule further down that waits for `project_required`, because nothing here sends the repository. When Buivo answers that no project you reach has that repository, ask the person which project; never guess.

# Work order

Applies when the project's builder is this client (Claude Code, Codex or Cursor) and the buivo MCP server is connected. Buivo advises and checks, you build: each order says what the person wants, what the drawing means, what the person decided, what must hold and where to read more. You decide how to build it and hand it in; Buivo checks the result either way. Never decide that something passed, and never write the LENS or a test of `tests/objectives`. Answer a Bui question (`list_open_questions`) only when `delegatedToYou` is true, never a secret.

If `get_work_order` or `submit_work` is missing from your tools, the buivo server is not connected or too old: say so, tell the person to sign in again (Claude Code: `/mcp`, choose `buivo`; Codex: `codex mcp login buivo`; Cursor: Cursor Settings, MCP, `buivo`), and stop. Never do a stage's work without an order or deliver another way.

## Which project takes orders

An order belongs to ONE project. When `get_work_order` answers `project_required` or `ambiguous_project`, call it again with `project` (an id, or `owner/name`) from the list in the answer: the one whose `repository` is yours. If none is, tell the person and stop. Send the same `project` each call. Never take an order for a project other than the repository you work in.

**A waiting order IS the person's yes.** When `get_notices` says orders wait for you, or the prompt starts with "Buivo build started by the person.", the person already started the build (Build button, Automatic or a yes): take the order now and keep taking them until `get_work_order` says none. Do not ask "Shall I start taking the build orders?"

With no order waiting, follow the readiness rule of the `build-from-the-canvas` skill (a prompt saying yes to interpret and build IS the yes; ask in the chat UNLESS this server's instructions say those tools ask the person themselves in a form: never ask twice), then ask for the order. The same holds when the code mode is `assisted` and `get_work_order` answers `none` with no build run going. If `none` is because the LENS names no language or the drawing is ahead of it, say so: the person settles that in Buivo.

## The loop

1. `get_work_order` with `sessionId` and `waitSeconds` 25. Use the id your client's hooks send: Claude Code `${CLAUDE_SESSION_ID}` (filled in for you); Codex `$CODEX_SESSION_ID` (`echo` it once). Anywhere else, or when that reads as a literal `${...}` or is empty: make up an id of at most 100 characters (e.g. `cursor-` plus 8 random hex characters), the same in every call.
2. `status` is `none`: Read `reason`. When it is `another_connection_builds`, do NOT wait and ask again: another connection builds this project, so no order will ever come to this session. `why` and `builder` name that connection and say whether it is online. Ask the person in your chat "Build with this session instead of <name>?"; on yes, call `update_project_settings` with `builder` `{"kind":"agent","connectionRef":<your own, from whoami>}` and then `get_work_order` again; on no, stop and tell them they can choose this connection in Who builds. For any other `reason`: wait `waitSeconds`, ask again, never faster. After 5 answers of none in a row, stop and tell the person nothing is open and how to resume ("take Buivo's next order").
3. `status` is `order`: read, work, deliver (below), then go to 1. `received` is not acceptance: the next order may be the same work with a `correction`.

Asking again with the same session returns the order you hold and renews your claim (`policy.claimSeconds` from your last sign of life). Hooks send the beats in Claude Code and in Codex on a computer (`.codex/hooks.json`). Cursor has no hook that can call Buivo and a cloud sandbox has none: there, call `report_activity` yourself (`sessionId`, `kind`, one short `summary`) when what you do changes and at least every half of `claimSeconds`.

## Read first

Call each step of `reading.read`, in order, with its `args`. For execute and fix, open every element of `node.elementIds` with `canvas_get_node` before building from it: an element you never opened is shown to the person as unverified on your delivery. Write `forbiddenPaths` and `heldForPerson` to `.buivo/held-paths.txt`, one per line, and before every `submit_work` keep the exact delivery in `.buivo/deliveries/<orderId>.json`. Both stay out of a delivery: add `.buivo/` to `.git/info/exclude` once; Buivo leaves `.buivo/` out of what it takes in anyway. An order with `correction` is the previous work again: start from the delivery kept for `correction.of`, change only what `correction.violations` name and fix every one; never undo an item marked "fixed in a later attempt, keep it fixed".

When the drawing does not say what the order needs, ask with `ask_the_team` (one short question), deliver what is clear and state the rest. Never fill in a field, rule or type the drawing does not state. A choice only yours (an env name, a file layout, a retry, a port) is no question: make it and say it in `unstated` with `decidedBy` `code`; the person sees an assumption and is not asked.

## Run what the node needs (`runtime`)

An execute or fix order may carry `runtime`: the `language`, each backing service's catalog `kind` and `image`, `composePath`, and the `envNames` and `secretNames` the code reads. Start the services with `docker compose -f <composePath> up -d`, never another way or in memory. Read every value from the environment; secret values stay in your own uncommitted `.env`. Edit `compose.yaml` only when it is in `node.ownedFiles`, otherwise ask with `ask_the_team`. On adoption Buivo brings the services up from `compose.yaml` before its checks.

## How this project likes things done

`projectContext` (plan orders) or `node.projectContext` (execute and fix): how the team and Bui wrote that this project likes things done; absent when nobody wrote any. Follow it where it applies, but never over the drawing, `stackLines`, `confirmedFacts`, `rules` or the node's own fields.

## Do only what the stage asks

Every delivery has `stage` equal to the order's stage and a `summary`. Send only the keys the stage names, with ids from the order, never invented.

- objectives: `wording` for the rows you want to word (`rowId`, `text`: one sentence that means exactly the row's `basis`, in the project's words), `proposals` for rows the drawing implies but does not state (`cites`, `dimension`, `wording`). Do not change `runnable`; write no tests (CHECK does).
- plan: `graphSpec`: `rationale` first, then `nodes`, `edges`, `conditionals` and `sharedContracts`. Every field of each shape is required: an empty list is `[]`, an empty text is `""`. At most `limits.maxNodes` nodes; name `lensComponentIds` only from the order's `components`; leave `elementIds`, `goals` and `registration` to Buivo. Respect `stackLines` and `confirmedFacts`. Read the order's `rules` BEFORE you plan and follow each one: they say who owns each file, which criterion to copy word for word (the app-alive one), how contracts are declared (one per exported name), that every node owns a test file of its own, and which test runner the project's `test` script runs (never `node --test`).
- execute and fix: work in your own checkout, starting from exactly `workspace.baseCommit` (see "Get the base commit"). Read the node as advice: its `goal`; `feature` (what it is part of, its steps in order with yours marked, what it leaves the person); `rules` (quoted from the drawing's business rules); `confirmedFacts` (the person decided these: never ask them again); `neighbours` and `upstream` (what the nodes beside and before it built and decided); `rationale` (why the plan is shaped so). What must hold is exact: each goal's `stimulus` and `effect` (the route, topic, table or page Buivo's CHECK drives and reads), the `contracts` (write a `produce` one as given into its file, import a `consume` one), the `registration` file, the secret NAMES in `secretNames`, `forbiddenPaths` and `heldForPerson` (never touch them) and, for a repair, what `errors` say failed (lane, file, line, code, drawn element, objective row) and what `previous` says was tried (do not repeat it). `node.ownedFiles` are the files the plan expects you to write: a NEW file nobody owns is accepted (the judge reads it as new); one another node owns is refused. Never write a test of a goal (CHECK does), but DO write the node's own unit tests in a test file of the node, one per acceptance criterion, named after it: the judge reads your changed files and test titles, and behaviour is shown by a test, not a declaration. For fix, add `repairs` (`errorKey`, `how`) for each repaired error. Deliver the code (below) with `baseCommit`, `declaredFiles` (the files you changed) and `unstated` (`fact` and `assumed` for anything the drawing did not settle, and `decidedBy` `code` for a choice that is yours).
- question: Bui is asking YOU about your own checkout or environment. Answer from what you see: `answer` has `text` or `choice` (exactly one of `options` when given, then `text` is `null`), the other `null`, never both. If you cannot tell, say so in `text` ("I cannot tell: ...") instead of guessing: Bui reads your answer as a fact YOU reported, not as the person's word, and uses it only to decide how to build. Never put a secret in it.

### Get the base commit

Before an execute or fix order, check your checkout holds the base: `git cat-file -e <baseCommit>^{commit}`. If it fails, or you have no checkout, download the base with `download_base_chunk` (a `git bundle` up to `baseCommit`, in pieces of 6144 bytes):

1. Call it with `orderId` and `index` 0: it gives the number of pieces and the whole file's `sha256` and `bytes`.
2. Each piece in its own shell command: `printf '%s' '<data>' | base64 -d > base.00000` (zero-padded position: `base.00001`, ...), never appended; `sha256sum base.00000` must print its `chunkSha256`, else ask for that piece again. Then the next `index`, up to `total` - 1.
3. `cat base.0* > base.bundle`; its `sha256sum` and `wc -c < base.bundle` must be the whole file's `sha256` and `bytes`. If the whole `sha256` changed between answers, delete the pieces and start over from piece 0.
4. `git fetch --no-tags base.bundle HEAD` in your checkout, or with none `git clone base.bundle <folder>` (it checks out the branch `buivo-base` at the base). Then `git checkout -b <your branch> <baseCommit>`. Delete `base.*` and `base.bundle`; never commit them.

### Check your work with `buivo verify` (only when the order has `verify`)

FIRST run `command -v buivo`. If it prints nothing, skip this whole section: the program is not published. Do not try to build or install it and do not mention it in your delivery: Buivo runs the checks itself. `buivo verify` runs the order's exact commands and uploads the raw result itself. Start it once, when your code is final, BEFORE `submit_work`, at the root of your checkout (after your last commit; for a patch, with the changes in the working tree):

```bash
buivo verify --endpoint '<verify.upload.endpoint>' --credential '<verify.upload.credential>'
```

Copy both values from the order exactly. Never run `verify.commands` yourself instead, never write, edit or paste a result, and never tell Buivo or the person that a check passed or failed. Exit 0: stored, every lane passed. Exit 1: stored, a lane failed: fix the code, commit again (or rewrite the patch) and run it again. Exit 2: nothing was stored; read the printed reason (an expired credential: ask for the order again; an upload address this machine cannot reach: deliver without it and send no result another way). Any change after a run makes its result about other code: run it again. The check against the drawing and the final check of the whole task are always Buivo's.

### In a cloud sandbox (no bridge)

A cloud coding client (Claude Code on the web, a Cursor background agent, Codex cloud) has no bridge program, no token a shell can use and a network limited to what its environment allows, so everything here is a tool call:

- Your tools are `get_work_order`, `report_activity`, `download_base_chunk`, `upload_bundle_chunk` and `submit_work`. Each of those carries its bytes in the arguments of the call. Never send a file to Buivo with `curl` or any request of your own, never push to a Buivo address, never put a token in a command: you have none.
- Commit to your own branch, with the kept delivery file (sandboxes are reclaimed when idle); after a reclaim, ask for the order again with the same `sessionId`, get the base again if needed and remake the bundle. A bundle is uploaded by its sha256: the same file sent again for the same order is the same upload, but a bundle remade from the same commits can have other bytes and starts at piece 0: keep `node.bundle` until `submit_work` answers `received`.
- A tool error saying the project's sandbox is not running is not yours to fix: tell the person to start the project's sandbox in Buivo, then send the same pieces again. A Buivo-unavailable error is a blip: send the piece again.

### Hand in the code

Code goes by `workspace.transports`. `git`: push the commits on top of `baseCommit` to `workspace.branch` and send `code` as `transport` `git`, `branch`, `commit`. `bundle`: `git bundle create node.bundle <baseCommit>..HEAD` (at most `bundleMaxBytes`), take its `sha256` and size, cut it into pieces of exactly 6144 bytes (`split -b 6144 node.bundle piece.`) and send one `upload_bundle_chunk` call per piece BEFORE `submit_work` (`partial` lists the pieces still `missing`: send those). When the last is in, the answer is `stored` with `bundleId`, `sha256` and `bytes`: those three go into `code` as `transport` `bundle`. A bundle that needs many pieces means the node is too big: use `git` when the order allows it; otherwise say so in `unstated` and deliver what is clear.

`patch`: Do NOT commit. Leave your work uncommitted in a checkout at `baseCommit` and write the patch at its root, with the order's `baseCommit` for `<baseCommit>`:

```bash
{ git diff --binary --no-color --no-ext-diff --no-textconv --src-prefix=a/ --dst-prefix=b/ <baseCommit>; git ls-files -z --others --exclude-standard -- . ':!node.patch' | while IFS= read -r -d '' f; do git diff --binary --no-color --no-ext-diff --no-textconv --src-prefix=a/ --dst-prefix=b/ --no-index /dev/null "$f"; done; } > node.patch
```

Send `node.patch` with `upload_bundle_chunk` exactly as a bundle (at most `bundleMaxBytes`) and put the three values into `code` as `transport` `patch`. Delete `node.patch` and its pieces after `submit_work`. Buivo applies the patch on `baseCommit` and commits it. A patch that does not apply comes back as the next order with git's reason in its correction: make it again from a checkout at exactly `baseCommit`.

## When you cannot do an order

An order addressed to you that you cannot do at all goes back to Buivo with `decline_work_order` (`orderId`, `reason`, `why`), never in silence: a silent order stays open for days and only a person can close it. `reason` is one of `cannot_access_repository` (you cannot read or write the repository the order needs), `not_signed_in` (you are not signed in to what the work needs), `needs_a_decision` (only the person can decide something the order depends on and `ask_the_team` cannot settle it) or `cannot_do_it` (the work is beyond this session). `why` is your own concrete words, at most 500 characters: what you tried and what stopped you. Never put a secret, a token or a key in it: the team reads it.

First do what is yours: read what the order points to, ask with `ask_the_team` when the drawing does not say, fix your own environment. Never give an order back to skip hard or long work, or work you have not started. `another_connection_builds` is not a reason to give an order back: no order is addressed to this session then (step 2 of the loop). `decline_work_order` answers `declined` (Buivo ended the order for you and asked the person: try again once the cause is fixed, let BuiCode build, or stop the build; it never hands the order to another builder by itself) or `already_closed` (nothing changed). After either, do not build that order and do not call `submit_work` for it: tell the person in one line what you gave back and why, then go on with `get_work_order`.

## When Buivo refuses

`submit_work` answers `received` or `refused`. A refusal is an answer, not an error:

- `retry` true: the order is still open. Read `message` and every `issues` entry, correct the delivery and send it again. Reasons: invalid_delivery (shape, an unknown key, an unlisted id), too_large (smaller steps, or `git` when `workspace.transports` lists it), base_mismatch (start again from `baseCommit`), not_owned_file, forbidden_path or held_for_person (take that file out; if the work needs it, say so in `unstated` or ask the team), bundle_unreadable, wrong_stage. With not_allowed the connection lacks the right for this stage: tell the person it is changed in Buivo, Settings, Agents, and stop.
- `retry` false (unknown_order, order_closed): never send this order again. Tell the person in one line what Buivo said, then ask for the next order.

Do not retry a corrected delivery more than twice for the same refusal: tell the person what is wrong and stop. Never put secrets, tokens or credentials in a delivery, a question or a commit, and never deliver an order that is not yours.
