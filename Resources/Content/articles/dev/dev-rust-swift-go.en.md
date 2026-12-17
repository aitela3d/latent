---
id: dev-rust-swift-go
category: dev
title: Why Rust, Swift and Go
summary: Three modern compiled languages that increasingly show up alongside AI — in fast tools, native apps and servers. How they differ from Python and C++ and what that means for you.
minutes: 7
level: 2
diagrams: []
---

## Why you need to know this

Python rules in research, but the tools around neural networks are increasingly written in other languages. uv, which installs Python packages in seconds, is written in Rust. Ollama, Docker and the new TypeScript compiler are in Go. Native Mac apps, including this one, are in Swift. Understanding how these languages differ helps you know what to expect from a program: how it installs, how fast it is, and why it has no "Python problems."

:::analogy
If Python is a versatile car with a comfortable interior, then Rust is a racing car with strict safety rules, Go is a dependable work truck that starts in any weather, and Swift is Apple's own-brand car, perfectly fitted to its roads.
:::

## What they share: compilation and speed

All three languages are [[compiled-vs-interpreted|compiled]]: the code is translated ahead of time into a finished program for the processor. Two consequences follow.

**Speed.** Compiled code runs fast on its own, without an interpreter. That is why tools where speed matters get rewritten from Python into these languages.

**Easy installation.** A finished program is a single file or app. You don't need to install the right version of Python and keep track of dependencies. You download it from Releases or install it through Homebrew — and run it.

In addition, all three are [[memory-safety|memory-safe]]. Unlike C and C++, they don't let a program accidentally read or corrupt someone else's memory, which is the main source of crashes and vulnerabilities in old code.

## Rust: speed with no compromises

[[rust|Rust]] reached version 1.0 in May 2015. Its main idea is data ownership rules checked by the compiler. Many memory-handling errors in Rust can't even be compiled, and there is no garbage collector, so programs are both fast and predictable.

Where you will meet it:

- [[uv|uv]] — a Python package manager that, according to its authors, is 10–100 times faster than pip.
- Ruff — a linter and formatter for Python, also 10–100 times faster than its alternatives.
- Hugging Face tokenizers and the safetensors loader.

The price is complexity. The Rust compiler is strict, and it takes a long time to learn to write in it. But that doesn't get in your way: Rust programs arrive ready-made. Sometimes, when installing a package, pip tries to build Rust code from source — that means there is no ready-made build for your system, and it is easier to install a different version of the package.

## Swift: Apple's language

[[swift|Swift]] is the main language for apps on iPhone, iPad, Mac and Vision Pro. Together with SwiftUI it is used to describe interfaces, and Xcode builds the app. The language is open, and programs written in it can also be built for Linux and Windows, but it lives mainly in the Apple world.

Swift 6 strictly checks concurrent code: errors from simultaneous access to data are caught at compile time rather than showing up as strange crashes for the user. For neural networks, Apple has [[mlx|MLX]] — a machine learning framework that also has a Swift interface, so models can be run right inside an app.

An important nuance for working with agents: models write Swift noticeably worse than Python or TypeScript. There is less open-source Swift code, and Apple's APIs change often. So when generating Swift code, building and testing after every step are especially important.

## Go: simplicity for servers

[[go-lang|Go]] began to be designed at Google in 2007. The goal was a language for large server systems that compiles quickly, is easy to read, and handles thousands of simultaneous connections comfortably.

Where you will meet it:

- [[ollama|Ollama]] — which is why it installs as a single app and immediately brings up a local server.
- Docker and Kubernetes — the foundation of cloud infrastructure.
- TypeScript 7 — the TypeScript compiler was rewritten in Go, and according to the team it became roughly 10 times faster.

Go builds a program into a single file with no dependencies. Neural networks aren't trained in it, but the plumbing around models — servers, proxies, command-line utilities — is often written in Go.

## How to choose if you are building something yourself with an agent

- **A script for processing files, generation, working with APIs** — Python. It has the most libraries and examples.
- **A web interface** — TypeScript.
- **An app for Mac or iPhone** — Swift.
- **A utility that needs maximum speed** — Rust or Go. Go is simpler, Rust is faster and stricter.

Don't choose a language because it's trendy. An agent will produce a working result faster in Python than in Rust if speed isn't critical.

## Common mistakes and myths

**"Rust and Go will replace Python in AI."** They replace Python in the tools around AI, not in the research and training itself. There, Python still has the whole ecosystem.

**"Swift only works on Mac."** The language is open and builds for Linux and Windows; it's just that the main ecosystem is Apple's.

**"Go is called Golang."** The official name is just Go. Golang comes from the old site address golang.org and is handy for searching.

**"Memory-safe means bug-free."** It protects against a whole class of memory errors, but logic errors don't go anywhere.

:::summary
1. Rust, Swift and Go are compiled, memory-safe languages: programs in them are fast and install as a single file.
2. Rust is for ultra-fast tools like uv, Go is for servers and utilities like Ollama, Swift is for Apple apps.
3. For your own projects with an agent, choose the language by the task: Python for scripts, TypeScript for the web, Swift for Apple.
:::

Current as of December 2026. Sources: Rust 1.0 (https://blog.rust-lang.org/2015/05/15/Rust-1.0/); uv (https://docs.astral.sh/uv/); Ruff (https://docs.astral.sh/ruff/); Swift (https://www.swift.org/about/); Go FAQ (https://go.dev/doc/faq); TypeScript blog (https://devblogs.microsoft.com/typescript/); Ollama (https://github.com/ollama/ollama)
