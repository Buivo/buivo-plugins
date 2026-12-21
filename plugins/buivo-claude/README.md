# Buivo for Claude Code

Make Buivo the place where you work with Claude Code. Buivo is the first workspace where teams and AI agents draw what gets built, a multidimensional interface between people and AI: you draw how your app works, its business logic, rules, processes, workflows and data, and Claude Code builds from it. Draw to build, draw to production, draw to anything.

## What you get

- The Buivo MCP server, signed in through your browser. One sign-in covers every project you can open in Buivo.
- Skills that let Claude Code use the canvas before it builds, take Buivo work orders, draw on the canvas, draw an existing repository, read the company's Brain and follow the skills your team wrote. They come from the Buivo MCP server, not from files of the plugin, so they update with it; type `/` in a session to see them.
- Six commands: `/buivo:status`, `/buivo:questions`, `/buivo:build`, `/buivo:lens`, `/buivo:order` and `/buivo:draw`.
- Two subagents: `buivo-builder` takes one work order end to end, and `buivo-questions` answers only the questions that were handed to Claude.
- Hooks that tell your team, in coarse steps, what Claude Code is doing.

## Install

In a terminal:

```bash
claude plugin marketplace add Buivo/buivo-plugins
claude plugin install buivo@buivo-plugins
```

## After you install it

1. Run `/mcp` in a Claude Code session, choose `buivo`, and sign in. Your browser opens a consent page that says who is connecting and what it may do.
2. Run `/buivo:status` to see the connection.

Claude Code 2.1.331 or newer is needed (2.1.345 or newer for the idle wake-up), with skills from MCP servers turned on (they are on for Pro, Max and Ultra plans; on Team and Enterprise an admin turns them on).

## What leaves your machine

Everything goes over HTTPS to the Buivo MCP server, which is `https://mcp.buivo.ai/mcp` unless you change the setting `buivo_url`.

- **Which project this folder is.** On each connection a helper script (`scripts/context.sh`) sends one header: the project id written in `.buivo/project` of your folder, or else the `owner/name` of the folder's git remotes (eight at most). It never sends the user, password or token of a remote URL. To find your folder, the helper asks the operating system for the working directory of the process that started it, which is Claude Code (`/proc/<pid>/cwd` on Linux, `lsof` on macOS); it reads nothing else of that process, such as its environment or arguments, and it runs `git remote` in that folder. Beside it, the header `X-Buivo-Workroom` says `declined` when `.buivo/declined` is in your folder, or `helper` when Buivo Desktop started Claude Code (the variable `BUIVO_WORKROOM_SOCKET` names a socket).
- **Where this session runs.** The same helper sends a second header, `X-Buivo-Environment`, a small report of where Claude Code runs: the operating system (`uname -s`), the host name only when BuiSandbox gave it (`uname -n`; never the name of your own computer), and the NAMES, never the values, of a fixed list of environment variables when they are set (`BUIVO_WORKSPACE`, `BUIVO_DESKTOP`, `CLAUDE_CODE_REMOTE`, `CLAUDE_CODE_REMOTE_SESSION_ID`, `CODESPACES`, `CODESPACE_NAME`, `SSH_CONNECTION`, `SSH_TTY`). Buivo reads it with one fixed table and shows it to your team as "reported by the agent"; it is a hint for what the screens say and never decides what the agent may do. It is kept for as long as the session is online and then forgotten.
- **Which of your connections this is.** The same helper sends a third header, `X-Buivo-Installation`: a random id made once on this machine (128 random bits, 32 hex characters; never derived from your hardware, host name, user or anything else) and read back on every later connection. Buivo uses it only to put a reconnected sign-in of this Claude Code back in the connection it was (its name, its colour, the project it builds) when you have two Claude Codes, and only among your own sign-ins of Claude Code; it is sent to Buivo and nowhere else. It is kept in the plugin's own data folder (`~/.claude/plugins/data/<plugin>-<marketplace>/installation-id`, which Claude Code keeps across updates and removes when you uninstall the plugin; `~/.claude/buivo/installation-id` when the plugin is not installed from a marketplace), and in a BuiSandbox in your own login folder there (`$CLAUDE_CONFIG_DIR/buivo/`, under `/tmp/buivo-logins/`), or under `/tmp/buivo-installation-<uid>/` when the terminal gave no login folder, never in your workspace. Delete that file and the next connection makes a new id, which Buivo reads as a new connection (you can reconnect the old one on the consent page).
- **Which version of this plugin you run.** The same helper sends a fourth header, `X-Buivo-Plugin-Version`: the `version` of this plugin's own manifest (`.claude-plugin/plugin.json`), nothing else. Buivo compares it with the latest release and, when yours is older, says so in the session and on the connection in Buivo, with the commands to update.
- **What Claude Code does in the session (the Workroom).** After each prompt, each tool call (and each failed one), each stop, each subagent and at the end of the session, a hook calls the tool `report_session_event` with the Claude Code session id, your working directory and what the Buivo Workroom shows: your prompt, the tool's name, input and output, the last answer, the subagent's id and type, and what runs in the background. Buivo makes from it the line your team sees in the online bar ("Edited a file", "Ran a shell command") and, when the session is in the Workroom, the session's live page: there every text is redacted (well-known token shapes and private keys) and cut before it is stored. The session is in the Workroom when you opened it, or by itself in a folder that belongs to one of your Buivo projects (`.buivo/project`, or a git remote that is the project's repository), unless `.buivo/declined` is there. Outside the Workroom nothing of it is stored or logged. Your working directory and absolute paths are only used to shorten paths and are never shown.
- **What Claude Code is about to do.** Before a tool runs, and when Claude Code plans or completes a task, the hooks call the tool `report_activity` with a fixed phrase such as "Editing a file" or "Running a shell command", the session id, the tool's name, and, for a file, its absolute path and your working directory (shortened to the part inside your working directory before anything is shown). The title of a task is sent when Claude Code plans or completes one.
- **Never sent by the hooks:** the transcript, or any credential.

One hook runs only on your machine: before Claude Code edits a file, the script `scripts/held-paths.sh` reads `.buivo/held-paths.txt` in your folder, when that file exists, and asks you first if a person holds that file. It sends nothing.

To disconnect, revoke the connection in Buivo (Settings, Agents), then run `claude plugin uninstall buivo@buivo-plugins`.

## License and privacy

The Buivo plugin is licensed under the Apache License, Version 2.0 (`LICENSE`). Copyright 2026 Buivo, Inc. The names and logo of Buivo are trademarks that the license does not grant (`NOTICE`). The privacy policy is at https://www.buivo.ai/privacy-policy.

## Help

https://buivo.ai
