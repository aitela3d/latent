---
id: agents-what-is-agent
category: agents
title: Agent vs chatbot
summary: How an agent differs from an ordinary chat with a model, how its work cycle is built, and when you really need an agent.
minutes: 7
level: 1
diagrams: [agent-loop-cycle]
---

## Why you need to know this

The word "agent" is now stuck onto everything, from a chatbot on a website to systems that write code for hours without a human. Because of this it's easy to get confused about what exactly you're buying, launching or configuring. And the difference is practical. A chat answers, an agent does. When you work in Claude Code, you're already managing an agent, and understanding how it's built helps you set tasks so that it doesn't wander.

## The main idea: tools in a loop

The most compact definition was proposed in 2025 by developer Simon Willison: an LLM agent runs tools in a loop to achieve a goal. Three parts: **tools**, a **loop** and a **goal**.

An ordinary chatbot works on a "question, answer" scheme. You write, the model replies with text, and that's it. Even if the answer is excellent, you'll be the one acting next: copying the code, running it, looking at the error, coming back with a new question.

An [[agent|agent]] takes this running around on itself. It can [[tool-use|call tools]] (read files, run commands, search the internet), see the results and decide for itself what to do next. And so on many times in a row, until the task is done.

:::analogy
A chatbot is a consultant on the phone: it will tell you what to do, but won't do anything with its own hands. An agent is a technician who has come to the site: they look around, try things, check, and tell you when it's done.
:::

## How the loop works

{{diagram:agent-loop-cycle}}

1. The task goes into the context together with the system prompt, the tool descriptions and the project instructions.
2. The model reads all of this and decides: answer right away or call a tool.
3. The program around the model, the [[harness|harness]], carries out the call: opens a file, runs the tests.
4. The result is added to the context, and the model again decides what comes next.
5. When the model considers the task done, it replies without a tool call, and the loop ends.

This is the [[agent-loop|agent loop]]. The model here is the "brain", and the hands and eyes are provided by the program. That's why the same model can be either a simple chat or a powerful agent: it all depends on which tools it was given.

## Agent or workflow

In its article "Building effective agents", [[anthropic|Anthropic]] separates two approaches. In a **workflow**, the sequence of steps is written in advance in code: first extract the data, then verify it, then write the email. The model carries out the steps but doesn't decide what they are. In an **agent**, the model itself chooses which tools to call and in what order.

The same article's advice: start with the simplest solution. If a task can be described with fixed steps, a workflow is more reliable, cheaper and more predictable. An agent is needed where the path is unknown in advance: finding the cause of a bug in an unfamiliar project, researching a topic, making sense of someone else's code. More in the card [[workflow-vs-agent|workflow vs agent]].

## What it looks like in practice

**Claude Code** is a [[coding-agent|coding agent]]. You ask "add a sound toggle to the settings", and it finds the right files on its own, edits them, runs the build, looks at the errors, fixes them and runs again.

**Computer and browser agents** ([[computer-use|computer use]], [[browser-agent|browser agents]]) work through screenshots, clicks and typing, where a program has no [[api|API]].

**Background agents** ([[background-agent|background agents]]) work in the cloud without an open window: you set a task and later look at the finished result.

The longer the task, the harder it is for an agent. The organization METR measures how long a task (by human standards) agents solve reliably, and by its March 2025 estimate, this length for the best models had been doubling roughly every seven months for six years, while fitting only the 2024–2025 data gives an even faster trend. Hence the interest in [[long-horizon|long-horizon]] tasks.

## The price of independence

Agents have a downside:

- **Tokens.** Every step is a new request with a growing context. Anthropic estimated that agents use about 4 times more tokens than an ordinary chat, and multi-agent systems about 15 times more.
- **Errors accumulate.** If each step is correct with a probability of 99%, then 100 steps in a row without a mistake happen in only about a third of cases.
- **Risks of actions.** An agent may delete the wrong file or send the wrong email. That's why there are [[permission-modes|permission modes]], [[sandbox|sandboxes]] and confirmation by a human: [[human-in-the-loop|human-in-the-loop]].

## Common mistakes and myths

**"An agent is a special model."** No, it's a model plus tools plus a loop. The "agentic" quality is created by the program around the model.

**"An agent is always better than a chat."** For the question "how do I translate this" you don't need an agent. For a task with clear steps, a workflow is often better.

**"You can give an agent a task without details."** The more independent the executor, the more important a clear goal and a criterion for "done". Otherwise it will confidently do the wrong thing.

**"The agent checked it itself, so it's all correct."** An agent can "fit" the tests to its own code. You still need to look at the result.

:::summary
1. An agent is a model that calls tools in a loop until it reaches its goal; a chat only answers.
2. If the steps are known in advance, a workflow is more reliable; an agent is needed when the path has to be found.
3. Independence costs tokens and carries risks: you need clear tasks, permissions and a check of the result.
:::

Current as of December 2026. Sources: Simon Willison — I think “agent” may finally have a widely enough agreed upon definition to be useful jargon now (https://simonwillison.net/2025/Sep/18/agents/); Anthropic — Building effective agents (https://www.anthropic.com/engineering/building-effective-agents); Anthropic — How we built our multi-agent research system (https://www.anthropic.com/engineering/multi-agent-research-system); METR — Measuring AI Ability to Complete Long Software Tasks (https://metr.org/blog/2025-03-19-measuring-ai-ability-to-complete-long-tasks/).
