---
id: local-speed
category: local
title: Why the model is slow: memory and token speed
summary: Where the speed of a local model comes from, why an answer sometimes takes a long time to start and sometimes types out slowly, and how to find the cause of slowdowns on a Mac step by step, from running out of memory to an unloaded model.
minutes: 9
level: 2
diagrams: [quant-size]
---

## Why you need to know this

The same model on the same Mac can answer briskly one day and barely move the next. The causes are almost always the same, and most of them have to do not with "power" but with memory. If you understand what speed is made of, you can diagnose a slowdown in a couple of minutes instead of by trial and error.

## Two speeds instead of one

A language model's work splits into two phases: [[prompt-processing|prompt processing and generation]].

**Prompt processing**, pp or prefill. The model reads the whole input at once: the system prompt, the conversation history, a pasted document. Tokens are processed in batches, and compute power decides the speed. This phase determines the [[ttft|time to first token]].

**Generation**, tg or decode. The model produces the answer one token at a time, and for each one it has to read all the weights from memory again. Here memory bandwidth decides. This phase determines how fast the answer types out: [[tokens-per-second|tokens per second]].

:::analogy
Prompt processing is reading a whole letter: your eyes run over the page quickly. Generation is writing the reply by hand, letter by letter, and every time you have to look something up in a thick reference book. Reading can be slow if the letter is huge, and writing can be slow if the book is heavy.
:::

That is why the question "why is it slow" starts with a clarification: does the answer take a long time to start, or does it type out slowly?

## Memory sets the generation ceiling

Since every token requires reading all the weights, there is a simple formula: memory bandwidth divided by model size is the ceiling in tokens per second. The M1 Pro and M2 Pro have 200 GB/s, so a 5 GB model gives no more than 40 tokens per second, and a 9 GB one no more than 22.

Hence the main lever for generation speed is the size of the weights. The diagram shows how much an 8B-parameter model weighs in different formats.

{{diagram:quant-size}}

Going from Q8_0 to a 4-bit quant makes the file 1.7–1.9 times smaller, and raises the speed ceiling by the same factor. The second lever is [[moe|MoE models]]: for each token they read only the active experts, so generation runs like a much smaller model. The third is [[speculative-decoding|speculative decoding]], where a small draft model guesses several tokens ahead.

## Five causes of slowdowns

**1. The model is cramped in memory.** The most common and most unpleasant cause. On a Mac, when the model with its context doesn't fit, macOS compresses memory and swaps it out to disk, and generation drops to a few tokens per second. On a computer with an [[nvidia|NVIDIA]] graphics card, a similar effect comes from [[gpu-layers|some layers running on the processor]]. On a Mac the sign is yellow or red [[memory-pressure|memory pressure]] and a growing swap in Activity Monitor.

**2. Long context.** Each new token "looks at" all the previous ones, so the longer the conversation, the slower the generation, and the [[kv-cache|KV cache]] takes more and more memory. A new chat instead of an endlessly long one often speeds things up more noticeably than any settings.

**3. Long prompt.** You paste a 20-thousand-token document and the answer doesn't start for a minute. This isn't a freeze but prompt processing: on a Mac it is slower than on NVIDIA graphics cards. Prompt caching helps: repeated questions about the same document don't need to read it again.

**4. The model was unloaded.** By default Ollama unloads a model after 5 minutes without requests, and the next answer waits for it to load from disk. If the first answer after a break is always slow, increase [[keep-alive|keep_alive]].

**5. Poor settings.** Too many processor [[threads|threads]], FlashAttention turned off, several models in memory at once, parallel requests that share memory between them.

## How to find the cause in five minutes

1. Open Activity Monitor and go to the Memory tab. If the pressure is yellow or red, solve the memory problem first: a smaller quant, a shorter [[context-size|context]], closed apps.
2. In Ollama, run `ollama ps`. It shows how much memory the model takes, how much context is allocated and whether it is entirely on the GPU.
3. Compare the speed in a new short chat and in an old long one. If the new one is fast, the cause is the context.
4. Measure the model with [[llama-bench|llama-bench]]: pp512 and tg128 show the true speed of both phases without the interface getting in the way.
5. Try the same model in a different format: [[gguf|GGUF]] and MLX on one Mac can run at different speeds.

## Common mistakes and myths

**"More processor cores means faster."** If the whole model is on the graphics cores, the processor barely takes part. And too many threads, when part of the model is on the CPU, can even slow generation down.

**"Q8_0 is more accurate, so it is always better."** For Qwen3-8B the Q8_0 file is 8.7 GB against 5.0 GB for Q4_K_M, 1.7 times larger, and generation is slower by the same factor. For everyday tasks the difference in quality is often unnoticeable, but the difference in speed is very noticeable.

**"An MoE model is big, so it is slow."** The generation speed of an MoE is determined by its active parameters. But all the weights must sit in memory, so first check that the model fits.

**"The speed from a benchmark is the speed in a chat."** A benchmark measures a short context. In a long conversation with documents, generation is slower and the answer takes longer to start.

:::summary
1. A model has two speeds: prompt processing depends on compute, generation on memory bandwidth.
2. The generation ceiling is bandwidth divided by model size; a smaller quant and MoE raise it.
3. On a Mac the main enemy of speed is running out of memory: look at memory pressure first, then the context, then the settings.
:::

Current as of December 2026. Sources: Apple — M2 Pro and M2 Max (https://www.apple.com/newsroom/2023/01/apple-unveils-m2-pro-and-m2-max-next-generation-chips-for-next-level-workflows/); llama.cpp — llama-bench (https://github.com/ggml-org/llama.cpp/blob/master/tools/llama-bench/README.md); llama.cpp — Speculative decoding (https://github.com/ggml-org/llama.cpp/blob/master/docs/speculative.md); llama.cpp — Token generation performance tips (https://github.com/ggml-org/llama.cpp/blob/master/docs/development/token_generation_performance_tips.md); Ollama — FAQ (https://docs.ollama.com/faq); Ollama — Context length (https://docs.ollama.com/context-length); unsloth — Qwen3-8B-GGUF (https://huggingface.co/unsloth/Qwen3-8B-GGUF); Apple — Activity Monitor: view memory usage (https://support.apple.com/guide/activity-monitor/view-memory-usage-actmntr1004/mac).
