---
id: local-mac
category: local
title: What a Mac with an M2 Pro and 16 GB can really handle
summary: An honest estimate of which language models and image generators run on a MacBook Pro with an M2 Pro and 16 GB of unified memory, what only just fits, and what is better left to the cloud. With real file sizes and a rough speed estimate.
minutes: 8
level: 1
diagrams: []
---

## Why you need to know this

A MacBook Pro with an M2 Pro and 16 GB is a perfectly capable machine for [[local-inference|running neural networks locally]]. But it has a hard limit, and the limit is not "power" but memory. If you understand that limit, you won't spend evenings on models that clearly won't run here, and you can go straight for the ones that work well.

Below is an estimate for two tasks: language models and image generation.

## Where the limit comes from

A Mac has no separate video memory. The processor and the graphics cores share one [[unified-memory|unified memory]], and you have 16 GB of it. Out of that:

- a few gigabytes are taken by macOS and your open apps, especially the browser;
- the system lets the graphics cores pin down only part of the memory. Apple doesn't publish the exact share; you can see it in the llama.cpp log, in the recommendedMaxWorkingSetSize line;
- whatever is left must hold the model weights and the [[kv-cache|KV cache]] for the context length you need.

:::analogy
16 GB is a desk. Part of the desk is taken by a lamp, a monitor and a mug: that is the system. The rest is shared between the book you are reading (the model) and a stack of notes about it (the context). The thicker the book, the less room for notes.
:::

This gives a practical rule: the model together with its context should take noticeably less than 16 GB, leaving a margin of a few gigabytes.

## Language models: what fits

GGUF file sizes from [[hugging-face|Hugging Face]]:

- **Llama 3.2 3B** in Q4_K_M is 2.0 GB, **Qwen3-4B** is 2.5 GB. They run fast and leave plenty of room for context.
- **Qwen3-8B** in Q4_K_M is 5.0 GB, in Q6_K 6.7 GB, in Q8_0 8.7 GB. This is the sweet spot for 16 GB: Q4_K_M with a long context, or Q6_K with a shorter one.
- **Qwen3-14B** in [[q4-k-m|Q4_K_M]] is 9.0 GB. It works, but only just: you'll have to keep the context small and the browser closed.
- **gpt-oss-20b** is 12.1 GB. [[openai|OpenAI]] says the model runs on devices with 16 GB of memory, but on a Mac this is the limit: you need other apps closed, a short context and possibly a raised [[gpu-wired-limit|video memory limit]].
- **Qwen3-30B-A3B** in Q4_K_M is 18.6 GB. It doesn't fit, even though it has only 3B active parameters: all the weights must sit in memory.

Don't forget the context. For Qwen3-8B, one token of KV cache in f16 takes about 144 KB: 8 thousand tokens is roughly 1.1 GB, 32 thousand is about 4.5 GB. [[kv-cache-quantization|KV cache quantization]] to q8_0 cuts these figures roughly in half.

## How fast it will be

Text generation is limited by [[memory-bandwidth|memory bandwidth]]: for every token, the whole set of model weights has to be read. The M2 Pro has 200 GB/s. That sets the ceiling:

- a 5 GB model: no more than 40 tokens per second;
- a 9 GB model: no more than 22 tokens per second.

In practice you get less than the ceiling, but the order of magnitude is right. Even 20 tokens per second is faster than you can read, which is why 8B models in 4 bits feel snappy.

Processing a long prompt is harder: the M2 Pro has noticeably less compute than [[nvidia|NVIDIA]] gaming graphics cards. If you give the model a 20-thousand-token document, the answer won't start right away, sometimes not for a minute. More on this in the article "Why the model is slow: memory and token speed".

## Images and video

For image generation on a Mac there are [[draw-things|Draw Things]] and [[comfyui-mac|ComfyUI on Mac]].

- [[sdxl|SDXL]]: the model file is 6.9 GB and runs fine.
- [[flux|FLUX]] and [[qwen-image|Qwen-Image]] are heavy. Qwen-Image weighs 20.4 GB even in FP8 and doesn't fit in 16 GB. You need heavily quantized versions, and the speed will be low.
- Video such as Wan 2.2 is torture on 16 GB. It is cheaper to rent a cloud graphics card for a couple of hours.

## How to get the most out of it

1. For 7-8B models, use Q4_K_M or MLX 4bit [[choosing-a-quant|quants]], or Q6_K if you want quality and have the room.
2. Set the [[context-size|context size]] for the task, not to the maximum.
3. Before working with a 14B model, close the browser with its dozens of tabs.
4. Watch the [[memory-pressure|memory pressure]] in Activity Monitor: a yellow or red graph means the model is cramped.
5. Compare the GGUF and MLX versions of one model in [[lm-studio|LM Studio]]: on your Mac, either of them may turn out faster.

## Common mistakes and myths

**"16 GB means a 15 GB model will fit."** No. The system, your apps and the context all need memory, and the graphics cores can use only part of the total.

**"A 30B MoE model with 3B active will run like a 3B model."** In generation speed it is close to a small model, but all 30B parameters must sit in memory. Qwen3-30B-A3B in Q4_K_M weighs 18.6 GB and doesn't fit in 16 GB.

**"If the model started, everything is fine."** On a Mac a model often starts even when memory is short, but runs several times slower because of swapping to disk. Check the memory pressure.

**"The bigger the model, the better on my Mac."** A 14B model squeezed in barely, with a short context, can be less convenient than an 8B model with a long context and spare memory.

:::summary
1. With 16 GB, models up to 8B at 4-6 bits are comfortable; 14B at 4 bits is a tight fit, and 30B doesn't fit even as MoE.
2. Generation speed is limited by memory: the M2 Pro has 200 GB/s, and a 5 GB model gives no more than 40 tokens per second.
3. A Mac is enough for text and SDXL; heavy images and video are better done in the cloud.
:::

Current as of December 2026. Sources: Apple — M2 Pro and M2 Max (https://www.apple.com/newsroom/2023/01/apple-unveils-m2-pro-and-m2-max-next-generation-chips-for-next-level-workflows/); bartowski — Llama-3.2-3B-Instruct-GGUF (https://huggingface.co/bartowski/Llama-3.2-3B-Instruct-GGUF); unsloth — Qwen3-4B-GGUF (https://huggingface.co/unsloth/Qwen3-4B-GGUF); unsloth — Qwen3-8B-GGUF (https://huggingface.co/unsloth/Qwen3-8B-GGUF); unsloth — Qwen3-14B-GGUF (https://huggingface.co/unsloth/Qwen3-14B-GGUF); unsloth — Qwen3-30B-A3B-GGUF (https://huggingface.co/unsloth/Qwen3-30B-A3B-GGUF); ggml-org — gpt-oss-20b-GGUF (https://huggingface.co/ggml-org/gpt-oss-20b-GGUF); OpenAI — Introducing gpt-oss (https://openai.com/index/introducing-gpt-oss/); Qwen — Qwen3-8B (https://huggingface.co/Qwen/Qwen3-8B); Stability AI — SDXL base 1.0 (https://huggingface.co/stabilityai/stable-diffusion-xl-base-1.0); Comfy-Org — Qwen-Image (https://huggingface.co/Comfy-Org/Qwen-Image); MLX — set_wired_limit (https://ml-explore.github.io/mlx/build/html/python/_autosummary/mlx.core.set_wired_limit.html).
