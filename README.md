# Buivo for your agent

[Buivo](https://buivo.ai) is the first workspace where teams and AI agents draw what gets built. It is a multidimensional interface between people and AI, not a turn-based chat.

You draw how your app works, its business logic, rules, processes, workflows and data, together with your team, your agents and their subagents, in the same space at the same time. The agents build from it. This repository holds the Buivo plugins for Claude Code, Grok Build and Codex, and the address that connects ChatGPT, Claude.ai and any other MCP client to Buivo.

## Draw to build

Draw how your app works and say go. Claude Code builds from the drawing and its written plan, as work orders the team can follow. The drawing is the purest description of how the app works: business logic first, screens are one part of it.

## Draw to production

Take what was built to production from the same conversation: prepare a deployment, follow its logs, and roll it back when needed.

## Draw to anything

A chat with an AI is turn-based: you write, it answers, one turn at a time. Buivo is a space that you, your team and your agents share in every direction at once: you draw what you mean, point at a part of it, branch, compare options side by side, and see what every agent is doing while it works. It is a new interface between people and AI. What you can explain, discuss and get done is not limited to what fits in a conversation.

## What you do from your agent

| You want to | What happens |
|---|---|
| Draw how your app works | Draw its business logic with your team: the rules, processes, workflows, flows and data that make it work. Screens are one part, not the point |
| Build | Say go, and the agent builds from what the drawing and its written plan say, as work orders you can follow |
| See what your agent is building | The team sees, in the workspace, which files the agent reads and edits and which step it is on (Claude Code) |
| Explain and discuss | Ask the agent to explain a part of the project, answer the questions the team left, debate a proposal with the team before anything is built |
| Start from existing code | Draw a repository that already has code, so the team sees how it works |
| Go to production | Prepare a deployment, follow its logs and roll it back |
| Work as a team | Several people and several agents work in one space at once, and each sees who is doing what |
| Use what the company knows | The agent also works from the company's Brain (pricing, customers, policies, decisions) and the skills your team wrote, and flags what is missing |

## Install

### Claude Code

```bash
claude plugin marketplace add Buivo/buivo-plugins
claude plugin install buivo@buivo-plugins
```

Then, once, in a Claude Code session: run `/mcp`, choose `buivo`, sign in in the browser, and run `/buivo:status`. Claude Code 2.1.331 or newer is needed (2.1.345 or newer for the idle wake-up). To update: `claude plugin marketplace update buivo-plugins`, then `claude plugin update buivo@buivo-plugins`.

### Grok Build

In a terminal:

```bash
grok plugin marketplace add Buivo/buivo-plugins
grok plugin install buivo --trust
grok mcp login buivo
```

Then start Grok Build and trust the folder when it asks: its hooks show your work in the Workroom.

In the Grok Build app, import this repository as a marketplace (it carries `.cursor-plugin/marketplace.json`) and install `buivo`. For one computer, copy `plugins/buivo-cursor` to `~/.cursor/plugins/local/buivo` and run "Developer: Reload Window". Then open Customize, find `buivo` and sign in.

### Codex

```bash
codex plugin marketplace add Buivo/buivo-plugins
codex plugin add buivo@buivo-plugins
codex mcp login buivo
```

Then, once, in a Codex session: type `/hooks`, review the ones of `buivo` and trust them, so a session you open in the Workroom shows there live. Restart the Codex desktop app after installing.

### ChatGPT, Claude.ai, Claude Desktop and other MCP clients

No plugin is needed. Add Buivo as a custom connector with this address, then sign in:

```
https://mcp.buivo.ai/mcp
```

- Claude.ai and Claude Desktop: Settings, Connectors, Add custom connector.
- ChatGPT: turn on Developer mode, then add a custom MCP server with this address. Tools that change a project need a plan that allows write tools.
- Any other client: a remote MCP server over Streamable HTTP, with OAuth (PKCE and dynamic client registration).

### Only the connection

The connection alone gives Claude Code the Buivo tools and skills. If you want only that, without the commands, subagents and hooks:

```bash
claude mcp add --transport http buivo https://mcp.buivo.ai/mcp
```

Do not use both: the plugin registers its own server.

## What is in the Claude Code plugin

- The Buivo MCP server, `https://mcp.buivo.ai/mcp` (remote, Streamable HTTP, OAuth with PKCE).
- The Buivo skills come from that server, not from files of the plugin, so they always match it: build from the canvas, draw on the canvas, draw from code, take work orders, use the Brain, use the team's skills. In Grok Build and Codex, which do not load skills from an MCP server, the plugin carries them.
- Six commands: `/buivo:status`, `/buivo:questions`, `/buivo:build`, `/buivo:lens`, `/buivo:order`, `/buivo:draw`.
- Two subagents: `buivo-builder` takes one work order end to end, `buivo-questions` answers only the questions that were handed to Claude.
- Hooks that tell your team, in coarse steps, what Claude Code is doing. [`plugins/buivo-claude/README.md`](plugins/buivo-claude/README.md) lists exactly what leaves your machine.

## License and privacy

Apache License 2.0 ([`LICENSE`](LICENSE)). Copyright 2026 Buivo, Inc. The names and logo of Buivo are trademarks that the license does not grant ([`NOTICE`](NOTICE)). Privacy policy: https://www.buivo.ai/privacy-policy
