---
id: comfy-generation-types
category: comfyui
title: A map of generation types: T2I, I2V, V2V, TTS and the rest
summary: What the tasks of generative AI are called, how they differ, and how to find the right model and template from the name of a task.
minutes: 7
level: 1
diagrams: [gen-types-map]
---

## Why you need to know this

Clients describe tasks in human words: "bring this photo to life", "remove the wire from the picture", "make a voice-over in my voice". Models, templates and articles use short names for the same tasks: I2V, inpainting, voice cloning. If you know the map of names, a client request tells you at once what to look for in ComfyUI templates, on [[hugging-face|Hugging Face]] or on Civitai.

Names are almost always built on one scheme: **what goes in → what comes out**. T2V is text-to-video: from text to video. I2V is image-to-video: from an image to video. The digit 2 is read as "to".

## The map: input × output

{{diagram:gen-types-map}}

Rows show what you give, and columns show what you get. The most filled part of the map is images and video. Sound and 3D are developing fast, but ComfyUI has fewer tools for them so far.

## Images

- [[t2i|T2I]] is an image from text. It is the basic task, and almost everything starts with it.
- [[i2i|I2I]] is an image from an image. The source is partly noised and redrawn. The denoise setting decides how strongly.
- [[inpainting|Inpainting]] redraws only the area under a mask: remove an object, replace a face, fix a hand.
- [[outpainting|Outpainting]] draws the image beyond its edges, for example to turn a square into a 16:9 banner.
- [[image-editing|Image editing]] is editing by a text instruction: "change the T-shirt to blue". It is a separate class of edit models, with no manual mask.
- [[upscaling|Upscaling]] raises the resolution and adds detail.
- Helper tasks: [[background-removal|background removal]], [[segmentation|segmentation]] (selecting objects with a mask, for example SAM), [[relighting|relighting]], [[face-swap|face swap]], [[style-transfer|style transfer]].

## Video

- [[t2v|T2V]] is video from text. The model invents both the scene and the motion.
- [[i2v|I2V]] is video from an image. The image becomes the first frame, and the prompt describes the motion. In practice this is the most controllable way, because you can first perfect the frame in T2I.
- [[flf2v|FLF2V]] is video between a given first and last frame.
- [[v2v|V2V]] is a new video from a source video: the model takes the motion, poses or depth from it and redraws everything else.
- [[frame-interpolation|Frame interpolation]] adds in-between frames, for example turning 16 fps into 32.

Video models have their own native parameters. The official [[wan|Wan]] 2.2 14B template makes 81 frames at 16 fps, which is about 5 seconds. The HunyuanVideo 1.5 template makes 121 frames at 24 fps, also about 5 seconds, but smoother.

One model can often do several tasks. For example, Wan 2.2 5B works both as T2V and as I2V, so its template is called TI2V.

## Sound, speech and 3D

- [[tts|TTS]] is speech from text, and [[stt|STT]] is text from speech (for example, Whisper).
- [[voice-cloning|Voice cloning]] is TTS in someone else's voice or your own, from a short recording.
- [[text-to-music|Text-to-music]] is music from a description, for example in ACE-Step.
- [[v2a|V2A]] is sound for a finished video: the noise of waves for shots of the sea.
- [[s2v|S2V]] and [[lip-sync|lip-sync]] make a video of a talking person from sound: the lips move in time with the speech.
- [[image-to-3d|Image-to-3D]] is a 3D model from an image. It is useful for background objects in Blender.

## Where you will meet this

- **ComfyUI templates** are sorted by the same tasks: Image, Video, Speech & Voice, Music & SFX, 3D Model and others. Find the cell of the map you need, then open the template.
- **Model pages** on Hugging Face are marked with task tags: text-to-image, image-to-video, text-to-speech.
- **Real projects** are built from several cells. An ad clip is T2I for key frames, I2V to animate them, interpolation and upscaling for quality, and TTS and V2A for sound.

## How to choose a model for a task

1. **Find the cell on the map.** "Animate a product photo" is I2V, and "remove the background" is background removal.
2. **Open the official template.** It already has the needed nodes, links to model files and working settings.
3. **Check memory.** Big video models need a lot of VRAM, and many have lighter versions.
4. **Check the license.** Not all open models allow commercial use.
5. **Do a test run** on a short clip or at a small resolution before you start a series.

:::tip
For commercial work, the chain "T2I → I2V" is almost always better than pure T2V. You can agree on the key frame with the client in advance, and the video model is responsible only for the motion.
:::

## Myths and mistakes

- **"One model does everything."** Even universal models are strong in one area. For each task, look at the specialized templates.
- **"I2V is T2V with an image in the prompt."** No. The image sets the first frame itself. It is not a description of the scene.
- **"Upscaling restores real details."** It invents them. For faces and text this can be visible.
- **"V2V is just a filter."** V2V generates the video again and only relies on the structure of the source.

:::summary
1. The name of a task reads as "input → output": T2I, I2V, V2V, TTS.
2. Images and video are the most mature part of the map. Sound and 3D are catching up.
3. Real projects are chains of tasks, and the T2I → I2V pair most often wins.
:::

Current as of December 2026. Source of the model and template examples: the official ComfyUI templates (https://github.com/Comfy-Org/workflow_templates).
