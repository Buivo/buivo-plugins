# Security policy

Buivo takes the security of its plugins and of the Buivo MCP server seriously. Thank you for taking the time to report a problem.

## How to report

Please do not open a public issue or pull request for a security problem. Instead, use one of:

- **Report a vulnerability** in the Security tab of this repository (GitHub private vulnerability reporting), or
- write to **support@buivo.ai** with the subject "Security report".

Tell us which plugin and version you use (the version is in the plugin's manifest and in `CHANGELOG.md`), what you did, what you expected and what happened. Do not include real credentials, tokens or other people's data.

## What to expect

- We aim to acknowledge your report within 5 business days and to tell you what we decide.
- We will keep you informed while we fix it, and credit you in the release notes if you wish.
- There is no monetary reward program.

## Supported versions

Only the latest published release of the plugins receives security fixes. The releases are listed in `CHANGELOG.md` and under Releases in this repository. Please reproduce a problem on the latest version before you report it.

## Scope

In scope: the plugins in this repository (Claude Code, Grok Build and Codex), their hooks, scripts and skills, and the Buivo MCP server at `mcp.buivo.ai` as the plugins use it, including its sign-in (OAuth) flow.

Out of scope: social engineering or phishing of Buivo staff or users, physical attacks, denial-of-service testing, problems that need a device or account that is already compromised, and findings on third-party services that Buivo only links to.

## Good-faith research

If you act in good faith, follow this policy, access only what you need to show the problem, do not read, change or delete other people's data and give us reasonable time to fix it before you disclose it, we will not take legal action against you for your research.

## Machine-readable contact

The same contact details are published at `https://www.buivo.ai/.well-known/security.txt` (RFC 9116).
