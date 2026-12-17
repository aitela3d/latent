---
id: gpu-vram-why
category: cloud-gpu
title: "Why AI cares about VRAM, not \"power\""
summary: "Why, when choosing a GPU for image generation and LLMs, you look first at the amount of video memory, then at its speed, and only then at compute power. With real sizes of FLUX, Qwen-Image, Wan and Llama."
minutes: 8
level: 1
diagrams: [comfy-vram-budget]
---

## Why you need to know this

When you rent a GPU, your eyes glaze over: teraflops, cores, generations, clock speeds. But for generating images and video and for running language models, the main question is almost always a different one: **will the model fit in video memory?** If it doesn't, even the fastest card will either throw an error or run many times slower than it could.

This article is about how to think about [[vram|VRAM]]: what lives in it, how much space popular models take, and why a card that is "weaker" on compute is sometimes better for your task.

## A GPU is two resources

Every [[gpu|GPU]] has compute units that multiply matrices, and memory that holds the data for those multiplications. Speed depends on both. But memory is a hard limit: it is either enough or it isn't.

:::analogy
A GPU is a cook and their work table. Compute power is how fast the cook chops and mixes. Video memory is the size of the table. If the ingredients for a dish don't fit on the table, even the fastest cook will keep running to the pantry for every ingredient, and dinner will drag on. And if the table is big but the cook is slow, dinner simply takes a bit longer.
:::

That is why the order of choosing is: first the amount of VRAM, then its speed, then compute power and price.

## What lives in video memory

During generation, VRAM holds:

- **model weights**, the biggest part;
- the **[[text-encoder|text encoder]]**, the model that turns your prompt into vectors;
- the **[[vae|VAE]]**, which converts the image from latent space into pixels;
- **activations**, the intermediate results of computation; they grow with resolution and video length;
- **[[lora|LoRA]]**, [[controlnet|ControlNet]] and other add-ons;
- for language models, the **[[kv-cache|KV cache]]**, which grows with context length.

The diagram shows how much the main parts of [[flux|FLUX]].1 dev weigh.

{{diagram:comfy-vram-budget}}

More examples of file sizes on [[hugging-face|Hugging Face]]:

- [[qwen-image|Qwen-Image]]: 40.9 GB in [[bf16|BF16]] and 20.4 GB in [[fp8|FP8]].
- Wan 2.2 for text-to-video: two 14B models, one for the early steps and one for the late steps. Each weighs 28.6 GB in FP16 or 14.3 GB in FP8. The UMT5-XXL text encoder adds another 11.4 GB in FP16 or 6.7 GB in FP8.
- Llama 3.3 70B in the 4-bit Q4_K_M quant: 42.5 GB.

A simple rule of thumb: a model with N billion parameters takes about 2N GB in BF16, N GB in FP8 and about 0.6N GB in a 4-bit quant. On top of that you need headroom for activations and cache: a few gigabytes, and more for video and long context.

## What happens when memory runs out

There are three outcomes, each bad in its own way.

1. **An out-of-memory error.** Generation crashes with "CUDA out of memory", known as [[oom|OOM]]. The most honest outcome: it is immediately clear what to do.
2. **Offloading to system memory.** ComfyUI and llama.cpp can keep part of the model in ordinary RAM and swap it in as needed. This is [[offloading|offloading]] and [[block-swap|block swap]]. It works, but every swap goes over the PCIe bus, which is an order of magnitude slower than video memory. Generation can slow down several times over.
3. **Shrinking the model.** [[quantization|Quantization]] to FP8 or [[gguf|GGUF]] cuts the weights in half or more. Quality usually suffers only a little, but it does suffer.

That is why a 48 GB card that is slower on paper often beats a 24 GB card on a heavy video model: it doesn't have to offload or sacrifice quality.

## Why memory speed matters too

Capacity is not the only property of memory. There is also [[memory-bandwidth|bandwidth]]: how many gigabytes per second the GPU can read.

For language models this is the main speed limit. To generate each token, the GPU has to read all of the model's weights from memory. That gives a rough ceiling: bandwidth divided by model size. Qwen3-8B in the Q4_K_M quant weighs about 5 GB. On an M2 Pro with 200 GB/s the ceiling is about 40 tokens per second, while an H100 with 3.35 TB/s has a ceiling roughly sixteen times higher.

That is why server cards with [[hbm|HBM]] memory are so good for LLMs: the H100 has 3.35 TB/s, the H200 has 4.8 TB/s. The L40S with GDDR6 memory gives 864 GB/s: fine for image generation, noticeably slower for big LLMs.

Diffusion models are a different story: at each step there is a lot of computation over the same weights, so they lean harder on compute power. So for images the type of memory matters less, while for text it is decisive.

## How to estimate what you need

1. Find the size of the model files on Hugging Face. It is an honest estimate of the weights.
2. Add the text encoder and VAE if they are loaded along with the model.
3. Add headroom: a few gigabytes for images, more for video and long context.
4. Compare with the card's VRAM. If it's a tight fit, take FP8 or GGUF, or a bigger card.

For example, Qwen-Image in FP8 is 20.4 GB, and its text encoder in FP8 weighs another 9 GB or so. On 24 GB ComfyUI copes by unloading models from video memory in turn, and on 48 GB everything fits at once.

## Common mistakes and myths

**"The newer and more powerful the card, the better."** Not if it runs out of memory. The RTX 5090 is faster than the RTX A6000 on compute, but the A6000 has 48 GB against 32, and heavy video will run on it without offloading.

**"Two 24 GB cards make 48 GB."** For generation in ComfyUI, no. Each card works with its own memory, and pooling it for a single model is only possible in specialized tools, and even then with a loss of speed.

**"If the model started, there is enough memory."** It may have started with offloading to RAM. Check the ComfyUI log and [[nvidia-smi|nvidia-smi]]: if video memory is full to the brim and generation is suspiciously slow, the model is cramped.

**"Quantization always ruins the result."** FP8 and GGUF Q8 are almost indistinguishable from the original to the eye. Serious losses begin at 4 bits and below.

:::summary
1. First check whether the model will fit in VRAM: file size plus headroom for activations.
2. If it doesn't, you get an error, offloading to RAM with a big slowdown, or lossy quantization.
3. For LLMs, memory speed matters too: the HBM of the H100 and H200 makes generation several times faster than GDDR.
:::

Current as of December 2026. Sources: Comfy-Org — Qwen-Image (https://huggingface.co/Comfy-Org/Qwen-Image); Comfy-Org — Wan 2.2 Repackaged (https://huggingface.co/Comfy-Org/Wan_2.2_ComfyUI_Repackaged); bartowski — Llama-3.3-70B-Instruct-GGUF (https://huggingface.co/bartowski/Llama-3.3-70B-Instruct-GGUF); NVIDIA H100 (https://www.nvidia.com/en-us/data-center/h100/); NVIDIA H200 (https://www.nvidia.com/en-us/data-center/h200/); NVIDIA L40S (https://www.nvidia.com/en-us/data-center/l40s/); unsloth — Qwen3-8B-GGUF (https://huggingface.co/unsloth/Qwen3-8B-GGUF).
