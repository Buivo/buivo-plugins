---
description: Start the build of the Buivo project's code from its LENS
allowed-tools: mcp__plugin_buivo_buivo__request_build, mcp__buivo__request_build, mcp__plugin_buivo_buivo__get_notices, mcp__buivo__get_notices, mcp__plugin_buivo_buivo__get_work_order, mcp__buivo__get_work_order, mcp__plugin_buivo_buivo__report_loop, mcp__buivo__report_loop, mcp__plugin_buivo_buivo__report_stage, mcp__buivo__report_stage, mcp__plugin_buivo_buivo__app_runtime, mcp__buivo__app_runtime, mcp__plugin_buivo_buivo__submit_work, mcp__buivo__submit_work, mcp__plugin_buivo_buivo__decline_work_order, mcp__buivo__decline_work_order, mcp__plugin_buivo_buivo__ask_the_team, mcp__buivo__ask_the_team, mcp__plugin_buivo_buivo__get_answer, mcp__buivo__get_answer, mcp__plugin_buivo_buivo__canvas_get_node, mcp__buivo__canvas_get_node, mcp__buivo__read_answers_guide, mcp__plugin_buivo_buivo__read_answers_guide
---

Start the build and report what happened.

1. Call `request_build` once. The person asked for it by running this command, so do not ask them "Shall I?" first: when this server's instructions say `request_build` asks the person themselves in a form, the form is their one confirmation, and a No there means nothing was started (say so, and do not call it again). Do not call it again to retry: a second call only finds the run already in flight.
2. When it answers started, say which LENS version and page it builds from, and that the run goes on in the background and its end reaches the team as a notice. When it answers that a build is already running, say since when and that nothing new was started.
3. When it is refused, say the reason in one line, in Buivo's words: the project's code mode is off, the project has no LENS yet, it has no GitHub repository yet, or the person may not edit the project. Say who can change it: the person, in the project's settings in Buivo. Do not change the settings yourself.
4. When the project builds through this client, the run hands you orders and the person's command above was their yes: take them yourself now with the `work-order` skill (`get_work_order`, the work, `submit_work`) until none are left. Do not ask the person to run `/buivo:order` and do not ask whether to start.
5. Later, call `get_notices` to say whether LENS or the orders changed. Do not poll in a loop.

If a call fails because the connection is not signed in, tell the person to run `/mcp`, choose `buivo`, and sign in.
