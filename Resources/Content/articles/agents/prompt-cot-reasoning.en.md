---
id: prompt-cot-reasoning
category: agents
title: Chain of Thought and thinking models
summary: Why models answer better when they first "think out loud", how this idea turned into thinking models, and how to control the depth of their reasoning.
minutes: 7
level: 2
diagrams: []
---

## Why you need to know this

Model interfaces long ago gained switches like "think longer", APIs gained thinking and effort parameters, and announcements are full of the words "reasoning model". Behind all of this is one idea: a model solves hard tasks better if it first writes down its line of reasoning. Once you understand how it works, you can choose a mode deliberately: where thinking pays off, and where it only costs time and money.

## The main idea: scratch paper for the model

A language model generates its answer one [[token|token]] at a time, and for each token it has roughly the same amount of computation. A multi-step task can't be solved "in a single token": if you demand an answer right away, the model is forced to guess. But when it first writes down intermediate conclusions, each next token can see the previous steps. The written-out reasoning becomes working memory.

:::analogy
Try multiplying 47 × 38 in your head and naming the answer immediately. It's hard. On paper, in columns, it's easy. The paper doesn't make you smarter; it gives you room for intermediate results. Chain of Thought is the same paper for a model.
:::

## How it was discovered

In 2022, two papers made the idea famous. Researchers led by Jason Wei showed that if you give a model a few examples with step-by-step solutions in the prompt, large models do much better at arithmetic and logic. This was named [[chain-of-thought|chain-of-thought]], a chain of reasoning.

The same year, a team led by Takeshi Kojima found that examples aren't even necessary. A single phrase, "Let's think step by step", noticeably raised accuracy without any samples. This is how zero-shot CoT appeared.

## From a trick to thinking models

Next, the idea was built into training itself. Models began to be trained with reinforcement learning, including on tasks with a verifiable answer (math, code), to first write a long line of reasoning and only then the answer. This is how thinking models appeared: at [[anthropic|Anthropic]] it's called [[extended-thinking|extended thinking]], at [[openai|OpenAI]] reasoning models, at Google thinking.

The principle was named test-time compute: quality grows not only with model size and training, but also with how much computation you spend at the moment of answering. The longer the model thinks about a hard task, the higher the chance of solving it correctly.

In the [[api|API]] for current [[claude|Claude]] models there is an adaptive mode: the model decides for itself how much to think. The depth is regulated by the [[effort|effort]] parameter, with five levels from low to max. The old approach with a fixed token budget for thinking has been removed on newer models, and on some models thinking can't be turned off entirely, only reduced with effort.

## What it looks like in practice

**In chat.** The "think longer" switch turns on thinking. For the question "how do I translate this word" you don't need it; for "find the error in this calculation" it's very useful.

**In Claude Code.** The agent thinks not only at the start but also between tool calls: it looks at a test result, thinks, and decides what to do next. The effort level sets how thoroughly it will explore the project and double-check itself.

**In the API.** Thinking is billed as output tokens even if you don't see it: with Claude the raw reasoning isn't returned, and on Claude 5 and newer models the thinking block by default arrives empty or with a short summary. Thinking blocks must be passed back into the history unchanged, otherwise the model loses the thread, and the request may fail with an error.

**Without a thinking mode.** For models without built-in thinking, classic CoT still works. A convenient form is to ask the model to reason inside `<thinking>` tags and give the result in `<answer>`: a program can then cut out just the answer.

## How to choose the thinking level

- **It pays off:** math, planning, debugging, complex code, long agentic tasks, analysis of documents with contradictions.
- **It doesn't pay off:** short answers, translation, classification, bulk processing where speed matters.
- **Start with a moderate level** and raise it only if testing on real examples shows a gain.
- **Compare fairly:** a strong model at low effort is often better than a weak model at high effort. Count the price of a solved task, not of a single request.

## Common mistakes and myths

**"The reasoning shows how the model actually thought."** Not necessarily. Anthropic's 2025 research showed that thinking models often don't mention in their reasoning a hint they actually used. The written steps help quality, but you can't fully trust them as an explanation.

**"A thinking model still needs to be told 'think step by step'."** Almost never: the reasoning is built in. It's more useful to describe the task and the criteria clearly.

**"More thinking is always better."** On simple tasks a model can "overthink": spend time and sometimes drift away from the obvious answer. The delay before the first word also grows, so the user stares at an empty screen for longer.

**"Effort is the same as a length limit."** No. [[max-tokens|max_tokens]] is a hard cut-off of the response that the model doesn't know about. Effort changes behavior: how much to think, how many tools to call, how thoroughly to check.

:::summary
1. Chain of Thought works because the written steps become the model's working memory.
2. Thinking models built this idea into training; with Claude, the depth of thinking is set by effort.
3. Thinking pays off on hard tasks and is unnecessary on simple ones; its text is not an exact explanation of how the model reached its answer.
:::

Current as of December 2026. Sources: Wei et al., Chain-of-Thought Prompting Elicits Reasoning in Large Language Models (https://arxiv.org/abs/2201.11903); Kojima et al., Large Language Models are Zero-Shot Reasoners (https://arxiv.org/abs/2205.11916); Anthropic — Reasoning models don’t always say what they think (https://www.anthropic.com/research/reasoning-models-dont-say-think); Anthropic — Extended thinking (https://platform.claude.com/docs/en/build-with-claude/extended-thinking) and Effort (https://platform.claude.com/docs/en/build-with-claude/effort).
