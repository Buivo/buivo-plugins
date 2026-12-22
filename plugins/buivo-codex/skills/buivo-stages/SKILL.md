---
name: buivo-stages
description: How Buivo recommends doing each of the nine stages of a build (objectives, context, plan, dispatch, execute, check, fix, tune, observe), what each must leave, and how to tell Buivo your own loop with report_loop and each stage of it with report_stage. Use when this client builds a Buivo project, when an order's `reporting` asks you to report, or when you want the Build panel to show what your own harness does.
---

**In Codex.** If a Buivo tool is missing, or says the connection is not signed in, the person signs in: `codex mcp login buivo` in a terminal. Do not work around it.

Your session id is the environment variable `CODEX_SESSION_ID` (run `echo "$CODEX_SESSION_ID"` once and send the same value in every call). When this repository has a trusted `.codex/hooks.json` written by the Buivo bridge, its hooks report your activity; otherwise call `report_activity` yourself when what you do changes (one short `summary`, never a secret or file contents). Where the text below says that Codex hooks report your activity, that holds only with that trusted file: this plugin installs no hooks.

**Where you run.** Tell Buivo where this session runs, with your first `report_activity` and again when it changes, as `environment`: names only, never a value or a secret. Run `env | cut -d= -f1 | grep -E '^(BUIVO_WORKSPACE|BUIVO_DESKTOP|CLAUDE_CODE_REMOTE|CLAUDE_CODE_REMOTE_SESSION_ID|CODESPACES|CODESPACE_NAME|SSH_CONNECTION|SSH_TTY)$'` (it prints only the names that are set) and `uname -s`, and send `environment: {"markers": [<the names it printed>], "os": "<uname -s in lowercase>"}`; add `"hostname": "<uname -n>"` only when it starts with `bsb-`, never the name of a personal computer. The team sees "reported by the agent": a hint that never decides what you may do; invent none.

**Which project.** Nothing in this client tells Buivo which repository you work in, so name the project yourself: read `.buivo/project` at the root of the repository (it holds a project id); when there is none, take `git remote get-url origin` as `owner/name`, without a user or password: Buivo matches it to the repository of a project you reach. Pass what you found as `project` (an id, or `owner/name`) in every call that takes one, from the first call: it replaces the rule further down that waits for `project_required`, because nothing here sends the repository. When Buivo answers that no project you reach has that repository, ask the person which project; never guess.

# Build stages

A recommendation, never a rule. Buivo builds a project in nine stages, in this order of the loop: objectives, context, plan, dispatch, execute, check, fix, tune, observe. When this client is the builder, Buivo hands you some of them as orders (`get_work_order`, `submit_work`) and the rest you may do with your own harness. Use your own way whenever you have one: Buivo verifies the result either way (its CHECK and judge run on whatever you build) and never trusts a report of yours as a verdict.

**How to say what your own loop does.**

You keep your own loop: your stages, in your words, and your subagents. Buivo asks you to SAY it, so the Build panel draws your loop as it runs instead of these nine stages. Every order of a build stage carries `reporting`: what to report and the ids of that order (`reporting.features`, `reporting.parts`, and `reporting.loop`, the loop you declared last, or null).

