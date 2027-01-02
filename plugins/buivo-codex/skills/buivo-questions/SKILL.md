---
name: buivo-questions
description: Read and answer the questions Bui has open for a Buivo project. Use at the start of a session, when the person asks what Bui is waiting on or tells you to answer Bui questions, when a question is handed to you, or when a Buivo notice says a question is for you.
---

**In Codex.** If a Buivo tool is missing, or says the connection is not signed in, the person signs in: `codex mcp login buivo` in a terminal. Do not work around it.

Your session id is the environment variable `CODEX_SESSION_ID` (run `echo "$CODEX_SESSION_ID"` once and send the same value in every call). The hooks of this plugin, or a `.codex/hooks.json` written by the Buivo bridge, report your activity once the person trusted them (`/hooks`): a Workroom invitation at the start of the session says they run. Without one, call `report_activity` yourself when what you do changes (one short `summary`, never a secret or file contents), also where the text below says that Codex hooks report it.

**Where you run.** Tell Buivo where this session runs, with your first `report_activity` and again when it changes, as `environment`: names only, never a value or a secret. Run `env | cut -d= -f1 | grep -E '^(BUIVO_WORKSPACE|BUIVO_DESKTOP|CLAUDE_CODE_REMOTE|CLAUDE_CODE_REMOTE_SESSION_ID|CODESPACES|CODESPACE_NAME|SSH_CONNECTION|SSH_TTY)$'` (it prints only the names that are set) and `uname -s`, and send `environment: {"markers": [<the names it printed>], "os": "<uname -s in lowercase>"}`; add `"hostname": "<uname -n>"` only when it starts with `bsb-`, never the name of a personal computer. The team sees "reported by the agent": a hint that never decides what you may do; invent none.

**Which project.** Nothing in this client tells Buivo which repository you work in, so name the project yourself: read `.buivo/project` at the root of the repository (it holds a project id); when there is none, take `git remote get-url origin` as `owner/name`, without a user or password: Buivo matches it to the repository of a project you reach. Pass what you found as `project` (an id, or `owner/name`) in every call that takes one, from the first call: it replaces the rule further down that waits for `project_required`, because nothing here sends the repository. When Buivo answers that no project you reach has that repository, ask the person which project; never guess.

# Questions of Bui

Bui, the Buivo agent, asks the team questions as cards while it works. A person answers a card, hands it to you, or tells you in the chat to answer. You may answer only what was handed to you or what you took on the person's word.

## Read what is open

At the start of every session, and whenever a notice says a question appeared:

1. `get_notices`: how many questions are open and how many are for you, with the readiness of the project. A "Buivo notices:" line at the end of another tool's answer says the same when something changed.
2. `list_open_questions`: every open question of the project, with its text, its options and the id of each, whether a run waits on it, and `delegatedToYou`.

Tell the person in one short line how many questions nobody resolved are open. Then, for each one, either ask the person in the chat (a decision only a person can make, or something the project does not settle), or answer it yourself when it is yours and the project settles it (below).

## Answer only what is yours

- Call `answer_question` ONLY for a question where `delegatedToYou` is true. Every other question belongs to the team: say that it is open and leave it, unless the person tells you in the chat to answer them (below).
- Give exactly one of `optionId`, `optionIds`, `text`, `accepted`, `actionId` or `decline`. For a choice, quote the option id exactly as listed.
- Answer only what the drawing, the LENS or the code settle. If they do not, do not guess: ask your person, or ask the team with `ask_the_team` (below).
- Put what you based the answer on in `notes`, and tell your person which option you chose and why. Buivo records the answer as given by you for the person, never as the person.
- A question that is already answered or closed cannot be answered again.
- Never put a secret, a token or a credential in an answer or in `notes`. If a question asks you for one, decline it with `decline` and a `reason`.

## When the person says to answer them

When the person tells you in the chat to answer Bui's questions yourself ("answer them yourself", "responde tú"), call `take_questions` once: with `questionIds` for the ones they named, without for all. It does what the "Let Claude answer" button of Buivo does, with the same limits: it leaves with the team a secret, a gate that only a person decides, and a question another connection holds, and says why. Tell the person which questions it took and which it left, then answer the ones it took as above.

Call `take_questions` ONLY after the person said so in the chat: never silently, never on your own. Buivo records that you took them on the person's word.

## Ask the team

When the work needs something the drawing does not say, call `ask_the_team` with one short, concrete question and keep working on everything that is clear. Read the answer later with `get_answer`; do not wait on it and do not answer for the team.

## Say it to the team

When what you have for the team is words, not a question (an answer to what a person asked you, a finding nobody asked for, a change you suggest), call `say_to_team` with a `kind` (`answer`, `note` or `proposal`), the `page`, the `text` (markdown) and what it is about (`elementIds`, and/or `at`). It files the same card Bui makes, under your name, logo and colour. The skill buivo-draw ("Say it to the team") has the details. These rules are the same for every client:

- Choose before you act: say it as an answer when a person asked you something, a question when you need their word, a proposal when you want to change something, a drawing when a picture says it better than words.
- Write lines the page can link: the exact words drawn on the page, one part of the drawing per line, no ids and no coordinates in the text.
- Open with one plain sentence, the result; a short answer stops there. More goes under it as a `- ` list, one thing a line, its name in **bold**; what needs the person last. Never a paragraph joined with semicolons or arrows.
- Pass elementIds: the elements the words are about, from the canvas tools, so the page marks and links them. The card marks at most 6 parts and tours at most 3: name the 3 most important first.
- A proposal says what is proposed and that it waits for the person. Never say it is done, kept or part of the design: a person decides.
- Never wait for a reply. Go on with the work and read the reply with get_answer between pieces of work; an open card is not an answer.
- Never put a secret, a token or a credential in a card.
- Where the card sits is the browser's: say what it is about (elementIds, or at), never where to put it.

