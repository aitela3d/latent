---
id: weights-quantization
category: weights
title: Quantization: make a model 4 times smaller without breaking it
summary: Why the same model weighs 16 GB in one file and 5 GB in another, what is lost, and how to choose the right file.
minutes: 6
level: 1
diagrams: [quant-size]
---

## Why you need to know this

You open a model page on Hugging Face and see not one file but ten: `Q8_0`, `Q6_K`, `Q4_K_M`, `IQ3_XXS`. In [[comfyui|ComfyUI]], next to a model you find `fp16`, `fp8_e4m3fn` and GGUF versions of the same model. It is all the same model, saved with different precision. This is called [[quantization]].

It decides whether a model will run on a Mac with 16 GB of memory, whether Flux will fit into the graphics card on a rented pod, and how much you will pay for an hour of GPU. If you understand it once, you no longer have to guess which file to download.

## The idea: fewer bits for each number

A model is billions of numbers, called weights. After training, each weight is usually stored in 16 bits ([[fp16|FP16]] or [[bf16|BF16]]), which is 2 bytes. This gives a simple rule:

**memory ≈ number of parameters × bytes per weight**

A model with 8 billion parameters in 16 bits weighs about 16 GB. Quantization stores each weight in fewer bits: 8, 6, 4, sometimes 2–3. Instead of the exact number, it saves the nearest "step" from a small set of values.

:::analogy
Imagine a ruler. In FP16 it has thousands of marks, and you can mark almost any value exactly. With 8 bits there are 255 marks, and with 4 bits about fifteen. The fewer the marks, the rougher the measurement, but the shorter the record.
:::

To keep the rough steps from hurting the model, weights are quantized in small blocks. For example, in [[q8-0]] a block is 32 weights, and each block has its own scale. A block where all weights are small gets fine steps; a block with large weights gets large steps. This way the precision goes where it is needed.

{{diagram:quant-size}}

## What is lost

Quantization is lossy compression, like JPEG. The only question is how visible the loss is. Here are real files of one model, [[llama|Llama]] 3.1 8B Instruct in GGUF format:

| Variant | File size | Quality |
|---|---|---|
| FP16 / BF16 | ~16.1 GB | original |
| Q8_0 | 8.5 GB | almost the same |
| Q6_K | 6.6 GB | very close |
| Q5_K_M | 5.7 GB | close |
| Q4_K_M | 4.9 GB | good, the most popular choice |
| Q3_K_L | 4.3 GB | clearly worse |

The general rule from practice: for language models, 8 bits is almost lossless, 5–6 bits is very close, 4 bits is a reasonable compromise, and below that the quality visibly drops. A study of scaling laws for k-bit inference found that for the same amount of memory 4 bits is almost always optimal, so a bigger model in 4 bits usually beats a smaller one in 8. Losses are measured more precisely with [[perplexity]] and [[kl-divergence|KL divergence]].

:::warn
Below 4 bits, a model may seem fine in a simple chat but make mistakes in code, numbers and rare facts. Test it on your own tasks, not on "hi, how are you?".
:::

## Where you will meet it

**Local LLMs.** In [[lm-studio|LM Studio]], [[ollama|Ollama]] and [[llama-cpp|llama.cpp]], models are almost always downloaded in [[gguf]] format. The file name tells you how it is compressed: [[q4-k-m|Q4_K_M]] is a 4-bit [[k-quants|K-quant]] of medium precision. The other names are decoded in the article on GGUF quants. On a Mac with 16 GB of unified memory, models with 7–8 billion parameters are easy to run in 4–6 bits.

**ComfyUI.** Diffusion models are quantized too. You usually see three variants: `fp16` or `bf16` is the original, `fp8` is half the size, usually with a small loss of quality, and GGUF versions through the custom node [[comfyui-gguf|ComfyUI-GGUF]] are for when VRAM is very small. The fp8 mode is covered in the [[fp8-weight-dtype]] card. Big video models such as Wan often do not fit on a regular graphics card without quantization.

**Cloud GPUs.** On a pod, quantization saves money: a model in 8 bits fits into a card with less VRAM, and such cards are cheaper to rent.

**Fine-tuning.** You can fine-tune a quantized model: the QLoRA method trains a [[lora]] on top of a base model stored in the 4-bit [[nf4|NF4]] format. This is how big models are fine-tuned on a single graphics card.

You can compress a model for llama.cpp with one command. It takes a file in 16 bits and writes a quantized one:

```
llama-quantize model-f16.gguf model-Q4_K_M.gguf Q4_K_M
```

Usually you do not need to do this: ready-made quants of popular models are published on Hugging Face soon after release.

:::tip
Choose the most accurate variant that fits into memory with room to spare. On top of the file size, you need memory for the context (KV cache, which can be compressed too — see [[kv-cache-quantization]]) and for the program itself. Keep at least 1–2 GB free, and more for a long context.
:::

## Myths and mistakes

- **"A quantized model is a different, cut-down model."** No: the architecture and the knowledge are the same, the numbers are just written more roughly.
- **"Q8 is twice as bad as FP16."** No: the size is half, but the quality is almost the same. Losses grow unevenly and become visible mostly below 4 bits.
- **"The smaller the file, the faster it is."** Most often yes: text generation is limited by memory read speed, and a smaller file is read faster. But some exotic quants are slower on some devices, so look at the real speed.
- **"The file size is all the memory you need."** No: see the tip above about room for the context.

:::summary
1. Quantization stores weights in fewer bits: memory ≈ parameters × bits per weight ÷ 8.
2. 8 bits is almost lossless, 4–6 bits is a reasonable compromise, and below 4 bits the quality visibly drops.
3. Choose the most accurate variant that fits into memory with room left for the context.
:::

Source of the file sizes: the repository bartowski/Meta-Llama-3.1-8B-Instruct-GGUF on Hugging Face (https://huggingface.co/bartowski/Meta-Llama-3.1-8B-Instruct-GGUF).
