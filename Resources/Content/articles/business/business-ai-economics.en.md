---
id: business-ai-economics
category: business
title: "The economics of an AI product: tokens, wrappers, moat"
summary: Why every request costs money in an AI product, how such products set prices, what risks wrappers over other people's models carry, and what really protects a business from competitors.
minutes: 8
level: 2
diagrams: []
---

## Why it matters

AI services constantly change their pricing: they cut free limits, introduce credits, raise prices for active users, and sometimes shut down. This is not a whim but a consequence of a special kind of economics. If you understand where the costs of an AI product come from and what protects it from competitors, it is easier to choose services you can rely on and to judge ideas for your own AI-based products.

:::analogy
Ordinary software is like a book: printing one more copy costs almost nothing. An AI product is like a restaurant: every dish needs ingredients and a cook's work, so the more guests there are, the more the costs grow, not only the income.
:::

## Every request costs money

Classic software has almost zero marginal cost: the thousandth user costs about the same as the hundredth. In an AI product every request is computation on GPUs. The service pays either a model provider for [[token-pricing|tokens]] and generations, or for its own GPUs.

This is the main difference: the margin of an AI product depends on how much the user uses it. An active customer on a fixed subscription can bring a loss if they generate more than they pay for. That is why limits, credits and pay-per-use plans appear.

[[inference-cost|Inference cost]] is made up of several parts:

- **Input tokens**: the prompt, context, conversation history, documents.
- **Output tokens**: the model's answer; usually several times more expensive than input.
- **Media**: images, seconds of video, minutes of audio.
- **Hidden costs**: retries after errors, the model's reasoning, long system prompts.

## What it looks like in numbers

Take a hypothetical example. A service answers questions about documents: each request sends the model 20 thousand tokens of context and receives 1 thousand tokens of answer. At a price of $4 per million input tokens and $20 per million output tokens, a request costs 8 cents for input and 2 cents for output, about 10 cents. A user who makes 300 requests a month costs $30 for the model alone.

If the subscription costs $20, such a customer is unprofitable. That is why developers save money:

- **[[prompt-caching|Prompt caching]]**: repeated context is paid at a reduced price.
- **[[batch-api|Batch requests]]**: non-urgent tasks are cheaper.
- **Model choice**: simple tasks go to a fast cheap model, complex ones to the flagship.
- **[[rate-limit|Limits]]**: a cap on the number of requests per user.

## Prices fall, costs don't always

Model prices usually drop with each generation. For example, at [[anthropic|Anthropic]] [[claude|Claude]] Opus 5.6 costs $4 per million input tokens versus $5 for Claude Opus 5, and Claude Fable 5.2 costs $8 versus $10 for Fable 5.1. But usage also gets cheaper, so there is more of it: agents make dozens of steps where there used to be a single answer. This is an example of the [[jevons-paradox|Jevons paradox]]: making a resource cheaper often increases total consumption.

## Wrappers and platform risk

A [[ai-wrapper|wrapper]] is a product built on top of someone else's model through an [[api|API]]. It is a fast way into the market: you don't need to train models, a good interface and an understanding of the task are enough. But wrappers have three main risks:

1. **The model provider does the same thing.** The feature people bought your product for appears for free in the assistant itself.
2. **The provider changes the terms.** Prices, limits, content rules or model availability change without asking you.
3. **The model disappears.** Old versions are retired, and sometimes a whole service is shut down, as [[openai|OpenAI]] shut down Sora in 2026.

That is why good products build in the ability to switch models: they work through aggregators like [[openrouter|OpenRouter]] or keep their code independent of a single provider.

## What really protects a business

A [[moat|moat]] is a "ditch around the castle", something that stops competitors from repeating your success. In AI the model itself is rarely a moat: competitors catch up quickly, and open models keep getting stronger. More often other things protect a business:

- **Being built into the work.** A product that has become part of a team's daily process is hard to replace.
- **Data and knowledge of the niche.** Unique data, templates, an understanding of customers' specific tasks.
- **Distribution.** Access to customers through partnerships, integrations, community.
- **Brand and trust.** Especially where quality, safety and deadlines matter.

## Metrics people watch

Besides revenue, AI products are judged by the same metrics as any SaaS: recurring revenue, [[mrr-arr|MRR and ARR]], [[churn|churn]], customer acquisition cost, [[cac|CAC]], and customer lifetime value, [[ltv|LTV]]. The special feature is that gross margin is lower than in ordinary software because of the computation. So investors look not only at growth but also at how much it costs to serve each customer.

## Common mistakes and myths

**"An unlimited plan is forever."** If active users become unprofitable, unlimited almost always turns into limits or credits. Don't build your work on the assumption that the terms will not change.

**"A wrapper is bad."** Many successful products are wrappers with a good understanding of the task. It is bad only when there is nothing behind the product except a prompt that is easy to copy.

**"A strong model is the main competitive advantage."** Models catch up with each other quickly. Products win when they solve the customer's task better and when the customer has built their work into them.

**"A cheaper model means a cheaper product."** A drop in the price per token is often eaten by growth in usage: agents need more steps and more context.

:::summary
1. In an AI product every request costs money for computation, so the margin depends on user activity; hence limits, credits and pay-per-use.
2. Wrappers reach the market fast, but they risk that the model provider will do the same thing, change the terms or retire the model.
3. A business is protected not by models but by being built into the customer's work, data, distribution and trust; the numbers are read through MRR, churn, CAC, LTV and margin.
:::

Current as of December 2026. Sources: Anthropic — pricing (https://www.anthropic.com/pricing); OpenAI — Sora shutdown (https://help.openai.com/en/articles/20001152); Wikipedia — Jevons paradox (https://en.wikipedia.org/wiki/Jevons_paradox); Stripe — MRR (https://stripe.com/resources/more/what-is-monthly-recurring-revenue); Wikipedia — Customer acquisition cost (https://en.wikipedia.org/wiki/Customer_acquisition_cost)
