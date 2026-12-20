---
description: Take Buivo's next work order, do the work, and hand it in
allowed-tools: mcp__plugin_buivo_buivo__get_work_order, mcp__buivo__get_work_order, mcp__plugin_buivo_buivo__submit_work, mcp__buivo__submit_work, mcp__plugin_buivo_buivo__decline_work_order, mcp__buivo__decline_work_order, mcp__plugin_buivo_buivo__ask_the_team, mcp__buivo__ask_the_team, mcp__plugin_buivo_buivo__get_answer, mcp__buivo__get_answer, mcp__plugin_buivo_buivo__canvas_get_node, mcp__buivo__canvas_get_node, mcp__buivo__read_answers_guide, mcp__plugin_buivo_buivo__read_answers_guide
---

Take Buivo's next order, build what it advises your own way, and hand it in. Follow the `work-order` skill, which the buivo MCP server provides: it is the whole loop, and it holds every rule for each stage.

1. Call `get_work_order` with `sessionId` `${CLAUDE_SESSION_ID}` and `waitSeconds` 25. When `status` is `none`, tell the person nothing is open and stop; do not wait in a loop. The one exception is `reason` `build_running` (the build is under way and an order is coming): ask again with the same `sessionId` and `waitSeconds` 25 and never stop. With `waiting_for_a_person`, say in one line that the build waits for the person's answer in Buivo (`why` names the question) and stop. With `build_stalled`, say in one line that Buivo stopped answering for this build and that they stop or restart it from the Build menu in Buivo, and stop. When its `reason` is `another_connection_builds`, say which connection builds (`why` names it, and whether it is online), then ask the person "Build with this session instead of <name>?": on yes, call `update_project_settings` with `builder` `{"kind":"agent","connectionRef":<your own, from whoami>}` and then `get_work_order` again; on no, tell them they can choose this one in Who builds.
2. When `status` is `order`, call each step of `reading.read` in order with its `args`, and open every element of `node.elementIds` with `canvas_get_node` before you build from it.
3. Write `forbiddenPaths` and `heldForPerson` to `.buivo/held-paths.txt`, one per line, so the hook asks the person before an edit to one. Never change them.
4. Do the work the stage names, in your own checkout, starting from `workspace.baseCommit`: the order says what the person wants, what the drawing means, what must hold and what to watch; how you build it is yours. Never write the LENS or a test of `tests/objectives`.
5. Keep the exact delivery in `.buivo/deliveries/<orderId>.json`, then call `submit_work`. Read `received` or `refused` as the skill says, and retry a refusal at most twice. If you cannot do the order at all (no access to the repository, not signed in, a decision only the person can make), call `decline_work_order` with `orderId`, `reason` and `why` instead of staying silent: never to skip hard work.
6. Tell the person in a few lines what the order was, what you delivered and what you left open. Never say a check passed or failed: Buivo checks.

When the drawing does not say what the order needs, call `ask_the_team` with one short question, deliver what is clear and say what is open. Keep this conversation free by handing a long order to the `buivo-builder` subagent when the person asks for it.

If a call fails because the connection is not signed in, tell the person to run `/mcp`, choose `buivo`, and sign in.
