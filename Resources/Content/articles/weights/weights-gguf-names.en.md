---
id: weights-gguf-names
category: weights
title: How to read Q4_K_M, IQ3_XXS, UD-Q4_K_XL
summary: Decoding GGUF file names: what the digits and letters mean, how K-quants differ from I-quants, and where imatrix and Unsloth come in.
minutes: 8
level: 2
diagrams: [gguf-name-decoder]
---

## Why you need to know this

You open the unsloth/Qwen3-8B-GGUF repository and see more than twenty files: `Q2_K`, `Q3_K_M`, `IQ4_XS`, `Q4_K_M`, `UD-Q4_K_XL`, `Q6_K`, `Q8_0`, `BF16`. It is one model, yet there are many files, and they weigh anywhere from 2.3 to 16.4 GB. Once you understand the naming system, choosing takes seconds: you see right away how many bits per weight there are, which method was used to compress it, and what to expect from the quality.

## The core idea: the name is the model plus a compression recipe

A file name has two halves. The first is the model itself: family, size, type, revision (details in the [[model-name]] card). The second is the [[quantization|quant]]: exactly how the weights are written. In the second half, the digit almost always means the approximate number of bits per weight, and the letters mean the method family and the size of the "bonus" given to the important parts of the model.

{{diagram:gguf-name-decoder}}

:::analogy
It is like the markings on a tire: "205/55 R16" looks like a cipher until you learn that the first number is the width, the second is the sidewall height, R is the construction, and 16 is the rim diameter. After that you can read any tire at a glance.
:::

## Three families of quants

**[[legacy-quants|Legacy quants]]: Q4_0, Q4_1, Q5_0, Q5_1, [[q8-0|Q8_0]].** Blocks of 32 weights with one scale. The suffix _0 means a weight is restored as integer × scale, _1 means a block minimum is added as well. Of this series, mostly Q8_0 (almost lossless) and Q4_0 survive today; Google used Q4_0 as the target for its QAT versions of Gemma 3.

**[[k-quants|K-quants]]: Q2_K … Q6_K.** The main family since June 2023. Weights are packed into superblocks of 256, and the scales are quantized too, so accuracy is higher at the same size. The letters S, M, L stand for small, medium, large: how strongly the most sensitive tensors are boosted. [[q4-k-m|Q4_K_M]], for example, stores some of them in 6-bit Q6_K, so on average it comes to about 4.9 bits per weight rather than 4.5.

**[[i-quants|I-quants]]: IQ1_S … IQ4_XS, IQ4_NL.** They appeared in January 2024. The lower types encode groups of 8 weights as the number of a point on a special lattice, which is why they hold quality better at 1–3 bits. The suffixes XXS, XS, S, M are sizes, like clothing. They are almost always made with an [[imatrix]], statistics on the importance of weights collected on a calibration text. For IQ1, IQ2 and IQ3_XXS it is mandatory.

On top of that come labels added by authors. **UD-** and **_XL** mean [[unsloth-dynamic|Unsloth Dynamic]]: a recipe tuned for a specific model, with the quantization type chosen separately for each layer. **i1** in a repository name (for example, at mradermacher) means the quants were made with an imatrix; it is not "1 bit". **F16 / BF16** is an unquantized copy in 16 bits.

## What you get in practice

Real sizes from the unsloth/Qwen3-8B-GGUF repository:

| File | Size |
|---|---|
| UD-IQ1_S | 2.28 GB |
| Q2_K | 3.28 GB |
| Q3_K_M | 4.12 GB |
| IQ4_XS | 4.58 GB |
| Q4_K_M | 5.03 GB |
| UD-Q4_K_XL | 5.14 GB |
| Q5_K_M | 5.85 GB |
| Q6_K | 6.73 GB |
| Q8_0 | 8.71 GB |
| BF16 | 16.39 GB |

And here is how much quality is lost. In the [[llama-cpp|llama.cpp]] table for [[llama|Llama]] 3 8B, quants were compared with the original by [[kl-divergence|KL divergence]] (lower is better) and by how often the most likely next token matches:

| Quant | KLD | Top-1 match |
|---|---|---|
| Q8_0 | 0.0014 | 97.7% |
| Q6_K | 0.0055 | 96.0% |
| Q4_K_M | 0.031 | 91.9% |
| Q2_K | 0.445 | 71.1% |

You can see where the line falls: from Q8_0 to Q6_K the losses are almost unnoticeable, Q4_K_M is a reasonable compromise, and at 2 bits Llama 3 8B disagrees with the original on nearly every third token. That is why the [[choosing-a-quant|selection rule]] is simple: take the largest quant that fits in memory together with the context, usually Q4_K_M, and go below 4 bits only with I- or UD-quants.

## Common mistakes and myths

**"Q4_K_M from different authors are identical files."** The recipe is the same, but the calibration differs: one author computed an imatrix, another did not, a third used their own set of texts. The size will match, the quality can differ.

**"IQ is always better than K."** At 4 bits the difference is small: IQ4_XS is about 5% smaller than Q4_K_S at similar quality. The advantage of I-quants shows mainly below 4 bits.

**"UD-Q4_K_XL is a standard llama.cpp type."** No, llama.cpp has no _XL suffix: this is an Unsloth recipe, and you cannot compare it with Q4_K_M "by the letters".

**"The digit is the exact number of bits."** It is the baseline. The real average bit width is higher because of the scales and boosted tensors: Q4_K_M is about 4.9 bits per weight, Q8_0 is 8.5. It is easier to compare quants by [[bits-per-weight|bits per weight]] or directly by file size.

**"I'll download Q2 since it fits, what's the difference."** A big one: according to Unsloth, below UD-Q2_K_XL models start to loop and break tool calls. If a model only fits at 2 bits, it may be better to take a smaller model at 4.

:::summary
1. A GGUF name = model + quant; the digit in the quant is the approximate bits per weight, the letters are the family and the bonus for important tensors.
2. Q8_0 is almost lossless, Q6_K and Q5_K_M are very close to the original, Q4_K_M is the default choice, and below 4 bits you need I- or UD-quants with an imatrix.
3. The same name from different authors does not guarantee the same quality: check whether an imatrix was used and whose recipe it is.
:::

Current as of December 2026. Sources: unsloth/Qwen3-8B-GGUF repository (https://huggingface.co/unsloth/Qwen3-8B-GGUF); llama.cpp, quantize README (https://github.com/ggml-org/llama.cpp/blob/master/tools/quantize/README.md); llama.cpp, perplexity README (https://github.com/ggml-org/llama.cpp/blob/master/tools/perplexity/README.md); k-quants PR (https://github.com/ggml-org/llama.cpp/pull/1684); SOTA 2-bit quants PR (https://github.com/ggml-org/llama.cpp/pull/4773); Unsloth Dynamic 3.0 (https://unsloth.ai/docs/basics/dynamic-3.0-ggufs).
