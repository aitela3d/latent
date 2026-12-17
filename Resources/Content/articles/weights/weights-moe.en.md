---
id: weights-moe
category: weights
title: "Mixture of Experts: why a 30B model runs like a 3B"
summary: How MoE models like Qwen3-30B-A3B and gpt-oss are built, what the two numbers in their names mean, and why they answer faster than dense models of the same size on a Mac.
minutes: 8
level: 2
diagrams: [moe-routing]
---

## Why you need to know this

You see a strange notation in model names more and more often: Qwen3-30B-A3B, Qwen3-235B-A22B, Wan2.2-T2V-A14B. This is [[moe|MoE]], short for Mixture of Experts. Many of the biggest open models are built this way: DeepSeek-V3, Qwen3-235B-A22B, gpt-oss. If you understand how they work, it is easier to estimate whether a model will fit in memory and how fast it will respond. And on a Mac with a lot of unified memory, an MoE is often the best choice.

## The core idea: lots of knowledge, little work per token

In an ordinary [[dense-model|dense]] model, every token passes through all the weights. A model with 30 billion parameters "touches" all 30 billion for every token.

In an MoE, part of each layer, the FFN block where most of the knowledge is stored, is cut into dozens or hundreds of small [[expert|experts]]. In front of them stands a [[router|router]]: for each token it picks a few experts and skips the rest. Qwen3-30B-A3B has 128 experts in every layer, and 8 of them work.

:::analogy
Think of a big clinic: the building has dozens of specialists, but the front desk sends each patient to just two or three of them. There is a lot of knowledge in the building, yet appointments are quick, because nobody has to see every doctor in turn.
:::

{{diagram:moe-routing}}

## How it works

Attention, embeddings and routers run on every token, just as in an ordinary model. The only difference is the expert block. The router, a small linear network, gives each expert a score, the best ones are taken (top-k), and their outputs are added together with weights derived from those same scores. In the next layer the choice is made again from scratch.

The experts live inside each layer; they are not separate models. This is the source of a common confusion about Mixtral 8x7B: it is not eight 7B models but one model that has 8 experts in each of its 32 layers, with shared attention. That is why it has 46.7 billion parameters, not 56.

Some models add [[shared-expert|shared experts]], which work on every token and take over the general knowledge. DeepSeek-V3 has one shared expert and 256 routed ones in every MoE layer, from which 8 are chosen. Qwen3-MoE, by contrast, dropped shared experts.

The main difficulty in training is even load. If the router falls in love with a few experts, the rest stop learning. To prevent this, a penalty for imbalance is added; DeepSeek-V3 manages without a penalty, instead adjusting the scores of overloaded experts.

## Two size numbers

An MoE model has two sizes, and they govern different things. [[active-parameters|Active parameters]] determine speed; the full size determines memory:

| Model | Total | Active per token |
|---|---|---|
| Mixtral 8x7B | 46.7 billion | 12.9 billion |
| Qwen3-30B-A3B | 30.5 billion | 3.3 billion |
| gpt-oss-20b | 21 billion | 3.6 billion |
| gpt-oss-120b | 117 billion | 5.1 billion |
| DeepSeek-V3 | 671 billion | 37 billion |

Mistral stated outright that Mixtral, with its 46.7 billion parameters, runs at the speed and cost of a 12.9-billion-parameter model. The reason is that generating each token is bottlenecked by reading weights from memory, and an MoE reads only the active ones.

## What it looks like in practice

**Mac.** Qwen3-30B-A3B in Q4_K_M weighs 18.56 GB, the same as a dense 30B model. On a Mac with 32 GB it will fit and still respond many times faster than the dense Qwen3-32B: only about a tenth of the weights are read for each token. A Mac has a lot of memory but more modest bandwidth than top graphics cards, and an MoE fits that profile perfectly.

**A graphics card with little memory.** [[llama-cpp|llama.cpp]] has the flags `--cpu-moe` and `--n-cpu-moe N`: the expert weights stay in system RAM and are computed on the CPU, while attention and everything else runs on the GPU. This is how people run MoEs that do not fit entirely into video memory.

**Quantization.** MoE layers differ in how sensitive they are to compression, so quants with per-layer tuning, such as [[unsloth-dynamic|Unsloth Dynamic]], are especially useful for large MoE models.

**ComfyUI.** The idea has reached video as well. The authors of [[wan|Wan]] 2.2 call their design MoE: two experts of about 14 billion parameters each split the generation steps. One works on the early, very noisy steps and builds the composition; the other fills in the details ([[high-low-noise]]). That is 27 billion parameters in total, with 14 billion active at each step, hence the A14B in the name. Unlike in an LLM, the experts take turns by stage rather than by token, so according to the authors, compute and video memory use barely grow.

## Common mistakes and myths

**"MoE saves memory."** No. All the experts must be loaded: the next token might pick any of them. Memory is counted by the full size; only time is saved.

**"There is a math expert and a biology expert."** The Mixtral authors checked this and found no clear link between experts and topics: texts from arXiv, biology and philosophy were distributed similarly. There is specialization, but it is more syntactic; for example, `self` in [[python|Python]] often goes to one particular expert.

**"A3B means it is as smart as a 3B model."** The number of active parameters is small, but the knowledge is stored across all 30 billion. Quality is determined by neither of the two numbers, so compare by benchmarks and on your own tasks.

**"8x7B is 56B."** The experts share attention and embeddings, so Mixtral 8x7B has 46.7 billion parameters.

:::summary
1. An MoE replaces one big FFN block with many small experts, and a router sends each token to only a few of them.
2. The full size (30B) determines memory, and the active parameters (A3B) determine generation speed.
3. MoEs suit a Mac with a lot of unified memory well, and on graphics cards with little memory you can keep the experts in RAM with the `--cpu-moe` and `--n-cpu-moe` flags.
:::

Current as of December 2026. Sources: Qwen3-30B-A3B (https://huggingface.co/Qwen/Qwen3-30B-A3B); Mistral — Mixtral of experts (https://mistral.ai/news/mixtral-of-experts); Mixtral of Experts, paper (https://arxiv.org/abs/2401.04088); DeepSeek-V3 Technical Report (https://arxiv.org/abs/2412.19437); OpenAI — Introducing gpt-oss (https://openai.com/index/introducing-gpt-oss/); Qwen3 Technical Report (https://arxiv.org/abs/2505.09388); llama.cpp server README (https://github.com/ggml-org/llama.cpp/blob/master/tools/server/README.md); Wan 2.2 (https://github.com/Wan-Video/Wan2.2).
