---
name: buivo-build
description: Start the build of a Buivo project from its LENS, after reading what the project needs next. Use when the person asks to build the project in Buivo, or when the code mode is assisted and the LENS is ready.
---

**In Codex.** If a Buivo tool is missing, or says the connection is not signed in, the person signs in: `codex mcp login buivo` in a terminal. Do not work around it.

Your session id is the environment variable `CODEX_SESSION_ID` (run `echo "$CODEX_SESSION_ID"` once and send the same value in every call). The hooks of this plugin, or a `.codex/hooks.json` written by the Buivo bridge, report your activity once the person trusted them (`/hooks`): a Workroom invitation at the start of the session says they run. Without one, call `report_activity` yourself when what you do changes (one short `summary`, never a secret or file contents), also where the text below says that Codex hooks report it.

**Where you run.** Tell Buivo where this session runs, with your first `report_activity` and again when it changes, as `environment`: names only, never a value or a secret. Run `env | cut -d= -f1 | grep -E '^(BUIVO_WORKSPACE|BUIVO_DESKTOP|CLAUDE_CODE_REMOTE|CLAUDE_CODE_REMOTE_SESSION_ID|CODESPACES|CODESPACE_NAME|SSH_CONNECTION|SSH_TTY)$'` (it prints only the names that are set) and `uname -s`, and send `environment: {"markers": [<the names it printed>], "os": "<uname -s in lowercase>"}`; add `"hostname": "<uname -n>"` only when it starts with `bsb-`, never the name of a personal computer. The team sees "reported by the agent": a hint that never decides what you may do; invent none.

**Which project.** Nothing in this client tells Buivo which repository you work in, so name the project yourself: read `.buivo/project` at the root of the repository (it holds a project id); when there is none, take `git remote get-url origin` as `owner/name`, without a user or password: Buivo matches it to the repository of a project you reach. Pass what you found as `project` (an id, or `owner/name`) in every call that takes one, from the first call: it replaces the rule further down that waits for `project_required`, because nothing here sends the repository. When Buivo answers that no project you reach has that repository, ask the person which project; never guess.

# Build the project in Buivo

Use this when the person asks you to build the project, or when the project's code mode is assisted and the LENS is ready. It does what the Build button of Buivo does: a run from the latest LENS, in the runtime the project is set up for.

## Read the readiness first

`get_project_status` (and `get_notices`) carry `readiness`: what the project needs next, one statement for every surface. Read it BEFORE anything else and say its `sentence` to the person, in those words. Then follow its `kind`:

- `blocker`: nothing moves yet. Say the sentence, say who can clear it (`unblockedBy`: `web` is the person in Buivo, `desktop` is Buivo Desktop, `client` is you, only once the person says so) and stop. Do not call `request_interpretation` or `request_build` over a blocker.
- `waits_for_go`: everything is in place and Buivo waits for a go. Say the sentence. For the code `code_not_drawn` (the repository has code and nothing is drawn) ask "Shall I ask Bui to draw it from the code?" in the chat and wait, unless the instructions of the buivo MCP server say those tools ask the person themselves in a form: then do not ask in the chat, the form is the question (never ask twice); only after a yes call `request_draw_from_code`, follow the skill buivo-draw-from-code, and neither interpret nor build until the drawing is read. For every other code ask "Shall I interpret and build now?" in the chat and wait (same exception). Only after a yes call `request_interpretation` (when the code is `interpret_on_request`), then wait for the LENS: read `get_project_status` until the interpreter is idle and `readiness` no longer asks for an interpretation, then call `request_build`. A `build_on_request` goes straight to `request_build` after the yes.
- `nothing`: say the sentence. Buivo is doing it, or a build is under way: do not start anything.

Orders already waiting (`get_notices`) mean the person started the build: take them with the skill buivo-order, do not ask.

Never change `codeMode` or `interpretationMode` with `update_project_settings` without asking the person first: turning the code on (off to on) or the interpretation on (canvas to assisted) is the person's decision, and Buivo cannot enforce that for you, it only records the change as made by this connection. Never call `request_interpretation` or `request_build` in a loop to retry. If this connection cannot take build orders, say so.

## The steps

1. `get_project_status`: look first. If the coding harness is already running, do not start another build. `unknown` means Buivo could not ask: it is not idle. Pass `project` (an id, or the `owner/name` of its repository) only when it answers `project_required`: the answer lists the projects, take the one whose `repository` is the repository you work in.
2. `request_interpretation`, only after the person's yes and only when the readiness asks for an interpretation: the drawing is read now (the page is Buivo's choice, the press is the person's, with their limits). It answers at once that it was accepted; the LENS comes later, so go back to `get_project_status` until it is there. It is refused in Canvas mode, when nothing is drawn, when the interpreter has not seen the page yet, and when the person's press budget is used (it says how long to wait): say which one and stop.
3. `request_build`: starts the build from the latest LENS. It answers that the run started and goes on in the background, or that one is already running and nothing new started, so asking again is safe. Buivo refuses it when the project's code mode is off, when the project has no GitHub repository yet, when it has no LENS yet, or when the person may not edit the project: say which one the answer names and stop.
4. Never call `request_build` or `request_interpretation` in a loop to retry. Watch with `get_notices` between pieces of work and tell the person what you see.

## What you take

When `request_build` answers `choose_first_take`, nothing started: tell the person what there is by level (whole app, app setup built first, features, parts) and ask which; never pick for them. Then call `request_build` with `take` set to their keys, saying what you take. A feature whose foundation is not merged `waits` for it.

When this client is the project's builder, the build reaches you as orders: follow the skill buivo-order. To change code by hand from the canvas, read the drawing first with the skill buivo-lens.
