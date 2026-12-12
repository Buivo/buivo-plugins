#!/bin/sh
# The UserPromptSubmit hook that routes a request for a real UI: when the person's prompt holds a cue that they want something to click, type, run or
# watch (rendered, prototype, mockup, app, UI, screen, component, in English, Spanish, French, German, Portuguese, Italian, Chinese or Japanese), it
# prints ONE paragraph of plain text, which Claude Code adds to the prompt's context: say what you understood, confirm with a short list of options, say
# whether HTML or React fits, then draw the component (the Components section of the draw-on-the-canvas skill has the rules).
#
# Claude Code passes the prompt as JSON on stdin (the plugin's hooks.json runs: sh "${CLAUDE_PLUGIN_ROOT}/scripts/prompt-routing.sh"). The cues are read from the
# prompt text alone, never from the working folder or the session fields, so a folder called my-app says nothing. A cue is a hint, not a verdict: the paragraph
# tells the model to ignore it when the request only changes code that already exists. It prints nothing for any other prompt, reads nothing else, uses no
# network and always exits 0, so it never shows an error to the person.

prompt=$(head -c 65536 | sed 's/^.*"prompt" *: *"//')
printf '%s' "$prompt" | grep -qiE 'renderiz|rendered|rendu|gerendert|prototyp|prototipo|protótipo|mockup|mock-up|maqueta|maquette|clickable|clicable|cliquable|interactiv|(^|[^a-z])(ui|gui|app|apps|screen|screens|tela)([^a-z]|$)|pantalla|interfaz|écran|ecran|bildschirm|schermata|component|composant|komponente|画面|界面|屏幕|原型|プロトタイプ' && printf '%s\n' 'Buivo routing hint: if this request wants a real UI and not a drawing (something to click, type, run or watch: a rendered or clickable prototype, mockup, app, screen, component, tool, game, chart or document), do not draw yet. Follow the Components section of the draw-on-the-canvas skill: say in one sentence what you understood, ask the person to confirm with a short list of options (your question tool, or a numbered list), say in one line whether HTML or React fits, and place the component only after the answer. If the request only changes code that already exists in the repository, ignore this hint.'
exit 0
