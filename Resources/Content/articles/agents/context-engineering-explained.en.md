---
id: context-engineering-explained
category: agents
title: The context window and context engineering
summary: What fits into a model's "working memory", why quality drops long before it fills up, and how to keep only what's needed in the context.
minutes: 8
level: 2
diagrams: [context-window-contents]
---

## Why you need to know this

You've surely noticed that at the start of a long session an agent works great, but a couple of hours later it begins to forget agreements, mix up files and repeat mistakes. It's not tiredness, since models don't have any. It's the context: it's stuffed with old logs, failed attempts and outdated versions of the code. The skill of managing what the model sees is called context engineering, and for working with agents it's arguably the main practical skill.

## The main idea: the model has no memory, only a window

A model doesn't remember past requests. A chat or agent sends it the entire conversation again every time: the system prompt, the history, the tool results. The limit on how many [[token|tokens]] fit into one request is the [[llm-context-window|context window]]. For current [[claude|Claude]] models, as of December 2026, it's 1 million tokens, and for some it's 200 thousand.

:::analogy
The context window is a work desk. Everything lying on it, the model sees and takes into account. What isn't on the desk doesn't exist for it. But a cluttered desk is bad too: it's harder to find the right paper among a hundred than among five.
:::

## What's in the window

{{diagram:context-window-contents}}

For an agent, the window is filled with:
- the system prompt and the descriptions of all tools, including MCP servers;
- CLAUDE.md, rules and loaded skills;
- the message history;
- tool results: files read, logs, pages. These usually take up the most;
- thinking blocks and the answer itself.

## Why a big window doesn't save you

A million tokens is several thick books. It might seem you can just put everything in. But the advertised window and the useful window are different things.

The 2023 study "Lost in the Middle" showed that models use information from the beginning and end of the context better and information from the middle noticeably worse. In the 2024 RULER benchmark, of the models that claimed a window of 32 thousand tokens or more, only half kept satisfactory quality at that length. A 2025 Chroma report tested 18 models, and all of them changed in quality as input length grew, even on simple tasks.

This phenomenon is called [[context-rot|context rot]]. Each unnecessary fragment blurs the model's attention a little, and the most harmful are pieces that resemble what's needed: an old version of a function, a neighboring section of the documentation.

There's a money side too: every request pays again for all the input tokens. An agent makes dozens of requests, and a bloated history is expensive.

## Context engineering

[[context-engineering|Context engineering]] is the work on what gets into the window. [[anthropic|Anthropic]] states the goal this way: find the smallest set of the most useful tokens that produces the desired result. Prompt engineering is part of this work, the part responsible for instructions.

The main techniques:

**Selection on the way in.** Don't load everything up front; pull things in as needed: the agent keeps file paths and looks up what it needs instead of reading the whole project. For large knowledge bases, there's [[rag|RAG]].

**Compressing the history.** [[compaction|Compaction]] replaces the older part of the conversation with a brief summary. In Claude Code it kicks in automatically at a threshold, or manually with the `/compact` command, where you say what to keep.

**External memory.** Important things are written to files that survive any compaction: CLAUDE.md, a progress file, notes. Claude Code re-reads CLAUDE.md from disk after compaction.

**Isolation.** A [[subagent|subagent]] reads a lot in its own window and returns only a short result to the main one.

**Good tools.** Compact responses, clear descriptions, no overlapping functions. A tool that returns ten thousand lines of log eats the budget fastest.

**Ordering for the cache.** Stable things (the system prompt, tools, large documents) go at the beginning, changeable things at the end. Then [[prompt-caching|prompt caching]] works: the repeating start of a request is processed once and costs only a small fraction of the normal price.

## What it looks like in practice

- **A new task means a new session.** Don't continue a chat about a bug in the settings to discuss the design of a new feature.
- **Compact during pauses.** It's better to call `/compact` yourself between subtasks than to wait for automatic compaction in the middle of a complex edit.
- **Don't read giant logs in full.** Ask the agent to find the error in them.
- **Turn off MCP servers you don't need.** Each one adds tool descriptions to every request.
- **Keep decisions in files.** Latent works exactly this way: progress is written in PROGRESS.md, so compacting the history breaks nothing.

## Common mistakes and myths

**"More context means a better answer."** Often the opposite: extra material distracts. Five relevant files are better than fifty "just in case".

**"The model remembers the previous conversation."** No. If something didn't make it into the current request, the model doesn't know it. The memory features in apps are also just slipping notes into the context.

**"The cache is memory."** The cache only speeds up and cheapens processing of the same start of a request. The model doesn't "remember" more because of it.

**"Compaction is free."** The summary is written by the model, and details get lost. After compaction, the agent may forget a nuance you agreed on an hour ago, which is why important things are written to files.

:::summary
1. The context window is everything the model sees in a single request; it has no memory between requests.
2. Quality drops long before the window is full, so keep only what's needed in it.
3. The main techniques: loading on demand, compacting the history, memory in files, subagents, and ordering for the cache.
:::

Current as of December 2026. Sources: Anthropic — Effective context engineering for AI agents (https://www.anthropic.com/engineering/effective-context-engineering-for-ai-agents); Claude API — Context windows (https://platform.claude.com/docs/en/build-with-claude/context-windows); Claude Code — Context window (https://code.claude.com/docs/en/context-window); Liu et al., Lost in the Middle (https://arxiv.org/abs/2307.03172); Hsieh et al., RULER (https://arxiv.org/abs/2404.06654); Chroma — Context Rot (https://research.trychroma.com/context-rot).
