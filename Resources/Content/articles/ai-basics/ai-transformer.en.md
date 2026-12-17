---
id: ai-transformer
category: ai-basics
title: The transformer and attention, explained simply
summary: "How the architecture behind Claude, Qwen, FLUX and Wan is built. What attention is, why there are heads and layers, and why a long context is so expensive."
minutes: 9
level: 2
diagrams: [transformer-block, attention-weights]
---

## Why you need to know this

The word "transformer" turns up everywhere: in descriptions of LLMs, in the names of image models (DiT, Diffusion Transformer), in [[comfyui|ComfyUI]] settings such as SageAttention. If you understand how it works, dozens of practical things make sense: why context costs money and memory, what the KV cache is, why config.json has numbers for heads and layers, why video takes so long to generate.

## The problem the transformer solved

Before 2017, text was processed by recurrent networks. They read word by word and carried a "memory" of what they had read in a single vector. This is slow, because it can't be parallelized, and it works poorly on long texts: by the end of a paragraph the beginning is forgotten.

Google's paper "Attention Is All You Need" proposed a different approach. Every token looks at all the others at once through the attention mechanism, and the whole text is processed in parallel. This fit graphics cards perfectly, and models could be scaled up to hundreds of billions of parameters.

## The path of text through the model

{{diagram:transformer-block}}

1. The text is cut into [[token|tokens]], each one a number in a vocabulary.
2. The number is replaced by an [[embedding|embedding]], a vector of numbers. In Qwen3-8B it has 4096 numbers.
3. The vectors pass through a stack of identical blocks. Qwen3-8B has 36 of them.
4. At the end, the vector of the last token is turned into [[logits|logits]], one score for each token in the vocabulary. The next token is chosen from them.

Inside each block there are two main steps. [[attention|Attention]] lets tokens exchange information. The MLP processes each token separately, and that is where most of the parameters are concentrated. Around them are normalization and residual connections, which help the signal pass through dozens of layers.

## Attention: who looks at whom

{{diagram:attention-weights}}

Take the sentence "The table was too high, so the cat didn't jump onto it". To understand "it", the model has to link it to "table". Attention does this as follows.

Each token is turned into three vectors:

- **Query**: what am I looking for?
- **Key**: what can I offer?
- **Value**: what will I pass along if I am chosen.

The query of the token "it" is compared with the keys of all the preceding tokens. This gives similarity scores. [[softmax|Softmax]] turns them into weights that sum to 1. Then the values are blended using these weights, and the vector for "it" now carries the meaning "table".

:::analogy
It is like reading a difficult text with a highlighter. For each word you run your eyes over the previous ones and mark those that help you understand it. Every word gets its own markup, and it is redone from scratch for each text.
:::

An important detail: in an LLM a token sees only itself and the preceding tokens, not the following ones. This is the causal mask. Without it, the model would peek at the answer during training.

## Heads and layers

There are many different kinds of links in text: grammar, references, meaning, formatting. So attention is split into several independent [[multi-head-attention|heads]], and each learns its own type of link. Qwen3-8B has 32 query heads in every layer.

During generation, keys and values are stored in the [[kv-cache|KV cache]]. To make it take less memory, modern models use GQA: several heads share common keys and values. Qwen3-8B has just 8 key and value heads for 32 query heads, so the cache is 4 times smaller. That comes to about 147 KB per token in [[bf16|BF16]].

Layers give depth: each one builds a representation on top of the previous one. Interpretability research finds that early layers are more often busy with simple things such as neighboring words, and later ones with more abstract things. The model learns the order of tokens through [[rope|RoPE]]: the vectors are rotated by an angle that depends on position.

## Why a long context is expensive

Attention compares every token with every other. For n tokens that is about n² comparisons. Double the context and attention has four times as much work. On top of that, the KV cache grows with every token: for Qwen3-8B, 32 thousand tokens is about 4.8 GB.

This is why accelerated implementations such as FlashAttention exist, which compute the same thing in chunks in the graphics card's fast memory. In ComfyUI you choose them as the [[attention-backends|attention backend]]. It is also why video is so heavy: 81 frames of 720p in [[wan|Wan]] is about 75,600 tokens at every step.

## Not just text

A transformer doesn't care what kind of tokens are in front of it. An image can be cut into patches, which is how [[vit|ViT]] works in CLIP. The latent of a diffusion model is also cut into patches, which is how [[dit|DiT]] works in [[flux|FLUX]] and Wan. Sound is turned into audio tokens. One architecture handles all kinds of data, and that is why it won.

## Common mistakes and myths

**"The model understands whole words."** It sees tokens, pieces of words. That is the source of its mistakes when counting letters.

**"Attention is the model's memory."** Attention works only inside the current context. Anything outside the window, the model does not see.

**"More layers is always better."** Quality depends on a balance of size, data and training. Depth is just one of the knobs.

**"DiT and LLMs are completely different things."** Inside, they are related transformers. The difference lies in the data, the task and the training.

:::summary
1. A transformer is a stack of identical blocks: attention links the tokens, and the MLP processes each one.
2. Attention compares a token's query with the keys of the others and blends their values with weights from softmax.
3. The cost of attention grows quadratically with length, which is why long context and video are so expensive in memory and time.
:::

Sources: Attention Is All You Need (https://arxiv.org/abs/1706.03762); Qwen3-8B config.json (https://huggingface.co/Qwen/Qwen3-8B/blob/main/config.json); GQA (https://arxiv.org/abs/2305.13245); FlashAttention (https://arxiv.org/abs/2205.14135); Wan: Open and Advanced Large-Scale Video Generative Models (https://arxiv.org/abs/2503.20314).
