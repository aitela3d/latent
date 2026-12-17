---
id: comfy-cfg-denoise-seed
category: comfyui
title: CFG, denoise and seed: three knobs that decide everything
summary: How the three main sampler settings work, which values to use for different tasks, and why the same picture repeats or does not.
minutes: 7
level: 1
diagrams: [comfy-cfg-scale, comfy-img2img-denoise]
---

## Why you need to know this

[[ksampler|KSampler]] has many fields, but three of them change the result more than the others. [[seed|Seed]] decides which variant of the picture you get. [[cfg|CFG]] decides how strictly the model follows the prompt. [[denoise|Denoise]] decides how much of the source picture stays in img2img. When you understand what each knob does, you can look for a variant on purpose, repeat a good shot, and improve finished pictures, instead of turning everything at random.

## Seed: the number of randomness

Generation starts with random [[noise|noise]]. Seed is the number that this noise comes from. The same seed with the same settings and model gives the same picture, and a different seed gives a different variant. ComfyUI creates the noise on the CPU, so the starting noise from one seed is the same on different computers. The picture itself can still differ a little, because different GPUs calculate with different precision.

Next to seed there is `control_after_generate`:
- **randomize** is a new random seed after every run (the default);
- **fixed** means the seed does not change, which is convenient for comparing other settings;
- **increment** / **decrement** add or subtract one.

:::warn
The value changes right after the job is added to the queue. The number in the field is already the seed for the *next* run. Look for the real seed of a good picture in its metadata or in the queue history.
:::

## CFG: how strongly to follow the prompt

At each step the model makes two predictions: one with the positive prompt and one with the [[negative-prompt|negative prompt]]. The result is calculated like this: take the negative prediction and add the difference between the positive and the negative, multiplied by CFG. The higher the CFG, the further the result moves away from the negative and toward the positive.

Three practical conclusions follow from this:
- **CFG costs time.** Two predictions per step means twice the work. When CFG is exactly 1, ComfyUI skips the negative prediction. Generation is twice as fast, but the negative prompt stops working.
- **Too high a CFG does harm.** The picture gets "overcooked": blown highlights, acid colors and plastic skin.
- **The right value depends on the model.** The values from the official templates are in the diagram.

{{diagram:comfy-cfg-scale}}

Models with [[guidance-distillation|distilled guidance]], for example Flux dev, work with CFG 1. Their prompt strength is set separately, with the [[flux-guidance|FluxGuidance]] node. The templates use 3.5. The model is calculated only once, so speed does not suffer.

## Denoise: how much of the source to keep

When you generate from scratch, denoise is always 1.0: the latent is fully replaced with noise. In img2img, a real picture goes to the input, and denoise decides how deeply to add noise to it before redrawing.

{{diagram:comfy-img2img-denoise}}

Technically, denoise chooses the noise level to start from. With denoise 0.5, the sampler skips the first half of the schedule, where the composition is decided, and works only with the lower half. An interesting detail is that ComfyUI still makes the set number of steps. It builds a longer schedule and takes the last steps from it.

Guidelines:
- **0.15–0.3** improves details and sharpness and changes almost nothing else. This is how the second pass after upscaling works.
- **0.4–0.6** redraws the picture with the same composition. For example, you can turn a rough render from Blender into a photorealistic scene.
- **0.7–0.9** is a noticeable rework: only the general shapes and colors of the source remain.

## Where you will meet this

- **Looking for a variant.** You set randomize and queue 8–10 runs, choose the best one, fix its seed, and then improve the prompt and settings.
- **Series for a client.** A fixed seed helps you make several similar pictures by changing only one word in the prompt.
- **[[inpainting|Inpainting]].** Inside the mask with a normal model, denoise is about 1.0 if you need to replace an object, and 0.3–0.5 if you only need to adjust it.
- **Upscaling with diffusion.** You enlarge the picture, encode it into a latent and run it through again with low denoise. New small details appear.
- **Comparing settings.** To compare two samplers or two LoRAs fairly, fix the seed. Then the difference between the pictures comes from the setting, not from chance.

## Myths and mistakes

- **"There are lucky seeds."** Seed does not control quality. A good seed for one prompt means nothing for another.
- **"The same seed on a different model gives the same picture."** No. The noise is the same, but a different model turns it into a different picture.
- **"The higher the CFG, the more accurate."** After a certain value, accuracy does not grow and quality drops.
- **"The negative prompt always works."** With CFG 1 it has no effect, and FluxGuidance does not bring it back.
- **"Denoise 1.0 in img2img is a fine adjustment."** It is the opposite: it is a full generation from scratch, and the source is not used.

:::summary
1. Seed chooses the variant. Fix it to repeat and compare, and look for the real value in the metadata.
2. CFG strengthens the difference between the positive and the negative prompt. With CFG 1, generation is twice as fast, but there is no negative prompt.
3. Denoise decides which noise level to start from. Low denoise means a fine adjustment, and high denoise means a new picture.
:::

Current as of December 2026. Sources: ComfyUI source code (https://github.com/Comfy-Org/ComfyUI) and official templates (https://github.com/Comfy-Org/workflow_templates).
