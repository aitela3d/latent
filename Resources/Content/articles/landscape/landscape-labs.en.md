---
id: landscape-labs
category: landscape
title: "Who is who: AI labs and their models"
summary: A map of the main AI companies: who makes language models, who makes images, video and audio, who releases open weights, and how not to get lost in the names.
minutes: 7
level: 1
diagrams: []
---

## Why it matters

Every week a new model comes out, and dozens of names flash through the news: Claude, Gemini, Kling, FLUX, Qwen. If you don't know who stands behind them, it is easy to mix up a brand, a model and a service, overpay a middleman, or build your work on a tool that shuts down in six months. A simple map is enough: a few big general-purpose labs, strong Chinese teams, media specialists, and the platforms through which you can conveniently call all of them.

:::analogy
The world of AI models is like the car market. Some concerns make everything, from small city cars to trucks. Some niche brands make only sports cars. And some dealers have cars from different makers in one showroom. To choose a car, it helps to know who built it, not only where you bought it.
:::

## The big three and their neighbors

The core of the industry is a few [[frontier-lab|frontier labs]] that have enough money and compute for the largest models.

- **[[openai|OpenAI]]** — the maker of ChatGPT, the [[gpt|GPT]] models and the GPT Image picture generator. It was ChatGPT that made generative AI mainstream in 2022.
- **[[anthropic|Anthropic]]** — a company founded by former OpenAI employees, the maker of [[claude|Claude]] and [[claude-code|Claude Code]]. It focuses on safety and programming.
- **[[google-deepmind|Google DeepMind]]** — Google's AI division with the widest lineup: [[gemini|Gemini]] for text, Nano Banana for images, Veo for video, Lyria for music, and the open [[gemma|Gemma]] models.

Two more notable players are nearby. Elon Musk's [[xai|xAI]] makes the [[grok|Grok]] models and has been part of SpaceX since February 2026. [[meta-ai|Meta]] was for years the main supplier of open [[llama|Llama]] models, but in 2026 it changed course: its new model, Muse Spark, is closed.

These companies keep their best models [[closed-model|closed]]: you can reach them only through apps and an [[api|API]]. There are exceptions: Google has the open Gemma, and OpenAI has gpt-oss.

## Europe

The European scene is smaller, but it has two important names. [[mistral-ai|Mistral AI]] from Paris makes language models, many with open weights, and promotes the idea of European "sovereign" AI. [[flux|Black Forest Labs]] from Freiburg was founded by the authors of Stable Diffusion; its FLUX models became the standard for open image generation in [[comfyui|ComfyUI]].

## China

Chinese labs are a big topic of their own. [[deepseek|DeepSeek]], the [[qwen|Qwen]] team from Alibaba, Moonshot with its Kimi models, Z.ai with GLM, MiniMax, and [[bytedance-seed|ByteDance Seed]] are the ones that now release the most strong models with [[open-weights|open weights]]. You can read more about them in the article "Chinese labs and why they matter".

## Media specialists

Not every important company makes general-purpose models. Many picked one niche and are strong exactly there.

- **Images:** [[midjourney|Midjourney]] has a great look out of the box, Ideogram is good at text in images, Recraft at vector graphics.
- **Video:** [[runway|Runway]] offers tools for editing and VFX, then there is Kling from Kuaishou, Luma with its Ray models, and Lightricks with the open LTX.
- **Audio:** [[elevenlabs|ElevenLabs]] does speech synthesis and dubbing, [[suno|Suno]] makes songs with vocals.
- **3D:** Meshy, Rodin, and the open TRELLIS from Microsoft and Hunyuan3D from Tencent.

## Intermediary platforms

A separate layer is services that hardly make models themselves and instead give access to other people's. [[openrouter|OpenRouter]] collects language models from different companies under one API. [[fal|fal]] and Replicate do the same for images, video and audio. [[krea|Krea]] and Higgsfield are creative studios where you can compare dozens of models in one interface. The weights of open models usually live on [[hugging-face|Hugging Face]].

An intermediary is convenient, but the model does not become theirs. Quality, content rules and the model's lifespan are decided by its creator.

## How to read the names

A model name usually has three parts: family, generation, and class or size.

- **Family** — the brand: Claude, Gemini, Qwen, FLUX.
- **Generation** — the version number: Gemini 4, FLUX.2, Wan 2.2. Numbers grow fast, and comparing them across companies is pointless: one company's version five is not necessarily better than another company's version four.
- **Class or size** — Haiku, Sonnet, Opus at Anthropic; Flash and Pro at many others; or the number of parameters, as in Gemma 4 12B. For [[moe|MoE models]] the total and the active number of parameters are often both given: Qwen4-35B-A3B means 35 billion in total and about 3 billion active.

There are also suffixes. Preview is an early version that may change. Turbo, Flash and Lite are fast, cheap variants. Instruct or it is a model fine-tuned to follow instructions.

## Common mistakes and myths

**"Model and service are the same thing."** Kling in Krea and Kling on the Kling AI site are the same model, but prices, limits and settings may differ.

**"If a model is on Hugging Face, I can use it any way I like."** Open weights do not mean a free license. Llama, FLUX.1 [dev] and many Chinese models have their own terms: read the [[model-license|license]] before a commercial project.

**"The newest version is always the best for my task."** New models are often stronger on average, but for a specific task an older one may work more reliably and cost less. Test on your own examples.

**"A closed service will be around forever."** OpenAI shut down Sora in 2026, and Udio turned off track downloads in 2025. Keep your results locally and don't build a process on a single service without a backup.

:::summary
1. The core of the industry is a few frontier labs: OpenAI, Anthropic, Google DeepMind, plus xAI and Meta; their best models are closed.
2. Open weights now come most often from China, from Mistral, Black Forest Labs, and from Google with Gemma; media specialists are strong in their niche.
3. Tell the model's creator apart from the intermediary platform, read a name as "family — generation — class", and always check the license.
:::

Current as of December 2026. Sources: Anthropic (https://www.anthropic.com/news); OpenAI — API models (https://developers.openai.com/api/docs/models); Google — Gemini API models (https://ai.google.dev/gemini-api/docs/models); Meta — Muse Spark (https://about.fb.com/news/2026/04/introducing-muse-spark-meta-superintelligence-labs/); xAI — models (https://docs.x.ai/docs/models); Wikipedia — Black Forest Labs (https://en.wikipedia.org/wiki/Black_Forest_Labs); Mistral AI (https://mistral.ai/news); OpenAI — Sora shutdown (https://help.openai.com/en/articles/20001152); Udio — A new era (https://www.udio.com/blog/a-new-era)
