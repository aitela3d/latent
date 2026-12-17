---
id: agents-skills-subagents
category: agents
title: Skills, subagents and CLAUDE.md
summary: Three ways to teach an agent to work your way (project memory, skills on demand, and helpers with a clean context) and how to tell which one to choose.
minutes: 8
level: 2
diagrams: [subagents-orchestration]
---

## Why you need to know this

Every agent session starts from a blank slate. The model doesn't remember that yesterday you explained the project rules, how to run the tests, and why a certain folder must not be touched. You can repeat all this every time, or you can write it down once, and the agent will know on its own. Claude Code has three main mechanisms for this: [[claude-md|CLAUDE.md]], [[skills|skills]] and [[subagent|subagents]]. They solve different problems, and mixing them up is a common reason an agent works worse than it could.

## The main idea: what goes into the context, and when

All three mechanisms answer the same question: what knowledge should sit in the model's [[llm-context-window|context]], and when.

- **CLAUDE.md** is loaded into every session in full. It's the project's permanent memory.
- **A skill** sits "on a shelf": only its name and a short description are in the context, and the full text is loaded when it's needed.
- **A subagent** works in its own context and returns only a brief result to the main one.

:::analogy
Picture a new employee. CLAUDE.md is the note on their desk: short rules needed every day. Skills are the instruction folders in the cabinet: you pull out the right one when you start a specific job. Subagents are colleagues you can hand a separate assignment to and get a short report back.
:::

## CLAUDE.md: project memory

It's an ordinary Markdown file in the project root. Claude Code reads it at the start of every session. There are other levels too: a personal file for all projects in `~/.claude/`, and `CLAUDE.local.md` for notes the team doesn't need.

What to put in: build and test commands, non-obvious architectural decisions, prohibitions ("no third-party dependencies"), quirks of the environment. What to leave out: things the model will see in the code anyway, and long procedures.

Since the file is always loaded, its size directly costs context. The documentation advises keeping it to about 200 lines: a long file gets followed less well. And remember that CLAUDE.md is an instruction, not a guarantee. What must always happen is handled with [[hook|hooks]] or permissions.

If a project has no CLAUDE.md, Claude Code will read [[agents-md|AGENTS.md]], a common instruction format for different coding agents.

## Skills: knowledge on demand

A skill is a folder with a `SKILL.md` file: a short block of metadata at the start (a name and a description of when to use it), then the instructions, and scripts, templates and examples can sit alongside. "How to do a review by our rules", "how to build a presentation in the company style", "how to ship a release".

The main trick is progressive disclosure. Only the names and descriptions of skills are in the context all the time, a few dozen tokens each. The full text is loaded only when the model decides the skill fits the task. Reference files are read even later. So you can keep dozens of skills at almost no cost to the context.

You can call a skill manually as a [[slash-command|slash command]], `/skill-name`, or let the model apply it itself. The Agent Skills format is open: other tools support it too, and in October 2026 [[anthropic|Anthropic]] donated it to the Agentic AI Foundation. Skills, subagents, hooks and MCP servers can be packaged together into a [[plugin|plugin]] and handed out to a team.

## Subagents: helpers with a clean context

A subagent is a separate agent with its own system prompt, set of tools and permissions. The main agent hands it a side task: find all the places where a function is used, study the documentation, check the tests.

{{diagram:subagents-orchestration}}

The main value is context isolation. A search across a project can return hundreds of lines the main agent won't need again. A subagent does this work in its own window and returns a short result. The main context stays clean, and quality doesn't drop from [[context-rot|context overload]].

Two more benefits: several subagents can work in parallel, and each can be specialized. A reviewer gets read-only access and a strict critic's prompt; a searcher gets a fast, cheap model.

## What it looks like in practice

Latent itself is built exactly this way. CLAUDE.md holds the project rules: no Liquid Glass, all strings through the localization system, what counts as done. PROGRESS.md serves as memory between context compactions. The English versions of cards and articles are written by subagents on the Sonnet model: each gets an assignment, works in its own context and returns a short report with its doubts. The main conversation isn't clogged with hundreds of lines of translation.

## What to choose

- **Needed in every session, and short** → CLAUDE.md.
- **A long procedure for particular tasks** → a skill.
- **A lot of reading for a short conclusion, or independent parts of the work** → a subagent.
- **A rule that must never be broken** → a hook or permission settings, not text.

## Common mistakes and myths

**"I'll put everything in CLAUDE.md."** A thousand-line file eats context in every session and is followed less well. Move long procedures into skills.

**"A subagent knows what we talked about."** No: it doesn't see the history of the main conversation. Everything it needs has to be passed in the assignment.

**"More subagents means faster and better."** Every subagent spends tokens. A small task is cheaper to do yourself, and systems of many agents use several times more tokens than a single one.

**"A skill from the internet is safe."** A skill is instructions and sometimes code that the agent will follow. Read it before installing.

:::summary
1. CLAUDE.md is short, permanent project memory loaded into every session.
2. Skills sit on a shelf and are loaded on demand, so you can keep dozens of them.
3. Subagents do bulky work in their own context and return a result, keeping the main context clean.
:::

Current as of December 2026. Sources: Claude Code — Memory (https://code.claude.com/docs/en/memory); Claude Code — Skills (https://code.claude.com/docs/en/skills); Claude Code — Subagents (https://code.claude.com/docs/en/sub-agents); Anthropic — How we built our multi-agent research system (https://www.anthropic.com/engineering/multi-agent-research-system).
