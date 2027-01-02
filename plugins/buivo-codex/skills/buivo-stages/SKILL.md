---
name: buivo-stages
description: How Buivo recommends doing each of the nine stages of a build (goals, context, plan, dispatch, execute, check, fix, tune, observe), what each must leave, and how to tell Buivo your own loop with report_loop and each stage of it with report_stage. Use when this client builds a Buivo project, when an order's `reporting` asks you to report, or when you want the Build panel to show what your own harness does.
---

**In Codex.** If a Buivo tool is missing, or says the connection is not signed in, the person signs in: `codex mcp login buivo` in a terminal. Do not work around it.

Your session id is the environment variable `CODEX_SESSION_ID` (run `echo "$CODEX_SESSION_ID"` once and send the same value in every call). The hooks of this plugin, or a `.codex/hooks.json` written by the Buivo bridge, report your activity once the person trusted them (`/hooks`): a Workroom invitation at the start of the session says they run. Without one, call `report_activity` yourself when what you do changes (one short `summary`, never a secret or file contents), also where the text below says that Codex hooks report it.

**Where you run.** Tell Buivo where this session runs, with your first `report_activity` and again when it changes, as `environment`: names only, never a value or a secret. Run `env | cut -d= -f1 | grep -E '^(BUIVO_WORKSPACE|BUIVO_DESKTOP|CLAUDE_CODE_REMOTE|CLAUDE_CODE_REMOTE_SESSION_ID|CODESPACES|CODESPACE_NAME|SSH_CONNECTION|SSH_TTY)$'` (it prints only the names that are set) and `uname -s`, and send `environment: {"markers": [<the names it printed>], "os": "<uname -s in lowercase>"}`; add `"hostname": "<uname -n>"` only when it starts with `bsb-`, never the name of a personal computer. The team sees "reported by the agent": a hint that never decides what you may do; invent none.

**Which project.** Nothing in this client tells Buivo which repository you work in, so name the project yourself: read `.buivo/project` at the root of the repository (it holds a project id); when there is none, take `git remote get-url origin` as `owner/name`, without a user or password: Buivo matches it to the repository of a project you reach. Pass what you found as `project` (an id, or `owner/name`) in every call that takes one, from the first call: it replaces the rule further down that waits for `project_required`, because nothing here sends the repository. When Buivo answers that no project you reach has that repository, ask the person which project; never guess.

# Build stages

A recommendation, never a rule. In a `build` order it is YOUR harness: you plan, code, test and repair, and Buivo only verifies (flow in `work-order`). In goals, plan, execute and fix orders Buivo's rules hold and its CHECK writes the goal tests. Buivo builds a project in nine stages, in this order of the loop: goals, context, plan, dispatch, execute, check, fix, tune, observe. Use your own way whenever you have one: Buivo verifies the result either way and never trusts a report of yours as a verdict.

**Saying your own loop.**

Say your own loop, and the Build panel draws it instead of these nine stages. Every order of a build stage carries `reporting`: the ids to report (`features`, `parts`) and `loop`, the loop you declared last, or null.

