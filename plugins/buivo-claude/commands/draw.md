---
description: Draw on the Buivo canvas following the diagramming guide
argument-hint: [what to draw]
allowed-tools: mcp__plugin_buivo_buivo__diagram_guide, mcp__buivo__diagram_guide, mcp__plugin_buivo_buivo__canvas_draw_guide, mcp__buivo__canvas_draw_guide, mcp__plugin_buivo_buivo__canvas_draw, mcp__buivo__canvas_draw, mcp__plugin_buivo_buivo__list_pages, mcp__buivo__list_pages, mcp__plugin_buivo_buivo__create_canvas, mcp__buivo__create_canvas, mcp__plugin_buivo_buivo__canvas_overview, mcp__buivo__canvas_overview, mcp__plugin_buivo_buivo__canvas_find, mcp__buivo__canvas_find, mcp__plugin_buivo_buivo__page_link, mcp__buivo__page_link, mcp__buivo__read_answers_guide, mcp__plugin_buivo_buivo__read_answers_guide
---

Draw this on the canvas: $ARGUMENTS. When that is empty, ask the person what to draw and stop.

1. Call `diagram_guide` first. It says which diagram type answers which question, what each role and edge kind means, how to name them and the limits of a view. One diagram answers one question. For anything else you draw (a component, art, slabs, styles), read that topic of `canvas_draw_guide`, canvas_draw's manual.
2. Read the page you draw on: `list_pages` (with several pages, every call needs `page`) and `canvas_overview`, and `canvas_find` for the elements you connect to. Never draw twice what is already there. Then `page_link` the page and open its `url` in the person's browser (macOS `open <url>`), so the person watches the drawing appear.
3. Call `canvas_draw` with a `diagram` that follows the guide. Every shape, arrow and text needs a `why`: what was asked, decided or done.
4. When the answer lists rule breaks, fix the diagram and draw again only after you read the page: a second call can draw twice.
5. Tell the person what you drew and that it is a proposal that waits for a person to keep it. Never call it confirmed or part of the design.

To draw on a Brain page, or on a new canvas of the Brain made with `create_canvas`, follow the `use-the-brain` skill: check `canEdit` in `list_pages` first.

Remove only what you drew. Never put a secret in a label, a note or a comment.

If a call fails because the connection is not signed in, tell the person to run `/mcp`, choose `buivo`, and sign in.
