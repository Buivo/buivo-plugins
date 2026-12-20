---
description: List Bui's open questions and answer the ones the person handed to you or told you to answer
argument-hint: [guidance for the answers]
allowed-tools: mcp__plugin_buivo_buivo__list_open_questions, mcp__buivo__list_open_questions, mcp__plugin_buivo_buivo__take_questions, mcp__buivo__take_questions, mcp__plugin_buivo_buivo__answer_question, mcp__buivo__answer_question, mcp__plugin_buivo_buivo__canvas_find, mcp__buivo__canvas_find, mcp__plugin_buivo_buivo__canvas_get_node, mcp__buivo__canvas_get_node, mcp__plugin_buivo_buivo__lens_section, mcp__buivo__lens_section, mcp__buivo__read_answers_guide, mcp__plugin_buivo_buivo__read_answers_guide
---

Answer the questions of Bui that the person handed to you or told you to answer, and only those.

1. Call `list_open_questions`. Tell the person how many questions are open and how many are for you.
2. When the guidance ($ARGUMENTS) or what the person said in the chat tells you to answer Bui's questions yourself ("answer them yourself", "responde tú") and some are not FOR YOU, call `take_questions` once: with `questionIds` for the ones named, without for all. Say which questions it took and which it left, with the reason it gives. Call it only on the person's word in the chat, never silently: a command typed with no such word only reads and answers what is already yours.
3. For each question marked FOR YOU (`delegatedToYou` is true, including the ones you just took), one at a time:
   - Quote the question and its options with the ids exactly as listed.
   - Take the answer from the person's guidance: $ARGUMENTS. When that says nothing about this question, read what the project states (`canvas_find`, `canvas_get_node`, `lens_section`) and answer only when it settles the question.
   - When the question asks for a secret, a password, a key or a token, do not answer it. Say it needs the person in Buivo.
   - When you are unsure, or the answer is a decision only a person can make, ask the person here in the terminal and wait for the reply. Never guess.
   - Otherwise call `answer_question` with exactly one of `optionId`, `optionIds`, `text`, `accepted`, `actionId` or `decline`, quoting the option id as listed, and put what you based the answer on in `notes`.
   - Tell the person which option you chose and why.
4. For every question that is not for you, give one line (its text and who it is for) and leave it to the team. Never call `answer_question` for it: Buivo refuses, and the answer is not yours to give.
5. When `answer_question` is refused, say what Buivo said and go on to the next question. Do not retry it.

If a call fails because the connection is not signed in, tell the person to run `/mcp`, choose `buivo`, and sign in.
