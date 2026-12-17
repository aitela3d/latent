---
id: prompt-anatomy
category: agents
title: Anatomy of a good prompt
summary: The parts that make up a clear assignment for a model, and why specifics work better than "magic" wording.
minutes: 7
level: 1
diagrams: [prompt-parts]
---

## Why you need to know this

Every day you write [[prompt|prompts]]: you ask Claude Code to fix some code, [[gpt|ChatGPT]] to shorten an email, [[comfyui|ComfyUI]] to draw a scene. The result almost never depends on "secret words". It depends on how clearly the task is set. A good prompt saves hours: fewer redos, fewer clarifications, fewer tokens spent on fixing mistakes.

## The main idea: a prompt is a brief

In its guide, [[anthropic|Anthropic]] suggests thinking of [[claude|Claude]] as a brilliant but new employee who doesn't know your rules and habits. It is smart and fast, but it doesn't read minds. Everything you keep in your head (who the result is for, why it's needed, what the constraints are) has to be put into words.

:::analogy
Imagine ordering work from a freelancer. "Make a logo" gives a random result. "A logo for a seaside coffee shop, minimalist, two colors, must be readable on a 3 cm cup" gives you what you need on the first try. Models work the same way.
:::

The same guide offers a simple test: show your prompt to a colleague who knows nothing about the context of the task. If they get confused, the model will get confused too.

## What a prompt is made of

{{diagram:prompt-parts}}

This is not a mandatory template: a short question doesn't need six sections. But for a serious task it's useful to walk through all the parts.

**Role and rules.** Who the model is and how it should behave. In apps this is usually the [[system-prompt|system prompt]]: "you are a store support assistant, you answer only from the knowledge base, the tone is friendly". A [[role-prompting|role]] helps set the tone and level, but by itself it doesn't make the model an expert. Research shows that the effect of phrases like "you are an expert" is often small.

**Context.** Why the result is needed and who it's for. Anthropic specifically advises explaining the motivation: not just "don't use ellipses", but "the text will be read by a speech synthesizer, which can't pronounce ellipses". Knowing the reason, the model generalizes the rule better.

**Data.** Documents, code, emails, tables. Long data is better placed at the start of the prompt and the question at the end: according to Anthropic's tests, this noticeably improves answers on complex tasks with several documents. It's handy to wrap each document in [[xml-tags|XML tags]] like `<contract>…</contract>`, so the model doesn't confuse data with instructions.

**Task and criteria for "done".** The most important part. Not "improve the text", but "cut it to 100 words, keep the numbers and the call to action, remove bureaucratic jargon". The more precise the criteria, the less the model has to guess on your behalf.

**Examples.** Two to five different samples of the desired result: [[few-shot|few-shot]]. Examples set the format, tone and structure more reliably than any description. It's important that they differ from each other: if all the examples are about the same thing, the model starts copying their details.

**Response format.** A list, a table, [[json|JSON]], length, language. If the result is read by a program rather than a person, it's more reliable to use [[structured-output|structured outputs]]: the API guarantees a response that strictly follows the JSON schema.

## What it looks like in practice

A bad task for Claude Code: "fix the date bug". A good one:

> In the app, the dates in the review history are shown in UTC, but they should be in the user's time zone. The file is most likely `HistoryView.swift`. Fix it, add a test for a time zone change, and make sure `./scripts/check.sh` passes.

It has everything: the symptom, the expected behavior, a hint about where to look, and a criterion for "done". The agent doesn't have to guess when to stop.

For image generation the principle is the same, although the format is different: an image model understands a description of a scene (subject, surroundings, light, camera angle, style) better than a pile of evaluative words like "masterpiece, best quality".

Long tasks are convenient to split into steps, a [[prompt-chaining|prompt chain]]: first a plan, then execution, then a check. Each step is easier to verify and correct.

## Common mistakes and myths

**"You need magic words."** ALL CAPS, threats and "this is VERY IMPORTANT" tend to hurt with modern models. Anthropic writes directly: newer models pay closer attention to the system prompt, and aggressive wording like "CRITICAL: You MUST…" makes the model overdo it. A calm "use this tool when…" is enough.

**"Don't do X."** Prohibitions work worse than a description of what you want. Instead of "don't write at length", say "answer in three sentences". Instead of "don't use Markdown", say "write in connected paragraphs".

**Contradictions.** "Be brief" in one place and "explain every step in detail" in another. The model will pick one of them, and not necessarily the one you wanted.

**Old tricks.** It used to be common to "start the answer for the model", which is [[prefill|prefill]]: you put in the first characters of the response. On newer Claude models, starting with generation 4.6, such a request returns an error. The format you need is now set with an instruction or with structured outputs.

**"The prompt is written, so it's done."** A prompt is code. It should be checked against a set of real examples, especially before switching models: what worked with one model may behave differently with another. This is what [[eval|evals]] are for.

**Too much of everything.** A three-page prompt with dozens of rules is also a mistake. Extra details dilute the model's attention. Keep what actually changes the result.

:::tip
Stuck with a prompt? Ask the model itself to improve it. Describe the task and what's wrong with the result; this is called [[meta-prompting|meta-prompting]] and it often gives a good draft.
:::

:::summary
1. A good prompt is a brief for a smart newcomer: context, data, a task with criteria, examples and a response format.
2. Specifics and explained reasons work better than caps lock, threats and prohibitions.
3. A prompt should be checked against real examples, like code: especially before switching models.
:::

Current as of December 2026. Sources: Anthropic — Prompting best practices (https://platform.claude.com/docs/en/build-with-claude/prompt-engineering/claude-prompting-best-practices); Anthropic — Structured outputs (https://platform.claude.com/docs/en/build-with-claude/structured-outputs).
