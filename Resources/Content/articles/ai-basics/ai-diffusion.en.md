---
id: ai-diffusion
category: ai-basics
title: How diffusion turns noise into a picture
summary: What actually happens inside KSampler: the forward and reverse process, latent space, flow matching, and why video is so much heavier than images.
minutes: 9
level: 1
diagrams: [diffusion-forward-reverse, latent-pipeline]
---

## Why you need to know this

In [[comfyui|ComfyUI]] you turn steps, CFG, denoise, sampler, scheduler and shift every day. They are not a random set of knobs: each one controls a specific part of the diffusion process. Once you understand what happens inside, it becomes clear why 4 steps are enough for a Lightning model but too few for a regular one, why denoise 0.3 barely changes the picture, and why an 81-frame video takes many times longer to generate than an image.

## The idea: learn to remove noise

Diffusion rests on a simple observation. It is easy to ruin a picture with noise and hard to restore it. So you can teach a neural network to do the restoring, little by little, step by step.

{{diagram:diffusion-forward-reverse}}

The process has two halves, the [[forward-reverse-process|forward and reverse process]].

- **Forward process**: a little Gaussian [[noise|noise]] is added to the picture many times over, until only pure noise remains. This is just a formula, and nothing has to be learned. In the 2020 DDPM paper there were 1000 such steps.
- **Reverse process**: at each step the neural network learns to guess what needs to be removed to make the picture slightly cleaner. Generation is the whole reverse process: from pure noise to a finished picture.

:::analogy
Think of a drop of ink in a glass of water. It dissolves on its own, and that is the forward process. Gathering it back into a drop is a hard task, and that is exactly what the model is taught to do. Only instead of ink you have a picture, and instead of water you have noise.
:::

## How the model learns

Training is clever and cheap. You take a picture, choose a random noise level, add that noise in one go (the forward process has a formula for any level), and ask the model to guess what was added. The error of that guess is the loss. Millions of pictures, millions of random noise levels, and the model can denoise at any stage.

What exactly the model guesses (the noise, a mix of noise and picture, or the velocity of movement toward the picture) depends on the architecture. This is called the [[noise-prediction|prediction type]], and the correct sampling settings depend on it.

## Latent: it all happens in compressed form

Denoising raw pixels is very expensive. That is why almost all modern models use [[latent-diffusion|latent diffusion]]: a [[vae|VAE]] compresses the picture 8 times along each side, and the whole generation runs in this small [[latent|latent]].

{{diagram:latent-pipeline}}

You can see this right in a ComfyUI workflow: Empty Latent Image creates a latent of the size you need, KSampler denoises it, and VAE Decode turns the result into pixels. The prompt goes through a [[text-encoder|text encoder]] and becomes the condition, or [[conditioning|conditioning]], which the model looks at on every step.

For [[flux|FLUX]] and a 1024×1024 picture, the latent is 128×128 cells with 16 channels each. That is 12 times fewer numbers than in the picture itself.

## What the KSampler knobs do

- **Steps**: how many steps of the reverse process to take. Usually 20–30: [[sampler|samplers]] can take big steps, so you do not need a thousand.
- **Scheduler**: how to distribute the noise levels across the steps, with more steps at strong noise or at weak noise.
- **Sampler**: the method used to take each step. Euler, DPM++ and the others are numerical ways of walking the same path.
- **CFG**: how hard to pull the result toward the prompt, by comparing the prediction with and without the prompt.
- **Denoise**: how much of the path to walk. At 1.0 you start from pure noise; at 0.5 your picture is first partially noised, and the model walks only the second half of the path.

The order in which details appear also follows from the process. First, at strong noise, the composition forms. Then the shapes. Fine details come only in the last steps.

## Flow matching: a straight road

Newer models (SD3, FLUX, [[wan|Wan]]) are trained with [[flow-matching|flow matching]]. In them the path from noise to picture is almost straight: a noised point is simply a mix of picture and noise, and the model learns to predict the direction of movement. A straight path can be covered in fewer steps and scales better.

This is where the shift parameter in the ModelSampling nodes comes from. It moves the noise levels where the model spends more steps. At high resolution you need more steps at strong noise so that the composition has time to form.

[[step-distillation|Step distillation]] straightens the path even more. This is how Turbo and Lightning versions come about, which need only 4–8 steps.

## Inside is a transformer

Diffusion models used to have a [[unet|U-Net]], a convolutional network, at their center. In SD3, FLUX and Wan it is a [[dit|DiT]], a transformer. The latent is cut into [[patch|patches]], and each patch becomes a token. In FLUX one token covers 16×16 pixels of the picture, so 1024×1024 is 4096 tokens.

## Video: the same diffusion, just more of it

[[video-diffusion|Video diffusion]] works the same way, but the latent is three-dimensional: Wan-VAE compresses time by 4 and the sides of the frame by 8. That is where frame counts of the form 4n + 1 come from: 81 frames become 21 latent frames. Attention links all the frames to one another, and for 81 frames at 1280×720 that is about 75,600 tokens at every step, compared with 4096 for an image. That is why video demands so much memory and time.

## Common mistakes and myths

**"More steps is always better."** Past a certain number of steps, quality almost stops improving while time grows linearly. With distilled models, extra steps even spoil the result.

**"The model stitches together pieces of other people's pictures."** It starts from noise and builds a new image step by step from the patterns it has learned.

**"The seed determines the picture."** The seed determines the starting noise. The result depends on it together with the prompt, the model and all the settings.

**"The VAE is a minor detail."** Whatever the VAE lost during compression, the model cannot bring back. Small text and small faces often suffer precisely because of it.

:::summary
1. Diffusion learns to reverse the noising: generation is many steps of denoising from pure noise.
2. Everything happens in the VAE's compressed latent, and the prompt serves as the condition at every step.
3. Flow matching and distillation straighten the path, which is why newer models need fewer steps.
:::

Sources: Denoising Diffusion Probabilistic Models (https://arxiv.org/abs/2006.11239); High-Resolution Image Synthesis with Latent Diffusion Models (https://arxiv.org/abs/2112.10752); Flow Matching for Generative Modeling (https://arxiv.org/abs/2210.02747); Scaling Rectified Flow Transformers for High-Resolution Image Synthesis (https://arxiv.org/abs/2403.03206); Wan: Open and Advanced Large-Scale Video Generative Models (https://arxiv.org/abs/2503.20314).
