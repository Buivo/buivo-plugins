# Changelog

What changed in the Buivo plugins for Claude Code, Grok Build (Cursor until 0.7.9) and Codex, newest first. All three plugins share one version number and move together. The version is `version` in each plugin's manifest; each release also has a git tag `vX.Y.Z` and a GitHub release with the notes below.

## 0.7.24 (2027-01-01)

- **Grok Build:** the plugin installs in its terminal (`grok plugin marketplace add Buivo/buivo-plugins`, `grok plugin install buivo --trust`, `grok mcp login buivo`), and a session you open in the Workroom shows there live: what you ask, what Grok Build says between its tools, its commands with their output, the files it changes, its subagents and its answer. What you write for it on the page reaches it when its turn ends. You are asked whether to open the session after its first step. Grok Build runs the hooks only in a folder you trust. Of a session you did not open in the Workroom, only the name of a tool and the path of a file go.
- **Grok Build:** it says which version of the plugin it runs, so Buivo can tell you when a newer one is out and how to update it.
- **Codex:** its skills say that the plugin's hooks report what it does once you trusted them. They said that the plugin had no hooks.

## 0.7.23 (2027-01-01)

- **Codex:** a session you open in the Workroom now shows there live: what you ask, what Codex says between its tools, its commands with their output, the files it changes, its subagents and its answer. What you write for it on the page reaches Codex when its turn ends. Once, after installing or updating, type `/hooks` in Codex and trust the ones of `buivo`: Codex runs no hook of a plugin before that. Of a session you did not open in the Workroom, only the name of a tool and the path of a file go.
- **Claude Code:** the text that opens a session says that what you write beside its cards reaches Claude when its turn ends. Only the terminal on the board needs Buivo Desktop.

## 0.7.22 (2027-01-01)

- **Claude Code:** a session you opened in the Workroom now shows there what Claude says between its tools, not only its last answer, and when it waits for your permission to run something. The texts are kept on your computer while Claude writes and go with the next hook, so they cost no call of their own and do not slow the terminal. Of a session you did not open in the Workroom nothing is kept and nothing is sent.

## 0.7.21 (2027-01-01)

- **Claude Code and Codex:** when you open a session in the Workroom from a folder whose repository is in none of your projects, or in several, you are asked which project it goes to, and then whether to remember it for the folder. Only a folder with no repository was asked before; the others were told that the session could not open. When the repository is of exactly one project, the session opens there and your agent says which project it is and why.

## 0.7.20 (2027-01-01)

- **Claude Code:** in a session you did not open in the Workroom, what you write to Claude no longer goes to Buivo once Buivo said the session is not open there: only that there was a prompt. The last answer of a turn still goes, because it may be the answer to a message of your team.
- **Claude Code:** less is uploaded in every session. A long file or output is cut on your computer to what Buivo reads of it, a read or a search is told once instead of twice, and a task of the plan goes with its title alone.

## 0.7.19 (2027-01-01)

- **Claude Code and Codex:** the question "Open this session in the Workroom?" is asked in a folder tied to a project (`.buivo/project`) too. It was left out there because such a session once opened by itself; no session does any more, so in those folders you were never asked and nothing showed. Your yes still opens that one session, and "Not in this project" still stops the question in the folder.

## 0.7.18 (2027-01-01)

- **Claude Code:** a session you did not open in the Workroom no longer sends what its tools were given and what they answered. Buivo only used the tool's name and the file's path there and dropped the rest, but every terminal uploaded all of it, and kept it to send again when the network was slow. Now only the name, the path and the folder go. From the moment you open the session in the Workroom, its tools show there whole, as before.

## 0.7.17 (2027-01-01)

- **Claude Code:** on a slow network, what a session kept to send later now gets through. The hooks that wait go in one call of up to 1.5 MB with two seconds to arrive; when they did not, the same call was made again and again for half an hour, each one could hold Claude up for two seconds, and the session stood still in the Workroom. Now a call that runs out of time is followed by one of half the size, and a single hook too big to ever arrive is dropped alone.

## 0.7.16 (2026-12-29)

