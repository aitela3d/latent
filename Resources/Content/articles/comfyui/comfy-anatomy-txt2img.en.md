---
id: comfy-anatomy-txt2img
category: comfyui
title: Anatomy of a basic workflow: from prompt to PNG
summary: The seven nodes that almost every image generation is built from: what each one does and which settings matter.
minutes: 7
level: 1
diagrams: [comfy-graph-txt2img]
---

## Why you need to know this

Almost every image workflow is built around the same skeleton of seven nodes. This is true from a simple SDXL graph to a complex graph with LoRA and ControlNet. Everything else is an add-on. If you understand this skeleton, someone else's graph with a hundred nodes reads like familiar text. You find the sampler, look at what goes into it, and the logic of the author is clear.

## The whole picture

{{diagram:comfy-graph-txt2img}}

Data goes from left to right. The model and the text become numbers. The sampler draws the image in compressed form. The decoder turns it into pixels. The last node saves the file.

## 1. Loading the model

[[load-checkpoint|Load Checkpoint]] opens a [[checkpoint|checkpoint]] file from the `models/checkpoints` folder and gives three outputs:
- `MODEL` is the diffusion model that removes noise from the image;
- `CLIP` is the [[text-encoder|text encoder]] that turns the prompt into numbers;
- `VAE` is the [[vae|VAE]] that converts the image between pixels and latent.

This is how "all-in-one" models like SD 1.5 and SDXL are built. Newer models such as Flux, [[qwen-image|Qwen-Image]] and [[wan|Wan]] usually come as separate files. Then three nodes are used instead of one: [[load-diffusion-model|Load Diffusion Model]], [[load-clip|Load CLIP]] and [[load-vae|Load VAE]]. The idea is the same. The parts are just stored in different folders.

## 2. Prompts

Two [[clip-text-encode|CLIP Text Encode]] nodes receive `CLIP` and text. The upper one encodes the positive prompt, which says what to draw. The lower one encodes the [[negative-prompt|negative prompt]], which says what to avoid. The output is [[conditioning|conditioning]]: a set of numbers that the model uses to understand the task.

The negative prompt works only if CFG is above 1. Models that run with CFG 1, for example Flux dev, simply ignore it.

## 3. Empty latent

[[empty-latent-image|Empty Latent Image]] sets the size and the number of images. The default is 1024 × 1024 and `batch_size` 1. The node creates an empty [[latent|latent]]: a compressed form of the image where each side is 8 times smaller. An image of 1024 × 1024 corresponds to a latent of 128 × 128.

Choose the size to fit the model. SD 1.5 was trained on 512 × 512, and SDXL on about 1024 × 1024. If you ask SD 1.5 for an image of 1024 × 1024, it often repeats objects: two faces, extra hands.

If you set `batch_size` to 4, the sampler makes four different images in one pass. Each one gets its own noise, even though the seed is the same. This is faster than four separate runs, but it needs more video memory.

## 4. Sampler

[[ksampler|KSampler]] is the heart of the graph. It fills the latent with noise and, in several steps, turns the noise into an image while checking the prompts. The main settings are:
- **seed** is the number of the random noise: the same seed with the same settings gives the same image;
- **steps** is the number of steps, 20 by default;
- **cfg** is how strictly to follow the prompt, 8.0 by default;
- **sampler_name** and **scheduler** are the step algorithm and how noise is spread across the steps;
- **denoise** is how much of the path to take; for generating from scratch it is always 1.0.

It is better to take the starting values from the official template of the model. The SDXL template uses 25 steps, CFG 8, euler and normal. The Flux dev template uses 20 steps, CFG 1, euler and simple, and the strength of prompt following is set separately, through [[flux-guidance|FluxGuidance]].

## 5. Decoding

[[vae-decode|VAE Decode]] takes the finished latent and the `VAE` from the loader and restores the pixels. For large images and video there is a tiled version. It decodes in pieces and needs less memory.

The VAE must match the model, because different families build latents differently. For example, the SDXL latent has 4 channels, and the Flux latent has 16. With the wrong VAE you get garbage or an error.

## 6. Saving

[[save-image|Save Image]] writes a [[png|PNG]] to the `output` folder with the prefix from the `filename_prefix` field. The whole graph goes into the metadata of the file. The Preview Image node only shows the result and does not save anything permanently. This is convenient for draft runs.

## Where you will meet this

- **Official templates.** The ComfyUI template menu opens ready graphs for each model. They already have the right loaders, sizes and sampler settings.
- **Img2img.** It is the same graph, but instead of the empty latent there are [[load-image|Load Image]] and [[vae-encode|VAE Encode]], and denoise is below 1.
- **LoRA.** [[lora-loader|LoraLoader]] sits between the loader and the rest of the graph. It changes `MODEL` and `CLIP` and does not touch the rest of the skeleton.

## Myths and mistakes

- **"More steps give a better image."** After a certain number of steps, quality hardly grows, but time grows in a straight line.
- **"A high CFG follows the prompt more exactly."** A CFG that is too high burns the image: acid colors and plastic skin.
- **"You can use any VAE."** The VAE must be from the same family as the model.
- **"Size does not matter."** A size very different from the training size gives repeats and breaks the composition.

:::summary
1. The skeleton of generation: loader → two prompts and an empty latent → KSampler → VAE Decode → Save Image.
2. New models load as three files (model, encoder, VAE) instead of one checkpoint.
3. Take the starting settings from the official template of the model, not the default values.
:::
