---
id: weights-model-file
category: weights
title: What is inside a model file
summary: What a downloaded model is made of, how safetensors differs from .ckpt and GGUF, and why the same Qwen3-8B weighs 16 GB in one file and 5 GB in another.
minutes: 7
level: 1
diagrams: [model-file-anatomy]
---

## Why you need to know this

You download models all the time: checkpoints for [[comfyui|ComfyUI]], LoRAs from Civitai, GGUF files for [[lm-studio|LM Studio]], whole repositories onto a rented pod. Every time the same questions come up: which file do you need, can you trust it, and how much space will it take. Once you understand what is inside, the answers become obvious. You will not download an extra 30 GB, you will not run a suspicious `.ckpt`, and you will understand why a model failed to load.

## The core idea: numbers plus instructions for them

After training, a neural network is a huge set of numbers, its [[weights|weights]]. They are grouped into [[tensor|tensors]], which are multidimensional tables, and each one has a name like `model.layers.12.self_attn.q_proj.weight`. A model file is essentially a warehouse of such tables.

The numbers mean nothing without a description of how to connect them: how many layers there are, in what order to apply them, how to turn text into tokens. That is why a config and a tokenizer always sit next to the weights, either as separate files or inside a single container.

:::analogy
Weights are like the notes of an orchestral score, sorted into folders. Without instructions on which instrument plays which part and at what tempo, it is just paper with dots on it. config.json is the page that shows how the orchestra is laid out.
:::

File size is easy to calculate: [[parameter-count|number of parameters]] × bytes per parameter. Qwen3-8B has 8.19 billion parameters. In BF16 that is 2 bytes per parameter, about 16.4 GB. The same model in a 4-bit quant weighs about 5 GB: the number of parameters is the same, but each one is written more compactly.

## What is in a repository

{{diagram:model-file-anatomy}}

Take the official [[qwen|Qwen]]/Qwen3-8B repository on [[hugging-face|Hugging Face]]:

- **Five files `model-0000N-of-00005.safetensors`** are the weights, cut into [[sharded-files|shards]] of a few gigabytes each so they are easier to download and load.
- **`model.safetensors.index.json`** is the table of contents: which tensor is in which shard.
- **[[config-json|config.json]]** is the architecture: layers, attention heads, vocabulary size, context length.
- **`generation_config.json`** holds the default generation settings.
- **`tokenizer.json`, `vocab.json`, `merges.txt`, `tokenizer_config.json`** are the tokenizer and usually the chat template.
- **README.md** is the [[model-card|model card]]: what the model is, how to run it, benchmark results.
- **LICENSE** is the [[model-license|license]]: what you are allowed to do.

This set is understood by Transformers, vLLM and other [[python|Python]] engines. ComfyUI, LM Studio and [[ollama|Ollama]] more often need a single file in a different format.

## File formats

**[[safetensors|Safetensors]]** is today's standard. Inside there is only a header describing the tensors and the numbers themselves. Such a file cannot run code when loaded, so it is safe to download from anywhere. It is also fast to read: a program can map the file into memory and pick the tensors it needs without unpacking everything.

**[[pickle|Pickle]]** covers `.ckpt`, `.pt`, `.pth` and `.bin`. This is the old way of saving PyTorch objects. The problem is that the pickle format can store not only data but also instructions that run on load. An attacker can hide malicious code inside a "model". Modern PyTorch loads such files in a safe mode by default, but the rule is simple: if a safetensors version exists, take it.

**[[gguf|GGUF]]** is the llama.cpp format. Weights, architecture, tokenizer and chat template are packed into one file, usually already quantized. That is why GGUF repositories hold a dozen files of different sizes, and you need to download exactly one.

**[[onnx|ONNX]]** is a portable format for running on different hardware and in different engines. In everyday work with LLMs and ComfyUI you rarely meet it.

## What it looks like in practice

**ComfyUI.** Older models such as SD 1.5 and SDXL often come as a single [[checkpoint|checkpoint]] that contains the UNet, the [[text-encoder|text encoder]] and the [[vae|VAE]]. Newer models (FLUX, Wan) are usually distributed in parts: the diffusion model separately, the encoder separately, the VAE separately. Each part is loaded by its own node, for example [[load-diffusion-model|Load Diffusion Model]].

**LM Studio and Ollama.** Everything here is GGUF. Ollama downloads the right file itself; in LM Studio you pick a quant from a list. Which one to choose is a separate topic, see [[choosing-a-quant]].

**A rented GPU.** To avoid downloading the whole repository, you can take only the files you need: the weight shards, the config and the tokenizer. If the model is [[gated-model|gated behind an agreement]], first accept the terms on the model page and use your own access token.

## Common mistakes and myths

**"A big file means a smart model."** Size tells you the number of parameters and the precision they are stored in. Qwen3-8B weighs 16.4 GB in BF16 and about 5 GB in 4 bits, and it is the same model.

**".bin and .safetensors are the same thing with different extensions."** No: the first is pickle, which can contain executable code, and the second holds only data.

**"To run a GGUF you need to download the whole repository."** One file of the quant you want is enough. The exception is very large models, where a single quant is also split into parts.

**"A base model is the same chat model, just uncensored."** A [[base-model|base model]] can continue text but is not trained to hold a conversation. For chat you need the [[instruct-model|Instruct]] version.

:::summary
1. A model is tensors of weights plus a description of the architecture and a tokenizer; size ≈ parameters × bytes per parameter.
2. Safetensors is the safe standard, pickle files (.ckpt, .pt, .bin) can execute code, and GGUF packs everything into one file for llama.cpp.
3. In a GGUF repository download one quant, not everything; in a safetensors repository you need the shards, the config and the tokenizer.
:::

Current as of December 2026. Sources: Qwen/Qwen3-8B repository (https://huggingface.co/Qwen/Qwen3-8B); safetensors documentation (https://huggingface.co/docs/safetensors/index); Python documentation for the pickle module (https://docs.python.org/3/library/pickle.html); GGUF specification (https://github.com/ggml-org/ggml/blob/master/docs/gguf.md).