- **All three:** what an app must do is called goals everywhere. The first stage of a build is `goals` (it was `objectives`), its tests are in `tests/goals` (they were in `tests/objectives`), and an order says `purpose` for what the app or a feature is for and `whatToDo` for the work of a node. Your tools take the new names from Buivo by themselves; a delivery that still names the old stage is sent back with the right one, and its order stays open.
- **Claude Code, Grok Build and Codex:** while a build has no order for the agent yet, the answer says where it is: the step as the Build panel names it, for how long, and what comes next. When Buivo wakes the session by itself (Claude Code, once its waiter was heard), the agent says that in one line and ends its turn instead of asking again or running a timer. Every other session keeps asking, as before.
- **Claude Code:** in a BuiSandbox, a conversation that is already open in another terminal (`/resume`, `--resume`, `--continue`) says so at once and does nothing there: your message and its tools are refused, it takes no order, and closing it no longer ends the one at work. It works again as soon as the other one is closed.
- **All three:** a build order says what can be built at the same time. When two or more features do not depend on each other and share no part, the order lists them in layers and says how your agent does it with its own subagents, at most four at once: one helper for each feature, one writer for each file, and the agent that holds the order joins the work, runs the tests once and hands it in once. When nothing can go together the order says nothing, and the agent starts no helpers on its own.

## 0.7.15 (2026-12-28)

- **All three:** the drawings of one request are one story. The agent puts them in the order they are read and joins them with a few arrows that say how; a drawing that has nothing to do with the others stands apart, and the agent says so. What a good drawing is, with what passes and what fails, is the topic `standard` of `canvas_draw_guide`.
- **All three:** the screens of an app asked for in HTML, React or clickable are one component for each screen, beside the drawing of it, instead of one component with all of them.
- **All three:** an arrow finds a way round what stands between its ends, and the points of a line, a shape or an arrow can be edited (`via`, `movePoints`, `points`). A drawing is checked for arrows that go through something.
- **All three:** an explanation waits for the person. It is a card under the agent's name that goes to each part and waits for Next, as Bui's does.

## 0.7.14 (2026-12-26)

- **All three:** starting an app is drawn first. When a person starts or describes an app, or nothing is drawn yet, the agent draws its business logic, user flow, data and architecture (or the drawings they named) instead of asking "HTML or React?". The stack they name is what the product will be built with, not a request for a component. Asked in the same message for its screens in HTML, React or clickable, the agent does both: the drawings, then one component with those screens. A component asked for by name on an empty canvas comes after its drawing, beside it.
- **All three:** a component always stands on the drawings it shows. The agent reads them first (`read_page`) and names them in `madeFrom`; Buivo ties each one to the component with an arrow, and refuses a component made from no drawing or from one that was not read.

## 0.7.13 (2026-12-25)

- **Claude Code and Codex:** a client Buivo opens for a build no longer asks whether to open the session in the Workroom. The question waited in a terminal nobody was looking at, and the build waited with it. A client you open yourself asks as before.

## 0.7.12 (2026-12-23)

- **All three:** the draw skill names the place of a key for a component as it is called now: Account, Component API keys (it was Keys for components).

## 0.7.11 (2026-12-23)

- **All three:** the order skill says again never to take an order for a project other than the repository you work in. The sentence was lost in 0.7.10.

## 0.7.10 (2026-12-23)

- **Grok Build:** the plugin for Cursor is now the plugin for Grok Build, the name Cursor took on 2026-11-30. Nothing to do: it is the same plugin, at the same address, and it keeps your connection.
- **All three:** the draw skill says where to look before drawing, and to look no further: whether the thing is already drawn (then the agent completes, edits or extends that drawing instead of making a second one), and what it depends on (a screen, a flow or a data model of an app that has code is drawn from the files that decide it, with its own layout, words and routes). A drawing that did not land whole is completed with the missing pieces before anything else.
- **All three:** the answer of a draw names a drawing of the same name the page already had (`like`), with its slab and element ids, and the pieces of a plan that are not on the page (`missing`).
- **All three:** the order skill says to read every objective of a feature before claiming it (a big order is served short, and `more` names the rest), and that the count of rounds is Buivo's: the agent goes on while an order is open instead of stopping to ask. A claim that leaves objectives with no test is sent back at once with the list, and spends no round.

## 0.7.9 (2026-12-22)

- **All three:** your agent runs its own tests. A build order carries `testProof.url`: after committing, the agent runs `run-tests.sh` (in the plugin, or downloaded from that address), which sends Buivo the report of your project's own test runner with the git tree that ran. In BuiSandbox it uses `app_runtime` `test`. Buivo compares the report with the code handed in; it no longer runs the tests or starts the app to approve a claim.
- **All three:** an objective takes as many tests as it needs (the normal case, each rule, each failure, what the screen shows), plus one journey test for a feature with a screen.

## 0.7.8 (2026-12-22)

