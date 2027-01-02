---
name: buivo-status
description: Say which Buivo project this session is connected to, what it may do and what changed. Use when the person asks about the Buivo connection, its rights or its status, or before work in a Buivo project starts.
---

**In Codex.** If a Buivo tool is missing, or says the connection is not signed in, the person signs in: `codex mcp login buivo` in a terminal. Do not work around it.

Your session id is the environment variable `CODEX_SESSION_ID` (run `echo "$CODEX_SESSION_ID"` once and send the same value in every call). The hooks of this plugin, or a `.codex/hooks.json` written by the Buivo bridge, report your activity once the person trusted them (`/hooks`): a Workroom invitation at the start of the session says they run. Without one, call `report_activity` yourself when what you do changes (one short `summary`, never a secret or file contents), also where the text below says that Codex hooks report it.

**Where you run.** Tell Buivo where this session runs, with your first `report_activity` and again when it changes, as `environment`: names only, never a value or a secret. Run `env | cut -d= -f1 | grep -E '^(BUIVO_WORKSPACE|BUIVO_DESKTOP|CLAUDE_CODE_REMOTE|CLAUDE_CODE_REMOTE_SESSION_ID|CODESPACES|CODESPACE_NAME|SSH_CONNECTION|SSH_TTY)$'` (it prints only the names that are set) and `uname -s`, and send `environment: {"markers": [<the names it printed>], "os": "<uname -s in lowercase>"}`; add `"hostname": "<uname -n>"` only when it starts with `bsb-`, never the name of a personal computer. The team sees "reported by the agent": a hint that never decides what you may do; invent none.

**Which project.** Nothing in this client tells Buivo which repository you work in, so name the project yourself: read `.buivo/project` at the root of the repository (it holds a project id); when there is none, take `git remote get-url origin` as `owner/name`, without a user or password: Buivo matches it to the repository of a project you reach. Pass what you found as `project` (an id, or `owner/name`) in every call that takes one, from the first call: it replaces the rule further down that waits for `project_required`, because nothing here sends the repository. When Buivo answers that no project you reach has that repository, ask the person which project; never guess.

# Buivo status

Say where this session stands with Buivo, in plain words. These reads change nothing.

1. `whoami`: which person you act for, which projects you reach, since you act as that person and reach every project they reach (`list_projects` has their names, workspaces and repositories, and searches the rest), the preset the person chose, whether you may edit what people drew, whether you may deploy to production, and when the connection ends.
2. `get_project_status`: whether the interpreter (the drawing to the LENS) and the coding harness (the LENS to code) are running, the newest deployments, how many drawn elements are in sync, and the `readiness` of the project. `unknown` means Buivo could not ask: never read it as idle. Pass `project` (an id, or the `owner/name` of its repository) only when it answers `project_required`: the answer lists the projects, take the one whose `repository` is the repository you work in.
3. `get_notices`: how many questions Bui has open and how many are for you, whether LENS is running or finished, how many orders wait for you, and the `readiness` of the project.

Tell the person, in this order:

0. The `sentence` of `readiness` (from `get_project_status` or `get_notices`), in those words: what the project needs next. Read it first.
1. Which project this session works in, and for whom you act.
2. The preset, and in one line what it lets you do.
3. Whether you may edit what people drew, and whether you may deploy to production (yes or no each).
4. When the connection ends and the person has to approve again.
5. What changed: questions for you, a LENS run, orders waiting.

If a tool fails because the connection is not signed in, say so and tell the person how to sign in (above). If it fails because the connection ended or was revoked, say that and point to Settings, Agents in Buivo to connect again. Do not call other tools to work around it.
