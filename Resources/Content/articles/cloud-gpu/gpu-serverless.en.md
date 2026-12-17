---
id: gpu-serverless
category: cloud-gpu
title: Pods or serverless
summary: How a pod differs from a serverless endpoint and from a ready-made model API, how workers, the queue and cold start work, what it costs and when to choose which. Using RunPod as the example, December 2026.
minutes: 8
level: 2
diagrams: [pods-vs-serverless]
---

## Why you need to know this

While you are experimenting in [[comfyui|ComfyUI]], everything is simple: you rent a [[pod|pod]], work, stop it. But sooner or later a different kind of task appears: a finished workflow has to be called from a bot, a website or a script, occasionally, on demand, without you being involved. Keeping a pod on around the clock for this is expensive: an RTX 4090 running continuously for a month is about $650, even if there are almost no requests.

For tasks like this there is [[serverless|serverless]], a model where you pay only for processing requests. And there is a third path, a ready-made [[inference-api|model API]], where the server is not your concern at all.

## Three ways to run a model in the cloud

**A pod** is your own machine for as long as you work. Full access, interactive work, any models and nodes. You pay while it runs.

**Serverless** is your own image with a model and a handler, which the provider starts on GPUs only when requests arrive. No requests means zero workers, and the bill doesn't grow.

**Inference API** is someone else's ready-made model. You send a prompt, get an image back and pay for the result.

:::analogy
A pod is your own car in the garage: go whenever you like, wherever you like, but insurance and parking are paid even when it sits there. Serverless is a taxi: you pay only for rides, but sometimes you have to wait for pickup. An inference API is ready-made food delivery: you don't even need a car, but the restaurant picks the menu.
:::

{{diagram:pods-vs-serverless}}

## How serverless works on RunPod

Serverless has three parts.

- **Endpoint** is the [[api|API]] address. You send a job to it, for example [[json|JSON]] with a prompt and workflow parameters.
- **Queue:** jobs wait until a worker is free.
- **[[serverless-worker|Worker]]** is a container with a GPU. It takes a job from the queue, runs it with its handler and returns the result.

You prepare the worker's image yourself: it contains ComfyUI or another program, the models or a way to get them, and a handler that accepts a job and starts generation. This is the main work in moving from a pod to serverless.

The main endpoint settings, with the default values as of December 2026:

- **Active workers — 0.** How many workers to keep switched on all the time.
- **Max workers — 3.** How many workers can run at the same time.
- **Idle timeout — 5 seconds.** How long a worker waits for a new job before winding down.
- **Execution timeout — 10 minutes.** The limit for a single job.
- **GPU types:** up to three, in order of priority, so that workers can find machines when the cards you need are scarce.

## Money: what you pay for

Billing is by the second, from the moment a worker starts until it fully stops, rounded up. The bill includes:

- **cold start**, including loading the model if the handler downloads it itself;
- **execution** of the job;
- **waiting** for a new job until the idle timeout.

You are not charged for downloading the image and cached models before the worker starts, or for a worker that has wound down.

Flex workers, which start on demand, cost the standard per-second rate. Active workers run around the clock, and RunPod discusses discounts for them through its sales team.

## Cold start: the price of saving

If there are zero workers, the first request waits while the provider finds a machine, starts the container and the handler loads the model into video memory. This is a [[cold-start|cold start]]. For a model of tens of gigabytes the wait is noticeable.

How to shorten it:

- **FlashBoot:** RunPod tries to keep a stopped worker in a state from which it starts faster;
- **model caching:** the weights are already on the machine;
- a **[[network-volume|network volume]]** with models instead of downloading from the internet;
- **compact formats:** [[fp8|FP8]] or [[gguf|GGUF]] load faster than BF16;
- **one active worker:** there is no cold start at all, but you pay constantly.

The main thing not to do: don't download the model from Hugging Face at the start of every handler launch. It is both slow and paid for.

## When to choose what

**A pod** if you:

- experiment and build workflows;
- work by hand in ComfyUI;
- train a LoRA or do a one-off big job.

**Serverless** if:

- a finished workflow is called from an app, a bot or a script;
- requests arrive unevenly: a lot in the daytime, none at night;
- you need your own models and LoRAs that other people's APIs don't have.

**Inference API** if:

- the service already has the model and its settings suit you;
- there are few generations;
- you don't want to maintain anything.

An example. A Telegram bot makes avatars with your workflow and your own LoRA. A pod for a month is hundreds of dollars, even if there are few users. Someone else's API doesn't know your LoRA. A serverless endpoint with flex workers costs money only for real generations; the first user in the morning waits through a cold start, and the following ones get a quick response.

## Common mistakes and myths

**"Serverless means no servers."** There are servers, the provider just manages them, and you see only the API.

**"Serverless is always cheaper than a pod."** Under constant high load the workers run almost all the time anyway, and the difference disappears. Serverless wins on uneven load.

**"I'll move my workflow from a pod in five minutes."** You need your own image with a handler, a thought-out way of loading models, and tests. That is a separate piece of work.

**"Active workers are the same thing as a pod."** Similar in price, but the worker still accepts jobs through the queue and API, not through the ComfyUI interface.

:::summary
1. A pod is for working by hand, serverless is for your own service with uneven load, an inference API is for other people's ready-made models.
2. Serverless costs money only for worker time: startup, execution and waiting until the idle timeout.
3. The price of saving is cold start; FlashBoot, model caching, a network volume and active workers shorten it.
:::

Current as of December 2026. Sources: Runpod — Serverless overview (https://docs.runpod.io/serverless/overview); Runpod — Serverless pricing (https://docs.runpod.io/serverless/pricing); Runpod — Workers (https://docs.runpod.io/serverless/workers/overview); Runpod — Endpoint settings (https://docs.runpod.io/serverless/endpoints/endpoint-configurations); Runpod — Pricing (https://www.runpod.io/pricing); Replicate — Billing (https://replicate.com/docs/topics/billing).
