---
id: dev-languages-map
category: dev
title: "A map of languages: who is for what"
summary: Python, JavaScript, Swift, Rust, Go, C++ and SQL — why there are so many programming languages and how to tell from a project's files what you are dealing with. No programming, just landmarks.
minutes: 7
level: 1
diagrams: []
---

## Why you need to know this

You don't write code, but you run into it all the time. A custom [[comfyui|ComfyUI]] node is .py files. A web interface built by an agent is .ts and package.json. [[ollama|Ollama]] arrives as a ready-made app, while [[llama-cpp|llama.cpp]] is offered as something to build from source. To avoid getting lost, it is enough to know which languages exist, what each one is for, and what that means for installing and running things.

The good news: in everyday work with neural networks you meet a dozen languages at most, and each has a clear role.

:::analogy
Programming languages are like the professional jargons of different trades. Doctors have Latin, sailors have their own commands, musicians have Italian markings in the score. You can talk about anything, but each trade finds its own language more convenient — and the language tells you right away which trade you've walked into.
:::

## What a programming language actually is

A [[programming-language|programming language]] is a strict, text-based way of telling a computer what to do. The processor understands only machine instructions, so there is always a translator between a person and the hardware. There are two approaches.

**Compilation.** The code is translated ahead of time into a finished program, all at once. This is how C, C++, Rust, Swift and Go work. The result is fast and runs on its own — you download it and open it.

**Interpretation.** The code is executed as it goes by a special program called a runtime. This is how Python and JavaScript work. They are easier to write and try out, but to run them you need the right version of the interpreter installed.

For more on the difference, see the card on [[compiled-vs-interpreted|compiled and interpreted languages]]. The takeaway for you is simple: a program in a compiled language usually arrives as a single app, while a Python project requires you to install Python and libraries.

## The languages you will meet

**[[python|Python]]** is the main language of AI. PyTorch, ComfyUI, the [[hugging-face|Hugging Face]] libraries and almost all research are written in it. Files are .py, dependencies are in requirements.txt or pyproject.toml. Python on its own is slow, but the heavy computation in neural networks is done by libraries written in C++ and [[cuda|CUDA]], and Python only gives the orders.

**[[javascript|JavaScript]]** and **[[typescript|TypeScript]]** are the languages of the web. Everything interactive in the browser is written in them, including the ComfyUI interface and chat apps. Outside the browser they are run by Node.js, and many agents and MCP servers are installed through npm. TypeScript adds type checking to JavaScript, and large projects are written in it.

**[[html|HTML]]** and **[[css|CSS]]** are not programming languages in the strict sense, but markup and styling for pages. Without them, though, there is no website, and neural networks often produce a ready-made demo as a single HTML file.

**[[swift|Swift]]** is Apple's language for Mac and iPhone apps. This app is written in it too.

**[[rust|Rust]]** is a fast, safe language for tools that need to run very quickly. For example, uv, the Python package manager, is written in Rust.

**[[go-lang|Go]]** is Google's simple language for servers and utilities. Docker and Ollama are written in it.

**[[c-cpp|C and C++]]** are the foundation. Operating systems, browsers, the cores of PyTorch and llama.cpp. They are the fastest, but also the most demanding of the programmer's care.

**[[sql|SQL]]** is the language for querying databases. Almost every app stores its data in a database that it talks to in SQL.

**[[bash-zsh|Bash and Zsh]]** are command-line languages. Every command in Terminal and every .sh script is written in them.

## How to find a project's language in a minute

Open the repository on GitHub and look at the files in the root:

- .py, requirements.txt, pyproject.toml — Python. You need the right version of Python and pip or uv.
- package.json, .js, .ts — JavaScript or TypeScript. You need Node.js.
- Cargo.toml, .rs — Rust. There are usually ready-made builds in the Releases section.
- go.mod, .go — Go. Ready-made files are often available too.
- .swift, .xcodeproj — an Apple app.
- CMakeLists.txt, .cpp — C++. If there is no ready-made build, you will need to compile it.

On a GitHub repository page there is a Languages bar on the right with percentages — a quick way to check.

## Which language is "best"

None. Languages are chosen for the task and the platform. An iPhone app is written in Swift because that is the most convenient way to work with Apple's system. A website is written in JavaScript because it is the only language every browser understands. Neural network research is written in Python because that is where all the libraries are. A utility that must run lightning fast is written in Rust or Go.

For working with agents, one more thing is worth knowing: language models write best in popular languages — Python, JavaScript, TypeScript — because there is the most of that code in their training data. In Swift and rarer languages there are noticeably more mistakes, and building and testing matter especially there.

## Common mistakes and myths

**"JavaScript is a simplified Java."** These are completely different languages. All they share is part of the name.

**"Python is slow, so generation in it is slow."** No. Python only manages the process, while the computation runs in libraries written in C++ and CUDA on the graphics card.

**"To use a program you need to know its language."** You don't. The language only hints at how to install it and where to look for errors.

**"HTML is a programming language."** It is markup: it has no conditions or calculations. A page's logic is added by JavaScript.

:::summary
1. Python is for AI, JavaScript and TypeScript are for the web, Swift is for Apple, Rust and Go are for fast tools, and C++ is the foundation under everything.
2. Compiled languages give you ready-made apps; interpreted ones need an installed runtime and libraries.
3. A project's language shows in the files in the repository root — and it determines what you need to install to run it.
:::

Current as of December 2026. Sources: Python FAQ (https://docs.python.org/3/faq/general.html); MDN JavaScript (https://developer.mozilla.org/en-US/docs/Web/JavaScript); TypeScript (https://www.typescriptlang.org/); Swift (https://www.swift.org/about/); Rust (https://www.rust-lang.org/); Go FAQ (https://go.dev/doc/faq); uv (https://docs.astral.sh/uv/)
