---
description: Show the status of the Buivo project, its LENS, open questions and waiting orders
allowed-tools: mcp__plugin_buivo_buivo__get_notices, mcp__buivo__get_notices, mcp__plugin_buivo_buivo__get_project_status, mcp__buivo__get_project_status, mcp__plugin_buivo_buivo__list_projects, mcp__buivo__list_projects, mcp__plugin_buivo_buivo__whoami, mcp__buivo__whoami
---

Tell the person where the Buivo project stands, in plain words and in this order.

1. Call `get_notices`. Say how many questions Bui has open and how many are for you, whether LENS is idle, running or ready (with its version), how many orders wait for you, and the project's modes (how it interprets the drawing and whether it builds code: off, assisted or autonomous).
2. Call `get_project_status`. Say whether the interpreter and the coding harness are running (`unknown` means Buivo could not ask: do not read it as idle), the newest deployments with their status, and how many drawn elements are in sync and how many wait on a layer.
3. End with what to do next, one line each and only when it applies: `/buivo:questions` when a question is for you, `/buivo:order` when an order waits, `/buivo:build` when the LENS is ready and the code mode is assisted.

If a tool answers `project_required`, take from its list the project whose `repository` is the repository you are in and pass it as `project` (an id or `owner/name`); when none is, call `list_projects` and ask the person which one. Call `whoami` only when the person asks what you may do, or when the other calls fail: it says which person you act for, the first projects you reach (you reach every project that person reaches) and the preset, and when the connection expires.

If a call fails because the connection is not signed in, say so and tell the person to run `/mcp`, choose `buivo`, and sign in. If it fails because the connection ended or was revoked, say that and point to Settings, Agents in Buivo to connect again. Do not call any other tool.
