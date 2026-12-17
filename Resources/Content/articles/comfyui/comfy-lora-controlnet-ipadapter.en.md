---
id: comfy-lora-controlnet-ipadapter
category: comfyui
title: LoRA, ControlNet, IP-Adapter: how to control generation
summary: Three ways to tell the model more than a prompt can hold: new knowledge, exact structure and a visual reference. When to use which, and how to combine them.
minutes: 8
level: 2
diagrams: [comfy-lora-injection, comfy-controlnet]
---

## Why you need to know this

A prompt describes an idea well, but it describes exact things badly. You cannot explain a client's brand style, a pose from a reference or a specific product in words. ComfyUI has three main tools for this. Each one gives a different type of control:
- [[lora|LoRA]] gives **new knowledge**: a style, a character, an object, a type of motion;
- [[controlnet|ControlNet]] gives **structure**: pose, outlines, scene depth;
- [[ip-adapter|IP-Adapter]] gives a **visual reference**: "make it look like this picture".

When you understand the difference, choosing the right tool for a task takes seconds.

## LoRA: extra training in a small file

A LoRA is trained on a small set of captioned pictures. Often a few dozen are enough. It does not store a new model. It stores corrections to a part of the base model's weights. So the file weighs megabytes, not gigabytes.

{{diagram:comfy-lora-injection}}

In the graph, a LoRA is connected with the [[lora-loader|LoraLoader]] node, between the loader and the rest of the graph. It has two strengths:
- `strength_model` is the influence on the diffusion model;
- `strength_clip` is the influence on the text encoder.

Usually you start with 0.7–1.0. A strength that is too high gives burnt colors and artifacts. Many LoRAs are trained with a [[trigger-word|trigger word]]. You need to add it to the prompt, otherwise the effect will be weak. You can connect several LoRAs in a chain, but then it is better to lower their strengths, because the effects add up.

The main rule is **compatibility**. A LoRA works only with the model family it was trained for. A LoRA for SDXL will not fit Flux, and a LoRA for [[wan|Wan]] 2.1 may not fit Wan 2.2. On Civitai this is the Base Model field.

There are related formats: [[lycoris|LyCORIS]] (LoHa, LoKr) and [[dora|DoRA]]. In ComfyUI they are connected with the same LoraLoader.

## ControlNet: structure from a reference

ControlNet is a separate model that mixes a control picture into the generation. The model does not copy the reference. It receives hints: "here is an edge", "this is closer", "the hand is here".

{{diagram:comfy-controlnet}}

It is a chain of three parts:
1. The **[[controlnet-preprocessors|preprocessor]]** turns a photo into a control picture: Canny makes outlines, Depth makes a depth map, and DWPose or OpenPose makes a pose skeleton. Most preprocessors are in the comfyui_controlnet_aux pack. Canny is in the core.
2. The **ControlNet model** for the needed type of signal and for the family of the base model.
3. **[[apply-controlnet|Apply ControlNet]]** attaches the signal to the prompt. Its controls are `strength`, and `start_percent` and `end_percent`, which set the part of the steps where it works.

A tip: do not keep ControlNet on for all steps. If you turn it off for the last 20–30% of the steps, the model draws the details more freely, and the composition does not drift anymore.

## IP-Adapter: a picture instead of words

IP-Adapter lets you use a picture as a prompt. The reference is encoded by the [[clip-vision|CLIP Vision]] model, and this code goes into the model through an additional attention channel. The add-on itself is small, about 22 million parameters.

The generation takes over the style, the colors and the general look of the object, while the text still controls the content. In ComfyUI, the ComfyUI_IPAdapter_plus pack is usually used for this. Its author marked it as "maintenance only": there will be no new features. IP-Adapters were made mostly for SD 1.5 and SDXL.

For the face of a specific person there is a separate class: [[identity-adapters|ID adapters]]. These are InstantID, PuLID and InfiniteYou. In newer model families, similar tasks are often solved by edit models, which take a reference picture directly.

## How to combine them

| Task | Tool |
|---|---|
| A client's brand style in every picture | Style LoRA |
| A character or product that must be recognizable | Character or object LoRA |
| An exact pose or camera angle from a reference | ControlNet (pose or depth) |
| Repeat the composition of a sketch | ControlNet (Canny or lines) |
| "Make it in the spirit of this picture" | IP-Adapter |
| The face of a specific person without training | ID adapter |

The tools work very well together: a LoRA gives the style, ControlNet gives the pose, and IP-Adapter gives the color palette. Add them one at a time and check each step with a fixed seed. If the result got worse, first lower the strengths instead of adding a new tool.

## Myths and mistakes

- **"A LoRA fits any model."** Only its own family. A LoRA for another family does nothing at best, and spoils the picture at worst.
- **"Strength 1.0 is required."** It is just a starting point. Often 0.6–0.8 is better, especially with several LoRAs.
- **"ControlNet copies the picture."** It passes only the structure. Colors, materials and style come from the prompt and the model.
- **"IP-Adapter is a face replacement."** It passes a general similarity. For an exact face you need ID adapters or a LoRA.
- **"The more tools, the better."** Each one pulls the generation in its own direction, and extra ones only get in the way.

:::summary
1. LoRA adds knowledge (a style, a character, an object) and works only with its own model family.
2. ControlNet passes structure through a preprocessor. Strength and the range of steps set how strict it is.
3. IP-Adapter and ID adapters use a picture as a prompt. For new models, edit models replace them more and more often.
:::

Current as of December 2026. Sources: ComfyUI source code (https://github.com/Comfy-Org/ComfyUI), the IP-Adapter paper (https://arxiv.org/abs/2308.06721), the ComfyUI_IPAdapter_plus pack (https://github.com/cubiq/ComfyUI_IPAdapter_plus).
