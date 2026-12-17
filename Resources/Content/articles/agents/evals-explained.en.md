---
id: evals-explained
category: agents
title: Evals: how to tell that something got better
summary: How to check that a new prompt, model or setting really improved the result, and didn't just look better on a couple of examples.
minutes: 8
level: 2
diagrams: [eval-loop]
---

## Why you need to know this

You changed a prompt, tried it on three examples, and it got better. Or a new model came out, and the announcement says it beats the old one on all the benchmarks. So, time to switch? Not necessarily. The three examples may have turned out well by chance, and an improvement on benchmarks doesn't guarantee an improvement on your task. To avoid guessing, there are [[eval|evals]]: a systematic check on a set of tasks. It's the same as tests in programming, only for systems with models inside.

## The main idea: measure, don't be impressed

A model's answers change from run to run, and a human impression is easy to fool. One striking good answer is remembered better than ten average ones. An eval removes this randomness: the same set of tasks, the same conditions, the same scoring rules, before and after the change.

:::analogy
A cook tries a new soup recipe. You can taste a spoonful and say "tastier". Or you can give both versions to ten guests blind and count which one they chose more often. An eval is the second way.
:::

## What an eval consists of

{{diagram:eval-loop}}

**A set of tasks.** Best of all, drawn from real work: genuine questions, real bugs, working briefs. Such a collection with correct answers is called a [[golden-set|golden set]]. A few dozen carefully chosen cases are more useful than a thousand random ones. The best source is your own mistakes: every case where the system got it wrong becomes a new task in the set.

**A run.** The system answers each task under identical conditions: the same model, the same settings, the same tools.

**Scoring.** The hardest part. There are three ways:
- **Code.** If an answer can be checked (code passes the tests, a number matches the reference), it's simple and reliable.
- **A judge model.** For free-form answers such as texts, summaries and images, another model scores the result against a [[rubric|rubric]]. This is [[llm-as-judge|LLM-as-a-judge]]. A 2023 study showed that strong judges agreed with humans in more than 80% of cases, about as often as humans agree with each other. But judges have biases: they like long answers, the first option in a pair, and their own style.
- **Humans.** The most reliable and the most expensive way. It's usually used to check the judge: people score part of the answers, and their scores are compared with the model's.

**A metric.** The outcome is a number: the share of successful answers ([[pass-rate|pass rate]]), the average rubric score, the win percentage in pairwise comparisons. And always a comparison with a reference point, the [[baseline|baseline]]: without it, you can't tell whether a result is good.

## One attempt or many

For agents, consistency matters. In its article on evals for agents, [[anthropic|Anthropic]] gives an example: if an agent solves a task in 75% of attempts, it will succeed three times in a row only about 42% of the time. That's why a distinction is made between [[pass-at-k|pass@k]] (at least one of k attempts succeeds) and pass^k (all k succeed). The first is appropriate when a result can be verified and the best one picked; the second when the user gets one attempt and reliability is needed.

## Regressions

When you improve a prompt for one case, it's easy to break three others. This is a [[eval-regression|regression]]. Anthropic distinguishes two kinds of evals: **capability** evals test what the agent can't do yet, and their results start out low; **regression** evals contain what already works and should pass close to 100%. Tasks the agent has learned to solve consistently are moved from the first kind to the second.

You should compare task by task, not just the total. The overall pass rate can stay the same even though three tasks got fixed and three others broke, and the broken ones may include the most important one.

## What it looks like in practice

**Switching models.** Before moving, run your set on the old and the new model. The new version may format answers differently or understand old instructions in a different way.

**A prompt for generation.** For [[comfyui|ComfyUI]], an eval can be simple: 20 typical briefs, four images for each with the same seeds, and scoring against a rubric: match to the brief, artifacts, composition. A vision model can be the judge, and you the supervisor.

**Latent.** Even this project has its own small eval: a content-check script is run after every edit to the cards and catches broken links and gaps.

## Benchmarks are evals too, but someone else's

A [[benchmark|benchmark]] is a public eval with fixed tasks, made to compare models from different companies. It's a useful guide, but with caveats. Benchmarks **saturate**: the best models approach the maximum. And they **leak**: the tasks end up in training data, which is [[contamination|contamination]]. In February 2026, [[openai|OpenAI]] stopped evaluating models on SWE-bench Verified: the set turned out to be contaminated, and some of its tests were defective.

Numbers from announcements are often obtained under different conditions: a different number of attempts, a different level of reasoning, a different harness. That's why the main eval is your own, on your own tasks.

## Common mistakes and myths

**"I tried it on three examples and it works."** That's an impression, not a measurement. You need dozens of tasks and a comparison with a baseline.

**"The model with the best benchmarks is better for me."** Not necessarily. A benchmark tests a narrow skill under someone else's conditions.

**"I'll tweak the prompt until all the examples pass."** That tunes the system to exactly those examples. Set part of the set aside and don't look at it while tuning.

**"A judge model is objective."** It has its own biases. A clear rubric, shuffling the order of options, and checking part of the examples by humans make it more reliable.

:::summary
1. An eval is a set of real tasks, identical run conditions and a scoring rule; the result is compared with a baseline.
2. Scoring is done by code, by a judge model with a rubric, or by humans; for agents, consistency matters, not just succeeding at least once.
3. Benchmarks are useful as a guide, but make the decision from your own eval on your own tasks.
:::

Current as of December 2026. Sources: Anthropic — Demystifying evals for AI agents (https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents); Zheng et al., Judging LLM-as-a-Judge with MT-Bench and Chatbot Arena (https://arxiv.org/abs/2306.05685); OpenAI — Why we no longer evaluate SWE-bench Verified (https://openai.com/index/why-we-no-longer-evaluate-swe-bench-verified/).