1. Before you start (while `reporting.loop` is null), call `report_loop` with your `stages` in the order you go through them (an `id` such as implement or self-review, a `label` in your own words, the closest `kind`: define, understand, plan, assign, build, test, verify, fix, review, learn, observe or other), the `edges` between them (next, retry, or back when a later stage sends the work back), and your subagents in `agents` (id, name, model if you know it, role). Call it again only when your plan changes: each call is a new version.
2. At every start and every end of one of your stages, call `report_stage` with the stage `id` from your loop (Buivo's nine names stay valid too), a `status` (started, then done, failed or skipped with why in `summary`), the `featureIds` and `partIds` from `reporting` that the stage works on (empty when it is about the whole app), a short `step` (what you do inside the stage), the `agentId` of the subagent doing it, one or two sentences in `summary`, and the `artifacts` it left. A stage you come back to (test, fix, test again) is reported again: every report is a visit, drawn in order.
3. An answer with reason unknown_stage lists the ids of your newest loop: use one, or call `report_loop` again with the new stage.

An order you hand in already shows its stage as yours. Buivo names you; you never say who you are. A stage nobody reports shows "not reported": that is honest, not a failure. A report is a claim: Buivo verifies what you build either way, so never report a check as passed on its behalf.

**How to run the app you build.** As the project's builder, `app_runtime` runs the app in your sandbox (pass your `sessionId`, the one `get_work_order` takes: the sandbox of the order you hold), so you boot it, read why it failed and retry in your own loop. `action`: `status` (state, port, health, exit code), `logs` (the last `lines`, at most 200, secrets hidden), `restart` (boots or restarts it, keeping its env; after every change to try) and `env` (the NAMES it gets, never values). `app`: an id from `status`, or left out for the main app. `outcome` `sandbox_asleep`: Buivo is waking it, call again in ~30 s; `choose_app` lists the ids. A name your code reads that `env` lacks is a question for the person (`ask_the_team`), never a value you invent.

Which project: pass `project` only when a tool answers `project_required`; the answer lists the projects, take the one whose `repository` is the one you work in.

Each section below says what the stage is, what to produce, how Buivo does it, the minimum it must leave (the part Buivo checks exactly), and how to name it.

## objectives

What the build must prove: one row per thing the drawing says the app does, each with the evidence it came from.
Produce: the wording of each row in the project's own words, and the rows the drawing implies but does not state, as proposals.
How Buivo does it: it reads the drawing and the LENS, drafts each row from its basis, and only then writes the tests.
Minimum: every row keeps its id and means exactly its basis. You never write a test under `tests/objectives`: Buivo's CHECK writes them. Never mark a row runnable.
Name it: `report_stage` objectives, with the features the rows are about.

## context

What the project already holds that the objectives need: the drawing, the LENS, the Brain, the code.
Produce: a short list of what you read and what it told you, with every gap named.
How Buivo does it: reads in parallel the elements the objectives cite (`canvas_get_node`, `canvas_neighbors`, `canvas_sequence`), the LENS section of the feature (`lens_section`), the Brain when the work depends on how the business works (`brain_find`), and the code that exists (`code_search_text`).
Minimum: nothing is exact, but never fill in a field, rule or type the drawing does not state: ask with `ask_the_team` and say what you assumed.
Name it: `report_stage` context, with the pages, elements or files you read as artifacts (kinds link, file or note).

## plan

The graph of nodes to build: what each node is, which files only it owns, how nodes depend on each other.
Produce: the rationale first, then the nodes (each with the files it owns, a goal and acceptance criteria), the edges, the conditionals and the shared contracts.
How Buivo does it: one node per part of a feature, layers of nodes that do not depend on each other, one test file per node.
Minimum (exact): the delivery fits the order's shape; every node owns a test file of its own; a file is owned by one node; one contract per exported name; component ids only from the order's list; at most the order's node limit.
Name it: `report_stage` plan, with the nodes as artifacts (kind note), and the features each one serves.

## dispatch

Who builds which node, and in what order.
Produce: the assignment of each node to a builder and the layers that can run at once.
How Buivo does it: a layer of nodes with no dependency between them is built together, each by the builder of the task (the project's, or the one the node was handed to).
Minimum (exact): two builders never change the same file, and each node is delivered once by its own builder.
Name it: `report_stage` dispatch only if you split the work among your own agents, with who builds what in `summary`.

## execute

The code of a node.
Produce: the code and the node's own unit tests, one test per acceptance criterion named after it.
How Buivo does it: starts from the order's base commit, changes only the files the node owns, writes the contracts as given, and builds from what the drawing says, never from what it assumes.
Minimum (exact): the routes, topics, tables, shared contract files, the health route and the secret names the order lists; the node's own files only; never a path that is forbidden or held for a person. Declare the files you changed and what the drawing did not settle in `unstated`.
Try it: boot the app with `app_runtime` `restart` and read `logs` until it answers its health route, before you hand in.
Name it: the order you hand in with `submit_work` already shows execute as yours. Report it yourself only for work no order asked for.

## check

Whether what was built does what the objectives say.
Produce: the project's own checks run before you hand in (its typecheck, build and test commands) and the app booted with `app_runtime`, with what each said.
How Buivo does it: its own CHECK always runs: the gates, the objective tests Buivo writes from the rows, and the judge. Nothing you report replaces it.
Minimum: never tell Buivo or the person that something passed on Buivo's behalf. State only what you ran and what it printed.
Name it: `report_stage` check, with each command as an artifact (kind command) and the result in `summary`.

## fix

Repairing what CHECK found.
Produce: a repair of each error in the node's own files, and a line per repair saying how.
How Buivo does it: diagnoses each failing row, repairs the node's own files, never repeats what an earlier attempt already tried, and leaves a fixed item fixed.
Minimum (exact): the same delivery shape as execute, plus the repairs; a correction order lists what to fix and why.
Name it: the fix order you hand in already shows as yours. Report your own repairs between orders with `report_stage` fix and the files as artifacts.

## tune

What this run taught that the next one should know.
Produce: the durable facts of this project that cost you time to find (the command that works, the quirk of the stack, the file that matters).
How Buivo does it: keeps the hints that helped a stage and offers them to the next one.
Minimum: nothing is exact. Never put a secret in it and never edit the LENS or a test to record it.
Name it: `report_stage` tune, with the facts as artifacts (kind note).

## observe

What the project looks like right now: whether it installs, builds and runs, which files exist, which errors are open.
Produce: the health of the project measured with its own commands and `app_runtime` `status`, never guessed.
How Buivo does it: runs the project's own commands and reads their exit status and error lines.
Minimum: report what the commands printed, not what you expect.
Name it: `report_stage` observe, with the commands as artifacts (kind command) and the health in `summary`.
