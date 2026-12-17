---
id: dev-why-python-ai
category: dev
title: Why AI speaks Python
summary: How a simple, not-the-fastest language became the standard for neural networks, what that means in practice — versions, packages, environments — and how not to drown in ComfyUI dependencies.
minutes: 8
level: 1
diagrams: []
---

## Why you need to know this

[[comfyui|ComfyUI]], PyTorch, Diffusers, Transformers, [[lora|LoRA]] training scripts, notebooks in Colab — all of it is Python. When a node won't load, when an installation fails with a long error, when a README demands "Python 3.12" — you are dealing with quirks of this particular language. Understanding how versions, packages and environments work in Python removes most installation problems.

:::analogy
Python in the AI world is an airport dispatcher. It doesn't fly the planes itself and doesn't run faster than anyone, but it coordinates powerful machines so that everything takes off on time. The heavy lifting is done by the "planes" — libraries in C++ and CUDA — while the dispatcher tells them what to do and when.
:::

## How Python became the main one

[[python|Python]] appeared in 1991 as a language that is easy to write and read. Scientists took to it: you can quickly test an idea without thinking about memory and types. Libraries for computation grew around it — NumPy, then tools for data analysis and machine learning.

When the deep learning era began, researchers were already writing in Python, and new frameworks were built for it. PyTorch became the standard in research, [[hugging-face|Hugging Face]] released Transformers and Diffusers, and Jupyter notebooks appeared for experiments. Every new project chose Python because everyone else was already there. That is how an ecosystem works: the winner is not the fastest language but the one with the most ready-made solutions and people.

## "Slow, but fast"

A loop in pure Python really is dozens of times slower than in C. But in neural networks almost all the time goes into multiplying huge matrices, and that is done by libraries in C++ and [[cuda|CUDA]] right on the graphics card. Python merely says: "load the model, do 30 steps, save the picture." That is why the speed of the language itself barely affects generation.

Where Python does slow things down, fast parts are swapped in. The package manager [[uv|uv]] and the Hugging Face tokenizers are written in Rust. Starting with version 3.13, Python has a build without the global lock called the GIL, which lets several threads run in parallel.

## Python versions

As of December 2026 the latest version is Python 3.15, but many projects require 3.10–3.12. The reason is libraries: builds of PyTorch and other heavy packages come out for specific interpreter versions, and not everything supports the newest one right away.

The rule is simple: install the version the project's README asks for. You don't need to touch the system Python on a Mac — the version you need is installed separately through uv, Homebrew or the official installer. The commands `python3 --version` and `which python3` help you check which version will run.

## Packages and environments

Libraries are installed with the [[pip|pip]] manager from the PyPI catalog. A project's list of required packages is in [[requirements-txt|requirements.txt]] or pyproject.toml.

The main trap is that everything gets installed into one shared Python. Project A needs numpy 1.x, project B needs 2.x, and installing one breaks the other. The solution is a [[venv|virtual environment]]: a separate folder of libraries for each project.

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

uv does the same thing faster and can even download the right Python version itself. For ComfyUI Desktop, the app prepares the environment itself.

## Dependency hell in ComfyUI

ComfyUI has hundreds of custom nodes, and all of them install their libraries into one environment. One node requires a strict version of transformers, another requires a different one. This is [[dependency|dependency hell]].

How to stay calm:

1. Before installing a node, open its requirements.txt. If it pins torch or numpy to an exact version, be wary.
2. Install new nodes one at a time and check that your old workflows still work.
3. Keep a list of the versions in a working setup: `pip freeze > working.txt`.
4. For experiments, set up a second copy of ComfyUI with its own environment.

## How to read Python errors

When something crashes, Python prints a [[stack-trace|traceback]] — the chain of calls that led to the error. You should read it from the end: the last line says what happened.

- `ModuleNotFoundError` — the library isn't installed, or it is installed in a different environment.
- `ImportError` — the library is there, but it's the wrong version.
- `OutOfMemoryError` — there wasn't enough video memory.
- `FileNotFoundError` — the path is wrong, or the model hasn't been downloaded.

The lines above show which file the error came from. If there is a path into custom_nodes, you know which node is to blame.

## Common mistakes and myths

**"The newer the Python, the better."** For AI projects, no. A new version may not yet be supported by PyTorch and the nodes. Use the one given in the README.

**"sudo pip install will fix the permissions problem."** That installs packages into the system Python and can break it. Use a virtual environment.

**"pip and python always refer to the same Python."** Not always. It is safer to write `python -m pip install`, so the package definitely lands where you run the program from.

**"If the installation finished without errors, everything works."** pip can warn about a version conflict and still finish the installation. Read the warnings — that is exactly how neighboring nodes break.

:::summary
1. Python won in AI thanks to its ecosystem: PyTorch, Hugging Face, Jupyter. The heavy computation is done by libraries in C++ and CUDA.
2. Install the Python version the project asks for, and keep each project's libraries in its own virtual environment.
3. A traceback is read from the end, and dependency conflicts are the main cause of breakage in ComfyUI.
:::

Current as of December 2026. Sources: Python downloads (https://www.python.org/downloads/); Python FAQ (https://docs.python.org/3/faq/general.html); Free-threaded Python (https://docs.python.org/3/howto/free-threading-python.html); venv (https://docs.python.org/3/library/venv.html); pip (https://pip.pypa.io/en/stable/); uv (https://docs.astral.sh/uv/)
