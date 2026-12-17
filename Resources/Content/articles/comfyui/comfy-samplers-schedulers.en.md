---
id: comfy-samplers-schedulers
category: comfyui
title: Samplers and schedulers without the magic
summary: What the two drop-down lists in KSampler really choose, which options are worth knowing, and why the settings from a template are usually enough.
minutes: 7
level: 2
diagrams: [comfy-sampling-steps]
---

## Why you need to know this

[[ksampler|KSampler]] has two long lists: `sampler_name` and `scheduler`. There are dozens of options, and forums are full of arguments about which one is best. In practice, the difference between them is usually smaller than the difference between two seeds. But some combinations really matter. Distilled models break with the "wrong" sampler, and video and flow models need their own settings. The goal of this article is to understand what these lists choose, and to know the five or six options that are enough almost every time.

## The idea: a route and a way of moving

Generation is a path from pure noise to a picture. The noise level at each step is called [[sigma|sigma]]. It is large at the start and equals zero at the end.

- The [[scheduler|scheduler]] decides **where to make stops**: what the noise level will be after each step. For example, it can move evenly, or it can make more small steps at the end, where details are worked out.
- The [[sampler|sampler]] decides **how to go from one stop to the next**: which numerical method to use to make the next step from the model's prediction.

:::analogy
Walking down a mountain. The scheduler puts flags on the slope, so it decides where to stop. The sampler is the walking technique between the flags: careful short steps, or wide steps that take the previous section into account.
:::

{{diagram:comfy-sampling-steps}}

The [[steps|number of steps]] is how many stops there will be on the route. Early steps decide the composition, and late steps decide the details. So a scheduler that spends more steps at the end gives a more detailed texture, and one that spends them at the start gives a more confident composition.

## Samplers worth knowing

- [[euler|euler]] is the simplest method: one model call per step and a predictable result. It is used in the official SDXL, Flux and [[wan|Wan]] templates. It is a good starting point.
- [[ancestral|Ancestral]] samplers (`euler_ancestral` and others with `_a`) add fresh noise at every step. The picture does not "converge": with a different number of steps you get a different result. But you get more variety. The SDXL Turbo template uses `euler_ancestral` with one step.
- [[dpmpp-2m|dpmpp_2m]] takes the previous step into account, so it usually reaches the same quality in fewer steps. The `dpmpp_2m_sde` variant adds noise, like ancestral samplers.
- [[uni-pc|uni_pc]] is a "prediction + correction" method, made for fast generation in few steps.
- [[lcm|lcm]] is needed for models and LoRAs distilled with the LCM method. With a normal model it gives a bad result.
- `res_multistep` is used in the official Z-Image Turbo template.

## Schedulers worth knowing

- [[simple-normal|simple / normal / sgm_uniform]] are even schedules. The Flux, Wan, [[qwen-image|Qwen-Image]] and Z-Image templates use `simple`, and the SDXL template uses `normal`.
- [[karras|karras]] makes more small steps at low noise, that is, on details. It is popular with SD 1.5 and SDXL, especially together with `dpmpp_2m`.
- [[beta-scheduler|beta]] spends more steps both at the start and at the end of the path.
- `exponential`, `ddim_uniform`, `kl_optimal` and others are niche options for experiments.

For flow models (Flux, Wan, Qwen-Image), the route is also affected by a noise shift, which is set by the [[model-sampling|ModelSampling]] node. The Wan 2.2 template uses `shift` 5, and the Qwen-Image template uses 3.1. This is not a scheduler, but it works in a similar way: it moves more steps to the high-noise area, where composition and motion are built.

## Where you will meet this

- **Official templates.** They are the best source of settings for a new model: the template authors have already chosen a working combination.
- **Model pages on Civitai.** Authors often write the recommended sampler, scheduler and number of steps. This is especially important for distilled models.
- **[[step-distillation|Step distillation]].** Turbo, Lightning and LCM models and LoRAs are made for 1–8 steps. The Qwen-Image template with a Lightning LoRA uses 8 steps, and the Wan 2.2 template with a Lightx2v LoRA uses 4 steps. More steps do not help them, and sometimes they hurt.
- **Advanced graphs.** In [[ksampler-advanced|KSampler (Advanced)]] you can run only part of the steps. This is how the two-stage Wan 2.2 works. In [[sampler-custom-advanced|SamplerCustomAdvanced]], the sampler, the schedule and the noise are separate nodes.

:::tip
The order of work with a new model: take the settings from the template, get a good result, and only then change the sampler. Change one parameter at a time with a fixed seed. Otherwise you will not know what worked.
:::

## Myths and mistakes

- **"There is a best sampler."** No. The difference between good samplers is smaller than the effect of the prompt, the model and the seed.
- **"Karras is always better."** This is not a universal rule. For flow models the official templates use `simple`, so start with it.
- **"Ancestral is a broken sampler."** It just does not converge to one picture. If you need to repeat a result, fix both the seed and the number of steps.
- **"More steps will fix a bad picture."** After 25–30 steps, normal models almost stop changing, and for distilled models extra steps do harm.

:::summary
1. The scheduler chooses the noise levels for the steps, and the sampler chooses the method of moving between them.
2. It is enough to know euler, ancestral, dpmpp_2m, lcm and the schedulers simple, normal and karras.
3. For each model, start with the settings of the official template. Distilled models need their own sampler and a small number of steps.
:::

Current as of December 2026. Sources: ComfyUI source code (https://github.com/Comfy-Org/ComfyUI) and official templates (https://github.com/Comfy-Org/workflow_templates).
