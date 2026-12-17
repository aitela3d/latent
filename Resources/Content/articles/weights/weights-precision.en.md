---
id: weights-precision
category: weights
title: FP32, FP16, BF16, FP8: the numbers AI runs on
summary: How the number formats that models are stored and computed in work, why fp16 gives black images while bf16 does not, and what fp8 actually saves.
minutes: 8
level: 2
diagrams: [precision-bits]
---

## Why you need to know this

In [[comfyui|ComfyUI]] the model loading node has a `weight_dtype` dropdown, your folders hold `flux1-dev-fp8.safetensors` and `bf16` versions, and launch settings include flags like `--fp32-vae`. LLM cards say BF16, FP8, MXFP4. These are all number formats. The choice decides how much video memory a model takes, how fast it computes, and whether your image turns into a black square.

## The core idea: range versus precision

Almost all weights are stored as [[floating-point|floating-point numbers]]. This is the binary version of scientific notation: the number 0.000123 is written as 1.23 × 10⁻⁴. In memory there are three parts:

- **sign**: plus or minus, 1 bit;
- **exponent**: which power of two to multiply by; it sets the **range**, meaning how huge and how tiny the numbers can be;
- **mantissa**: the significant digits; it sets the **precision**.

Bits are not free. Every format decides how many to give to the exponent and how many to the mantissa.

{{diagram:precision-bits}}

:::analogy
Imagine a ruler of fixed length. You can mark the divisions finely, but then it covers only a short stretch. Or you can make it "rubber" and measure anything from microns to kilometers, but coarsely. The exponent is how far the ruler stretches, the mantissa is how dense the divisions are.
:::

## The formats one by one

**[[fp32|FP32]]** is 32 bits: 8 for the exponent, 23 for the mantissa. Precise and with a huge range, but 4 bytes per parameter. For a long time it was the standard for training; today it remains for the sensitive parts of computation.

**[[fp16|FP16]]** is 16 bits: 5 for the exponent, 10 for the mantissa. The precision is fine, but the range is narrow: anything above 65,504 turns into infinity. If such values appear inside a model, NaN follows, and instead of a picture you get a black square. The classic example is the [[sdxl|SDXL]] [[vae|VAE]]: enthusiasts even released a separate version, `sdxl-vae-fp16-fix`, just to make it work in fp16.

**[[bf16|BF16]]** is also 16 bits, but divided differently: 8 for the exponent, like FP32, and only 7 for the mantissa. The range is the same as FP32, the precision is lower than FP16. For neural networks this is a good trade: it matters more to them not to overflow than to keep an extra digit after the decimal point. The format was invented at Google Brain for TPUs; on the [[nvidia|NVIDIA]] side it is supported by graphics cards starting with the Ampere generation. Today most models are released in BF16.

**[[fp8|FP8]]** is 8 bits in two variants. E4M3 (maximum 448) is for weights and activations, E5M2 (maximum 57,344) is for gradients. To fit numbers into the narrow range, tensors are scaled. The tensor cores of the RTX 40/50 series and the [[h100|H100]] can multiply directly in FP8; DeepSeek-V3 was even trained in FP8 using a mixed scheme.

**[[fp4|FP4]]** is 4 bits, only 16 values in total, so it cannot do without shared scales for small blocks. MXFP4 is an open standard: a block of 32 numbers with its own scale. NVFP4 is NVIDIA's variant for Blackwell graphics cards: a block of 16 numbers. The weights of gpt-oss's MoE layers are released in MXFP4, which is why gpt-oss-20b fits into 16 GB.

Separate from these are the integer formats [[int8|INT8]] and [[int4|INT4]]: even steps plus a scale per block. [[quantization|Quantization]] is built on them, and it has its own article.

## What it looks like in practice

**Memory.** The main rule is memory ≈ parameters × bytes per parameter. FLUX.1 dev with 12 billion parameters takes about 24 GB in BF16 and about 12 GB in FP8. For an honest comparison of formats and quants use [[bits-per-weight|bits per weight]], and for a full estimate including context see [[memory-estimate]].

**ComfyUI.** The `weight_dtype` list in Load Diffusion Model lets you store weights in fp8 even if the file is BF16 (more in [[fp8-weight-dtype]]). The launch flags `--bf16-unet`, `--fp16-vae`, `--fp32-vae` and `--force-fp32` (see [[vram-flags]]) change the format for individual parts. If the VAE gives black frames, the first thing to try is switching it to fp32 or bf16.

**Training.** Almost everything is trained in [[mixed-precision|mixed precision]]: the master copy of the weights and the accumulation of sums are in FP32, the heavy multiplications in BF16 or FP8. This saves memory and time without losing stability.

**In code.** The format is called [[dtype]]: `torch_dtype=torch.bfloat16` in Transformers, `--dtype` in inference engines.

## Common mistakes and myths

**"FP16 and BF16 are the same, both are 16 bits."** The size is the same, the behavior is different: FP16 is more precise but overflows easily, BF16 is coarser but stable. Converting a model trained in BF16 to FP16 can break it.

**"FP8 always speeds things up."** As a storage format, FP8 saves half the memory on any graphics card: the weights are unpacked to BF16 before computing. A speedup comes only from hardware multiplication in FP8, on the RTX 40/50, H100 and newer.

**"FP32 will give better quality than BF16."** If the weights are published in BF16, converting them to FP32 adds no precision: the extra mantissa bits just fill up with zeros. It will use twice the memory, and the difference in results is usually not visible.

**"A black image means the prompt is broken."** More often it is NaN from overflow in FP16. Try bf16 or fp32 for the VAE.

:::summary
1. A floating-point number = sign + exponent (range) + mantissa (precision); formats differ in how the bits are divided.
2. BF16 is the standard for models: the range of FP32 in 2 bytes; FP16 is more precise but overflows and gives NaN.
3. FP8 and FP4 always save memory, but speed things up only on graphics cards with hardware support.
:::

Current as of December 2026. Sources: FP8 Formats for Deep Learning (https://arxiv.org/abs/2209.05433); Mixed Precision Training (https://arxiv.org/abs/1710.03740); NVIDIA, Introducing NVFP4 (https://developer.nvidia.com/blog/introducing-nvfp4-for-efficient-and-accurate-low-precision-inference/); OpenAI, Introducing gpt-oss (https://openai.com/index/introducing-gpt-oss/); DeepSeek-V3 Technical Report (https://arxiv.org/abs/2412.19437); ComfyUI cli_args.py (https://github.com/comfyanonymous/ComfyUI/blob/master/comfy/cli_args.py); SDXL-VAE-FP16-Fix (https://huggingface.co/madebyollin/sdxl-vae-fp16-fix).
