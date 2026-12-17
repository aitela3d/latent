---
id: business-as-a-service
category: business
title: "SaaS, PaaS, IaaS: everything as a service"
summary: How SaaS, PaaS and IaaS differ, where AI services and rented GPUs fit among them, and how to pick the level that is most comfortable for you to work at.
minutes: 7
level: 1
diagrams: [saas-paas-iaas]
---

## Why it matters

Almost everything you use when working with AI is sold "as a service": a subscription to an assistant, pay-per-generation through an [[api|API]], a GPU rented by the hour. The words SaaS, PaaS and IaaS show up in pricing pages, contracts and articles, and behind them is one simple question: what do you do, and what does the provider take on? The answer decides how much you pay, how much work you do yourself and how much you depend on someone else's company.

:::analogy
Imagine you need to eat. You can cook at home in your own kitchen: that is your own server. You can rent a kitchen with a stove and dishes and cook yourself: that is IaaS. You can order a box with ingredients and a recipe and only assemble the dish: that is PaaS. Or you can go to a restaurant and simply eat: that is SaaS.
:::

## The ladder of responsibility

The classic definition of these models was given by the American standards institute NIST in 2011. The easiest way to picture them is as a ladder: on each step the provider takes over one more layer of concerns.

{{diagram:saas-paas-iaas}}

- **Your own server.** Everything is on you: hardware, network, operating system, programs, updates.
- **[[iaas|IaaS]]** is renting infrastructure. The provider gives you servers, GPUs, disks and network, and you install the system, programs and models yourself.
- **[[paas|PaaS]]** is renting a platform. You bring your code or model, and the launch, scaling and operating system are the provider's job.
- **[[saas|SaaS]]** is renting a finished program. You just use it through a browser or an app.

The higher the step, the less work and the less control. This is the main trade-off behind the whole choice.

## Where AI fits

AI services are easy to place on the same ladder.

**SaaS** means services for people: assistants, image and video generators, speech synthesis. You pay a [[subscription|subscription]] or buy credits and work in the interface.

**[[aiaas|AIaaS]]** is AI as a service for developers. Models from different companies are called through an API, and you pay for usage. When a cloud provider hosts models from many companies, this is also called MaaS, models as a service. Formally it is closer to SaaS, but the consumer here is a program, not a person.

**PaaS** means [[serverless|serverless]] platforms for your own models: you upload a container with [[comfyui|ComfyUI]] or a model, and the platform starts a GPU only when a request arrives.

**IaaS** is renting a GPU by the hour. You get a machine, install anything you like on it and are responsible for everything yourself.

## How you pay at each level

On the upper steps a subscription is more common, on the lower ones [[usage-based-pricing|pay for usage]].

- **SaaS**: a subscription with limits, credits, sometimes a [[freemium|free tier]].
- **AIaaS**: tokens, images, seconds of video.
- **PaaS**: seconds of GPU work, only while a request is running.
- **IaaS**: hours of machine time while it is on, even if you do nothing.

The last item is a common trap: a pod you forgot on a powerful GPU can eat a noticeable sum over a weekend. This is the [[idle-cost|idle cost]].

## How to choose a level

A handy order of thinking goes like this.

1. **Is there a ready service that solves the task?** If yes, and its price and rules suit you, take SaaS and don't reinvent anything.
2. **Do you need automation or your own logic?** Connect models through an API.
3. **Do you need your own model, a LoRA or a non-standard workflow as a service?** Look at PaaS and serverless.
4. **Do you need full freedom and hands-on experimental work?** Rent a machine: IaaS.

For ComfyUI work it looks like this: cloud generators for quick tests, an API for batch generation, and a rented pod when you need your own models, LoRAs and heavy video that your Mac can't handle.

## Common mistakes and myths

**"SaaS is always cheaper because you don't buy anything."** Under a constant heavy load, subscriptions and pay-per-use can cost more than your own or rented hardware. Do the math for your own volumes.

**"Cloud means safe."** The provider is responsible for its part of the ladder, but you are responsible for passwords, API keys and what data you upload. Before uploading a client's materials, read the [[terms-of-service|terms of service]].

**"IaaS is the same as your own server, just in the cloud."** Almost, but the machine can be shut down, data on a temporary disk disappears, and the price runs by the hour. Important files need persistent storage.

**"With an SLA, the service won't go down."** An [[sla|SLA]] promises compensation for downtime, not the absence of failures. Important processes should be built with a fallback.

:::summary
1. SaaS, PaaS and IaaS are steps of one ladder: the higher you go, the less work and control; the lower you go, the more freedom and concerns.
2. AI services fit the same ladder: generators for people are SaaS, models through an API are AIaaS, serverless for your own models is PaaS, rented GPUs are IaaS.
3. Choose the highest step that solves the task, and count the real cost at your own volumes, including idle time.
:::

Sources: NIST SP 800-145 — The NIST Definition of Cloud Computing (https://csrc.nist.gov/pubs/sp/800/145/final); Wikipedia — Software as a service (https://en.wikipedia.org/wiki/Software_as_a_service); Wikipedia — Platform as a service (https://en.wikipedia.org/wiki/Platform_as_a_service); Wikipedia — Infrastructure as a service (https://en.wikipedia.org/wiki/Infrastructure_as_a_service); Microsoft Foundry Models (https://learn.microsoft.com/en-us/azure/ai-foundry/concepts/foundry-models-overview)
