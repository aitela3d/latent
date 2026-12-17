---
id: cgi-product-viz
category: cgi
title: "Product visualization: the language of orders"
summary: Which shots visualizers are commissioned for, how a typical scene with lighting and a cyclorama is built, and how to deliver work so that revisions stay cheap.
minutes: 8
level: 1
diagrams: [three-point-lighting-setup]
---

## Why it matters

Clients write briefly: "need packshots on white, a couple of hero shots and a spin for the website, CMF attached". Behind each word is a specific type of work with its own requirements, deadlines and price. If you understand this language, you size up an order faster, ask the right questions before you start and avoid endless revisions caused by you and the client picturing different images.

:::analogy
Product visualization is like a photo studio where the product never gets dusty or scratched, changes color with a click and can hang in the air. But, as in a real studio, everything is decided by light, background and the ability to agree with the client on what exactly you are shooting.
:::

## What product visualization is

[[product-viz|Product visualization]] is images and animations of a product made from a 3D model instead of a photo shoot. It is chosen when the product does not physically exist yet, when many colors and configurations are needed, or when shooting is hard: glass, chrome, tiny details, impossible angles. The model is made once, and dozens of frames, animations and interactive viewers are produced from it.

## Types of shots that get ordered

- **[[packshot|Packshot]]** is the product on a clean background for a catalog, a marketplace or the final frame of an ad. What matters is accurate shape, a legible label and brand colors.
- **[[hero-shot|Hero shot]]** is the main showpiece frame of a campaign: dramatic light, splashes, smoke, an unusual angle. It sells emotion, not information.
- **Lifestyle** is the product in an interior or setting, so the buyer can imagine it in their own life.
- **Spin animation** is the product slowly rotating in place to show it from all sides.
- **[[mockup|Mockup]]** shows how a label or packaging design will sit on the product, while it is still in development.
- **[[product-configurator|Configurator]]** is an interactive choice of color and configuration on a website, often in real time.

## The scene most jobs start with

A typical studio scene in 3D has three parts: background, light and camera.

The background is a [[cyclorama|cyclorama]], a plane that curves smoothly from floor to wall. Behind the object there is no corner and no horizon, and it seems to hang in endless space while the shadow falls softly on the floor.

Light is most often built with the [[three-point-lighting|three-point setup]].

{{diagram:three-point-lighting-setup}}

The key light defines the shape, the fill light softens the shadows, and the back light draws a bright rim and separates the object from the background. The sources are usually [[area-light|area lights]], similar to studio softboxes: the larger the source, the softer the shadows and the wider the highlights. Instead of the fill light, or together with it, you use a studio [[hdri|HDRI]], which gives reflections on gloss and metal.

In a product shot, highlights matter more than how well lit the flat surfaces are. A long vertical highlight on a bottle emphasizes its shape, while an accidental reflection of a lamp on the label spoils it. So move the lights while looking at the reflections in the object through the camera.

The final touch is [[depth-of-field|depth of field]]. A light blur of the background separates the product, but too much makes it look like a miniature, so check the real scale of the scene first.

## From brief to delivery

1. **[[brief|Brief]] and materials.** CAD files or photos, dimensions, references, where the shots will be used.
2. **[[cmf|CMF]].** A specification of colors, materials and finishes, or physical samples. Without it, "that's not the right color" revisions are almost guaranteed.
3. **Model.** Check the shape and proportions with the client on a simple gray render.
4. **Materials and light.** Rough options early, while changes are cheap. If the project has an [[art-direction|art director]], agree on the mood from references.
5. **Final render and finishing.** [[compositing|Compositing]] and [[retouch|retouching]].
6. **Delivery.** Formats, sizes and background agreed in advance in the [[deliverables|list of deliverables]].

## How to keep revisions cheap

Most client revisions are "slightly brighter highlight", "a different shade for the cap", "put it on a different background". They can be done in minutes if you prepare at render time.

- **[[render-passes|Render passes]] in a multilayer EXR**: reflections, light and emission separately; you boost the layer you need without re-rendering.
- **[[cryptomatte|Cryptomatte]]** gives masks of all objects and materials; you can pick the cap with an eyedropper and recolor it.
- **[[shadow-catcher|Shadow catcher]]** is an invisible plane that keeps only the shadows. A product with its shadow on a transparent background is easy to put on any background, including one generated by AI.
- **Scene templates**: a ready cyclorama with lights and configured passes saves hours on every new order.

Agree on the number of [[revision-round|revision rounds]] in the contract in advance; this protects you from endless changes.

## Common mistakes and myths

**"A white background is just a white cyclorama."** Without enough exposure and light on the background, it comes out light gray. Check pixel values, not the impression on the screen.

**"The color will match by itself if I enter the code from the brand book."** The look of a color is affected by light, roughness and the view transform. For accuracy, compare with a sample under neutral light.

**"AI will replace product visualization."** Generation handles backgrounds, atmosphere and concepts well, but shape, logo and brand colors demand the precision of 3D. A common hybrid is a 3D product on an AI background.

**"The more detail in the model, the better."** The client sees the frame, not the mesh. Add detail to what appears large in the shot.

:::summary
1. Product visualization speaks the language of shot types: packshot, hero shot, lifestyle, spin, mockup and configurator, each with its own requirements.
2. Most scenes start with a cyclorama and three-point lighting on area lights, and in the shot the highlights on the product matter most.
3. Passes, Cryptomatte, a shadow catcher and revision rounds agreed in advance make client changes fast and predictable.
:::

Sources: Wikipedia — Packshot (https://en.wikipedia.org/wiki/Packshot); Wikipedia — Infinity cove (https://en.wikipedia.org/wiki/Infinity_cove); Wikipedia — Three-point lighting (https://en.wikipedia.org/wiki/Three-point_lighting); Wikipedia — CMF design (https://en.wikipedia.org/wiki/CMF_design); Blender Manual — Light Objects (https://docs.blender.org/manual/en/latest/render/lights/light_object.html); Blender Manual — Render Passes (https://docs.blender.org/manual/en/latest/render/layers/passes.html); Blender Manual — Object Visibility and Shadow Catcher (https://docs.blender.org/manual/en/latest/render/cycles/object_settings/object_data.html)
