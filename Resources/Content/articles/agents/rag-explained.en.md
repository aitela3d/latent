---
id: rag-explained
category: agents
title: RAG in plain words
summary: How a model answers from your documents that it has never seen, what steps make up a RAG pipeline, and where it most often breaks.
minutes: 8
level: 1
diagrams: [rag-pipeline]
---

## Why you need to know this

A model knows only what was in its training data. About your documents, notes, correspondence with clients or internal knowledge base, it knows nothing. And those are exactly what you want to ask about: "what did we promise the client in the contract", "where do the [[comfyui|ComfyUI]] docs describe this parameter", "what render settings did I use in my last project". Most often, [[rag|RAG]] is used for this. It powers support chatbots, "chat with a PDF" and search across company documents, and understanding how it's built helps you see why such systems sometimes answer off target.

## The main idea: find first, answer second

RAG stands for Retrieval-Augmented Generation. The term was introduced by Facebook AI Research researchers in a 2020 paper. The idea is simple: before the model answers, the system finds suitable fragments in your documents and puts them into the prompt. The model then answers based on them, and ideally says where it got each thing.

:::analogy
It's an open-book exam. The student doesn't have to remember the whole textbook; it's enough to quickly find the right page and answer from it. RAG is the skill of quickly finding the right page, and the model is the student who answers from it.
:::

## How the pipeline works

{{diagram:rag-pipeline}}

**Preparation, done once in advance.**

1. **Chunking.** Documents are cut into fragments, usually no more than a few hundred tokens each. This is [[chunking|chunking]]. A whole hundred-page document is awkward to search and to put into a prompt: the relevant spot would get lost.
2. **Embeddings.** Each fragment is turned into an [[embedding|embedding]], a list of numbers that reflects its meaning. Texts close in meaning get close vectors even when the words differ: "the cat is sitting by the window" and "a cat perched on the windowsill".
3. **Storage.** The vectors, together with the text and its source, go into a [[vector-database|vector database]], which can quickly find nearest neighbors.

**Answering, for every question.**

4. **Search.** The question is also turned into an embedding, and close fragments are looked up. This is [[semantic-search|semantic search]]. It's often combined with classic keyword search: [[hybrid-search|hybrid search]] finds both what's close in meaning and exact matches like "ERR_4012" or "KSampler".
5. **Selection.** A [[reranker|reranker]] carefully compares each found fragment with the question and keeps the best ones, usually 5–20.
6. **Answer.** The model gets the question and the fragments, with an instruction to answer only from them and to name the sources, the [[citations|citations]].

## Where RAG breaks

RAG has many weak spots, and almost all of them are in the search, not the model.

- **A fragment lost its context.** A piece like "revenue grew 3% from the previous quarter" doesn't say which company it's about, and search won't find it.
- **The question is worded differently from the text.** The user asks "how do I get my money back", while the document says "reimbursement procedure".
- **Too much irrelevant material is found.** The model gets confused by fragments that are similar but not the right ones.
- **The index is stale.** The document was updated, but the vectors are still the old ones.
- **The model ignores what was found** and answers from memory, which is how [[hallucination|hallucinations]] appear even in a RAG system.

## What helps

**Hybrid search and reranking.** Two kinds of search catch different misses, and the reranker removes the excess.

**[[contextual-retrieval|Contextual Retrieval]].** A method [[anthropic|Anthropic]] described in September 2024: the model adds to each fragment a short note about its place in the document, usually 50–100 tokens, like "from the company's second-quarter report". In Anthropic's tests this cut the share of failed searches by 49%, and together with reranking, by 67%.

**Citations.** If the model names the fragment each fact came from, the answer is easy to check.

**Testing on real questions.** A set of questions with known answers quickly shows where the search misses. More in the article on evals.

## What it looks like in practice

**Chat with documents.** In [[claude|Claude]] projects, when there get to be many files, the app switches by itself to a RAG-based mode: it looks up the relevant places in the project's knowledge base instead of keeping everything in the context.

**Coding agents.** Code search in many tools works in a similar way. Claude Code, for example, finds files by a filename pattern and text by regular expressions, and loads the needed files as it goes. That's also "find first, answer second".

**A small knowledge base.** Anthropic advises that if the base is smaller than 200 thousand tokens, roughly 500 pages, you may not need RAG. It's simpler to put the whole thing in the prompt and turn on [[prompt-caching|caching]], so you don't pay the full price for every request.

## Common mistakes and myths

**"RAG eliminates hallucinations."** It reduces them but doesn't eliminate them. The model may misunderstand what was found or add something "of its own" to the answer.

**"RAG is a vector database."** A vector database is just one component. Quality is more often decided by chunking, search and selection.

**"RAG trains the model on my data."** No. The model doesn't change: the documents are simply slipped into the prompt with every question. To change the model itself, you need fine-tuning, which is a different tool for different jobs.

**"With a big context window you don't need RAG."** For small bases, true. For thousands of documents, frequent updates and access control, you still do.

:::summary
1. RAG means finding the right fragments in your documents and letting the model answer from them.
2. The pipeline: chunking → embeddings → vector database → search → reranker → answer with citations.
3. Most often it's the search that breaks, not the model; a small base is easier to put into the prompt whole, with caching.
:::

Current as of December 2026. Sources: Lewis et al., Retrieval-Augmented Generation for Knowledge-Intensive NLP Tasks (https://arxiv.org/abs/2005.11401); Anthropic — Introducing Contextual Retrieval (https://www.anthropic.com/news/contextual-retrieval); Claude API — Embeddings (https://platform.claude.com/docs/en/build-with-claude/embeddings); Claude Help Center — RAG for projects (https://support.claude.com/en/articles/11473015-retrieval-augmented-generation-rag-for-projects); Claude Code — How Claude Code works (https://code.claude.com/docs/en/how-claude-code-works).
