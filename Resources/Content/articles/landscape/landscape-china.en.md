---
id: landscape-china
category: landscape
title: Chinese labs and why they matter
summary: Who DeepSeek, Qwen, Kimi, GLM, MiniMax, Seed and Hunyuan are, why they set the pace in open weights, and what to keep in mind when you work with their models.
minutes: 7
level: 2
diagrams: []
---

## Why it matters

If you run models locally or build pipelines in [[comfyui|ComfyUI]], you almost certainly already use Chinese models: Wan for video, Qwen for text and images, Hunyuan3D for 3D. In 2025–2026 it was Chinese labs that released the most strong models with open weights. You need to know who they are and how they differ so that you can choose models consciously and take licenses, privacy and the quirks of their answers into account.

:::analogy
Chinese labs in the world of open models are like electronics makers that in a few years went from "cheap copies" to flagships. At first they were underestimated, then they were compared with the leaders, and now the leaders themselves look up to them.
:::

## The DeepSeek moment

The turning point was January 2025. [[deepseek|DeepSeek]], a lab from Hangzhou owned by the hedge fund High-Flyer, released the reasoning model DeepSeek-R1 with open weights under the MIT license. It was comparable to the best closed [[reasoning-model|reasoning models]] of its time, and a detailed technical report explained how it was trained.

An important detail: because of US export limits on powerful chips, DeepSeek, according to Wikipedia, bet on efficiency in training and running. This showed the industry that a strong model can come not only from piling on compute but also from engineering thrift.

## Who is who

**Giants with their own labs:**

- **Alibaba** — the [[qwen|Qwen]] team: language models of all sizes, many under Apache 2.0, plus [[qwen-image|Qwen-Image]] for images and [[wan|Wan]] for video.
- **ByteDance** — the [[bytedance-seed|Seed]] team: the closed [[seedream|Seedream]] and [[seedance|Seedance]] for media, the Seed language models, and the open Seed-OSS-36B.
- **Tencent** — the [[tencent-hunyuan|Hunyuan]] family: open HunyuanImage, HunyuanVideo and Hunyuan3D.
- **Kuaishou** — a video platform, the maker of [[kling|Kling]].

**Independent labs:**

- **DeepSeek** — open language models under MIT.
- **Moonshot AI** — an assistant and the [[kimi|Kimi]] models, strong in agent tasks and code.
- **Z.ai**, formerly Zhipu AI — the [[glm|GLM]] models; in January 2026 the company went public on the Hong Kong stock exchange.
- **[[minimax|MiniMax]]** — the M-series language models and the H3 video model in the Hailuo app; the company's shares are also traded in Hong Kong.

## Why it matters to you

**Open weights.** Most of the fresh open models are Chinese. Qwen offers sizes from tiny to giant, Wan 2.2 became the video standard in ComfyUI, and Kimi, GLM and MiniMax publish the weights of large models for agents and code.

**Price.** The APIs of Chinese labs are usually noticeably cheaper than Western flagships. For bulk tasks such as data labeling or drafts, this is a real saving.

**Release speed.** New versions come out often, sometimes every few weeks. This is a plus for experiments, but for production it is better to pin a specific version.

## What to keep in mind

**Privacy.** If you use the official apps and APIs of Chinese companies, your data is processed on their servers and under Chinese law. For confidential projects there are two ways: run open weights locally or on a rented GPU, or call the model at a Western provider, for example through [[openrouter|OpenRouter]].

**Censorship.** Models from Chinese companies follow the requirements of Chinese regulators. For example, the DeepSeek chatbot, according to Wikipedia, avoids topics such as the events on Tiananmen Square and the political status of Taiwan. For generating images and code this usually doesn't get in the way, but keep it in mind for texts on public issues.

**Licenses.** They differ a lot: MIT at DeepSeek, Apache 2.0 for many Qwen models and Wan 2.2, and own licenses for Kimi, GLM, MiniMax H3 and Hunyuan. Before a commercial project, read the [[model-license|license]] of the specific model: even within one company the terms may change from version to version.

**Hardware.** Flagship open models are huge: DeepSeek, Kimi or Qwen3.8, with hundreds of billions and even trillions of parameters, cannot run on a Mac with 16 GB. Even Qwen4-35B-A3B in a 4-bit quant takes about 20 GB, so only smaller models are realistic locally.

## As of December 2026

The most notable fresh releases: DeepSeek-V4 in Flash and Pro versions, Qwen4-35B-A3B (December 3, 2026, Apache 2.0), Kimi K3.1 Pro, GLM-5.4, MiniMax M4 and the video model MiniMax H3, Seedream 5.5 and Seedance 2.5. In a few months the list will change, so check the model cards.

## Common mistakes and myths

**"Chinese models are copies of Western ones."** DeepSeek, Qwen and others publish their own architecture ideas and training methods, which other teams discuss and adopt.

**"If a model is Chinese, your data goes to China."** Data goes to the place where the model is run. Open weights on your own computer or a rented server send nothing anywhere by themselves.

**"Open means you can do anything."** Licenses of Chinese models are as varied as those of Western ones. Apache 2.0 and MIT are not the rule; they are common, but not universal.

:::summary
1. Chinese labs — DeepSeek, Qwen, Kimi, GLM, MiniMax, Seed, Hunyuan, Kling — are now the main source of strong open models and cheap APIs, and Kling and Seed also run strong closed media services.
2. DeepSeek-R1 showed in 2025 that frontier level can be reached through efficiency, not only through compute.
3. Keep in mind the privacy of official services, censorship in answers, different licenses and real hardware requirements.
:::

Current as of December 2026. Sources: Wikipedia — DeepSeek (https://en.wikipedia.org/wiki/DeepSeek); Wikipedia — DeepSeek chatbot (https://en.wikipedia.org/wiki/DeepSeek_%28chatbot%29); DeepSeek-R1 (https://huggingface.co/deepseek-ai/DeepSeek-R1); Qwen on Hugging Face (https://huggingface.co/Qwen); Wikipedia — Zhipu AI (https://en.wikipedia.org/wiki/Zhipu_AI); Wikipedia — Moonshot AI (https://en.wikipedia.org/wiki/Moonshot_AI); MiniMax (https://www.minimax.io/news); ByteDance Seed (https://seed.bytedance.com/en/); Tencent Hunyuan3D (https://huggingface.co/tencent/Hunyuan3D-2.1); Wikipedia — Kling AI (https://en.wikipedia.org/wiki/Kling_AI)