- **All three:** the skills say the two ways of building. With a `build` order it is your own harness (you plan, code, test and repair; Buivo only verifies) and the agent reads the LENS, the canvas graph, the drawing and the dimensions before it writes code. With the other orders Buivo's rules hold.
- **All three:** `app_runtime` can run the order's test command in the sandbox, with the services' variables, before the work is handed in.

## 0.7.7 (2026-12-22)

- **Claude Code:** a session is online in Buivo as soon as it is open, and wakes for a build order before anybody types in it. The idle waiter of 0.7.5 is now armed when a session starts, resumes or is cleared too, not only when a turn ends, and it waits for up to eight hours (it was one). In a folder with no Buivo project and no repository, or when you are not signed in, it asks once and ends. Needs Claude Code 2.1.345 or newer, as before.
- **Claude Code:** a slow or busy Buivo no longer loses part of a turn in the Workroom. A hook that got no answer used to be dropped, and the session said nothing for two minutes; it is now kept on your disk (only your user can read it, for 30 minutes at most, removed at the end of the session) and sent again, in order and once, by the next hook or by the idle waiter. A connection that is removed still goes quiet at once, and what was kept is deleted unsent. One huge tool output no longer silences the session either: only that one is dropped.
- **Cursor and Codex:** no change; the three plugins share one version.

## 0.7.6 (2026-12-21)

- **Claude Code, Cursor and Codex:** each session says which BuiSandbox it runs in (from `BUIVO_SANDBOX_SLOT`, which every BuiSandbox now sets: Claude Code in its environment report, Cursor and Codex in the `X-Buivo-Sandbox-Slot` header of their MCP files), so Buivo hands a session the orders of the take that builds in that sandbox, and checks the delivery there. An order says which sandbox is its own (`workspace.sandbox`).
- **Claude Code, Cursor and Codex:** `submit_work` may answer `pending`: the sandbox the code lives in was asleep, Buivo is starting it and KEEPS the delivery. Do not deliver again and do not ask the person to start anything: ask for your next order.
- **Claude Code:** in a BuiSandbox, Buivo finds the project from the sandbox itself (a sandbox belongs to one project), before the folder's repository. The session is told that a Buivo connector of your Claude account is another Buivo, without this project: when the plugin's server is unreachable the session says so and stops instead of using the connector.
- **Claude Code, Cursor and Codex:** `app_runtime` takes your `sessionId`, so it reaches the sandbox of the order you hold, not the project's main one.

## 0.7.5 (2026-12-21)

- **Claude Code:** a session that is idle at its prompt wakes when Buivo has a build order waiting for it. The plugin arms one waiter when a turn ends (`scripts/idle-wake.sh`, a `Stop` hook with `asyncRewake`): every 15 seconds it asks Buivo whether an order waits for this session and, when one does, wakes the session with that prompt. A prompt, a tool use or the end of the session stops it, and it runs for up to an hour. It sends nothing about what you type or run. **Needs Claude Code 2.1.345 or newer:** from that release a background hook that exits with code 2 reaches Claude; with an older Claude Code the order is still shown to you in Buivo to copy, as before.
- **Claude Code:** the questions agent says what to do with a question the project's autonomy handed to the coding client: when the project does not settle it, answer with `decline` and a reason. That means you are unsure, and Buivo hands the question back to Bui or to the person.

## 0.7.4 (2026-12-20)

- **Claude Code, Cursor and Codex:** a client that builds with its own harness says what its loop is and where in it it is, so the Build panel draws that loop. Every order of a build stage carries `reporting` (what to report, and the feature and part ids of the order); the skills ask for `report_loop` (your stages in your words, the edges, your subagents) before you start, and `report_stage` at every start and end of one of your stages, with the part ids, a short step and the subagent.
- **Claude Code:** the builder agent, `/order` and `/build` may call `report_loop` and `report_stage`.
- **Claude Code, Cursor and Codex:** a client that builds a project boots and debugs its app with `app_runtime` (status, logs with secrets hidden, restart that keeps the app's env, env names, never values); the `build-stages` skill says when. **Claude Code:** the builder agent, `/order` and `/build` may call it.

## 0.7.3 (2026-12-19)

- **Claude Code:** the builder and questions agents and `/build`, `/draw`, `/lens`, `/order`, `/questions` may read `read_answers_guide`, the new tool of the Buivo MCP server that says what each field of the answers of read_page, canvas_get_node, canvas_overview, draw_from_code_status and lens_section means. Those meanings moved out of the tools' descriptions so the tool list fits Claude's connector directory.
- **Claude Code:** the plugin says its version with every call (`X-Buivo-Plugin-Version`, read from its own manifest with shell builtins only), so Buivo can tell a person when a newer plugin is out and how to update it. 0.7.2 and earlier send no version.

## 0.7.2 (2026-12-19)

- **Claude Code:** `/draw` may read `canvas_draw_guide`, the new tool of the Buivo MCP server that holds canvas_draw's manual by topic (a component's fields and code rules, art, slabs, styles, where a drawing goes). canvas_draw's own description is now a summary, so the server's tool list fits Claude's connector directory.

