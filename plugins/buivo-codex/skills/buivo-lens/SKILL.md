---
name: buivo-lens
description: Build, implement, change or review code for a Buivo project by reading its canvas and LENS first. Use when the task is about a component, flow, rule or page that the team drew in Buivo, or whenever the buivo MCP server is connected and the work touches what the project describes.
---

**In Codex.** If a Buivo tool is missing, or says the connection is not signed in, the person signs in: `codex mcp login buivo` in a terminal. Do not work around it.

Your session id is the environment variable `CODEX_SESSION_ID` (run `echo "$CODEX_SESSION_ID"` once and send the same value in every call). The hooks of this plugin, or a `.codex/hooks.json` written by the Buivo bridge, report your activity once the person trusted them (`/hooks`): a Workroom invitation at the start of the session says they run. Without one, call `report_activity` yourself when what you do changes (one short `summary`, never a secret or file contents), also where the text below says that Codex hooks report it.

**Where you run.** Tell Buivo where this session runs, with your first `report_activity` and again when it changes, as `environment`: names only, never a value or a secret. Run `env | cut -d= -f1 | grep -E '^(BUIVO_WORKSPACE|BUIVO_DESKTOP|CLAUDE_CODE_REMOTE|CLAUDE_CODE_REMOTE_SESSION_ID|CODESPACES|CODESPACE_NAME|SSH_CONNECTION|SSH_TTY)$'` (it prints only the names that are set) and `uname -s`, and send `environment: {"markers": [<the names it printed>], "os": "<uname -s in lowercase>"}`; add `"hostname": "<uname -n>"` only when it starts with `bsb-`, never the name of a personal computer. The team sees "reported by the agent": a hint that never decides what you may do; invent none.

**Which project.** Nothing in this client tells Buivo which repository you work in, so name the project yourself: read `.buivo/project` at the root of the repository (it holds a project id); when there is none, take `git remote get-url origin` as `owner/name`, without a user or password: Buivo matches it to the repository of a project you reach. Pass what you found as `project` (an id, or `owner/name`) in every call that takes one, from the first call: it replaces the rule further down that waits for `project_required`, because nothing here sends the repository. When Buivo answers that no project you reach has that repository, ask the person which project; never guess.

# Build from the canvas

In a Buivo project the drawing is the source of truth: what the team drew, and the LENS read from it, say what to build. Read the canvas before you write; do not guess what a component is.

A live component on the canvas (React or HTML, placed with `canvas_draw`) is a proposal, not the product: real product code is built in the repository, from the drawing and the LENS.

The canvas and the LENS say what the person wants, what each part means and what must hold; how to build it is yours, and Buivo checks the result. The exact parts are the observable contract: routes, topics, tables, shared contract files, secret names and the health route the preview and the deploy need. For the rest, use your judgment and what the repository already does.

## First, every session

0. Read `readiness` (`get_notices`, `get_project_status`) BEFORE anything else and say its `sentence` to the person, in those words. It is what the project needs next: `blocker` means nothing moves yet (say who can clear it, `unblockedBy`, and stop), `waits_for_go` means Buivo waits for a go, `nothing` means Buivo is doing it. For `waits_for_go` ask "Shall I interpret and build now?" in the chat, UNLESS this server's instructions say `request_interpretation` and `request_build` ask the person themselves in a form: then the form is the question (never ask twice). Only after a yes (in the chat, or Accept in the form) call `request_interpretation`, then wait for the LENS (`get_project_status`), then `request_build`. When `request_build` answers `choose_first_take`, ask the person which to take by level, then call it with `take` set to their keys. Never call `update_project_settings` to change `codeMode` or `interpretationMode` without asking the person first: turning the code on or the interpretation from canvas to assisted is the person's decision, and Buivo records the change as made by this connection. Never loop a request, and if this connection cannot take build orders, say so. Orders already waiting (`get_notices`) mean the person started the build: take them, do not ask. Then read Bui's inbox as "Questions Bui asks" says.
1. `whoami`: which person you act for (you reach every project they reach), the first projects, the preset, what you may do, when the connection ends. Stay inside those rights.
2. `list_pages`: the pages, a page at a time (while `nextCursor` is not null, call again with it as `cursor`). With several pages, every read tool needs `page`. A page of kind `workroom` is a log of a coding session, not part of what the project means; it has no LENS: never ask for it and never build from it.
3. `canvas_overview` (per page): groups, entry points, hubs. It gives the ids to ask about.

