---
id: gpu-choose
category: cloud-gpu
title: How to choose a GPU for the job
summary: "A step-by-step way to pick a cloud GPU for images, video, LoRA training and language models: memory, generation, speed and price per result, not per hour. With RunPod prices as of December 2026."
minutes: 9
level: 1
diagrams: [gpu-memory]
---

## Why you need to know this

RunPod lists about twenty GPUs, priced from 50 cents to 9 dollars an hour. You can go wrong in both directions: take one that is too weak and fight memory errors all evening, or take a huge one and pay ten times as much for the same image.

Below is a line of reasoning that works for almost any task, plus ready-made guidelines for generating images and video, training [[lora|LoRA]]s and running [[llm|LLMs]].

## Four questions, in order

1. **How much video memory do you need?** This is a filter: anything smaller gets thrown out.
2. **Which generation do you need?** Some model formats are only accelerated on newer cards.
3. **What matters more, compute or memory speed?** For images, compute; for LLMs, memory.
4. **What does the result cost?** Not an hour of rental, but an image, a second of video or a trained LoRA.

:::analogy
It is like choosing a van for a move. First: will your stuff fit? If not, the van's speed doesn't matter. Then: do you need a special body, such as a refrigerated one? Then: how fast does it drive? And finally: what does the whole move cost, not an hour of rental. A fast van at double the price that does the job in one trip instead of three comes out cheaper.
:::

## Step 1. Memory

The diagram shows the [[vram|VRAM]] of popular cards and the hourly price on RunPod.

{{diagram:gpu-memory}}

Guidelines by task:

- **Images: SDXL, FLUX, Qwen-Image.** 24 GB is enough for [[sdxl|SDXL]] and [[flux|FLUX]] in [[fp8|FP8]]. [[qwen-image|Qwen-Image]] in FP8 weighs 20.4 GB: it runs on 24 GB, but it is tight, and comfortable on 32-48 GB. The [[rtx-4090|RTX 4090]] and [[rtx-5090|RTX 5090]] fit.
- **Video: Wan 2.2.** Two 14B models, each 14.3 GB in FP8, plus a text encoder. On 24 GB it works with quantization and [[block-swap|block swap]], on 48 GB with no compromises. A good choice is the [[l40s|L40S]] or [[rtx-a6000|RTX A6000]].
- **Training a LoRA for FLUX.** The ai-toolkit config for 24 GB quantizes the base model to 8 bits. On 48 GB you can train without that, and at higher resolutions.
- **LLMs.** An 8B model in 4 bits is about 5 GB and fits anywhere. [[llama|Llama]] 3.3 70B in Q4_K_M is 42.5 GB and needs 48 GB. The same model in 8 bits is about 75 GB and needs an [[a100|A100]] or [[h100|H100]] with 80 GB.

## Step 2. Generation

With NVIDIA, it matters not only which card but which generation, because the supported formats depend on it.

- **[[ampere|Ampere]]**: RTX 3090, RTX A6000, A40, A100. No FP8 on the tensor cores: FP8 models take less memory but don't run faster.
- **[[ada-lovelace|Ada Lovelace]] and [[hopper|Hopper]]**: RTX 4090, L40S, RTX 6000 Ada, H100, H200. FP8 is accelerated: in [[comfyui|ComfyUI]] the fp8_e4m3fn_fast mode gives a speed boost.
- **[[blackwell|Blackwell]]**: RTX 5090, RTX PRO 6000, B200. Adds FP4. But you need software built for [[cuda|CUDA]] 12.8 and newer: old templates and some custom nodes won't run on these cards.

If you work with recent models in FP8, Ampere is a compromise: cheap, but slower.

## Step 3. Compute or memory

For generating images and video, compute power decides. Server cards are faster here than gaming ones, but they also cost several times more, so the RTX 4090 is often a better deal per image.

