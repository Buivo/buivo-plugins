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

Claude Code 2.1.331 or newer is needed, with skills from MCP servers turned on (they are on for Pro, Max and Ultra plans; on Team and Enterprise an admin turns them on).

## What leaves your machine

Everything goes over HTTPS to the Buivo MCP server, which is `https://mcp.buivo.ai` unless you change the setting `buivo_url`.

- **Which project this folder is.** On each connection a helper script (`scripts/context.sh`) sends one header: the project id written in `.buivo/project` of your folder, or else the `owner/name` of the folder's git remotes (eight at most). It never sends the user, password or token of a remote URL. To find your folder, the helper asks the operating system for the working directory of the process that started it, which is Claude Code (`/proc/<pid>/cwd` on Linux, `lsof` on macOS); it reads nothing else of that process, such as its environment or arguments, and it runs `git remote` in that folder.
- **What Claude Code is doing.** The hooks call the tool `report_activity` with a fixed phrase such as "Edited a file", "Read a file" or "Ran a shell command", the Claude Code session id, and, for a file that Claude Code reads or edits, the absolute path of the file and your working directory. The server shortens the path to the part inside your working directory before anything is stored or shown to your team. The title of a task is sent when Claude Code plans or completes one.
- **When a session ends.** A `SessionEnd` hook calls the tool `end_session` with the Claude Code session id and nothing else, so your agent leaves the project's online bar in Buivo when the session ends. A session that ends without saying so (a crash, a closed laptop) leaves by itself after 15 minutes without a call.
- **Never sent by the hooks:** your prompt, file contents, the command Claude Code runs, tool output, the transcript, or any credential.

One hook runs only on your machine: before Claude Code edits a file, the script `scripts/held-paths.sh` reads `.buivo/held-paths.txt` in your folder, when that file exists, and asks you first if a person holds that file. It sends nothing.

To disconnect, revoke the connection in Buivo (Settings, Agents), then run `claude plugin uninstall buivo@buivo-plugins`.

## License and privacy

The Buivo plugin is licensed under the Apache License, Version 2.0 (`LICENSE`). Copyright 2026 Buivo, Inc. The names and logo of Buivo are trademarks that the license does not grant (`NOTICE`). The privacy policy is at https://www.buivo.ai/privacy-policy.

## Help

https://buivo.ai
