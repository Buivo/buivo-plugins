---
name: buivo-brain
description: Read the Buivo Brain, the knowledge the company drew and attached (pricing, customers, policies, decisions, processes, who is responsible for what), before work that depends on how the business works. Use when a task depends on how the company works, or when the person asks "what do we know about" something. When the Brain is silent, wrong or stale it flags the gap and never edits the Brain from the code.
---

**In Codex.** If a Buivo tool is missing, or says the connection is not signed in, the person signs in: `codex mcp login buivo` in a terminal. Do not work around it.

Your session id is the environment variable `CODEX_SESSION_ID` (run `echo "$CODEX_SESSION_ID"` once and send the same value in every call). The hooks of this plugin, or a `.codex/hooks.json` written by the Buivo bridge, report your activity once the person trusted them (`/hooks`): a Workroom invitation at the start of the session says they run. Without one, call `report_activity` yourself when what you do changes (one short `summary`, never a secret or file contents), also where the text below says that Codex hooks report it.

**Where you run.** Tell Buivo where this session runs, with your first `report_activity` and again when it changes, as `environment`: names only, never a value or a secret. Run `env | cut -d= -f1 | grep -E '^(BUIVO_WORKSPACE|BUIVO_DESKTOP|CLAUDE_CODE_REMOTE|CLAUDE_CODE_REMOTE_SESSION_ID|CODESPACES|CODESPACE_NAME|SSH_CONNECTION|SSH_TTY)$'` (it prints only the names that are set) and `uname -s`, and send `environment: {"markers": [<the names it printed>], "os": "<uname -s in lowercase>"}`; add `"hostname": "<uname -n>"` only when it starts with `bsb-`, never the name of a personal computer. The team sees "reported by the agent": a hint that never decides what you may do; invent none.

**Which project.** Nothing in this client tells Buivo which repository you work in, so name the project yourself: read `.buivo/project` at the root of the repository (it holds a project id); when there is none, take `git remote get-url origin` as `owner/name`, without a user or password: Buivo matches it to the repository of a project you reach. Pass what you found as `project` (an id, or `owner/name`) in every call that takes one, from the first call: it replaces the rule further down that waits for `project_required`, because nothing here sends the repository. When Buivo answers that no project you reach has that repository, ask the person which project; never guess.

# Use the Brain

The Brain is the knowledge the team drew in Buivo: concepts, how they relate, the documents attached, and claims about them with evidence (document, place) and dates. It has three levels: the project, its workspace and the organization. Read it as context before you act. It is not the drawing of this project's software: that is the canvas, read with the skill build-from-the-canvas.

Which project: pass `project` only when a tool answers `project_required`; the answer lists the projects, take the one whose `repository` is the one you work in.

## Read

1. `brain_overview`: the Brains you reach by level, with the knowledges, counts and open questions. A page listed as not interpreted holds nothing to read yet.
2. `brain_find` with the person's words (narrow with `level`): concepts, claims, passages of the attached documents and the documents the team wrote in Buivo (a PRD, an ADR), best hit first.
3. `brain_open` on the best hit: its relations and the claims that hold now, each with its evidence. For a question about a past date pass as_of (a date such as 2026-03-01): you get the claims that held then. A written document is opened with `kind` document: it lists its headings as paths.
4. `brain_source` on the document a claim cites, at the place its evidence names (pages, characters or seconds), before you rely on the claim. A written document is read as markdown by `heading` (`Goals > Metrics`).
5. `brain_dimension` to browse by one of geometric, semantic, relational, temporal, behavioral or contextual: "all the policies", "what changed this year".
6. Answer with the knowledge, the claim and its anchor (document and place), so the person can check it.

## When the Brain does not answer

The Brain is silent, the code contradicts it, or a claim is stale: call `brain_flag_gap` with `kind` `missing`, `wrong` or `stale` and a short `note` (add `concept` or `page` when you know it). Flag what you verified, once per gap, and tell the person you flagged it. A curator asks the owner; they or Bui draw the correction. Never edit the Brain to make it match the code.

## Create or draw on a Brain page

1. `list_pages`: each page says its `level`, `canEdit` and `kind` (`brain` or `custom` for the Brain; `workroom` is a log of a coding session, not part of what the project means, so never knowledge). Check `canEdit` first.
2. A new page: `create_canvas` with `kind` `brain`, a `level` (`project`, `workspace` or `organization`) and a `name`. The person must be allowed to create at that level; the error names the level refused.
3. Draw on a page you can edit with `canvas_draw` or the `buiquill_*` tools, as the skill buivo-draw or the command draw says. What you draw is a proposal that waits for a person to keep it.
4. A level where `canEdit` is false is read-only: do not draw there, flag with `brain_flag_gap`.

## Do not

- Do not answer from memory when the Brain has the answer.
- Do not treat a claim whose invalid_at date is in the past as current.
- Do not copy the Brain's documents into the repository: read them with `brain_source`.
- Do not put a secret, a token or a credential in a drawing, a note or a flag.
