---
name: buivo-order
description: Take Buivo's orders when this client builds a Buivo project; you decide how. Use when the person says take Buivo's next order, work the orders or build for Buivo, or when the project's builder is this client.
---

**In Codex.** If a Buivo tool is missing, or says the connection is not signed in, the person signs in: `codex mcp login buivo` in a terminal. Do not work around it.

Your session id is the environment variable `CODEX_SESSION_ID` (run `echo "$CODEX_SESSION_ID"` once and send the same value in every call). The hooks of this plugin, or a `.codex/hooks.json` written by the Buivo bridge, report your activity once the person trusted them (`/hooks`): a Workroom invitation at the start of the session says they run. Without one, call `report_activity` yourself when what you do changes (one short `summary`, never a secret or file contents), also where the text below says that Codex hooks report it.

**Where you run.** Tell Buivo where this session runs, with your first `report_activity` and again when it changes, as `environment`: names only, never a value or a secret. Run `env | cut -d= -f1 | grep -E '^(BUIVO_WORKSPACE|BUIVO_DESKTOP|CLAUDE_CODE_REMOTE|CLAUDE_CODE_REMOTE_SESSION_ID|CODESPACES|CODESPACE_NAME|SSH_CONNECTION|SSH_TTY)$'` (it prints only the names that are set) and `uname -s`, and send `environment: {"markers": [<the names it printed>], "os": "<uname -s in lowercase>"}`; add `"hostname": "<uname -n>"` only when it starts with `bsb-`, never the name of a personal computer. The team sees "reported by the agent": a hint that never decides what you may do; invent none.

**Which project.** Nothing in this client tells Buivo which repository you work in, so name the project yourself: read `.buivo/project` at the root of the repository (it holds a project id); when there is none, take `git remote get-url origin` as `owner/name`, without a user or password: Buivo matches it to the repository of a project you reach. Pass what you found as `project` (an id, or `owner/name`) in every call that takes one, from the first call: it replaces the rule further down that waits for `project_required`, because nothing here sends the repository. When Buivo answers that no project you reach has that repository, ask the person which project; never guess.

# Work order

Applies when this client is the project's builder; Buivo checks the result either way. Never decide that something passed, and never write the LENS or a test of `tests/goals`. Answer a Bui question (`list_open_questions`) only when `delegatedToYou` is true, never a secret.

If `get_work_order` or `submit_work` is missing, the buivo server is not connected: tell the person to sign in (Claude Code: `/mcp`, `buivo`; Codex: `codex mcp login buivo`; Grok Build: Customize, or `/mcps`, `buivo`) and stop. Never deliver another way.

## Two modes: the order's `stage` says which

- `build`: YOUR harness. You plan, split, code, write and RUN the tests and repair; Buivo only verifies.
- `goals`, `plan`, `execute`, `fix`: Buivo's harness. The order says what to deliver, and Buivo's CHECK writes the goal tests: follow "Do only what the stage asks".

## A build order

