---
id: comfy-vram-survival
category: comfyui
title: Not enough VRAM: offload, fp8, GGUF, tiled VAE
summary: What uses video memory, how ComfyUI helps itself when memory runs out, and which steps help when the model still does not fit.
minutes: 8
level: 2
diagrams: [comfy-vram-budget]
---

## Why you need to know this

The most common problem in local generation is not speed, but memory. Models grow faster than video cards: Flux.1 dev in full precision weighs almost 24 GB, and video models are even bigger. An [[oom|OOM]] error, or a generation that suddenly runs ten times slower, is almost always a [[vram|VRAM]] story. If you understand what the memory is spent on, you can run a big model even on a mid-range card, or choose a cloud GPU without overpaying.

## The idea: a memory budget

Video memory is a budget, and all of this must fit in it:
- **the weights of the diffusion model** are the biggest item: 12 billion parameters in bf16 take about 24 GB, and in fp8 about 12 GB;
- **activations** are the intermediate data of the computation. They grow with resolution, video length and batch size;
- **the text encoder and the VAE** are needed only for a short time, and ComfyUI loads and unloads them.

{{diagram:comfy-vram-budget}}

The key idea of the diagram: the same model can come in different sizes. Going from bf16 to Q8_0 makes the file two times smaller with almost no loss of quality. The T5 encoder is also big, and its fp8 version is two times smaller.

:::analogy
Video memory is a work desk, system RAM is a closet next to it, and the disk is a storage room in the basement. You can only work with what is on the desk. If the desk is small, you must carry things from the closet. This is slower, but the work goes on. Carrying things from the storage room takes very long.
:::

## What ComfyUI does by itself

ComfyUI can [[offloading|offload]] part of the weights to system RAM. On [[nvidia|NVIDIA]] cards with PyTorch 2.8 or newer, **Dynamic VRAM** is on by default. ComfyUI decides by itself which weights to keep on the card and which to load when needed. Models that are not needed right now, for example the encoder after the prompt is encoded, go to system RAM. The next time they are taken from there and not from the disk.

That is why many old tips are out of date. For example, with Dynamic VRAM on, the flag `--lowvram` does nothing. The ComfyUI help says this directly. The flag `--reserve-vram` is still useful: it leaves a reserve of video memory for the system and other programs. For more, see the card on [[vram-flags|VRAM flags]].

The other side of offloading is speed. If the model is much bigger than the video memory, the weights constantly travel between system RAM and the card, and generation becomes several times slower. If system RAM is not enough either, the system starts to use the disk, and everything almost stops.

## What to do when memory is not enough

The order goes from simple to hard:

1. **Find the cause.** ComfyUI highlights the node where the error happened. The sampler, VAE Decode and model loading are fixed in different ways.
2. **Make the task smaller.** Use a lower resolution, a shorter video, and batch 1 instead of 4. Instead of a [[batch-vs-queue|batch]], put several runs in the queue. The time is almost the same, and it needs less memory.
3. **Use [[fp8-weight-dtype|fp8]].** A ready fp8 file, or `weight_dtype` in Load Diffusion Model, gives two times less memory. A real speed-up (the option `fp8_e4m3fn_fast` or the flag `--fast`) exists only on NVIDIA cards with compute capability 8.9 or higher (the RTX 40 generation and newer). On other cards fp8 saves memory, but not time.
4. **Switch to [[comfyui-gguf|GGUF]].** Q8_0 is almost the same as the original, Q5–Q6 is a good compromise, and Q4 is for very little memory. There are also [[gguf|GGUF]] versions of T5.
5. **Decode in pieces.** If the error is in VAE Decode, replace the node with VAE Decode (Tiled). The image or video is then decoded in parts.
6. **For video, use [[block-swap|block swap]].** Some blocks of the model stay in system RAM and are loaded one by one.
7. **Try 4-bit models.** [[nunchaku|Nunchaku]] runs models compressed with the SVDQuant method. According to the authors' paper, Flux.1 uses 3.5 times less memory than the original model and runs 3 times faster than with 4-bit compression of the weights only (on a laptop [[rtx-4090|RTX 4090]]).
8. **Rent a GPU.** If the task is regular and the model is big, renting a cloud card with 48–80 GB is often cheaper than the time spent on squeezing the model.

:::warn
If OOM appears after several successful runs, the memory is held by models from earlier graphs. Restarting ComfyUI helps, or you can unload the models through the [[api|API]]: `POST /free` with the parameters `unload_models` and `free_memory`.
:::

## Where you will meet this

- **Your Mac.** On a [[comfyui-mac|Mac with Apple Silicon]] there is no separate video memory: the 16 GB are shared by macOS, programs and the model. fp8 computation and SageAttention do not work there, and big models are easier to use in GGUF.
- **A cloud pod.** On an RTX 4090 with 24 GB, models of the Flux dev level work in fp8 without problems. 14B video models work in fp8 and with accelerating LoRAs.
- **Other people's workflows.** A graph built by its author on a 48 GB card may start on 24 GB after you change the model to fp8 or GGUF.

## Myths and mistakes

- **"You need the flag --lowvram."** With Dynamic VRAM on, it does nothing. ComfyUI manages memory by itself.
- **"fp8 speeds up any card."** Only cards with hardware support for fp8. On other cards it only saves memory.
- **"Q4 is the same as Q8, only smaller."** The fewer the bits, the more visible the losses: small details, text, faces.
- **"More system RAM will not help."** It will help. With offloading, it becomes a second floor of video memory, and a lack of it slows the work the most.

:::summary
1. Video memory is shared by the model weights, the activations and, for a short time, the encoder and the VAE. The size of the weights depends on precision.
2. ComfyUI itself offloads what is not needed to system RAM, so old flags such as --lowvram are often not needed.
3. If memory is not enough: smaller task → fp8 → GGUF → tiled VAE → block swap → cloud GPU.
:::

Current as of December 2026. Sources: ComfyUI source code (https://github.com/Comfy-Org/ComfyUI), file sizes on Hugging Face (https://huggingface.co/city96/FLUX.1-dev-gguf, https://huggingface.co/comfyanonymous/flux_text_encoders), SVDQuant paper (https://arxiv.org/abs/2411.05007).
