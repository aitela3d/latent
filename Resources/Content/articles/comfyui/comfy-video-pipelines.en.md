---
id: comfy-video-pipelines
category: comfyui
title: Video in ComfyUI: frames, context and why it is so heavy
summary: How video models generate a whole clip at once, where the strange frame counts come from, why video is dozens of times heavier than an image and how to speed it up.
minutes: 8
level: 2
diagrams: [comfy-video-pipeline]
---

## Why you need to know this

An image in ComfyUI takes seconds. A five-second clip takes minutes, and it may not fit in memory at all. Video models are more demanding: they need strange frame counts and fixed resolutions, and joined clips can jump. If you understand how video works inside, you know which settings you can change and which ones break the result. You also know where to look for speed.

## The idea: a clip is one big latent

A video model does not draw frames one by one. It generates the whole clip at once, as one volume-shaped [[latent|latent]]: width × height × time. So neighboring frames agree with each other, because the model sees them at the same time. This is the main difference from frame-by-frame processing, which causes flicker.

The VAE of a video model compresses the clip not only in width and height, but also in time. The VAE of [[wan|Wan]] 2.1 and Wan 2.2 14B compresses 4 times in time and 8 times on each side. The first frame is encoded separately, so the [[frame-count|number of frames]] must have the form 4n + 1. For example, 81 frames become 21 latent frames.

:::analogy
Frame-by-frame generation is like a cartoon where a new artist draws every frame, so the characters "shake". A video model is one artist who sees the whole scene on one big sheet.
:::

## Why it is so heavy

A diffusion model cuts the latent into small pieces called tokens. On every step it compares each token with every other token. This is attention, and its cost grows with the square of the number of tokens.

Let us count for the Wan 2.2 14B template: 81 frames at 640 × 640. The latent is 21 frames of 80 × 80. The model cuts it into 2 × 2 pieces, so there are 21 × 40 × 40 = 33,600 tokens. A 1024 × 1024 image in SDXL or Flux is a few thousand tokens. The difference in tokens is several times, and the difference in attention work is dozens of times.

This has practical results:
- **If you double the length, attention becomes four times more expensive**, not two times;
- **720p instead of 640 × 640** is already more than 75 thousand tokens;
- **Time is counted in minutes.** According to the notes of the official Wan 2.2 14B template, a 640 × 640 clip takes 536 seconds on an RTX 4090D, and 108 seconds with an accelerating LoRA.

## The pipeline, using Wan 2.2 as an example

{{diagram:comfy-video-pipeline}}

Wan 2.2 14B works as a pair of experts. The first one works at a high noise level and builds the composition and the motion. The second one works at a low noise level and refines the details ([[high-low-noise|high noise and low noise]]). In the classic setup, the 20 steps are split in half: the first expert does steps 0–10 and the second does steps 10–20. CFG is 3.5 and the noise shift `shift` is 5. The official T2V and I2V templates come with the Lightx2v speed-up LoRAs right away: 4 steps, CFG 1, and the switch after step 2.

## Length, fps and resolution

Every model has "native" parameters, and moving away from them makes the result worse:
- **Wan 2.2 14B**: 81 frames at 16 [[fps|fps]], about 5 seconds;
- **Wan 2.2 5B**: 121 frames at 24 fps, 1280 × 704;
- **HunyuanVideo 1.5**: 121 frames at 24 fps, 1280 × 720;
- **LTX-2.3**: 97 frames, and the length changes in steps of 8.

If you ask a model for clearly more frames than it saw in training, the motion starts to loop or fall apart. For long clips there are two ways. One is [[extend-video|extension]]: the next segment starts from the last frames of the previous one. The other is [[context-window|context windows]]: the clip is processed in overlapping windows.

## How to speed up and fit in memory

- **Few-step LoRA.** [[step-distillation|Distilled LoRAs]] such as Lightx2v cut 20 steps to 4, with CFG 1. This is the strongest speed-up.
- **Step caching.** [[step-caching|EasyCache and similar nodes]] skip part of the computation on steps where the result barely changes.
- **Weight compression.** [[fp8-weight-dtype|fp8]] or [[comfyui-gguf|GGUF]] make the model smaller in memory.
- **Block swapping.** [[block-swap|Block swap]] keeps some layers in system RAM and loads them one by one. It is slower, but it fits.
- **Smaller first, bigger later.** Generate at low resolution and low fps, then do [[video-upscaling|video upscaling]] and [[frame-interpolation|frame interpolation]].

## Controlling motion

- **I2V** is the most reliable control: you set the first frame yourself, and the prompt describes only the motion.
- **[[vace|VACE]]** is one set of nodes for many tasks: references, masks, poses, extension.
- **[[camera-control|Camera control]]** and **[[motion-lora|motion LoRA]]** are for set camera moves and types of motion.

## Myths and mistakes

- **"Video is many images."** No. A video model generates the whole clip at once. Processing images frame by frame causes flicker. This is a loss of [[temporal-consistency|temporal consistency]].
- **"You can set any number of frames."** You need numbers of the form 4n + 1 or 8n + 1, and not much more than the native length.
- **"I will set 30 fps when saving, and it will be smoother."** No. The model made the motion for its own fps. With a different fps the clip just plays faster or slower. Frame interpolation adds smoothness.
- **"Not enough memory means video is not for my hardware."** First try fp8, [[gguf|GGUF]], block swap, a lower resolution and a cloud GPU.

:::summary
1. A video model generates the whole clip at once as one latent, compressed in space and time.
2. The cost of attention grows with the square of the number of tokens, so length and resolution are so expensive.
3. Keep to the native parameters of the model, and speed up with few-step LoRAs, caching, weight compression and upscaling after generation.
:::

Current as of December 2026. Sources: official ComfyUI templates (https://github.com/Comfy-Org/workflow_templates), ComfyUI source code (https://github.com/Comfy-Org/ComfyUI), Wan 2.2 repository (https://github.com/Wan-Video/Wan2.2).
