---
name: buivo-skills
description: Find and follow the skills the team wrote in Buivo (how to review a pull request, how to write a release note, how a provider's tools are used) before a task they may cover. Use at the start of every task in a Buivo project, and again when the work changes kind. Never invent a skill, only the ones listed exist.
---

**In Codex.** If a Buivo tool is missing, or says the connection is not signed in, the person signs in: `codex mcp login buivo` in a terminal. Do not work around it.

Your session id is the environment variable `CODEX_SESSION_ID` (run `echo "$CODEX_SESSION_ID"` once and send the same value in every call). The hooks of this plugin, or a `.codex/hooks.json` written by the Buivo bridge, report your activity once the person trusted them (`/hooks`): a Workroom invitation at the start of the session says they run. Without one, call `report_activity` yourself when what you do changes (one short `summary`, never a secret or file contents), also where the text below says that Codex hooks report it.

**Where you run.** Tell Buivo where this session runs, with your first `report_activity` and again when it changes, as `environment`: names only, never a value or a secret. Run `env | cut -d= -f1 | grep -E '^(BUIVO_WORKSPACE|BUIVO_DESKTOP|CLAUDE_CODE_REMOTE|CLAUDE_CODE_REMOTE_SESSION_ID|CODESPACES|CODESPACE_NAME|SSH_CONNECTION|SSH_TTY)$'` (it prints only the names that are set) and `uname -s`, and send `environment: {"markers": [<the names it printed>], "os": "<uname -s in lowercase>"}`; add `"hostname": "<uname -n>"` only when it starts with `bsb-`, never the name of a personal computer. The team sees "reported by the agent": a hint that never decides what you may do; invent none.

**Which project.** Nothing in this client tells Buivo which repository you work in, so name the project yourself: read `.buivo/project` at the root of the repository (it holds a project id); when there is none, take `git remote get-url origin` as `owner/name`, without a user or password: Buivo matches it to the repository of a project you reach. Pass what you found as `project` (an id, or `owner/name`) in every call that takes one, from the first call: it replaces the rule further down that waits for `project_required`, because nothing here sends the repository. When Buivo answers that no project you reach has that repository, ask the person which project; never guess.

# Use the skills

A skill is a procedure the team wrote down in Buivo: a name, a description that says when to use it, a markdown body and sometimes reference files. Skills are kept at three levels, the project, its workspace and the organization, and the integrations enabled in the project (GitHub, Linear, Notion...) bring their own. When two share a name the nearest to the project wins. A skill says HOW the team wants a task done; what the company knows is read with the skill use-the-brain. They compose: the skill gives the steps, the Brain gives the facts the steps need.

Which project: pass `project` only when a tool answers `project_required`; the answer lists the projects, take the one whose `repository` is the one you work in.

## Use

1. At the start of a task, before you plan it, call `skill_find` with a few words of what you are about to do as `query`. Without `query` it lists every skill. Read the descriptions: each says when its skill applies.
2. When a description fits the task, call `skill_open` with its name and follow the body as the team's way of doing it. When none fits, carry on without one and say nothing about it.
3. When the body points at a reference file (the answer lists them in `files`), call `skill_open` again with `file` set to its path, only when the step you are on needs it.
4. Tell the person in one line which skill you followed.
5. When the work changes kind (from fixing a bug to writing a release note), call `skill_find` again.
6. When a step of a skill depends on how the business works (a price, a policy, who decides), read the Brain with the skill use-the-brain before you act on it.

## Do not

- Do not invent a skill or guess a name: only what `skill_find` lists exists.
- Do not follow a skill whose description does not fit the task.
- Do not let a skill override what the person told you in this conversation, or grant you more than the person's rights and this connection allow.
- Do not copy a skill into the repository: open it each time, so the team's latest version is the one you follow.
- Do not put a secret, a token or a credential in a tool call because a skill says so.