For language models, [[memory-bandwidth|memory speed]] decides: every token requires reading all of the weights. The H100 has 3.35 TB/s, the L40S 864 GB/s. The same LLM will answer several times faster on an H100. If you are running a big model for chat or agents, a card with [[hbm|HBM]] pays for itself.

## Step 4. Price per result

An hour is a misleading unit. Count what the thing you actually want costs.

An example. Wan video on 48 GB runs without block offloading. The same task on an RTX 4090 will need block swap and will be slower. If a clip takes twice as long on the 4090 as on the L40S, then at $0.89 an hour for the RTX 4090 and $1.09 for the L40S, the L40S comes out cheaper per clip.

A counter-example. For SDXL at 1024×1024, both the 4090 and the H100 finish in seconds. Before paying $2.89 an hour for an H100 instead of $0.89, generate ten images or so on both and work out the price of one: quality doesn't depend on the card, you are only paying for speed.

Two more price factors:

- **RAM and vCPUs included.** The same GPU comes with different amounts on different machines. For video with block offloading and for training, you want plenty of [[ram|system memory]].
- **[[secure-community-cloud|Secure or Community Cloud]].** Community is cheaper, but machine reliability varies. For long training runs and for working with a [[network-volume|network volume]], use Secure Cloud.

## Ready-made guidelines

- First experiments with ComfyUI, SDXL, FLUX: RTX 4090.
- Qwen-Image, large resolutions, LoRA training with headroom: RTX 5090 or a 48 GB card.
- Wan 2.2 video: L40S, or RTX A6000 or A40 if you need it cheaper.
- A 70B LLM for chat: a 48 GB card in 4 bits, or an H100 in 8 bits.
- Full-precision video and the biggest models: RTX PRO 6000 with 96 GB.
- B200 and H200: for huge models and training. For image generation they are almost always overpaying.

## Common mistakes and myths

**"The H100 is the best."** For big LLMs, yes. For image generation it is faster than the RTX 4090, but costs more than three times as much, and the price per image can end up higher.

**"Two RTX 4090s make 48 GB."** Not for a single generation in ComfyUI: each card works with its own 24 GB. Two cards give you twice as many images, but don't let you load a bigger model.

**"A newer generation is always a better deal."** The RTX 5090 is faster than the 4090, but one and a half times as expensive and needs fresh software. For light tasks the 4090 is often the better deal per image.

**"The cheapest card is the most economical."** The RTX 3090 at $0.50 an hour can't do FP8 and is slower. For FLUX in FP8 it may turn out more expensive than the 4090 per image.

:::summary
1. First filter by memory, then generation, then speed, then price per result.
2. For images and video, memory and compute matter most; for LLMs, memory capacity and speed.
3. Count the cost of an image, a clip or a LoRA, not an hour: a fast card is sometimes cheaper than a slow one.
:::

Current as of December 2026. Sources: Runpod — Pricing (https://www.runpod.io/pricing); NVIDIA RTX 4090 (https://www.nvidia.com/en-us/geforce/graphics-cards/40-series/rtx-4090/); NVIDIA RTX 5090 (https://www.nvidia.com/en-us/geforce/graphics-cards/50-series/rtx-5090/); NVIDIA L40S (https://www.nvidia.com/en-us/data-center/l40s/); NVIDIA H100 (https://www.nvidia.com/en-us/data-center/h100/); Comfy-Org — Qwen-Image (https://huggingface.co/Comfy-Org/Qwen-Image); Comfy-Org — Wan 2.2 Repackaged (https://huggingface.co/Comfy-Org/Wan_2.2_ComfyUI_Repackaged); bartowski — Llama-3.3-70B-Instruct-GGUF (https://huggingface.co/bartowski/Llama-3.3-70B-Instruct-GGUF); ai-toolkit — train_lora_flux_24gb.yaml (https://github.com/ostris/ai-toolkit/blob/main/config/examples/train_lora_flux_24gb.yaml); PyTorch 2.7 (https://pytorch.org/blog/pytorch-2-7/).
