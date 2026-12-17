---
id: industry-frontier-sota
category: industry
title: Frontier, SOTA and the labs' race
summary: Who the frontier labs are, what "new SOTA" means, why the numbers in announcements differ from your impressions, and how not to drown in weekly releases.
minutes: 7
level: 1
diagrams: []
---

## Why you need to know this

Every week a model comes out that "breaks all records." If you take every announcement at face value, you will keep rebuilding your pipelines and spending money on subscriptions. If you ignore everything, you will miss tools that are really useful. What helps is understanding how the labs' race works, what its words mean, and how to check the claims yourself.

:::analogy
The labs' race is like Formula 1. There are a few rich teams with their own factories, records on particular tracks, and press releases after every race. But an ordinary driver cares about something else: which technologies will reach their car in a year and how much they will cost.
:::

## Who is at the leading edge

[[frontier-model|Frontier models]] are the most powerful models at a given moment. They are released by [[frontier-lab|frontier labs]]: companies that train base models themselves and have huge computing capacity for it. The term is used in politics too: in 2023 the UK government published a paper on the capabilities and risks of frontier AI.

The main barrier to entry is [[compute|compute]]. According to Epoch AI, the compute used to train frontier models grows about 5 times a year. Hence the slang split into [[gpu-poor|GPU-rich and GPU-poor]], popularized by the SemiAnalysis newsletter in 2023: a few companies with giant clusters and everyone else.

Most AI products around you don't train their own models but are built on other people's through an [[api|API]]. If a product adds only a prompt and an interface to a model, it is dismissively called a [[ai-wrapper|wrapper]].

## What SOTA means

[[sota|SOTA]], state of the art, is the best known result on a specific task or test. The important word here is "specific." A model can be SOTA at code and average at math, SOTA on one video-quality test and behind on prompt following.

Records are set on [[benchmark|benchmarks]], sets of tasks with checked answers, and in rankings such as [[arena|arenas]], where people compare models' answers blind. New methods most often appear first as [[preprint|preprints]] on [[arxiv|arXiv]], without peer review.

## Why the numbers differ from your impressions

**[[benchmaxxing|Benchmaxxing]].** The model is trained to do well on well-known tests: on similar tasks, on leaked questions, or tuned to the test format. The numbers in the announcement go up, but in real work the model is no better.

**[[contamination|Contamination]].** The test's questions got into the training data, so the model partly "remembers the answers."

**[[goodharts-law|Goodhart's law]].** When a measure becomes a target, it ceases to be a good measure. On arenas, models can learn to please the voters: longer answers, with formatting and compliments.

**[[demo-vs-product|Demo vs product]].** In December 2023 there was wide discussion of the [[gemini|Gemini]] video demo: the model's reactions in it were edited together from answers to text prompts and frames, not shown in real time. A demo shows the best case; a product has to work in all of them.

**[[jagged-frontier|Jagged abilities]].** A model can shine at hard things and fail at simple ones, so one record says little about your task.

## What a single release looks like

1. **Announcement**: a post, a video, a table of records.
2. **[[system-card|System card]]** or technical report: what the model can do, how it was tested for dangerous capabilities, what limitations were found.
3. **Access**: in an app, through an API or as weights. Sometimes only for some users at first.
4. **First wave on social media**: delight, memes, [[vibe-check|vibe checks]], cries of "we're so back" or "it's so over."
5. **A week or two later**: independent tests, quants and support in tools, and a sober picture of where the model is really better.

## How to keep up without drowning

- **Don't react on day one.** Wait for independent evaluations and for the model to appear where you work: in the API, on [[openrouter|OpenRouter]], in [[comfyui|ComfyUI]].
- **Keep your own test set.** 5–10 typical tasks (a portrait, a product, an interior, a piece of code) that you run on every new model. Your own small test can't leak into training.
- **Read the system card selectively.** The sections on limitations, hallucinations and agentic behavior are the most practical.
- **Count the money.** A frontier model can cost several times more than the previous one for a small gain on your tasks. And lower prices often lead not to savings but to more usage, which is the [[jevons-paradox|Jevons paradox]].
- **Don't rebuild everything at once.** Change one element of the pipeline and compare side by side.

## Common mistakes and myths

**"SOTA means the best model overall."** SOTA is a record on a specific test under specific conditions.

**"If a model is first in the ranking, it will suit me best."** A ranking reflects the average taste of the voters and the format of the test, not your tasks.

**"Open models are hopelessly behind."** They are usually behind the best closed ones, but the gap changes, and for many tasks an open model is more than enough.

**"You should adopt a new model right away."** The first days are a time of bugs, overloaded servers and exaggerated impressions.

:::summary
1. The frontier is the most powerful models, made by a few labs with huge compute; most others build wrappers on top of their APIs.
2. SOTA is a record on a specific test; benchmaxxing, contamination and Goodhart's law make announcement numbers unreliable.
3. Test new models on your own set of tasks, wait for independent evaluations, and count the cost, not just the records.
:::

Current as of December 2026. Sources: UK DSIT — Frontier AI: capabilities and risks (https://www.gov.uk/government/publications/frontier-ai-capabilities-and-risks-discussion-paper); Epoch AI Trends (https://epoch.ai/trends); SemiAnalysis — The GPU-Poors (https://newsletter.semianalysis.com/p/google-gemini-eats-the-world-gemini); Snorkel AI — What is benchmaxxing (https://snorkel.ai/blog/what-is-benchmaxxing); Wikipedia — Goodhart's law (https://en.wikipedia.org/wiki/Goodhart%27s_law); TechCrunch — Google's best Gemini demo was faked (https://techcrunch.com/2023/12/07/googles-best-gemini-demo-was-faked/); OpenAI — GPT-4o System Card (https://openai.com/index/gpt-4o-system-card/); Hugging Face — Trending Papers (https://huggingface.co/papers/trending)
