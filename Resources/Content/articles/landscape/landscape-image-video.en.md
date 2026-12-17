---
id: landscape-image-video
category: landscape
title: Leaders in image and video generation
summary: Which image and video models are the main ones now, how closed services differ from open weights, and how to choose a tool for your task and for a Mac.
minutes: 8
level: 1
diagrams: []
---

## Why it matters

There are dozens of image and video models, and the rankings change every month. If you choose by the latest loud announcement, it is easy to spend your budget on a service that doesn't fit the task, or to download a model that won't fit in memory. It is more useful to understand how the market is built: where the closed services are, where the open weights are, what you can really run on your own computer, and where it is convenient to compare models with each other.

:::analogy
Choosing a model is like choosing a camera for a shoot. You can rent a studio with ready equipment and an operator: you pay for every hour, but you get a result right away. Or you can buy your own camera: more expensive at the start, but you get full control and no hourly bills. Good studios work both ways, depending on the project.
:::

## Two worlds: services and open weights

Almost all models fall into two groups.

**Closed models** work only through their creator's site or [[api|API]] and through aggregators. You pay for every generation, you can't see how the model is built, and you follow its content rules. But you don't need your own GPU, and the quality is often at the very top.

**Models with [[open-weights|open weights]]** can be downloaded and run at home or on a rented GPU. This gives you control: your own [[lora|LoRA]]s, any settings in [[comfyui|ComfyUI]], and no fee per generation. The price is hardware requirements and setup time.

## Images

Four closed image models stand out:

- **[[nano-banana|Nano Banana]]** from Google — edits from plain speech and keeping characters consistent between frames.
- **[[gpt-image|GPT Image]]** from OpenAI — understands long instructions and is handy right inside ChatGPT.
- **[[seedream|Seedream]]** from ByteDance — a strong model for ads and product images.
- **[[midjourney|Midjourney]]** — artistic look out of the box, sold by subscription through the site and Discord.

Niche services matter too: Ideogram is good at text in images, Recraft at vector graphics.

Among open models, the main ones are [[flux|FLUX]] from Black Forest Labs, [[qwen-image|Qwen-Image]] from Alibaba under the Apache 2.0 license, and the classic [[stable-diffusion|Stable Diffusion]] family: [[sd15|SD 1.5]] and [[sdxl|SDXL]] are still alive thanks to a huge library of LoRAs on Civitai.

## Video

In video there are more closed leaders:

- **[[veo|Veo]]** from Google — video with sound built in: noises, effects, speech.
- **[[kling|Kling]]** from Kuaishou — scenes with people and motion transfer from a reference.
- **[[seedance|Seedance]]** from ByteDance — several shots in one clip.
- **[[runway|Runway]]** — post-production tools: editing finished video and transferring an actor's performance.

The open camp is strong in video too. [[wan|Wan]] 2.2 from Alibaba, under Apache 2.0, became the main video model of ComfyUI. [[ltx|LTX]] from Lightricks is fast and can do sound. MiniMax H3, known from the [[hailuo|Hailuo]] app, is a rare case of a leader-level model with published weights. HunyuanVideo from Tencent is open as well.

## What you can really run on a Mac

On a MacBook with 16 GB of memory, the honest picture is this:

- **Images locally:** SDXL and SD 1.5 run comfortably; FLUX and Qwen-Image only in a heavily compressed form and slowly.
- **Video locally:** big models like Wan 14B are painfully slow on 16 GB or don't fit. Lighter variants can be run, but with a loss of quality.
- **A sensible path:** for video and heavy models, use [[cloud-gpu|a rented GPU]] with ComfyUI, or closed models through an API.

## Where to try and compare

To avoid ten subscriptions, aggregators are handy. [[krea|Krea]] and [[higgsfield|Higgsfield]] give you dozens of models in one interface. [[fal|fal]] and [[replicate|Replicate]] give the same models through an API, for scripts and automation. In ComfyUI many closed models are available through partner API nodes, so you can put them into one graph together with open ones.

The best way to choose is your own mini-test: five to ten prompts typical for you, run through three or four models. Look at quality, stability, speed and price per result.

## As of December 2026

Current versions at the time of writing: Nano Banana 3, GPT Image 2, Seedream 5.5, Midjourney V9 (released on December 9, 2026), and FLUX 3 Image Klein with open weights. In video: Veo 3.1, Kling 4.5 Preview, Seedance 2.5, Runway Gen-4.5, LTX-2.5 and MiniMax H3. OpenAI shut down Sora in 2026. In half a year this list will almost certainly be out of date, so check the model cards and the creators' sites.

## Common mistakes and myths

**"The top of the ranking is the best choice for me."** Rankings average thousands of different requests. A model that draws landscapes best may lose at portraits or text in images.

**"An open model means free for commercial use."** FLUX.1 [dev], LTX and MiniMax H3 have their own licenses with conditions. Apache 2.0 for Wan 2.2 and Qwen-Image is more of a pleasant exception.

**"A new version is sold on any site."** Dubious sites advertise models that don't exist, for example "Seedance 3.0", which is not on the ByteDance Seed site. Check official sources.

**"Video from a service can be published without a second thought."** Many services add invisible watermarks such as [[synthid|SynthID]], and the usage rules depend on your plan. Read the terms before delivering a project to a client.

:::summary
1. The market splits into closed services that charge per generation and open weights that you run yourself; each camp has its own leaders.
2. On a Mac with 16 GB, SDXL and light models run comfortably; heavy images and video are more sensible on a rented GPU or through an API.
3. Choose by your own mini-test, not by a ranking, and always check the license and the service's rules.
:::

Current as of December 2026. Sources: Google — Nano Banana (https://deepmind.google/models/gemini-image/); Google — Veo (https://deepmind.google/models/veo/); OpenAI — GPT Image 2 (https://developers.openai.com/api/docs/models/gpt-image-2); ByteDance Seed (https://seed.bytedance.com/en/); Wikipedia — Midjourney (https://en.wikipedia.org/wiki/Midjourney); Black Forest Labs on Hugging Face (https://huggingface.co/black-forest-labs); Qwen-Image (https://huggingface.co/Qwen/Qwen-Image); Wan 2.2 (https://huggingface.co/Wan-AI/Wan2.2-T2V-A14B); Lightricks LTX-2.5 (https://huggingface.co/Lightricks/LTX-2.5); MiniMax H3 (https://huggingface.co/MiniMaxAI/MiniMax-H3); Kling AI (https://klingai.com/global/); Runway Gen-4.5 (https://runwayml.com/research/introducing-runway-gen-4.5)
