---
id: cgi-pbr
category: cgi
title: "PBR: why materials look real"
summary: Which maps make up a physically based material, how to hook them up in Blender, and why a single color space mistake can ruin the whole render.
minutes: 7
level: 1
diagrams: [pbr-channels]
---

## Why it matters

The material decides whether a render looks like an expensive photograph or a computer toy. The shape can be perfect, but if plastic shines like it is wet and metal looks like dark gray paint, the viewer feels the fakeness at once. Almost all modern 3D software, game engines, texture libraries and AI material generators speak the same language: [[pbr|PBR]]. Once you understand it, you can hook up any downloaded or generated material, find an error quickly and explain to a client why their logo looks the way it does.

:::analogy
Imagine you are describing a paint to a craftsman over the phone. Everyone understands "nice shine" in their own way. But if you say "this exact color, metallic zero, roughness thirty percent", any craftsman in any city will produce the same result. PBR is exactly this kind of set of technical specs instead of words like "by eye".
:::

## What "physically based" means

Before PBR, materials were often tuned for one specific light: the artist painted a highlight right into the texture, and everything fell apart when the lighting changed. The PBR approach describes a surface with quantities that have a physical meaning, and the renderer itself works out how such a surface behaves under any light.

Behind this are a few simple rules. A surface cannot reflect more light than fell on it. Reflections get stronger when you look at a grazing angle: a table barely reflects from above and shines when you look along it. Metals and non-metals reflect differently. If a material obeys these rules, it looks believable in daylight, in the evening and in a studio.

## The maps a material is built from

A PBR material is a set of textures, each responsible for one property.

{{diagram:pbr-channels}}

- **[[albedo|Base color]]** is the surface's own color without shadows or highlights. If shadows are "painted" on it, the material will look dirty under any light.
- **[[metallic|Metallic]]** says whether it is metal or not. In reality almost everything is either a metal or a dielectric, so this map is usually black and white with no midtones. Colored metal is paint, which means a dielectric.
- **[[roughness|Roughness]]** is how blurred the reflections are, from a mirror to concrete. This is the map that most often separates a cheap render from an expensive one.
- **[[normal-map|Normal map]]** holds fine relief such as stitching on leather or the texture of plastic. It fools the light without changing the shape.
- **[[displacement|Height and displacement]]** is a height map that can actually shift the geometry, so the relief shows up on the silhouette.

There is also the [[ambient-occlusion|AO map]], shading in crevices. In a path-traced render it is not needed as part of the material, because this shading comes out on its own. It is used as a mask instead, for example to put dirt into recesses.

## How it connects in Blender

All the maps meet in one node, [[bsdf|Principled BSDF]]. It is a universal [[shader|shader]] that combines diffuse reflection, metal, specular highlights, transparency, subsurface scattering, clearcoat, sheen and emission. It is based on the OpenPBR Surface model, so its parameters match the familiar maps from other programs.

The order is simple. You add an Image Texture node for each map, connect base color to the Base Color input, roughness to Roughness and metallic to Metallic. The normal map goes through a Normal Map node into the Normal input. The height map goes through a Displacement node to the material output if you need real relief.

After that a few sliders do the work. For glossy plastic you lower roughness, for metal you set metallic to one, for glass you turn on transmission. The index of refraction, [[ior|IOR]], is 1.5 by default, which is a good approximation for glass.

## The main trap: Non-Color

Color images are stored in sRGB: their values are nonlinear, which suits the eye and the screen better. When loading them, Blender converts them to the linear space in which it calculates light. But roughness, metallic, normals and height are not color, they are numbers. If you apply the same conversion to them, they get distorted: the material becomes glossier or more matte than intended, and the relief starts to "swim".

That is why every texture except color and emission needs the [[non-color-data|Non-Color]] color space selected in the Image Texture node. It takes a second and saves hours of hunting for the cause of a strange material.

## Where to get materials

Ready-made PBR texture sets are available in libraries, and some of them are free. Scans of real surfaces are made with [[photogrammetry|photogrammetry]] and special rigs. Procedural materials are built from noise and pattern nodes and then, if needed, [[texture-baking|baked]] into ordinary maps for export. AI generators can make seamless materials from a photo or a prompt. It is worth checking their output under different lights, because the network often paints shadows straight into the color.

For product visualization the main source is the client's CMF specification: it lists the colors, materials and finishes. You set up base color, roughness and texture from it.

## Common mistakes and myths

**"To get 'a bit of metal', I set metallic to 0.5."** Almost no such material exists in nature, and it looks unconvincing. Intermediate values are only needed in transitions, for example where paint has worn down to bare metal.

**"Metal should be dark."** A dark base color makes metal look like plastic. Metals are usually light, and it is the surroundings that make them look darker. If metal has nothing to reflect, it looks black, so add an HDRI.

**"More specular means more shine."** Shine is determined first of all by roughness. Cranked-up specular with high roughness gives a milky haze, not gloss.

**"The more complex the material, the more realistic."** Realism more often comes from subtle roughness variations, such as fingerprints and slight unevenness, than from dozens of nodes.

:::summary
1. PBR describes a surface with physically meaningful maps (base color, metallic, roughness, normals and height), which is why the material looks believable under any light.
2. In Blender all the maps meet in Principled BSDF, and every map except color and emission is loaded as Non-Color.
3. Realism most often hides in roughness and the surroundings, not in the complexity of the shader.
:::

Sources: Blender Manual — Principled BSDF (https://docs.blender.org/manual/en/latest/render/shader_nodes/shader/principled.html); Blender Manual — Normal Map Node (https://docs.blender.org/manual/en/latest/render/shader_nodes/displacement/normal_map.html); Blender Manual — Color Spaces (https://docs.blender.org/manual/en/latest/render/color_management/color_spaces.html); Blender Manual — Displacement (https://docs.blender.org/manual/en/latest/render/materials/components/displacement.html); Wikipedia — Physically based rendering (https://en.wikipedia.org/wiki/Physically_based_rendering)
