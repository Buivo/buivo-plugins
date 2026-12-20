---
description: Read a part of the project's LENS, for example its components
argument-hint: [section or item]
allowed-tools: mcp__plugin_buivo_buivo__lens_section, mcp__buivo__lens_section, mcp__plugin_buivo_buivo__list_pages, mcp__buivo__list_pages, mcp__plugin_buivo_buivo__canvas_overview, mcp__buivo__canvas_overview, mcp__buivo__read_answers_guide, mcp__plugin_buivo_buivo__read_answers_guide
---

Read the LENS of the Buivo project and tell the person what it says.

1. The section is: $ARGUMENTS. With no argument, read `components`.
2. Call `lens_section` with that path. When the project has several pages, call `list_pages` first (while `nextCursor` is not null, call again with it as `cursor`) and pass `page` to every read; ask the person which page when it is unclear.
3. When the answer is a listing because the part is too big to print whole, ask for one `item` by its id, or continue with `offset`. When the path or item does not exist, say so and offer `canvas_overview` to find the right one.
4. Summarize in plain words: what each entry is, how entries relate, and which rules apply. Quote ids exactly.
5. A part the LENS does not carry is empty because nothing was drawn. Say it is a gap. Never fill in a field, a rule or a type the LENS does not state.

If a call fails because the connection is not signed in, tell the person to run `/mcp`, choose `buivo`, and sign in.
