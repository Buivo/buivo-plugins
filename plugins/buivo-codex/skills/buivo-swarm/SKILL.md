---
name: buivo-swarm
description: Draw one Buivo page with several cursors at once, each member in its own region with its own task, then merge. Use when the person asks for a swarm, helpers or parallel drawing, or when a drawing is large with parts that do not depend on each other and the person agreed to speed it up.
---

**In Codex.** If a Buivo tool is missing, or says the connection is not signed in, the person signs in: `codex mcp login buivo` in a terminal. Do not work around it.

Your session id is the environment variable `CODEX_SESSION_ID` (run `echo "$CODEX_SESSION_ID"` once and send the same value in every call). The hooks of this plugin, or a `.codex/hooks.json` written by the Buivo bridge, report your activity once the person trusted them (`/hooks`): a Workroom invitation at the start of the session says they run. Without one, call `report_activity` yourself when what you do changes (one short `summary`, never a secret or file contents), also where the text below says that Codex hooks report it.

**Where you run.** Tell Buivo where this session runs, with your first `report_activity` and again when it changes, as `environment`: names only, never a value or a secret. Run `env | cut -d= -f1 | grep -E '^(BUIVO_WORKSPACE|BUIVO_DESKTOP|CLAUDE_CODE_REMOTE|CLAUDE_CODE_REMOTE_SESSION_ID|CODESPACES|CODESPACE_NAME|SSH_CONNECTION|SSH_TTY)$'` (it prints only the names that are set) and `uname -s`, and send `environment: {"markers": [<the names it printed>], "os": "<uname -s in lowercase>"}`; add `"hostname": "<uname -n>"` only when it starts with `bsb-`, never the name of a personal computer. The team sees "reported by the agent": a hint that never decides what you may do; invent none.

**Which project.** Nothing in this client tells Buivo which repository you work in, so name the project yourself: read `.buivo/project` at the root of the repository (it holds a project id); when there is none, take `git remote get-url origin` as `owner/name`, without a user or password: Buivo matches it to the repository of a project you reach. Pass what you found as `project` (an id, or `owner/name`) in every call that takes one, from the first call: it replaces the rule further down that waits for `project_required`, because nothing here sends the repository. When Buivo answers that no project you reach has that repository, ask the person which project; never guess.

# Swarm

A swarm is you plus helper cursors, the members, drawing on ONE page at the same time. Every member has a number (you are 0), a task and a region of the page that Buivo cuts for it when the swarm starts. The person sees each member as a labelled cursor of your connection ("Claude 2") with its task in a chip, and a Swarm panel lists them with a stop control.

Pass `project` ONLY when a tool answers `project_required` or `ambiguous_project`. The answer lists the projects you reach; send the same `project` on every swarm call.

## When

- The person asks ("create a swarm", "draw it with 4 helpers"): start it.
- A drawing is large and its parts do not need each other (modules, views, flows): ask once, "Shall I draw this with N members at once?", and wait for the yes. Never start a swarm on your own, and never for a small drawing or parts that depend on each other's result: one cursor is better there.

## Split

1. Cut the work into one task per member, each one sentence that names what to draw ("The billing module: its components and the flow between them"). The count includes you (member 0). More than the project allows is refused with the ceiling in the answer: say it and lower the count.
2. Call `swarm_start` with `pageId` (from `list_pages`) and `members` (a `task` each, yours first). The answer gives the swarm id and, for each member, its `memberId`, task and `region` (`x`, `y`, `w`, `h`). Say to the person, one line per member, who draws what.

## Run

- Every member reads the page first (`page_geometry` with `member` set to its own number, so the free regions it is told are only the room inside its region; and `read_page`) and draws only with `canvas_draw` and `member` set to its own number (`memberId` in the answers). It draws inside its region and nowhere else, never uses another member's number, and puts its task in `why`.
- An arrow between two regions is not drawn by a member: write it in the `summary` of `swarm_finish`, and the merge draws it.
- A client that can start sub-agents gives each one a member number, the swarm id, its task, its region and these rules, and draws member 0 itself meanwhile. A client that cannot runs the members one after the other, calling `canvas_draw` with each `member` in turn, and says so to the person.
- To change what a member does, call `swarm_assign` with `swarmId`, its `memberId` and the new `task`. `swarm_status` (with `swarmId`) tells the state of each member: look when you have something to tell, never in a tight loop.
- A member that ends calls `swarm_finish` with `swarmId`, its `memberId`, a `summary` (one sentence of what it drew) and the `elementIds` it drew; when it could not do its task, `failed` true and the reason in `summary`. A failed member leaves its region as it is and the others carry on.

## Merge

When every member is done, failed or stopped, call `swarm_merge`: Buivo flies the members back to your cursor, draws the arrows between regions and writes the card that says what each member did. Tell the person the same in one line per member, and which one failed or was stopped. When the person says stop, call `swarm_stop` (with a `memberId` for one member, without for the whole swarm): what a stopped member drew stays. Merge with `force` only when the person asked you to.
