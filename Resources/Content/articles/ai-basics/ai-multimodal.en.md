---
id: ai-multimodal
category: ai-basics
title: How a model sees and hears
summary: How a language model understands images, sound and video: patches, vision encoders, audio tokens and omni models. And what follows from this for screenshots, dataset captions and voice assistants.
minutes: 8
level: 2
diagrams: []
---

## Why you need to know this

You send [[claude|Claude]] a screenshot of a [[comfyui|ComfyUI]] error, caption a [[lora|LoRA]] dataset with Qwen3-VL, listen to a voice assistant's reply. All of this is multimodality. Once you understand how a model "sees" and "hears", it becomes clear why small text in a screenshot is read with mistakes, why big images cost more than small ones, and why voice models can now understand intonation.

## The main trick: turn everything into tokens

A transformer can work with sequences of vectors. It does not care where they came from. That is why [[multimodal|multimodality]] is almost always built the same way: any modality (an image, sound, video) is turned into a sequence of tokens and fed to the model alongside the text.

:::analogy
Think of a translator who has been given a photographer and a sound engineer as assistants. They describe what they saw and heard in a language the translator understands, and the translator then reasons about everything at once. The more accurate the description, the better the reasoning.
:::

## How a model sees an image

An image is cut into square [[patch|patches]], like a jigsaw puzzle. Each patch becomes a vector, a visual token. This is how a [[vit|ViT]], or Vision Transformer, works. In the 2020 paper, a 224×224 image was cut into patches of 16×16 pixels, giving 196 tokens.

A typical [[vlm|VLM]], a vision-language model, is assembled from three parts:

1. A ViT-based vision encoder turns the image into patch vectors. Often this is CLIP or SigLIP.
2. A small projector translates these vectors into the LLM's "language".
3. The language model sees them as special tokens next to the text of the prompt.

This recipe was described by the LLaVA work in 2023: first you train only the projector on "image – caption" pairs, then you fine-tune everything together on questions and answers about images.

## The price of an image

An image in the context is hundreds or thousands of tokens. According to the Claude documentation, a 1000×1000 pixel image takes about 1296 tokens. A 1920×1080 screenshot is downscaled to 1456×819 in standard mode and takes about 1560 tokens.

Some practical conclusions follow:

- Big images cost more, but images that are too small lose detail.
- Small text becomes unreadable when downscaled. If a line of a log matters, it is better to crop the screenshot to the area you need than to send the whole screen.
- Ten screenshots in an agent quickly eat up the context.

## What VLMs are worse at

A model can describe a scene very well. It does worse at exact counting of objects, coordinates, spatial relationships and small text. There are also visual [[hallucination|hallucinations]]: the model "sees" something that is not in the image, especially if the prompt nudges it.

This matters for dataset captions: auto-[[captioning|captions]] need to be reviewed. A model can confidently name the wrong color or add a detail that does not exist, and the LoRA will learn the mistake.

## How a model hears

Sound has the same length problem. Audio at 24 kHz is 24,000 numbers per second, far too many for a transformer. A [[audio-codec|neural audio codec]] helps: it compresses sound into a short sequence of audio tokens and can reconstruct the sound from them.

Examples:

- SoundStream (Google, 2021) at 3 kbps sounded better than the classic Opus codec at 12 kbps.
- Mimi, from the Moshi voice model, compresses speech to 12.5 frames per second.

Speech and music synthesis models generate such tokens almost the way an LLM generates text, and the codec turns them into sound.

## Omni models: hearing and answering in voice

A classic voice assistant is a chain of three models: speech recognition, an LLM, speech synthesis. At the joins, intonation, pauses and laughter are lost, and latency grows.

An [[omni-model|omni model]] processes sound directly and answers in voice itself. In 2024 [[openai|OpenAI]] introduced GPT-4o, where the "o" stands for omni. Among open models there is Qwen3-Omni: it accepts text, images, audio and video, and answers in text and speech in streaming mode. Inside it has a Thinker–Talker design: the "thinker" understands and forms the answer, and the "talker" turns it into speech.

## Understanding is easier than creating

A model that understands images cannot necessarily draw them. Understanding means an image in and text out. Generation is the reverse, and it is much harder. That is why many multimodal LLMs call a separate model to create images.

The links also work in the other direction. The [[qwen-image|Qwen-Image]] image generator uses the multimodal model Qwen2.5-VL as its text encoder: its understanding of the prompt steers the diffusion. In ComfyUI this is the file `qwen_2.5_vl_7b.safetensors`.

## Common mistakes and myths

**"The model sees an image like a human."** It sees a set of patches at limited resolution. Small things you notice at once may simply never reach the model.

**"The higher the resolution, the better the answer."** Up to a limit, yes. Beyond that the image is downscaled to the limit anyway, and the extra pixels only slow down the upload.

**"An omni model is an LLM plus speech synthesis."** The difference is that sound is processed directly, with no intermediate text, so intonation and emotion are preserved.

**"If a model understands images, it also draws them."** Understanding and generation are different tasks, often handled by different models.

:::summary
1. Any modality is turned into tokens: an image into patches, sound into the codec's audio tokens.
2. VLM = vision encoder + projector + LLM; an image costs hundreds or thousands of tokens, and fine details are lost.
3. Omni models hear and answer in voice directly, without a chain of three models.
:::

Current as of December 2026. Sources: An Image is Worth 16x16 Words — ViT (https://arxiv.org/abs/2010.11929); Visual Instruction Tuning — LLaVA (https://arxiv.org/abs/2304.08485); Claude — Vision (https://platform.claude.com/docs/en/build-with-claude/vision); SoundStream (https://arxiv.org/abs/2107.03312); Moshi and Mimi (https://github.com/kyutai-labs/moshi); OpenAI — Hello GPT-4o (https://openai.com/index/hello-gpt-4o/); Qwen3-Omni (https://huggingface.co/Qwen/Qwen3-Omni-30B-A3B-Instruct); Comfy-Org Qwen-Image (https://huggingface.co/Comfy-Org/Qwen-Image_ComfyUI).
