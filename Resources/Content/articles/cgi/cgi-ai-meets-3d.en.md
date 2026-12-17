---
id: cgi-ai-meets-3d
category: cgi
title: "Where AI meets 3D"
summary: Model generation from text and images, AI textures, Gaussian splats, depth maps and neural networks inside the renderer: what already works in production and what is still only a draft.
minutes: 8
level: 2
diagrams: []
---

## Why it matters

Every week brings news along the lines of "a neural network makes a 3D model in a minute". Some of it really changes a visualizer's work, and some is so far only good for demos. If you understand where AI is stronger than classic 3D and where it is weaker, you can size up orders honestly, speed up routine work and avoid promising the client what the tools cannot yet do. And the combination of 3D and generation is one of the strongest skill pairings on the market.

:::analogy
AI in 3D right now is like a very fast apprentice. In minutes it sculpts a rough draft, paints props and suggests a background. But the main object in the shot, the exact dimensions and the client's logo are still finished by the master.
:::

## Models from text and images

The most visible direction is mesh generation. [[image-to-3d|Image-to-3D]] builds a model from one or several images, and [[text-to-3d|text-to-3D]] from a description. Often the second works through the first: an image is generated from the prompt first, then the shape is reconstructed from it.

The tools here split into open ones and services. Among the open ones is [[trellis|TRELLIS]] from Microsoft: the 4-billion-parameter TRELLIS.2 model came out in December 2025 under the MIT license. The Hunyuan3D family from [[tencent-hunyuan|Tencent]], in version 2.0, generates models from text or an image in two stages: first an untextured shape, then texture maps. Both models can be run in [[comfyui|ComfyUI]]. Among the services is [[meshy|Meshy]], whose current version as of December 2026 is Meshy 7.5, plus the Meshy T3 preview with quad topology, and [[rodin|Hyper3D Rodin]] with the Gen-2.5 generation, an [[api|API]] and [[mcp|MCP]] connectivity.

What comes out. Usually it is a dense triangle mesh, imprecise small details, lighting baked into the texture and a chaotic UV layout. For background props, concepts and game prototypes that is often enough. For the main product in the shot, the model has to be cleaned up: [[retopology|retopology]], a new [[uv-unwrapping|UV unwrap]], baking of details and replacing the materials. Sometimes generation is used only as a shape reference.

## Textures and materials

[[ai-texturing|AI texturing]] paints a finished model from a prompt or an image: the generator draws the object from several angles and assembles a texture from that. A separate direction is seamless PBR materials from a photo or a description.

The main thing to check is lighting in the color. A neural network often paints shadows and highlights straight into the texture, and for PBR that is an error: under different light the material will look fake. Another typical problem is seams where the views meet and empty spots where the generator "didn't look".

## Scenes from the real world

There are three ways to bring a real object or place into 3D.

- **[[photogrammetry|Photogrammetry]]** is the classic: a textured polygon model is built from many photos. The geometry is accurate, but shiny, transparent and uniformly colored surfaces are hard for it.
- **[[nerf|NeRF]]**: since 2020 a neural network learns to reproduce a scene from photos and shows it from new angles. The scene is stored in the network's weights, so it is hard to edit.
- **[[gaussian-splatting|Gaussian splats]]** are a 2023 method from Inria. The scene is described by millions of semi-transparent ellipsoids which, according to the authors, render in real time, from 100 frames per second at 1080p. It looks photorealistic, but it is not a mesh: for animation and the classic pipeline you need conversion.

For product visualization, splats are interesting as a background or environment captured on a phone, not as a replacement for modeling a branded product.

## The depth map: a bridge between 3D and generation

The most practical link for a visualizer is the [[depth-map|depth map]]. You build a simple placeholder scene in Blender, render a depth pass and feed it into [[controlnet|ControlNet]] in ComfyUI. The generation follows the placement and volumes of the objects, while style and details are set by the prompt. This way you control the composition through 3D and get atmosphere variants in minutes.

The opposite direction works too: depth estimation models, such as Depth Anything V2, build a depth map from an ordinary photograph. It is used for compositing, rough relief and [[relighting|relighting]].

## AI inside the familiar renderer

Neural networks have long worked where you don't notice them. The [[denoising|denoisers]] in Cycles, OpenImageDenoise from Intel and OptiX from [[nvidia|NVIDIA]], are AI models that restore a clean image from a noisy one and save hours of rendering. [[upscaling|Upscaling]] enlarges finished frames while adding detail. Background removal, generative fill and relighting speed up retouching and compositing.

The most common hybrid in product work looks like this: the product is rendered in 3D for accurate shape, logo and color, while the background and surroundings are generated, after which the light is matched with relighting and retouching.

## Common mistakes and myths

**"AI already makes production-ready 3D models."** For backgrounds and concepts, often yes. For the main product you need accurate topology, UV layout and materials, and a generated model is almost always reworked.

**"Gaussian splats will replace polygons."** Splats show real scenes superbly, but they are harder to edit, relight and animate. For now they complement meshes rather than replace them.

**"Since there is image generation, 3D isn't needed anymore."** Generation holds exact shape, dimensions and logo poorly from frame to frame. 3D gives controllability, which is why the best results come from combining them.

**"A generated texture is a PBR material."** Often it is only color with baked-in shadows. Separate roughness and metallic maps and a clean base color have to be checked or made yourself.

:::summary
1. 3D generation from text and images already saves time on props and concepts, but the main product is usually finished with retopology, UV unwrapping and materials.
2. Photogrammetry, NeRF and Gaussian splats bring the real world into 3D in different ways: accurate geometry, a neural network, or fast photorealistic primitives.
3. AI and 3D work best together: a depth map and ControlNet, denoisers in the renderer, a 3D product on a generated background.
:::

Current as of December 2026. Sources: Microsoft TRELLIS.2 (https://huggingface.co/microsoft/TRELLIS.2-4B); ComfyUI Docs — Hunyuan3D 2.0 (https://docs.comfy.org/tutorials/3d/hunyuan3D-2); Tencent Hunyuan3D-2 (https://github.com/Tencent-Hunyuan/Hunyuan3D-2); Meshy — Meshy 7.5 (https://www.meshy.ai/blog/meshy-7-5-launch); Hyper3D Rodin (https://hyper3d.ai/); Inria — 3D Gaussian Splatting (https://repo-sam.inria.fr/fungraph/3d-gaussian-splatting/); NeRF (https://www.matthewtancik.com/nerf); Depth Anything V2 (https://github.com/DepthAnything/Depth-Anything-V2); Blender Manual — Sampling (https://docs.blender.org/manual/en/latest/render/cycles/render_settings/sampling.html)
