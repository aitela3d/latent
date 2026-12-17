---
id: local-tools
category: local
title: llama.cpp, Ollama, LM Studio, MLX — who is who
summary: What layers make up running a model locally on a Mac, and where llama.cpp, Ollama, LM Studio, MLX, Open WebUI and vLLM fit in. Which of them to install, why, and why a model from one program is not visible in another.
minutes: 8
level: 1
diagrams: [local-stack]
---

## Why you need to know this

In the world of local models, about ten names keep showing up together: llama.cpp, Ollama, LM Studio, MLX, GGUF, Open WebUI, vLLM. It is easy to take them for competitors you have to choose between. But most of them are different floors of the same building, and many work great together.

Once you see who sits on which floor, it becomes clear what to install, why you might need two programs at once, and why one of them "doesn't see" a model downloaded for another.

## Five floors

:::analogy
Running a model locally is like a café. The customer talks to the waiter: that is the interface. The waiter passes the order to the kitchen through a hatch: that is the local server. In the kitchen a cook is working: the engine. He cooks from a recipe: the model file. And it all happens in a particular kitchen with a stove and a fridge: the hardware of your Mac.
:::

{{diagram:local-stack}}

- **Interface**: where you talk to the model. A chat in the browser such as [[open-webui|Open WebUI]], an app window, a code editor, an agent.
- **Local server**: a program that listens on an address at [[localhost|localhost]] and accepts requests in the [[openai|OpenAI]] format. Thanks to this, any interface can connect to any server.
- **[[inference-engine|Engine]]**: loads the weights into memory and does the computing. On a Mac this is almost always llama.cpp or MLX.
- **Model file**: [[gguf|GGUF]] for llama.cpp, or a model in the MLX format.
- **Hardware**: the [[unified-memory|unified memory]] and graphics cores of [[apple-silicon|Apple Silicon]].

## Who is who

**[[llama-cpp|llama.cpp]]** is an engine and a set of programs: a chat in the terminal, a server, and tools for quantization and benchmarking. It runs on almost any hardware and is the first to get support for new models. Version 1.0 came out in November 2026. You need a terminal and flags, but you get full control.

**[[ollama|Ollama]]** is a wrapper that hides the settings. One command downloads a model and runs it, and the server on port 11434 works in the background. Ollama runs GGUF files through llama.cpp, and MLX versions of models (marked mlx in the name) on its own MLX engine. It is the best choice when other programs need the model: an agent, an editor, Open WebUI.

**[[lm-studio|LM Studio]]** is an app with a window: model search, visible quants and their sizes, settings with the mouse, a chat, and a server on port 1234. On a Mac it supports both engines, llama.cpp and MLX, so it is easy to compare one model in two formats.

**[[mlx|MLX]]** is Apple's machine learning framework for the Mac, built for unified memory. For a user it is a second engine next to llama.cpp, with its own model format. You work with it directly through the [[mlx-lm|mlx-lm]] package from the terminal or [[python|Python]].

**Open WebUI** is only an interface; it doesn't run models itself. It connects to Ollama, LM Studio, llama-server or cloud APIs and gives you a familiar chat with history and documents.

**[[vllm|vLLM]] and SGLang** are server engines for graphics cards, built for hundreds of simultaneous requests. They are tools for your own [[api|API]] on a rented graphics card, not for a personal chat on a Mac.

**The rest.** Jan, KoboldCpp and TextGen are other apps that also run models through llama.cpp, each with its own emphasis. And the llama.cpp team together with [[hugging-face|Hugging Face]] released their own app, [[llama|Llama]]: a menu bar icon, a chat and a local API.

## What to install on a Mac

1. **You want to try models and compare them:** LM Studio. You can see everything you download and immediately tell how much it weighs.
2. **You need a model in the background** for an agent, a code editor or Open WebUI: Ollama.
3. **A fresh model, fine-tuned memory settings, precise measurements:** llama.cpp.
4. **Python scripts, quantizing your own models to MLX:** mlx-lm.

These programs don't exclude each other. It is perfectly normal to keep LM Studio for experiments and Ollama for background work.

## Why a model is "not visible" in another program

Each program stores models in its own way. Ollama puts them in its own storage; on a Mac this is the ~/.ollama/models folder. LM Studio uses its own models folder. llama.cpp uses the download cache or wherever you point it.

So a model downloaded in Ollama won't show up in LM Studio on its own. A GGUF file can be plugged into any of the programs built on llama.cpp, but llama.cpp can't read an MLX model, and the other way around. If you are running out of disk space, first check whether the same model is sitting in two or three programs at once.

## Common mistakes and myths

**"Ollama and llama.cpp are competitors."** They are different floors. llama.cpp is an engine, and Ollama is a wrapper that uses the same llama.cpp for GGUF models.

**"MLX is a file format."** MLX is a framework. Models for it have their own format: weights in safetensors plus a config, usually marked with the bit width, such as 4bit.

**"You have to pick one program forever."** The programs fill different niches and live together happily on one Mac. The main thing is to keep an eye on disk space.

**"vLLM is faster, so that's what to install."** vLLM wins when there are many requests and a server graphics card. For one person on a Mac it gives no advantage, and its main platform is graphics cards.

:::summary
1. Interface, server, engine, model file and hardware are different floors; most programs occupy one or two of them.
2. llama.cpp and MLX are engines; Ollama and LM Studio are convenient wrappers over them, and Open WebUI is only an interface.
3. To start on a Mac: LM Studio; for a background API: Ollama; for full control: llama.cpp.
:::

Current as of December 2026. Sources: llama.cpp (https://github.com/ggml-org/llama.cpp); Hugging Face — llama.cpp v1.0.0 (https://huggingface.co/blog/ggml-org/llama-cpp-v1); Llama app (https://llama.app); Ollama — FAQ (https://docs.ollama.com/faq); Ollama — MLX on Apple Silicon (https://ollama.com/blog/mlx); Ollama — GGUF via llama.cpp (https://ollama.com/blog/improved-performance-and-model-support-with-gguf); LM Studio — documentation (https://lmstudio.ai/docs/app); LM Studio — OpenAI-compatible API (https://lmstudio.ai/docs/developer/openai-compat); MLX (https://github.com/ml-explore/mlx); mlx-lm (https://github.com/ml-explore/mlx-lm); Open WebUI (https://github.com/open-webui/open-webui); vLLM (https://github.com/vllm-project/vllm); SGLang (https://github.com/sgl-project/sglang).
