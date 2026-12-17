---
id: agents-harness
category: agents
title: Harness: why one model works differently in different programs
summary: What the wrapper around a model is, what layers it consists of, and why an agent "acts dumb" more often because of it than because of the model itself.
minutes: 7
level: 2
diagrams: [harness-layers]
---

## Why you need to know this

You've surely noticed that the very same [[claude|Claude]] model behaves differently in a chat on the website, in Claude Code and in some code editor. In one place it neatly edits the project and runs the tests by itself; in another it gets confused and rewrites things it shouldn't. It's not that "the model is dumber today". The difference is the program around the model. It's called the [[harness|harness]], and understanding how it's built is useful to anyone who works with agents.

## The main idea: engine and car

A model can do one thing: read text and continue it. Everything else (which tools are available to it, what it sees in its context, what it's allowed to do, how you communicate with it) is decided by the harness.

:::analogy
The model is the engine, the harness is the rest of the car: gearbox, steering wheel, brakes, dashboard. The same motor in a race car and in a truck behaves in completely different ways.
:::

The word itself means the gear that lets you hitch an animal's strength to useful work, and that is what the harness does with the model's power. In research papers people more often say scaffold.

## The layers of a harness

{{diagram:harness-layers}}

**System prompt.** The role, the rules, the description of the tools and the working style. For coding agents it can take thousands of tokens: how to search for files, when to ask permission, how to present changes. More in [[system-prompt|system prompt]].

**Tools.** What the model can do: read and edit files, run commands, search the internet, call [[mcp|MCP servers]] and [[subagent|subagents]]. *How* a tool is described and what it returns matter too. A tool that dumps ten thousand lines of log clutters the context and throws the model off.

**Context management.** What the model sees at each moment: project instructions from [[claude-md|CLAUDE.md]], [[skills|skills]] as needed, [[compaction|compaction of the history]] when the window fills up. This is one of the most delicate parts; more in the article on context engineering.

**Safety.** [[permission-modes|Permission modes]], the [[sandbox|sandbox]], [[hook|hooks]] that block dangerous commands. This layer decides what the agent does on its own and what only with your consent.

**Interface.** Terminal, IDE, desktop app, web. It determines how you see the agent's work and how you step in.

## What it looks like in practice

**A chat on the website vs Claude Code.** In the chat, the harness is built for conversation: the tools are web search, working with uploaded files and [[connector|connectors]], and the system prompt tunes it toward explanations and clarifying questions. In Claude Code the tools are different (project files, terminal, tests) and the prompt tunes it toward action. That's why the same model in a chat is more willing to reason and ask questions, while in Claude Code it gets straight to work.

**Claude Code, Codex, Cursor.** These are different harnesses. Each has its own behavior model: one is more inclined to plan, another edits right away, a third asks more often. Even with the same model inside, the results on one task will be different.

**Benchmarks.** On SWE-bench and similar tests, one model with different wrappers scores different percentages. That's why researchers state the model and the scaffold separately, and numbers from different announcements aren't always comparable. More in [[swe-bench|SWE-bench]].

**Your own agent.** If you build an agent yourself, the Claude Agent SDK gives you the ready-made Claude Code harness as a library: tools, loop, context, permissions. You don't have to write everything from scratch.

**Latent.** Even this project is an example of harness configuration: CLAUDE.md sets the rules, PROGRESS.md serves as memory between context compactions, and subagents do the translations in a separate context.

## Where harnesses are heading

The trend of recent years is "thin" wrappers. It used to be that rigid scripts were built around models: step 1, step 2, a check. Now models are given simple universal tools (a terminal, reading and editing files, search) and trusted with the planning. Strong models cope better with flexibility than with pre-designed chains.

But "thin" doesn't mean "empty". The most valuable thing in a good harness is the details: how the history is compressed, what the tools return, when the agent stops and asks, how the permissions are set up.

## Common mistakes and myths

**"The agent acts dumb, so the model is bad."** Often the harness is to blame: contradictory instructions, a clogged context, poorly chosen tools. Before changing the model, look at what the agent sees.

**"The best model = the best agent."** A strong model in a weak wrapper can lose to a slightly weaker model in a good one. It's worth choosing the pairing, not just the model.

**"Harness settings are a minor thing."** A short, precise CLAUDE.md, sensible permissions and a couple of hooks change the quality of the work more than you'd think.

**"The more tools, the better."** Every tool description takes up context, and similar tools confuse the model. It's better to have a few well-described ones.

:::summary
1. The harness is everything around the model: system prompt, tools, context management, safety and interface.
2. That's why one model works differently in different programs, and benchmark numbers depend on the wrapper.
3. If an agent works badly, first check what it sees and what it uses, and only then change the model.
:::

Current as of December 2026. Sources: Anthropic — Building effective agents (https://www.anthropic.com/engineering/building-effective-agents); Claude Agent SDK overview (https://code.claude.com/docs/en/agent-sdk/overview).