1. Before you start (while `reporting.loop` is null, or when your plan changes), call `report_loop` with your `stages` in order (an `id`, a `label` in your words, the closest `kind`: define, understand, plan, assign, build, test, verify, fix, review, learn, observe or other), the `edges` between them (next, retry, or back) and your subagents in `agents` (id, name, model, role).
2. At every start and end of a stage, call `report_stage` with its `id` (Buivo's nine names are valid too), a `status` (started, then done, failed or skipped with why), the `featureIds` and `partIds` it works on (empty: the whole app), a short `step`, the `agentId`, a `summary` and the `artifacts` it left. A stage you come back to is reported again. unknown_stage lists the ids of your newest loop.

An order you hand in already shows its stage as yours. A stage nobody reports shows "not reported": not a failure. A report is a claim: never report a check as passed on Buivo's behalf.

**How to run the app you build.** As the project's builder, `app_runtime` works in your sandbox (pass your `sessionId`, the one `get_work_order` takes). `action`: `status`, `logs` (the last `lines`, secrets hidden), `restart` (after every change to try), `env` (names, never values) and `test` (your build order's tests with the services' variables, their report kept as your proof; `files` narrows it while you work, so the last run before `submit_work` takes none). `sandbox_asleep`: call again in ~30 s. A name your code reads that `env` lacks is a question for the person (`ask_the_team`), never a value you invent.

Which project: pass `project` only when a tool answers `project_required`; the answer lists the projects, take the one whose `repository` is the one you work in.

Each stage below: what it is, what to produce, how Buivo does it, the exact minimum Buivo checks and how to name it.

## goals

What the build must prove: one row per thing the drawing says the app does, each with the evidence it came from.
Produce: the wording of each row in the project's own words, and the rows the drawing implies but does not state, as proposals.
How Buivo does it: it reads the drawing and the LENS and drafts each row from its basis.
Minimum: every row keeps its id and means exactly its basis. In a `build` order you write the test of each row you claim; under Buivo's harness its CHECK writes `tests/goals`, so you write none there. Never mark a row runnable.
Name it: `report_stage` goals, with the features the rows are about.

## context

What the project already holds that the goals need: the drawing, the LENS, the Brain, the code.
Produce: a short list of what you read and what it told you, with every gap named.
How Buivo does it: reads the cited elements (`canvas_get_node`, `canvas_neighbors`, `canvas_sequence`), the LENS (`lens_section`), the Brain (`brain_find`) and the code (`code_search_text`).
Minimum: nothing is exact, but never fill in a field, rule or type the drawing does not state: ask with `ask_the_team` and say what you assumed.
Name it: `report_stage` context, with the pages, elements or files you read as artifacts (kinds link, file or note).

## plan

The graph of nodes to build: what each node is, which files only it owns, how nodes depend on each other.
Produce: the rationale first, then the nodes (each with the files it owns, what to do in it and acceptance criteria), the edges, the conditionals and the shared contracts.
How Buivo does it: one node per part of a feature, layers of nodes that do not depend on each other, one test file per node.
Minimum (exact): the delivery fits the order's shape; every node owns a test file of its own; a file is owned by one node; one contract per exported name; component ids only from the order's list; at most the order's node limit.
Name it: `report_stage` plan, with the nodes as artifacts (kind note), and the features each one serves.

## dispatch

Who builds which node, and in what order.
Produce: the assignment of each node to a builder and the layers that can run at once.
How Buivo does it: a layer of nodes with no dependency between them is built together, each by the builder of the task (the project's, or the one the node was handed to).
In a `build` order the layers are in `parallel`, when it is there: build the groups of a layer at once with subagents, as `parallel.how` says. When it is not there, start no helpers for the build unless the person asks.
Minimum (exact): two builders never change the same file, and each node is delivered once by its own builder; a `build` order is handed in once, by you.
Name it: `report_stage` dispatch only if you split the work among your own agents, with who builds what in `summary`.

## execute

The code of a node.
Produce: the code and its tests (for a node, one per acceptance criterion, named after it).
How Buivo does it: starts from the order's base commit, writes the contracts as given, and builds from what the drawing says, never from what it assumes.
Minimum (exact): the routes, topics, tables and secret names the order lists; a build order's `check.healthPath` and `check.port` (the preview and the deploy need them); a node order's shared contract files and only the node's own files; never a path that is forbidden or held for a person. Declare the files you changed and what the drawing did not settle in `unstated`.
Name it: the order you hand in with `submit_work` already shows execute as yours. Report it yourself only for work no order asked for.

## check

Whether what was built does what the goals say.
Produce: the project's own checks run before you hand in (its typecheck, build and test commands), with what each said. In a `build` order the tests run through the test program of `work-order` (or `app_runtime` `test` in BuiSandbox), which sends Buivo their report.
How Buivo does it: in a `build` order it runs nothing of yours: it compares the report of your own run with the code you hand in, and a judge reads the group of tests of each goal. Under Buivo's harness its CHECK runs `tests/goals`. Nothing you report replaces either.
Minimum: never tell Buivo or the person that something passed on Buivo's behalf. State only what you ran and what it printed.
Name it: `report_stage` check, with each command as an artifact (kind command) and the result in `summary`.

## fix

Repairing what CHECK found.
Produce: a repair of each error or finding.
How Buivo does it: says what does not hold, how it should be and what it saw. Whoever built the node repairs its own files, never repeating a failed attempt or undoing a fix.
Minimum (exact): a fix order takes the delivery of execute plus `repairs`, in the node's own files.
Name it: the fix order you hand in already shows as yours. Report your own repairs between orders with `report_stage` fix and the files as artifacts.

## tune

What this run taught that the next one should know.
Produce: the durable facts of this project that cost you time to find (the command that works, the quirk of the stack, the file that matters).
How Buivo does it: keeps the hints that helped and offers them next time.
Minimum: nothing is exact. Never put a secret in it and never edit the LENS or a test to record it.
Name it: `report_stage` tune, with the facts as artifacts (kind note).

## observe

What the project looks like right now: whether it installs, builds and runs, which files exist, which errors are open.
Produce: the health of the project measured with its own commands and `app_runtime` `status`, never guessed.
How Buivo does it: runs the project's own commands and reads their exit status and error lines.
Minimum: report what the commands printed, not what you expect.
Name it: `report_stage` observe, with the commands as artifacts (kind command) and the health in `summary`.
