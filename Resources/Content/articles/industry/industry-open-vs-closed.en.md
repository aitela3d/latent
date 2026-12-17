---
id: industry-open-vs-closed
category: industry
title: Open source, open weights, closed
summary: How open source differs from open weights and closed models, what a license really allows, and how to choose a model for your own work and paid commissions.
minutes: 7
level: 1
diagrams: []
---

## Why you need to know this

You constantly choose between models you can download and models available only through a service. That choice affects price, privacy, quality and whether you can use the result in a client's commission at all. Meanwhile the word "open" in an announcement can mean very different things. Here we go through the levels of openness and what to check before you build your work on a model.

:::analogy
A closed model is a restaurant: the food is good, but they won't give you the recipe, and they change the menu without asking. Open weights are a finished dish to take home, which you can adjust to your taste. Open source in the strict sense is the dish together with the recipe and the list of suppliers.
:::

## Three levels of openness

**[[closed-model|Closed model]].** The weights are not publicly available; you use it through a website, an app or an [[inference-api|API]]. The strongest models are often of this kind. The company decides what it costs, what is allowed and when the model is replaced by a new one.

**[[open-weights|Open weights]].** The model files are available, for example on [[hugging-face|Hugging Face]]: you can download them, run them locally, quantize them, fine-tune them. But the data and the training recipe are usually closed, and the license may restrict use. Most models you run in [[comfyui|ComfyUI]] or through [[llama-cpp|llama.cpp]] are released this way.

**Open source in the strict sense.** In its definition of open AI, the Open Source Initiative requires three things: the weights, the full training code, and detailed enough information about the data for a skilled person to reproduce a similar system. Noticeably fewer models disclose all of this.

## The license matters more than the word "open"

Downloading does not mean you may use it however you like. A [[model-license|model license]] answers the main questions: is commercial use allowed, is attribution required, are there limits by field and scale?

A few real examples of different approaches:

- **gpt-oss** from [[openai|OpenAI]] is released under Apache 2.0, a permissive license from the world of [[open-source-license|open-source software]].
- **DeepSeek-R1** is under MIT: code and weights, with commercial use and derivative works allowed.
- **FLUX.1 [dev]** is under a non-commercial license, the FluxDev Non-Commercial License: for paid commissions you need a different version or a separate agreement.
- **Llama 4** has Meta's own license with a condition for very large companies: if their products had more than 700 million monthly active users on the date of the model's release, they must ask Meta for a separate license.

A separate matter is the license of the program you run the model in. ComfyUI, for example, is distributed under GPL v3, but that covers ComfyUI's code, not the weights you load into it.

When a model with a restrictive license and closed data is called "open source," this is sometimes called open-washing: marketing of openness.

## Pros and cons

**Open weights give you:**
- work without internet and without paying per request;
- privacy: a client's files don't go to someone else's servers;
- stability: the model won't change until you replace it yourself;
- [[lora|LoRA]], [[quantization|quantization]], fine-tuning and thousands of community improvements.

**But they require** a graphics card or rental, setup and time. The strongest models often stay closed, and open ones usually lag behind; the size of the gap changes from release to release.

**Closed models give you** cutting-edge quality without your own hardware or maintenance. **But** you depend on the provider's prices, limits, filters and decisions, and the model behind the same name may be updated.

## How openness moves the industry

In 2023 the weights of the first [[llama|Llama]], which Meta gave out only to researchers on request, [[model-leak|leaked]] online via a torrent linked from 4chan. The community quickly learned to fine-tune them and run them on ordinary computers. That same year an internal Google document leaked, "We Have No Moat, And Neither Does OpenAI": it said open models were catching up with closed ones and big companies had no reliable [[moat|moat]].

Since then open weights have become the norm for many labs. This matters especially for the ComfyUI ecosystem: almost everything you assemble into a workflow is open models and community nodes.

## How to choose for your task

1. **Need the best quality right now and have no GPU of your own?** A closed model through an [[api|API]] or [[openrouter|OpenRouter]].
2. **Care about privacy, volume and stability?** Open weights locally or on a rented GPU.
3. **A paid commission?** First read the license on the model's page. Look for the words commercial, non-commercial, attribution, and limits on users.
4. **Want your own style?** You need open weights you can train a LoRA on.
5. **Don't want to depend on a single provider?** Keep a fallback: another model or a local copy.

## Common mistakes and myths

**"Open weights are open source."** Open weights without training code and information about the data are only part of openness.

**"I downloaded it from Hugging Face, so I can use it in advertising."** The right to download and the right to use commercially are different things. Check the license of every model and LoRA.

**"Closed models are always better."** On some tasks, for example narrow generation with a LoRA, an open model tuned to your task can win.

**"A local model is completely free."** You pay with hardware, electricity, and time spent on setup and updates.

:::summary
1. Three levels: a closed model through a service, open weights you can download, and open source with weights, code and information about the data.
2. The license decides what you may do with a model: Apache 2.0 and MIT allow commercial use, others have bans and conditions.
3. Open weights give privacy, stability and fine-tuning, closed models give cutting-edge quality without your own hardware; choose by task and license.
:::

Current as of December 2026. Sources: Open Source Initiative — Open Source AI Definition 1.0 (https://opensource.org/ai/open-source-ai-definition); gpt-oss-120b on Hugging Face (https://huggingface.co/openai/gpt-oss-120b); DeepSeek-R1 on Hugging Face (https://huggingface.co/deepseek-ai/DeepSeek-R1); FLUX.1 [dev] on Hugging Face (https://huggingface.co/black-forest-labs/FLUX.1-dev); Llama 4 Community License (https://www.llama.com/llama4/license/); Wikipedia — Llama (https://en.wikipedia.org/wiki/Llama_(language_model)); SemiAnalysis — Google "We Have No Moat" (https://newsletter.semianalysis.com/p/google-we-have-no-moat-and-neither); ComfyUI LICENSE (https://github.com/comfyanonymous/ComfyUI/blob/master/LICENSE)
