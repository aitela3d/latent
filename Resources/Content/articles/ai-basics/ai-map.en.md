---
id: ai-map
category: ai-basics
title: "AI, ML, DL, LLM: what nests inside what"
summary: "A map of the key terms: how artificial intelligence differs from machine learning, where neural networks, LLMs and diffusion fit, and why almost everything you work with is deep learning."
minutes: 6
level: 1
diagrams: [ai-nesting]
---

## Why you need to know this

The words "AI", "machine learning", "neural network" and "LLM" are constantly used as synonyms in news and articles. That makes it hard to tell what is actually being discussed: a chatbot, an image generator or an old program built on rules. If you keep a simple map in mind, showing what sits inside what, any news story and any documentation becomes easier to read. It also becomes clear why advice about training one model often applies to another.

## Four levels, like nesting dolls

The easiest way to picture these concepts is as nested circles.

- [[ai|Artificial intelligence]] is the widest circle. It covers any system that solves tasks that seem "smart": playing chess, recognizing speech, answering questions.
- [[machine-learning|Machine learning]] is the part of AI where the rules are not written by a programmer; the system derives them from data.
- [[deep-learning|Deep learning]] is the part of machine learning where the model is a multi-layer [[neural-network|neural network]].
- Generative models (LLMs, diffusion, speech models) are a part of deep learning.

:::analogy
Think of "vehicle → car → electric car → Tesla Model 3". Everything true of cars is true of electric cars, but not the other way round. It is the same with AI: everything true of neural networks is true of LLMs.
:::

{{diagram:ai-nesting}}

## AI without learning

Early AI was built on rules. Expert systems contained thousands of "if–then" conditions written by specialists. Chess programs searched through variations using evaluation formulas invented by people. Such systems learn nothing: to make them better, a human has to rewrite the rules.

This approach has not gone away; it works where the rules are known and stable. But where a rule can't be put into words, such as recognizing a cat in a photo or grasping the meaning of a sentence, it fails.

## Machine learning: rules from examples

In machine learning, the programmer supplies not rules but a way of learning. The model receives a [[dataset|dataset]], a large number of examples, and tunes its parameters so that it makes as few mistakes as possible. This is [[training|training]]. The finished model is then applied to new data, which is called [[inference|inference]].

There are several ways to learn:

- [[supervised-learning|Supervised]]: every example has a correct answer, a [[label|label]].
- [[self-supervised-learning|Self-supervised]]: the answer is taken from the data itself. LLMs learn to guess the next piece of text, and nobody has to label anything for that.
- [[reinforcement-learning|Reinforcement]]: the model tries actions and gets a reward for the successful ones.

Classical machine learning, such as decision trees and linear regression, still works in banks, advertising and spreadsheet analytics. It is fast and easy to understand, but images, sound and language are hard for it: the features for them have to be invented by hand.

## Deep learning: many layers

A neural network is a large set of simple [[neuron|neurons]] arranged in [[layer|layers]]. Each layer transforms the data a little, and together dozens of layers learn very complex patterns. "Deep" means there are many layers: Qwen3-8B, for example, has 36 transformer blocks.

The breakthrough came in the 2010s, when three things came together: large datasets, graphics cards for fast computation, and successful architectures. Deep learning first won at image recognition, then at speech, then at text.

## Generative models: what you work with

Almost everything you do involves deep learning:

- [[llm|LLMs]] such as [[claude|Claude]] and [[qwen|Qwen]] are [[transformer|transformer]] neural networks trained to predict the next token.
- Image and video generators such as [[flux|FLUX]] and [[wan|Wan]] are [[diffusion-model|diffusion models]], also neural networks, and they also have a transformer inside.
- Speech recognition and synthesis, upscalers and background removal are neural networks too.

The practical conclusion: the concepts of [[overfitting|overfitting]], [[learning-rate|learning rate]], [[epoch|epochs]] and [[training-step|training steps]] work the same way whether an LLM is being trained or you are training your own [[lora|LoRA]] for FLUX.

## Common mistakes and myths

**"AI is ChatGPT."** Chatbots are only the visible part. Recommendations in a shop, a spam filter and a camera's autofocus are also AI, just narrow AI.

**"A neural network works like a brain."** The name comes from biology, but an artificial neuron is a formula: a weighted sum and a simple nonlinear function. The resemblance to the brain is very loose.

**"The model learns while I talk to it."** No. Training and inference are different stages. During a conversation the model's weights do not change, and the chat's "memory" is just text in the [[llm-context-window|context window]].

**"Machine learning and AI are the same thing."** Machine learning is the most successful part of AI, but not all of AI. A program with rigid rules is also AI, even though it learns nothing.

:::summary
1. AI ⊃ machine learning ⊃ deep learning ⊃ generative models: LLMs, diffusion, speech.
2. Machine learning derives rules from data, and deep learning does it with multi-layer neural networks.
3. Everything you know about training neural networks applies both to LLMs and to your own LoRA for image generation.
:::

Sources: Deep Learning (Goodfellow, Bengio, Courville) (https://www.deeplearningbook.org/); Qwen3-8B config.json (https://huggingface.co/Qwen/Qwen3-8B/blob/main/config.json).
