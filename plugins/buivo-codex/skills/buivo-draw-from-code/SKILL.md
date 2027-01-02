---
name: buivo-draw-from-code
description: Ask Bui to draw a repository that already has code on the Buivo canvas and to write its LENS from that code. Use when Buivo says the repository has code and the canvas is empty (the readiness code code_not_drawn), when the person asks to draw, map or document what this codebase does in Buivo, or to redo one region of that drawing.
---

**In Codex.** If a Buivo tool is missing, or says the connection is not signed in, the person signs in: `codex mcp login buivo` in a terminal. Do not work around it.

Your session id is the environment variable `CODEX_SESSION_ID` (run `echo "$CODEX_SESSION_ID"` once and send the same value in every call). The hooks of this plugin, or a `.codex/hooks.json` written by the Buivo bridge, report your activity once the person trusted them (`/hooks`): a Workroom invitation at the start of the session says they run. Without one, call `report_activity` yourself when what you do changes (one short `summary`, never a secret or file contents), also where the text below says that Codex hooks report it.

**Where you run.** Tell Buivo where this session runs, with your first `report_activity` and again when it changes, as `environment`: names only, never a value or a secret. Run `env | cut -d= -f1 | grep -E '^(BUIVO_WORKSPACE|BUIVO_DESKTOP|CLAUDE_CODE_REMOTE|CLAUDE_CODE_REMOTE_SESSION_ID|CODESPACES|CODESPACE_NAME|SSH_CONNECTION|SSH_TTY)$'` (it prints only the names that are set) and `uname -s`, and send `environment: {"markers": [<the names it printed>], "os": "<uname -s in lowercase>"}`; add `"hostname": "<uname -n>"` only when it starts with `bsb-`, never the name of a personal computer. The team sees "reported by the agent": a hint that never decides what you may do; invent none.

**Which project.** Nothing in this client tells Buivo which repository you work in, so name the project yourself: read `.buivo/project` at the root of the repository (it holds a project id); when there is none, take `git remote get-url origin` as `owner/name`, without a user or password: Buivo matches it to the repository of a project you reach. Pass what you found as `project` (an id, or `owner/name`) in every call that takes one, from the first call: it replaces the rule further down that waits for `project_required`, because nothing here sends the repository. When Buivo answers that no project you reach has that repository, ask the person which project; never guess.

# Draw from the code

Bui reads the repository, draws its business logic on the canvas and writes the LENS. What it draws stays in pencil until a person confirms each section in Buivo. It never changes the code.

## 1. Ask first

Read `get_project_status` (or `get_notices`). When `readiness` has the code `code_not_drawn`, say its `sentence` in those words, ask "Shall I ask Bui to draw it from the code?" in the chat and wait for a yes, UNLESS this server's instructions say `request_draw_from_code` asks the person themselves in a form: then do not ask in the chat, the form is the question (never ask twice). Never call `request_draw_from_code` before the yes. Pass `project` (an id, or the `owner/name` of the repository) only when a tool answers `project_required`; the answer lists the projects, take the one whose `repository` is the one you work in.

## 2. Start it

Call `request_draw_from_code` with no arguments. It answers at once and the drawing goes on in the background.

What to draw is the person's choice, never yours: the views (one or more of business, architecture and technical, drawn in the order you list them) and the folders. When the answer says `awaitingScope` is true, a card in Buivo asks the person. Ask them in the chat too, in one short question: "Which views: business, architecture, technical, or several of them? The whole repository, or only some folders?" Then call `request_draw_from_code` again with `views` (a list, in the order to draw them), `paths` (leave it out for the whole repository) and `personSaid`, their answer in their own words, quoted. Never fill `personSaid` with your words, never choose views or folders for them, never guess: without `personSaid` the call is refused. When the project already kept a choice it is not asked again.

## 3. Follow it

Read `draw_from_code_status`. Look when you have something to tell the person or between other work, never in a tight loop. Its `phase`:

- indexing, awaiting scope, drawing, paused: say where it is (`modulesDone` of `modulesTotal`) and go on with what you were doing.
- awaiting person: the drawing and the LENS are written in pencil. A person confirms each section in Buivo. Say so and stop: it is not yours to confirm.
- incomplete, or cells not drawn or given up: say what the page lacks, never that the drawing is done, and go to section 4.
- done, stopped, failed: say which and what it drew. Do not start another draw unless the person says so.

If `request_draw_from_code` is refused because the project is in Canvas mode, tell the person to switch to Assisted in Project settings. Do not change the setting yourself.

## 4. Complete what is missing, or redo one region

When the person wants one part of that drawing redone, call `refine_drawing_region` with every drawn element that makes the region (`canvas_find` or `read_page` give their ids) and an instruction of a sentence or two. It starts a new run on the same page that redoes only that region, so it needs the earlier drawing to be over: while a drawing is running it is refused as one already running (wait for `draw_from_code_status` to leave `drawing`, then ask again), and a project that never drew from its code is refused as `nothing_drawn` (offer to ask Bui to draw it first). For anything new or a drawing of your own, use the draw-on-the-canvas skill.

When `draw_from_code_status` lists cells not drawn (`cells`, each with a `status`: drawn, not drawn, or gave up), offer `complete_drawing_from_code`: it tries again only those cells, each a way it has not tried before, and keeps what is drawn; for a cell Bui gave up, ask the person what that part does or which files to look at and pass their words as `feedback`, never your own. It needs the earlier drawing to be over; when it answers that nothing is missing or that the same words were already tried, there is nothing new to try: say that.
