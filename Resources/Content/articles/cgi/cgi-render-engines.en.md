---
id: cgi-render-engines
category: cgi
title: "Path tracing and rasterization: Cycles or EEVEE"
summary: Two ways to turn a 3D scene into an image, where noise comes from, how to beat it, and which Blender engine to pick for the job.
minutes: 8
level: 1
diagrams: [path-tracing-steps]
---

## Why it matters

Blender has two built-in engines, and beginners often choose between them at random: one is beautiful but slow, the other fast but "somehow not quite right". Behind this are two fundamentally different ways of calculating light. Once you understand the difference, it is easy to decide where to make a draft and where the final, why a render is noisy and what to do about it, without blindly raising samples or spending hours waiting.

:::analogy
Rasterization is like stencil printing: you quickly lay shapes onto the canvas, and shadows and reflections are painted in with tricks. Path tracing is like a long exposure in a photo studio: light behaves honestly, as in real life, but you have to wait for the picture to "develop".
:::

## Rasterization: fast and approximate

[[rasterization|Rasterization]] takes each triangle of the scene, works out which screen pixels it covers and fills them with a shader. Graphics cards are built for exactly this, so a frame takes a fraction of a second. Games, Blender's 3D viewport and the [[eevee|EEVEE]] engine run on rasterization.

The weak spot is everything that depends on the rest of the scene: reflections, bounced light, soft shadows. They have to be imitated with environment maps, screen-space effects and baked lighting. That is why glass, liquids and complex lighting come out approximate with rasterization.

## Path tracing: honest and noisy

[[path-tracing|Path tracing]] is a kind of [[ray-tracing|ray tracing]]. Rays are sent from the camera through each pixel and bounce off surfaces according to the material properties until they find a light source. Each path is random, so one is not enough: the render averages many paths.

{{diagram:path-tracing-steps}}

This is where the characteristic noise comes from. While there are few paths, neighboring pixels differ strongly and the image is grainy. The number of paths per pixel is called [[render-samples|samples]]. As they grow, the noise goes away, but ever more slowly: to reduce it noticeably, you have to increase the time many times over.

In return, path tracing produces by itself what rasterization has to fake: light bouncing between objects, that is, [[global-illumination|global illumination]], soft shadows from large light sources, correct glass and even [[caustics|caustics]], the light patterns made by glass and water.

## Cycles and EEVEE in Blender

[[cycles|Cycles]] is the built-in path tracing engine. It runs on the CPU and on graphics cards: in the settings you choose the backend, [[cuda|CUDA]] or OptiX for [[nvidia|NVIDIA]], HIP for AMD, oneAPI for Intel and [[metal|Metal]] for Apple. On a Mac with [[apple-silicon|Apple Silicon]], Cycles runs through Metal. You need Cycles for photorealistic packshots, glass, [[subsurface-scattering|subsurface scattering]] and texture baking.

EEVEE is a real-time engine that appeared in Blender 2.8 and was rewritten from scratch in version 4.2. It uses rasterization plus additional techniques for shadows, reflections and lighting. Materials are shared between the two engines: the same shader works in both. But light and shadows can look different when you switch.

A practical scheme for product work:

1. **Drafts and approvals** go in EEVEE: composition and lighting options in seconds.
2. **Animation, stylized graphics, motion work** are often EEVEE too.
3. **Final photorealistic frames** go in Cycles.
4. **Glass, caustics, skin, wax, food** are Cycles only.

## How to beat noise in Cycles

First turn on what is already built in, and only then raise the number of samples.

- **[[denoising|Denoiser]].** Cycles has two AI-based denoisers: OpenImageDenoise from Intel and OptiX from NVIDIA. They restore a clean image from a noisy one, using the colors and normals of the materials.
- **Adaptive sampling.** The Noise Threshold parameter stops calculating pixels that are already clean enough and saves time on simple areas.
- **Light bounces.** In the Light Paths settings you can limit their number, overall and separately for different types. A product scene on a cyclorama usually needs fewer than an interior.
- **The source of noise.** Find out what exactly is noisy: a small bright lamp, light through glass, caustics. Often it is enough to enlarge the light source or turn off caustics if they are not the main thing in the shot.

## Other engines you will meet

Besides the built-in ones, third-party renderers are popular in the industry. [[octane|Octane]] from OTOY is an unbiased GPU renderer loved by motion designers. [[redshift|Redshift]] belongs to Maxon and is valued for its speed on large volumes of animation. [[v-ray|V-Ray]] from Chaos has long been the standard for architectural and interior visualization. [[arnold|Arnold]] from Autodesk ships with Maya and 3ds Max and is widely used in film. And [[unreal-engine|Unreal Engine]] lets you make visualization and interactive configurators in real time.

For heavy final batches it is handy not to wait on a laptop, but to [[render-farm|send the frames to a render farm]] or rent a pod with a graphics card.

## Common mistakes and myths

**"EEVEE is a simplified Cycles."** It is a different approach to calculating light. For animation and stylized graphics it is often the best choice, not a compromise.

**"It is noisy, so there are too few samples."** Noise often comes from a specific element of the scene: a small light source, glass, caustics. Sometimes it is more correct to change the scene than to multiply the render time.

**"The denoiser will fix everything."** With too few samples it blurs fine details, such as lettering on a label or the texture of fabric. Check the result at one hundred percent zoom.

**"Ray tracing is only for powerful NVIDIA graphics cards."** Cycles runs on the CPU and on AMD, Intel and Apple graphics cards too, just at different speeds.

:::summary
1. Rasterization projects triangles onto the screen and works in real time, while path tracing honestly calculates light with random paths and therefore is noisy.
2. In Blender, EEVEE suits drafts, animation and stylization, and Cycles suits photorealistic final frames, glass and subsurface scattering.
3. Fight noise in order: denoiser, adaptive sampling, bounces and finding the source of noise, and only then samples.
:::

Sources: Blender Manual — Cycles (https://docs.blender.org/manual/en/latest/render/cycles/index.html); Blender Manual — GPU Rendering (https://docs.blender.org/manual/en/latest/render/cycles/gpu_rendering.html); Blender Manual — Sampling (https://docs.blender.org/manual/en/latest/render/cycles/render_settings/sampling.html); Blender Manual — Light Paths (https://docs.blender.org/manual/en/latest/render/cycles/render_settings/light_paths.html); Blender Manual — EEVEE (https://docs.blender.org/manual/en/latest/render/eevee/index.html); Wikipedia — Path tracing (https://en.wikipedia.org/wiki/Path_tracing)