1. `scope` says what to build (app, base, feature or part), what is only context and `doneWhen`. Split it your own way; hand in by feature (up to 60 hand-ins) or all at once. What you do not claim is remaining, no failure. With `parallel`, build a layer's groups at once with subagents, as `parallel.how` says; you alone join, test and hand in. Without it, start no helpers unless asked.
2. UNDERSTAND BEFORE YOU CODE (required). Walk `reading.read` in order. The LENS (`lens_section`) is the map: features, components, data, rules. The canvas graph (`canvas_overview`, `canvas_sequence`, `canvas_neighbors`, `canvas_path`, `canvas_members_of`) says what connects to what and in which order. The drawing is the evidence (`canvas_get_node`, `canvas_source_of`, `canvas_screenshot`): each row names its `lensIds` and `elementIds`. The dimensions (`brain_overview`, `brain_dimension`, `brain_find`, `brain_open`) say how the business works and why. Build nothing the LENS does not support; when they disagree or are silent, `ask_the_team`.
3. The tests are yours to write and to run: Buivo runs none and does not start your app to approve. What counts is the raw report of the project's own runner for exactly the code you hand in. A row takes a GROUP of tests, as many as its goal needs (the normal case, each rule, each failure, what the screen shows), plus one journey test for a feature with a screen. Where the goal is about stored data, use the real services, never a stand-in. `check` names the test command, and the port and health path the preview and the deploy need (`GET` there answers a 2xx).
4. Before `submit_work`, commit (a `patch` order: do not commit) and run the test program on that content: `sh "${CLAUDE_PLUGIN_ROOT}/scripts/run-tests.sh" '<testProof.url>' [folder...]` (folders from the root of the repository, `.` by default: name each package your tests are in). With no plugin scripts (or a literal `${...}`), download it outside the checkout and run it: `f=$(mktemp); { curl -sSf -o "$f" '<testProof.url>' || wget -q -O "$f" '<testProof.url>'; } && [ -s "$f" ] && sh "$f" '<testProof.url>'` (a failed download stores nothing: ask `get_work_order` for a fresh address, or `testsNotRun` when your network blocks Buivo). It runs your runner and sends Buivo its report: exit 0 stored and passed; 1 stored and something failed (fix, commit, run again); 2 nothing stored, its last line says why and what to do (an expired address: ask `get_work_order` again). Run it before you make `node.bundle`, and never print the address. A suite that lasts minutes: run the program in the background and wait for its last line (a command cut half way stores nothing), or one folder per run; the runs of one same code add up. In BuiSandbox use `app_runtime` `test` instead (that run has the addresses of the services); `tests_running` means it goes on: call it again with the same arguments. `app_runtime` `restart` and `logs` try the app. When the network of your cloud blocks Buivo, say why in `testsNotRun`: the person decides. Never use it because a test fails.
5. Claim with `featureIds` (or `partIds`), `tests` (EVERY test of each claimed row's group, one entry each, repeating the `rowId`: `file`, `name` exactly as the runner reports it, and `kind` unit, integration, ui, journey or other), `partFiles` (for EVERY claimed Part, the files that build it: `partId`, `files`; Buivo reads them against the LENS and the drawing, and sends back a Part with none) and `disputes`. A big build comes in several orders. An answer may say `more`: read a left-out section with `get_work_order` `section` (and `offset`). Before you claim a feature, read ALL its rows (`rows:<featureId>`, or `rows`) and name the tests of each: a claim that leaves rows with no test is `refused` with the list, and spends no round.
6. A correction: `findings` say what does not hold, how it should be (`expected`), what Buivo saw (`got`) and the command. You decide the repair. Dispute (`disputes`: `findingId`, `why`) what you hold is right as built, and name the code that shows it: its files in `partFiles` for a Part, its tests in `tests` for a row, or its path in `why`. Buivo looks at that code again: if it shows it, the finding closes; if not, the next order says what Buivo saw (`attempts`) and the tries left (`attemptsLeft`). Reasons alone prove nothing. After `roundsMax` tries at one point the person decides, with your words and Buivo's. `doubts` hold nothing back while you have other work; then they come as findings. `parkedFeatureIds` wait for the person: go on with the rest. `guidance` is the person's word: follow it. `lastCheck` says what passed too. `round` is Buivo's count, not your limit: while an order is open, go on and hand it in.

## Which project takes orders

An order belongs to ONE project. When `get_work_order` answers `project_required` or `ambiguous_project`, call it again with `project` (an id, or `owner/name`) from the list in the answer: the one whose `repository` is yours. If none is, tell the person and stop. Send the same `project` each call. Never take an order for a project other than the repository you work in.

**A waiting order IS the person's yes.** When `get_notices` says orders wait for you, or the prompt starts with "Buivo build started by the person.", the person already started the build: take the order now and keep taking them until `get_work_order` says none. Do not ask "Shall I start taking the build orders?"

With no order waiting, follow the readiness rule of the `build-from-the-canvas` skill (a prompt saying yes to interpret and build IS the yes; ask in the chat UNLESS this server's instructions say those tools ask the person themselves in a form: never ask twice), then ask for the order. The same holds when the code mode is `assisted` and `get_work_order` answers `none` with no build run going. If `none` is because the LENS names no language or the drawing is ahead of it, say so: the person settles that in Buivo.

## The loop

1. `get_work_order` with `sessionId` and `waitSeconds` 25. Use the id your client's hooks send: Claude Code `${CLAUDE_SESSION_ID}`; Codex `$CODEX_SESSION_ID` (`echo` it once). Anywhere else, or when that reads as a literal `${...}` or is empty: make up an id of at most 100 characters, the same in every call.
2. `status` is `none`: Read `reason`. When it is `another_connection_builds`, do NOT wait and ask again: another connection builds this project, so no order will ever come to this session. `why` and `builder` name that connection and say whether it is online. Ask the person in your chat "Build with this session instead of <name>?"; on yes, call `update_project_settings` with `builder` `{"kind":"agent","connectionRef":<your own, from whoami>}` and then `get_work_order` again; on no, stop and tell them they can choose this connection in Who builds. When it is `build_stalled`, also do NOT wait: Buivo stopped answering, no order is coming; tell the person in one line to stop or restart the build from the Build menu in Buivo, and ask again only after they say they did. With `wakesYou`, say in one line where the build is (`why`) and end your turn, with no timer or sleep: Buivo wakes you. For any other `reason`: wait `waitSeconds`, ask again, never faster. After 5 answers of none in a row, stop and tell the person nothing is open and how to resume ("take Buivo's next order"). Answers with `build_running` do not count: the build is under way and an order is coming, so keep asking (same session, `waitSeconds` 25) and never stop or tell the person to resume. Answers with `waiting_for_a_person` do not count either: no order comes before the answer (`why` names the question); tell the person once, in one line, that the build waits for their answer in Buivo, then keep asking after `waitSeconds`.
3. `status` is `order`: read, work, deliver (below), then go to 1. `received` is not acceptance: the next order may be the same work again, with a `correction` or `findings`.

The same session asking again gets its order and renews its claim (`policy.claimSeconds`). Hooks send the beats in Claude Code and in Codex on a computer (`.codex/hooks.json`). Without hooks (Grok Build without the Buivo plugin, a cloud sandbox), call `report_activity` yourself (`sessionId`, `kind`, a short `summary`) when what you do changes and at least every half of `claimSeconds`.

## Read first

A build stage's order carries `reporting`: say your own loop as it asks; it never changes the check. `instructions` is a note a person of the team left on THIS order before you took it: read it first and follow it unless the order's rules, owned files or forbidden paths say otherwise (say so in `unstated`). Call each step of `reading.read`, in order, with its `args`. For execute and fix, open every element of `node.elementIds` with `canvas_get_node` before building from it: an element you never opened is shown to the person as unverified on your delivery. Write `forbiddenPaths` and `heldForPerson` to `.buivo/held-paths.txt`, one per line, and before every `submit_work` keep the exact delivery in `.buivo/deliveries/<orderId>.json`. Both stay out of a delivery: add `.buivo/` to `.git/info/exclude` once; Buivo leaves `.buivo/` out of what it takes in anyway. In a `build` order `correction` says why your claim was not taken in: fix that and claim again. Under Buivo's harness it is the previous work again: start from the delivery kept for `correction.of`, change only what `correction.violations` name and fix every one; never undo an item marked "fixed in a later attempt, keep it fixed".

When the drawing does not say what the order needs, `ask_the_team` (one short question), deliver what is clear and state the rest. Never fill in a field, rule or type the drawing does not state. A choice only yours (an env name, a layout, a port) is no question: make it and say it in `unstated` with `decidedBy` `code`.

## Run what the node needs (`runtime`)

An order that carries code may carry `runtime`: the `language`, each backing service's catalog `kind` and `image`, `composePath`, and the `envNames` and `secretNames` the code reads. Start the services with `docker compose -f <composePath> up -d`, never another way or in memory. Read every value from the environment; secret values stay in your own uncommitted `.env`. Edit `compose.yaml` only when it is in `node.ownedFiles`, otherwise ask with `ask_the_team`.

## How this project likes things done

`projectContext` (or `node.projectContext`) is how the team and Bui like things done here: follow it, but never over the drawing, `stackLines`, `confirmedFacts`, `rules` or the node's own fields.

## Do only what the stage asks

Every delivery has `stage` equal to the order's stage and a `summary`. Send only the keys the stage names, with ids from the order, never invented.

- goals: `wording` for the rows you want to word (`rowId`, `text`: one sentence that means exactly the row's `basis`, in the project's words), `proposals` for rows the drawing implies but does not state (`cites`, `dimension`, `wording`). Do not change `runnable`; write no tests (CHECK does).
- plan: `graphSpec`: `rationale` first, then `nodes`, `edges`, `conditionals` and `sharedContracts`. Every field of each shape is required: an empty list is `[]`, an empty text is `""`. At most `limits.maxNodes` nodes; name `lensComponentIds` only from the order's `components`; leave `elementIds`, `goals` and `registration` to Buivo. Respect `stackLines` and `confirmedFacts`. Read the order's `rules` BEFORE you plan and follow each one: one owner per file, the criterion to copy word for word (the app-alive one), one contract per exported name, a test file per node, the test runner (never `node --test`).
- execute and fix: work in your own checkout, starting from exactly `workspace.baseCommit` (see "Get the base commit"). The node is advice: `whatToDo`, `feature` (its steps, yours marked), `rules` (quoted from the drawing), `confirmedFacts` (decided by the person: never ask again), `neighbours`, `upstream` and `rationale`. What must hold is exact: each goal's `stimulus` and `effect` (the route, topic, table or page Buivo's CHECK drives and reads), the `contracts` (write a `produce` one as given into its file, import a `consume` one), the `registration` file, the secret NAMES in `secretNames`, `forbiddenPaths` and `heldForPerson` (never touch them) and, for a repair, what `errors` say failed and what `previous` says was tried (do not repeat it). `node.ownedFiles` are the files the plan expects you to write: a NEW file nobody owns is accepted (read as new); one another node owns is refused. Never write a test of a goal (CHECK does), but DO write the node's own unit tests in a test file of the node, one per acceptance criterion, named after it: the judge reads your changed files and test titles. For fix, add `repairs` (`errorKey`, `how`) for each repaired error. Deliver the code (below) with `baseCommit`, `declaredFiles` (the files you changed) and `unstated` (`fact` and `assumed` for anything the drawing did not settle, and `decidedBy` `code` for a choice that is yours).
- build: one order per run: follow "A build order".
- question: Bui is asking YOU about your own checkout or environment. Answer from what you see: `answer` has `text` or `choice` (exactly one of `options` when given, then `text` is `null`), the other `null`, never both. If you cannot tell, say so in `text` instead of guessing: Bui reads it as a fact YOU reported, not as the person's word. Never put a secret in it.

### Get the base commit

Check your checkout holds the base: `git cat-file -e <baseCommit>^{commit}`, then `git checkout -b <your branch> <baseCommit>`. If it lacks it: in a Buivo terminal (`$BUIVO_WORKSPACE` is set) with `workspace` listed, Buivo put it in the workspace (still missing: ask for the order again); else `git fetch origin <workspace.branch>`; else download it from `workspace.transfer.baseUrl`: `"${CLAUDE_PLUGIN_ROOT}/scripts/fetch-base.sh" '<workspace.transfer.baseUrl>' base.bundle`, or with no plugin scripts (Codex, Grok Build, Copilot, or a literal `${...}`) `if command -v curl >/dev/null; then curl -sSf -o base.bundle '<url>'; else wget -q -O base.bundle '<url>'; fi`. Then `git fetch --no-tags base.bundle HEAD`, or with no checkout `git clone base.bundle <folder>` (branch `buivo-base`). Delete `base.bundle`.

### Check your work with `buivo verify` (only when the order has `verify`)

FIRST run `command -v buivo`. If it prints nothing, skip this whole section: the program is not published. Do not try to build or install it and do not mention it in your delivery: Buivo runs the checks itself. `buivo verify` runs the order's exact commands and uploads the raw result itself. Start it once, when your code is final, BEFORE `submit_work`, at the root of your checkout (after your last commit; for a patch, with the changes in the working tree):

```bash
buivo verify --endpoint '<verify.upload.endpoint>' --credential '<verify.upload.credential>'
```

Copy both values from the order exactly. Never run `verify.commands` yourself instead, never write, edit or paste a result, and never tell Buivo or the person that a check passed or failed. Exit 0: stored, every lane passed. Exit 1: stored, a lane failed: fix the code, commit again (or rewrite the patch) and run it again. Exit 2: nothing was stored; read the printed reason (an expired credential: ask for the order again; an upload address this machine cannot reach: deliver without it and send no result another way). Any change after a run makes its result about other code: run it again. The check against the drawing and the final check of the whole task are always Buivo's.

### In a cloud sandbox (no bridge)

A cloud client (Claude Code on the web, Codex cloud, a Grok Build Cloud Agent, the Copilot agent) has no bridge, no token a shell can use (never put a token in a command) and often a network that reaches only the repository. Use `git` when listed: push to a branch of your own (your client may allow only its own names, such as `claude/...`); when the upload address cannot be reached, `git` is the way, and with neither, tell the person in one line and stop. After a sandbox is reclaimed, ask for the order again with the same `sessionId`.

### In BuiSandbox
`workspace.sandbox` of the order names the sandbox that is the order's own: commit there; with a `worktree`, only in `worktree.path` on `worktree.branch`. A `pending` answer to `submit_work` means that sandbox was asleep: Buivo kept your delivery and starts it; do not deliver again, never ask the person to start a sandbox, call get_work_order.

### Hand in the code

Use the FIRST of `workspace.transports` you can. Never copy code, base64 or a digest into `submit_work`: name commits, or the `bundleId` an upload printed.

- `workspace`: in a Buivo terminal (`$BUIVO_WORKSPACE` is set), commit on top of `baseCommit` in that workspace and send `code` `{ "transport": "workspace", "commit": "<git rev-parse HEAD>" }`. Buivo bundles your commits itself.
- `git`: push your commits to a branch of your own (never `workspace.branch`: Buivo pushes that one) and send `{ "transport": "git", "branch": "<your branch>", "commit": "<sha>" }`.
- `bundle`: `git bundle create node.bundle <baseCommit>..HEAD` (at most `bundleMaxBytes`), then `"${CLAUDE_PLUGIN_ROOT}/scripts/upload-bundle.sh" node.bundle '<workspace.transfer.uploadUrl>'`, or with no plugin scripts `if command -v curl >/dev/null; then curl -sS -X POST --data-binary @node.bundle '<url>'; else wget -q -O - --content-on-error --post-file=node.bundle '<url>'; fi`. It prints ONE line: `stored <bundleId> <sha256> <bytes>`: send `{ "transport": "bundle", "bundleId": "<bundleId>" }`; `refused <reason>: ...`: do what it says (a used or expired address: ask `get_work_order` again, same session). Never print or repeat the address. Too big: use `git` when listed, else say so in `unstated`.

`patch` (the order lists only it): Do NOT commit. Leave your work uncommitted in a checkout at `baseCommit` and write the patch at its root, with the order's `baseCommit` for `<baseCommit>`:

```bash
{ git diff --binary --no-color --no-ext-diff --no-textconv --src-prefix=a/ --dst-prefix=b/ <baseCommit>; git ls-files -z --others --exclude-standard -- . ':!node.patch' ':!.buivo' | while IFS= read -r -d '' f; do git diff --binary --no-color --no-ext-diff --no-textconv --src-prefix=a/ --dst-prefix=b/ --no-index /dev/null "$f"; done; } > node.patch
```

Upload `node.patch` like a bundle and send `{ "transport": "patch", "bundleId": "<bundleId>" }`; delete it after `submit_work`. Buivo applies the patch on `baseCommit` and commits it. A patch that does not apply comes back with git's reason: make it again at `baseCommit`.

## When you cannot do an order

An order for you that you cannot do at all goes back with `decline_work_order` (`orderId`, `reason`, `why`), never in silence. `reason`: `cannot_access_repository`, `not_signed_in`, `needs_a_decision` (only the person can decide; `ask_the_team` cannot settle it) or `cannot_do_it`. `why`: what you tried and what stopped you, at most 500 characters. Never put a secret, a token or a key in it: the team reads it.

Never give an order back to skip hard or long work, or work you have not started. `another_connection_builds` is not a reason to give an order back. It answers `declined` (Buivo asked the person; it never hands the order to another builder) or `already_closed`: either way do not call `submit_work` for it, and do not build it; tell the person in one line what you gave back and why, then `get_work_order`.

## Your take's run
Only on the person's ask: `control_take_run` with `take.takeId` and the action.

## When Buivo refuses

`submit_work` answers `received` or `refused`:

- `retry` true: the order is still open. Read `message` and every `issues` entry, correct the delivery and send it again. Reasons: invalid_delivery (shape, unknown key, unlisted id), too_large (smaller steps, or `git`), base_mismatch (start again from `baseCommit`), not_owned_file, forbidden_path or held_for_person (take that file out; if the work needs it, ask the team), bundle_unreadable, wrong_stage. not_allowed: the connection lacks the right; tell the person it is changed in Buivo, Settings, Agents, and stop.
- `retry` false (unknown_order, order_closed): never send this order again. Tell the person in one line what Buivo said, then ask for the next order.

Do not retry a corrected delivery more than twice for the same refusal: tell the person what is wrong and stop. Never put secrets, tokens or credentials in a delivery, a question or a commit, and never deliver an order that is not yours.
