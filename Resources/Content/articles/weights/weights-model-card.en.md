---
id: weights-model-card
category: weights
title: How to read a model page on Hugging Face
summary: What to check on a model page before you hit download: the author, license, access, model card, files, the tree of derived models and the Use this model button.
minutes: 7
level: 1
diagrams: [model-file-anatomy]
---

## Why you need to know this

[[hugging-face|Hugging Face]] is the main warehouse of open models. A popular model has hundreds of derivatives there: fine-tunes, LoRAs, quants, merges. Every page looks the same, and it holds almost everything you need to know before downloading: who the author is, whether you can use the model for work, which file to take and what settings to run it with. Five minutes on the page save hours spent downloading the wrong thing and sorting out license problems.

## The core idea: the page is the model's passport

A model page has three layers of information. At the top is the metadata: author, tags, license, base model. In the middle is the [[model-card|model card]], the README.md file written by the author. On the side and in the tabs are the files, the statistics and the links to other models.

:::analogy
It is like a medicine package: the name and manufacturer on the front, the ingredients and contraindications in the leaflet, the expiry date and batch number on the side. You can take the medicine without reading the leaflet, but sometimes it ends badly.
:::

## What to check, in order

**1. Who the author is.** In the page address, the organization or user comes first, then the model name: `Qwen/Qwen3-8B`. The official weights live with the model's creator. Everything else is repackaging: quants from unsloth or bartowski, enthusiasts' fine-tunes. That is fine, but you should understand whose file you are downloading. The [[model-name]] card explains how to decode the name itself.

**2. The license.** It is listed in the metadata and usually in the text of the card. The options differ a lot:

- Apache-2.0 and MIT: you can do almost anything, including commercial use;
- [[llama|Llama]] licenses: commercial use is allowed, but with conditions; for example, services with more than 700 million monthly active users need a separate license;
- non-commercial, like [[flux|FLUX]].1 dev: fine for personal experiments, not for a paid service.

Details are in the [[model-license]] card. Fine-tuning or quantizing does not lift the restrictions of the base model's license.

**3. Access.** If you see a form with terms instead of files, this is a [[gated-model|gated model]]. You need to sign in, accept the terms and share your contact details with the author. Access is often granted instantly, but the author can turn on manual approval. To download such files from a script or on a rented server, you will need your own access token.

**4. The model card.** A good card answers these questions: what the model is for, what it was trained on, what its limitations are, what its test results are and how to run it. The recommended settings are especially valuable. For example, for Qwen3 in reasoning mode [[qwen|Qwen]] advises `Temperature=0.6`, `TopP=0.95`, `TopK=20`, `MinP=0` and warns that greedy decoding leads to endless repetition. Tips like these are often more important than any general recommendations.

**5. Files.** The Files and versions tab shows exactly what is in the repository and how much it weighs.

{{diagram:model-file-anatomy}}

If the repository holds safetensors, you need all the shards, the config and the tokenizer. If it is GGUF, you need a single file of the quant you want. Download pickle files (`.bin`, `.ckpt`) only from authors you trust.

**6. The model tree.** On the right side of the page there is a Model tree block: the base model, and under it the adapters, fine-tunes, merges and quants made from this model. Qwen3-8B, for example, has Qwen3-8B-Base as its base model and thousands of derivatives. From here it is easy to jump to quants if you need a GGUF, or the other way round, from a quant back to the original to read the real card. The link is set by the `base_model` field in the metadata: [[base-model|base model]] → [[instruct-model|instruct version]] → its [[lora|LoRA]]s and quants.

**7. Use this model.** This button in the page header shows ready-made commands: for libraries, cloud providers and local apps such as [[llama-cpp|llama.cpp]], [[lm-studio|LM Studio]] and Ollama. You can copy a command and skip remembering the syntax.

## Common mistakes and myths

**"Lots of downloads means it is the best model."** The Downloads last month figure shows popularity, and it includes automatic downloads by scripts and services. Judge quality by [[benchmark|benchmarks]] and on your own tasks.

**"If a file is publicly available, you can use it however you like."** No: open weights and a free license are different things. Check the license, especially if the result will go into a commercial project.

**"A quant is the same model, so I can skip reading the quant's card."** A quant's card is usually short and talks about the files, while the run settings and limitations are in the original's card. Get to it through the model tree.

**"The test results in the card are objective truth."** These are the author's numbers, often on tests the author chose and with the author's settings. A useful reference point, but not independent verification.

:::summary
1. Before downloading, check the author, license and access: whether it is the official model, whether you can use it for your task, and whether you need a token.
2. In the card, look for the purpose, the limitations and the recommended run settings; they are often more important than general tips.
3. The model tree leads from the original to quants and fine-tunes and back, and Use this model gives you a ready-made run command.
:::

Current as of December 2026. Sources: Hugging Face — Model Cards (https://huggingface.co/docs/hub/model-cards); Hugging Face — Gated models (https://huggingface.co/docs/hub/models-gated); Hugging Face — Local Apps (https://huggingface.co/docs/hub/local-apps); Hugging Face — Licenses (https://huggingface.co/docs/hub/repositories-licenses); Llama 4 license (https://www.llama.com/llama4/license/); Qwen/Qwen3-8B page (https://huggingface.co/Qwen/Qwen3-8B).
