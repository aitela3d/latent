---
id: ai-llm-lifecycle
category: ai-basics
title: "The life of an LLM: pretraining → SFT → RLHF → release"
summary: "The stages a language model goes through, from raw text to a reply in a chat, how a base model differs from an instruct version, and where models get their \"character\" and their ability to reason."
minutes: 9
level: 1
diagrams: [llm-lifecycle]
---

## Why you need to know this

On [[hugging-face|Hugging Face]], one model often comes in several versions: Qwen3-8B-Base and Qwen3-8B, Llama-3.1-8B and Llama-3.1-8B-Instruct. The news talks about RLHF, DPO, "the reasoning model was trained through RL". These are all stages of one pipeline. Once you understand it, it is clear which version to download, why a base model doesn't answer questions, and why further training can spoil a model.

## The big picture

{{diagram:llm-lifecycle}}

The life of an LLM is divided into two big parts. [[pretraining|Pretraining]] gives the model knowledge of language and the world. [[post-training|Post-training]] turns it into a useful assistant. After that the model is tested, released and run, which is [[inference|inference]].

:::analogy
Pretraining is like years of reading an entire library in order: the person knows a huge amount but speaks in quotations from what they have read. Post-training is like an internship at a specific job: they are taught to answer to the point, politely and in the right format.
:::

## Stage 1: data

Everything begins with a corpus of texts: web pages, books, scientific papers, code. The raw web is full of junk, so the data is filtered, deduplicated and selected for quality. For example, the open dataset FineWeb is more than 15 trillion tokens of cleaned web.

The composition matters too. According to the [[llama|Llama]] 3 paper, its mix had about 50% general knowledge, 25% math and reasoning, 17% code and 8% multilingual text.

## Stage 2: pretraining

The model learns a single task: [[next-token-prediction|predicting the next token]]. The correct answers come from the text itself, so no labeling is needed. This is [[self-supervised-learning|self-supervised learning]].

This is the most expensive stage. Llama 3 405B saw 15.6 trillion tokens, and training took 3.8 × 10²⁵ operations on a cluster of up to 16 thousand [[h100|H100]] graphics cards. Near the end of pretraining there is usually an "annealing" phase: the learning rate is lowered to zero and the highest-quality data is mixed in.

The result is a [[base-model|base model]]. It knows a lot, but it can only continue text. Ask "What is the capital of France?" and it may continue with a list of similar questions, like in a school test.

## Stage 3: SFT, teaching it to answer

[[sft|SFT]] stands for supervised fine-tuning, training on pairs of "request → good answer". It needs orders of magnitude fewer examples than pretraining: tens or hundreds of thousands, not trillions of tokens. The model learns the format of a dialogue, how to follow instructions, and a style of answering.

This is where the chat template appears, with special tokens that mark the user's and the assistant's turns. That is why it is important to use the right template with an instruct model; otherwise it gets confused about the roles.

## Stage 4: training on preferences

A good answer is hard to describe with an example but easy to pick out of two. Preference training is built on this.

- [[rlhf|RLHF]]: people compare pairs of answers, a [[reward-model|reward model]] is trained on their ratings, and then the model is trained through RL to give answers that this reward model rates higher. In the InstructGPT work, a model with 1.3 billion parameters, after this training, was preferred by people over GPT-3 with 175 billion.
- [[dpo|DPO]]: the same result without a separate reward model and RL; the model learns directly from "better answer vs. worse answer" pairs.
- [[rlaif|RLAIF]]: the answers are compared not by a human but by another model, following a set of principles.

Llama 3 was post-trained for six rounds: in each one, new preferences and data for SFT were collected, and best-answer selection and DPO were applied.

## Stage 5: RL for reasoning

A new stage of recent years is [[rlvr|RLVR]], reinforcement learning on tasks with a verifiable answer: math, code with tests, logic. The reward comes not from a human but from a check. This is how [[reasoning-model|reasoning models]] such as DeepSeek-R1 and [[openai|OpenAI]]'s o series were trained. [[claude|Claude]] and Qwen3 have similar thinking modes. The model learns on its own to think for longer, check itself and go back over mistakes.

## Stage 6: testing and release

Before release, the model is run through benchmarks and internal safety tests. Then it is published in one of two ways:

- Open weights: the files are on Hugging Face, and you can download the model and run it yourself. Qwen, Meta, DeepSeek and Google with Gemma do it this way.
- Access through an API: the weights are closed, and the model runs only on the company's servers. Claude, GPT and Gemini work this way.

A [[model-card|model card]] comes out together with the model: size, context, license, recommended settings.

## Stage 7: inference

Every request you make is inference. The model generates an answer one token at a time, and its weights do not change while it does so. If a company wants the model to learn something new, it releases a new version, and the whole cycle partly repeats.

## What this means for you

- For chat and agents, take the instruct version. The base version is for further training and experiments.
- Fine-tuning your own model is a repeat of SFT on a small scale, often through [[lora|LoRA]].
- Careless fine-tuning can erase some skills; this is [[catastrophic-forgetting|catastrophic forgetting]].

## Common mistakes and myths

**"The model knows everything on the internet as of today."** Its knowledge is frozen at the date the data was collected. Recent events the model knows only from search or from your context.

**"RLHF teaches the model facts."** No. Facts come from pretraining, while RLHF changes behavior: format, tone, refusals, helpfulness.

**"A base model is a stripped-down version."** It is the same model before post-training. It is not worse, just not trained to hold a dialogue.

**"Reasoning models are a separate architecture."** Usually it is the same LLM, post-trained through RL to think before answering.

:::summary
1. Pretraining on trillions of tokens provides knowledge, and post-training (SFT, preferences, RL) turns the model into an assistant.
2. A base model only continues text, while an instruct version can hold a dialogue and follow instructions.
3. RL on verifiable tasks taught models to reason, which is how DeepSeek-R1 and the thinking modes appeared.
:::

Sources: The Llama 3 Herd of Models (https://arxiv.org/abs/2407.21783); Training language models to follow instructions with human feedback — InstructGPT (https://arxiv.org/abs/2203.02155); Direct Preference Optimization (https://arxiv.org/abs/2305.18290); Tülu 3 (https://arxiv.org/abs/2411.15124); DeepSeek-R1 (https://arxiv.org/abs/2501.12948); FineWeb (https://huggingface.co/datasets/HuggingFaceFW/fineweb); Qwen3-8B (https://huggingface.co/Qwen/Qwen3-8B); Claude — Extended thinking (https://platform.claude.com/docs/en/build-with-claude/extended-thinking).
