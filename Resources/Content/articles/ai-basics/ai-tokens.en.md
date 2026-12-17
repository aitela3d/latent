---
id: ai-tokens
category: ai-basics
title: "Tokens: why the model can't see letters"
summary: How text turns into tokens and back, why Russian text costs more than English, where letter-counting mistakes come from, and how tokens relate to price, context and speed.
minutes: 8
level: 1
diagrams: [tokenization]
---

## Why you need to know this

Everything in the LLM world is measured in tokens: [[api|API]] price, context window size, response limit, generation speed. If you understand what a token is, it is easy to estimate what a request will cost, whether a document will fit in the context, and why a model that writes code and solves problems makes mistakes when counting the letters in a word.

## What a token is

A [[token|token]] is a piece of text that the model works with. It can be a whole word, part of a word, a punctuation mark or a space. For English, [[openai|OpenAI]] gives a rough estimate: one token is about four characters or three quarters of a word, and 100 tokens is about 75 words.

The model sees neither letters nor words. It sees a sequence of numbers, one number per token.

{{diagram:tokenization}}

## How text is cut into pieces

The cutting is done by a tokenizer. Almost all modern LLMs use [[bpe|BPE]], an algorithm that builds the vocabulary like this:

1. Take a huge corpus of text and break it into bytes.
2. Find the most frequent pair of neighboring pieces and merge it into a new token.
3. Repeat this tens of thousands of times.

As a result, frequent words become a single token, while rare ones are assembled from several pieces. The finished list of pieces is the model's [[vocabulary|vocabulary]]. [[llama|Llama]] 3 has 128 thousand tokens in it, and Qwen3 has about 152 thousand.

:::analogy
It is like inventing abbreviations for your lecture notes. First you write everything out in full, then you notice that "because" comes up constantly and replace it with "b/c". After a thousand such replacements your notes get several times shorter. But a rare word still has to be spelled out letter by letter.
:::

## Why Russian text costs more

The vocabulary is built on a corpus in which English is usually the largest part. So English words more often make it into the vocabulary whole, while Russian ones get cut into pieces. The same meaning in Russian takes more tokens: a 2023 study found a cost difference of up to 15 times between languages.

The consequences are direct:

- A request in Russian [[token-pricing|costs]] more than the same request in English.
- Less Russian text fits in the [[llm-context-window|context window]].
- Generating a Russian answer of the same length takes longer.

Developers take this into account. Llama 3 added another 28 thousand tokens, specifically for other languages, to the 100 thousand from OpenAI's tokenizer.

## Why the model gets confused about letters

The model sees the word "strawberry" as one or two tokens, not as ten letters. To count letters, it would have to "remember" which letters each token consists of, and it cannot see that directly. This is where mistakes in counting letters, in anagrams, in rhymes and in spelling come from.

The same goes for numbers. Different tokenizers cut numbers differently: one digit at a time, three at a time, or however it happens. How well the model does column arithmetic depends on this. That is why, for exact arithmetic, agents call a calculator or write code.

## Special tokens

The vocabulary has special tokens that do not occur in ordinary text. They mark up the structure: the start and end of a turn, the user and assistant roles, a block of reasoning. In [[qwen|Qwen]] these are, for example, `<|im_start|>`, `<|im_end|>` and `<think>`.

These tokens are inserted by the chat template. If the template is wrong (say, a local program picked the wrong one), the model gets confused about roles, does not know where to stop, or keeps writing on behalf of the user.

## From tokens to vectors and back

A token's number is only an index. Inside the model, each number is replaced with an [[embedding|embedding]], a vector of thousands of numbers. For Qwen3-8B that is 4096 numbers. The vectors then pass through the transformer.

At the output it all runs in reverse. The model produces [[logits|logits]], a score for every token in the vocabulary. [[softmax|Softmax]] turns them into probabilities, a [[decoding|sampler]] picks one token, it is appended to the text, and everything repeats. This is [[autoregressive|autoregression]]: an answer of 500 tokens is 500 such rounds.

## Tokens and money

APIs count input and output tokens separately, and output tokens are usually several times more expensive. The model's reasoning is also paid for as output tokens. To count exactly, use the providers' token-counting tools, for example the token counting endpoint in the [[claude|Claude]] API.

A useful habit is to estimate length. A page of English text is a few hundred tokens. The same text in Russian is noticeably more.

## Common mistakes and myths

**"A token is a word."** Sometimes, but often it is part of a word, a space or a symbol. A long, rare word can take five tokens or more.

**"All models have the same tokens."** Each family has its own vocabulary. The same text will take a different number of tokens in Claude, GPT and Qwen.

**"The model is bad at counting letters because it is dumb."** It simply does not see letters, only the numbers of the pieces.

**"Writing prompts in English is always better."** An English prompt saves tokens, but that is not a rule about quality: large models work well in Russian too. Decide based on the task and the budget.

:::summary
1. The model sees not letters but the numbers of tokens, which are pieces of text from a BPE vocabulary.
2. Russian text is usually cut into more tokens than English, so it costs more and fits less into the context.
3. Token → embedding → transformer → logits → next token: this is how the model reads and writes.
:::

Sources: OpenAI — What are tokens (https://help.openai.com/en/articles/4936856-what-are-tokens-and-how-to-count-them); Language Model Tokenizers Introduce Unfairness Between Languages (https://arxiv.org/abs/2305.15425); Neural Machine Translation of Rare Words with Subword Units — BPE (https://arxiv.org/abs/1508.07909); The Llama 3 Herd of Models (https://arxiv.org/abs/2407.21783); Qwen3-8B tokenizer_config.json (https://huggingface.co/Qwen/Qwen3-8B/blob/main/tokenizer_config.json); Claude — Token counting (https://platform.claude.com/docs/en/build-with-claude/token-counting).