## 0.7.1 (2026-12-18)

- **Claude Code, Cursor and Codex:** the order skill and `/order` read why there is no order. `build_stalled` (Buivo stopped answering for the build) means stop asking and tell the person in one line to stop or restart it from Build; `waiting_for_a_person` means a card in Buivo waits for an answer: say so once and ask again slowly. Only `build_running` means an order is on its way.
- **Claude Code, Cursor and Codex:** an order may carry `instructions`, a note a person wrote on it before it was taken. The skill reads it with the order and follows it within what Buivo checks.

## 0.7.0 (2026-12-18)

- **Claude Code, Cursor and Codex:** an order's code goes to Buivo without passing through the model. In a place Buivo starts (BuiSandbox, your own sandbox), you commit in the workspace and hand in the commit; elsewhere you push a branch of your own or send a `git bundle` to the single-use address the order carries (`scripts/upload-bundle.sh`), and a checkout that lacks the base downloads it from the address of the order (`scripts/fetch-base.sh`). The `upload_bundle_chunk` and `download_base_chunk` tools are gone: a bundle is no longer typed into the conversation in pieces.
- **Claude Code:** the hooks no longer need `curl`: they use `curl`, else `wget`, else Node.js (`scripts/http-post.sh`), so they work inside BuiSandbox, whose image has no `curl` on purpose.
- **Claude Code, Cursor and Codex:** the hooks keep one installation id per sign-in folder, so a sandbox with a login disk keeps the same id between sessions.
- **Claude Code:** the commands and subagents name the tools of the terminal Buivo opens (`mcp__buivo__*`) as well as those of the installed plugin (`mcp__plugin_buivo_buivo__*`).

## 0.6.1 (2026-12-16)

- The Cursor and Codex plugins use the same logo as the Claude Code plugin and the MCP Registry: the Buivo mark in black on a white square, with a margin. Before, they used the orange mark filling the whole square.

## 0.6.0 (2026-12-15)

- **Claude Code:** the passive hooks (the ones that only report what happens) go through one hook door, `scripts/hook-door.sh`, instead of many inline commands, and stay silent when you are signed out. The `build` and `order` commands and the `buivo-builder` subagent were reworded to say that an order advises and Buivo checks the result.
- **Claude Code:** the `buivo_url` setting now holds the whole MCP address (`https://mcp.buivo.ai/mcp`), so the plugin directory reads the server URL as a plain reference.
- **Claude Code:** the manifest carries the terms of service and documentation URLs the plugin directory lists.
- **Cursor and Codex:** new skills `buivo-stages` (what each stage of a build is and what it needs) and `buivo-swarm` (several drawing members at once); updated `buivo-build`, `buivo-draw`, `buivo-draw-from-code`, `buivo-lens` and `buivo-order`. The Cursor rule `buivo.mdc` was updated.
- **Codex:** the manifest carries the website, privacy policy and terms of service URLs.

## 0.5.0 (2026-12-12)

- The hooks report session events to the Buivo Workroom (the page that shows a coding session live): the prompt, the tools it runs and the last answer, for a session you opened in the Workroom.
- The Cursor plugin forwards its hooks to the same Workroom helper.
- The plugins report where a session runs and send a stable installation id.
- The `buivo-draw` skill routes a request for a real, clickable UI to a live component instead of a drawing.
- The cockpit was renamed Workroom in file names, folders, code and docs.

## 0.4.4 (2026-12-11)

- Claude Code and Codex: hooks and two scripts forward session activity to Buivo (then called the cockpit).
- Skill wording updated in Codex and Cursor (`buivo-brain`, `buivo-draw`, `buivo-lens`, `buivo-order`).

## 0.4.3 (2026-12-10)

- Claude Code: a hook ends the Buivo session when the coding session ends.
- Cursor and Codex: the `buivo-draw` skill was reworked and `buivo-lens` gained two lines.

## 0.4.2 (2026-12-09)

- Cursor and Codex: the `buivo-draw` and `buivo-order` skills were updated.

## 0.4.1 (2026-12-05)

- First version in this repository: the plugins for Claude Code, Cursor and Codex.
