---
id: agents-mcp
category: agents
title: MCP, the USB port for AI
summary: How one open protocol lets you connect GitHub, Notion, Blender or ComfyUI to a model, and why connected servers should be treated like someone else's code.
minutes: 8
level: 1
diagrams: [mcp-architecture]
---

## Why you need to know this

You already use [[mcp|MCP]], even if you haven't noticed. When Claude Code controls Blender, generates images through [[comfyui|ComfyUI]] or reads tasks from a tracker, an MCP server is almost always behind it. In [[claude|Claude]]'s settings these are called [[connector|connectors]]. If you understand how MCP works, you'll know what exactly you're connecting, what the risks are, and why an agent starts working worse after a dozen connections.

## The main idea: a shared plug

Before MCP, every integration was written separately. Want a chatbot to work with [[github|GitHub]]? Write a plugin for that bot. Want the same thing in a code editor? Write another one. Ten apps and a hundred services make a thousand integrations.

MCP (Model Context Protocol) offers a shared plug. A service is packaged once as an MCP server, and any app that supports MCP can use it. The "M apps × N services" problem turns into "M + N".

:::analogy
Before USB, every device had its own connector: one for the printer, another for the mouse, another for the keyboard. USB made a single port for everything. MCP is the same kind of port for AI: any service connects to any app that understands the protocol.
:::

[[anthropic|Anthropic]] introduced the protocol in November 2024. Other companies and tools quickly adopted it, and in December 2025 Anthropic donated MCP to the Agentic AI Foundation under the Linux Foundation, so that the standard would stay neutral. By the end of 2025, the official MCP SDKs for [[python|Python]] and TypeScript were being downloaded more than 97 million times a month.

## How it's built

{{diagram:mcp-architecture}}

MCP has three roles: the [[mcp-host-client-server|host, client and server]]:

- **Host**: the app you use, such as Claude Code, Claude Desktop or a code editor. It holds the model, decides which servers to connect, and asks your permission for actions.
- **Client**: a component inside the host. Each server gets its own client and its own connection, so servers can't see each other: the GitHub server doesn't know what the email server is doing.
- **Server**: a separate program that gives access to a service such as GitHub, Notion, Blender or a database.

Servers offer three kinds of capabilities, the [[mcp-primitives|MCP primitives]]. They differ in who controls them:

- **Tools**: functions the model calls, like "create a task" or "render the scene".
- **Resources**: data the app attaches, such as files or database records.
- **Prompts**: ready-made templates the user picks, for example as a slash command.

In practice, most servers mostly provide tools.

The client and server talk in JSON-RPC messages over one of two [[mcp-transports|transports]]. **stdio** is for local servers: the host launches the server as a program on your computer. **Streamable HTTP** is for remote ones: the server runs on the internet, and sign-in often goes through OAuth, so the app gets access to your account without seeing your password.

## What it looks like in practice

**Claude Code.** Servers are added with the `claude mcp add` command or a project settings file. After that, the model sees their tools next to the built-in ones and calls them when a task requires it.

**Claude in the browser and on desktop.** Connectors are switched on in settings: you pick a service from the catalog, sign in to your account, and you're done. These are the same remote MCP servers, just with a "Connect" button.

**Your own tools.** Blender and ComfyUI have MCP servers that let an agent build scenes and run generations. The agent sees the list of nodes or objects, calls a tool, and the result appears in the program.

**Your own server.** If the one you need doesn't exist, you can write it in an evening in Python or TypeScript using the official SDKs. Often it's just a wrapper around a service's API.

## Security and cost

**A server is code.** A local MCP server runs on your computer with your permissions. A remote one gets access to your account in the service. Install servers only from trustworthy sources.

**Data is untrusted content.** An email, ticket or web page returned by a server may contain a hidden instruction for the model. This is [[prompt-injection|prompt injection]]. That's why dangerous actions such as sending or deleting should be left behind a confirmation.

**Context is not infinite.** Every connected server adds descriptions of its tools to the model's context. A dozen servers with hundreds of tools eat a lot of tokens and confuse the model: it starts picking the wrong tool. It's better to turn off servers you don't need, and modern hosts can load descriptions as needed.

## Common mistakes and myths

**"MCP is an Anthropic product."** It's an open protocol governed by the Linux Foundation. Apps from many companies support it.

**"MCP replaces APIs."** No. An MCP server usually is a wrapper around a service's API. The protocol standardizes how a model learns about tools and calls them.

**"More servers means a smarter agent."** The opposite: extra tools distract the model. Connect what you need for the current job.

**"MCP and A2A are the same thing."** MCP connects an agent to tools and data; [[a2a|A2A]] connects agents to each other. The second is noticeably rarer.

:::summary
1. MCP is an open protocol through which any AI app connects to any service via an MCP server.
2. The host holds the model and has one client per server; servers provide tools, resources and prompts.
3. A connected server is someone else's code with access to your data: install vetted ones, keep dangerous actions behind confirmation, and turn off what you don't need.
:::

Current as of December 2026. Sources: MCP specification 2026-07-28 (https://modelcontextprotocol.io/specification/2026-07-28); Anthropic — Introducing the Model Context Protocol (https://www.anthropic.com/news/model-context-protocol); Anthropic — Donating the Model Context Protocol and establishing the Agentic AI Foundation (https://www.anthropic.com/news/donating-the-model-context-protocol-and-establishing-of-the-agentic-ai-foundation); Claude Code — MCP (https://code.claude.com/docs/en/mcp).
