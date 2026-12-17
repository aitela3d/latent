---
id: gpu-save-money
category: cloud-gpu
title: How not to burn money on rentals
summary: Where the money really goes when you rent a GPU — idle time, forgotten pods, disks, downloads and a poor choice of card — and simple habits that cut the bill several times over. With calculations based on RunPod prices in December 2026.
minutes: 8
level: 1
diagrams: []
---

## Why you need to know this

A cloud GPU seems cheap: under a dollar an hour for an RTX 4090. But the bill is not made up of the hours you spend generating. It is made up of all the hours something is running or stored. A pod forgotten overnight, a hundred gigabytes on a stopped disk, half an hour of downloading models at the start of every session, and your monthly bill grows several times over without a single extra image.

Here are the main leaks and the habits that close them.

## How the bill works

RunPod [[gpu-billing|bills by the second]] at an hourly rate. A pod with an RTX 4090 at $0.89 an hour that runs for 10 minutes costs about 15 cents. Disks are billed separately:

- container disk: $0.10 per GB per month, only while the pod is running;
- volume disk: $0.10 per GB per month for a running pod and $0.20 for a stopped one;
- network volume: $0.09 per GB per month on the standard tier, always.

In December 2026 RunPod did not charge for traffic. It is different at the big clouds: at AWS, outbound traffic above the free allowance is billed separately.

:::analogy
Renting a GPU is a taxi with a meter. The meter ticks while the car waits for you at the door, while you look up the address on your phone and while you sit in traffic. The ride itself is often the smaller part of the bill.
:::

## Leak 1. Idle time

[[idle-cost|Idle time]] is time when the GPU is paid for but does nothing. It hides in downloading models, setting up nodes, coffee breaks and a browser tab you forgot about.

A typical 4-hour session: 40 minutes go on downloading models and setup, an hour on breaks. Generation runs for a little over two hours, while four are paid for.

What helps:

- prepare your work before starting the pod: workflow, prompts, list of models;
- keep models on a persistent disk so you don't download them every time;
- stop the pod for a long break.

## Leak 2. Forgotten pods

The most expensive mistake. A pod with an RTX 4090 left overnight is another 9 hours, that is, $8. If the work itself took 3 hours at $2.67, the idle time cost three times as much.

The habit is simple: when you finish, immediately [[stop-vs-terminate|Stop or Terminate]]. And once a week, open the list of pods and volumes in the console.

## Leak 3. Disks

A stopped pod is not free: its volume disk costs twice as much as that of a running one. 100 GB is about $20 a month. A dozen abandoned pods with models easily eat up more than the generation itself.

How to choose:

- coming back in a day or two: Stop, a volume disk is cheaper than downloading again;
- working regularly but with gaps of weeks: a [[network-volume|network volume]] at $0.09 per GB per month, and delete the pod;
- finished the project: download the results and delete everything.

## Leak 4. A poor choice of card

An expensive card for a light task and a cheap card for a heavy one hit your wallet just the same.

- An H100 at $2.89 an hour for [[sdxl|SDXL]] is most likely an overpayment: count the price per image, not per hour.
- An RTX 4090 for heavy video with block offloading may take twice as long as a 48 GB card and end up costing more.

The rule: compare the cost of the result (an image, a clip, a trained [[lora|LoRA]]) on two or three cards. Fifteen minutes on such a test pays for itself the very first evening.

## Leak 5. Slow downloads

While the pod downloads models, the GPU is being paid for. Turn on HF_XET_HIGH_PERFORMANCE, download only the files you need and don't download the same thing twice. Details are in the article "Fast model downloads to a server".

## When you don't need to rent at all

- **A couple of images in FLUX schnell:** cheaper through an [[inference-api|inference API]]. At fal in December 2026 it is $0.003 per megapixel. By the time a pod starts up and downloads the model, you will already have spent more.
- **A regular service for other people:** [[serverless|serverless]]. You pay only for processing requests.
- **Overnight batch generation:** Vast.ai has [[spot-instance|interruptible instances]], often 50% or more cheaper than on-demand. RunPod has none.

## Safety nets

- **Spending limit.** At RunPod the default is $80 an hour across all account resources. It protects you from accidentally launching a dozen expensive pods.
- **Low-balance notifications.** They help you not to miss the moment your money runs out.
- **Remember the zero balance.** When the money in your account runs out, RunPod stops your pods and deletes the ones without a network volume, along with their data. Auto-pay or timely top-ups save you from losing models and results.

## Common mistakes and myths

**"I stopped the pod, so I'm not paying anymore."** You pay for the disk, and twice as much as for a running one.

**"The cheapest card is the most economical."** A slow card works longer, and the price of the result can turn out higher.

**"Downloading models is free."** It is pod running time, and it is billed the same as generation.

**"I'll top up my balance when it runs out."** At a zero balance, pods without a network volume are deleted along with their data.

:::summary
1. You are charged for all the time a pod is running and for all disks, even stopped ones.
2. The main leaks: idle time, forgotten pods, abandoned disks, a poor choice of card and slow downloads.
3. When you finish, immediately Stop or Terminate; count the price of the result, not of the hour; use an API for small tasks.
:::

Current as of December 2026. Sources: Runpod — Pricing (https://www.runpod.io/pricing); Runpod — Pricing for Pods (https://docs.runpod.io/pods/pricing); Runpod — Manage Pods (https://docs.runpod.io/pods/manage-pods); Runpod — Network volumes (https://docs.runpod.io/storage/network-volumes); Vast.ai — Rental types (https://docs.vast.ai/instances/rental-types); fal — Pricing (https://fal.ai/pricing); AWS — EC2 On-Demand pricing (https://aws.amazon.com/ec2/pricing/on-demand/).