Which project: pass `project` (an id, or the `owner/name` of its repository) ONLY when a tool answers `project_required` or `ambiguous_project`. The answer lists the projects: take the one whose `repository` you work in and send it in every later call. If none is, ask the person which; never guess.

If a tool says the connection is not signed in, ask the person to sign in to `buivo` (Claude Code: `/mcp`; Codex: `codex mcp login buivo` in a terminal; Grok Build: Customize, or `/mcps`, `buivo`). Do not work around it.

## Before you build a component

Before building something that depends on how the business works (pricing, customers, policies, a process), read the Brain: follow the skill use-the-brain.

- `canvas_find`: from the person's words to element ids. Every other canvas tool starts from an id.
- `canvas_get_node`: the six dimensions of one element and who stated each claim. Behavioral holds the rules its arrows state; contextual holds its notes.
- `canvas_neighbors`, `canvas_members_of` (a group or a `unit:<id>`), `canvas_path`: what connects to it, what a group or unit holds, how two elements relate.
- `canvas_sequence`: the business flow it belongs to, in order.
- `lens_section`: the typed LENS part, for exact fields and types.
- `canvas_source_of`: who stated a claim. No actor means the source is unknown; never assume it was the person.
- `canvas_changes`: what changed in the drawing. When the answer says the earlier version is not known, nothing can be said; empty lists are not "no change".
- `code_find_symbol`, `code_find_references`, `code_get_type`, `code_search_text`, `code_get_file_outline`: read the repository's code, not the LENS (`lens_section` reads the LENS). Only file outlines are exact; when `status` is approximate or unavailable, do not conclude something is absent.

A dimension the drawing does not carry comes back empty: a gap, not permission to invent.

## When something is unclear

Call `ask_the_team` with one short, concrete question and keep working on what is clear. Check `get_answer` later; never wait on it or answer for the team. Build the unclear part only after the answer, or say plainly that it is open.

## Questions Bui asks

At the start of every session read Bui's inbox: `get_notices` and `list_open_questions`. Tell the person in one line how many unresolved questions are open, then deal with each:

- Ask the person in the chat when the answer is a decision only a person can make, or when the project does not settle it. When a person must decide, tell the person in the terminal.
- Answer it yourself with `answer_question` ONLY when `delegatedToYou` is true, and only from what the LENS, the canvas and the code state. Never invent an answer, never answer a secret. Say which option you chose and why.
- When the person tells you in the chat to answer them yourself ("answer them yourself", "responde tú"), call `take_questions` once (`questionIds` for some, none for all), say which it took and which it left, with the reason it gives, and answer the ones it took as above. Call it ONLY after the person said so in the chat, never silently or on your own; Buivo records that you took them on the person's word. A person can also press "Let Claude answer" in Buivo, which makes a question `delegatedToYou` too.

`get_notices` and the "Buivo notices:" line say when a question appears later.

## Drawing

When the person asks you to sketch, annotate or take back something, use `canvas_draw`: shapes, arrows, text, notes, comments, remove. A shape, arrow or text needs a `why`: what was asked, decided or done. What you draw is a proposal that waits for a person to keep it; say so. Never call a drawing confirmed: a verdict is the person's. Remove only what you drew unless `whoami` says you may edit what people drew. If a draw fails, read the page before you retry: a second call can draw twice.

## Do not

- In Claude Code and in Codex on a computer, do not call `report_activity`: their hooks report what you do (only the kind of step). Without hooks (Grok Build without the plugin, a cloud sandbox), call `report_activity` yourself (see `work-order`) with one short `summary`, never a secret, command output or file contents.
- Do not put secrets, tokens or credentials in a question, a drawing, a note or a comment.
- Do not deploy or touch production unless `whoami` says you may and the person asked for it.
