---
id: cgi-color-management
category: cgi
title: "AgX, Filmic, ACES: how Blender shows color"
summary: Why a render looks different under different settings, what the linear workflow and the view transform are, and which one to choose for a catalog, an atmospheric scene or film.
minutes: 8
level: 2
diagrams: []
---

## Why it matters

You set up a material exactly to the brand book, and in the render the red bottle looks muted. Or the white background comes out gray, and a bright window is a flat white blob. Most often the cause is not the material or the light, but how Blender turns the calculated light into the picture on the screen. This is called [[color-management|color management]], and one setting in it changes the look of the whole render more than hours of work on lighting.

:::analogy
A scene in Blender is like a negative that records far more light than paper can show. The view transform is the choice of photo paper and developing: the same negative can be printed contrasty and rich, soft and filmic, or neutral and accurate.
:::

## The linear workflow: where light is calculated

Color in 3D goes through several conversions. Textures are usually stored in sRGB, which is more convenient for the eye and the screen. But Blender calculates light in the linear scene space, which is closer to nature: in it, doubling the light really gives twice the brightness, and the calculations are physically accurate. Blender works in linear space for materials, lighting and compositing.

That is why color textures are converted from sRGB to linear space on load. Data maps (roughness, normals, height) must not be converted: for them you choose [[non-color-data|Non-Color]]. Every image must have the right [[color-space|color space]], otherwise the error shows up before you even get to the view.

## The problem: there are more brightness values than the screen can show

In a linear scene the sun can be thousands of times brighter than a shadow. A monitor shows a much narrower range. If you simply clip everything brighter than white, highlights become flat blobs and saturated bright colors turn garish. The smooth compression of this range is called [[tone-mapping|tone mapping]], and in Blender it is done by the [[view-transform|view transform]], View Transform in the Color Management settings.

## The kinds of view transform

- **AgX** is the default. It replaced Filmic in Blender 4.0, gives about 16.5 stops of dynamic range and desaturates heavily overexposed colors, as film does. Good for photorealism and scenes with bright sources.
- **Filmic** is the predecessor of AgX and is now deprecated. You will meet it in old files and tutorials.
- **Standard** applies no extra transform, only the conversion for the display. It is richer but clips highlights harshly. Suitable for non-photorealistic graphics and for video where the look is already set.
- **Khronos PBR Neutral** is made for accurate reproduction of material colors: so that the color in the render matches the base color as closely as possible. It is designed for product shooting, where the scene is well exposed and the bright values are mostly small highlights.
- **[[aces|ACES]] 1.3 and ACES 2.0** are film and television standards. ACES 2.0 gives a more neutral look: a less aggressive tone curve, less midtone contrast and a soft roll-off into highlights.
- **False Color** is not for finals but for checking: a brightness heat map that shows where the image falls into shadow or blows out.

There are two more settings alongside. Look adds an artistic look based on measured film characteristics. [[exposure|Exposure]] changes overall brightness in stops before the view transform: plus one stop is twice as bright.

## What ACES is and when you need it

ACES is a color encoding system created by the Academy of Motion Picture Arts and Sciences. Its job is to bring footage from different cameras, 3D and graphics into one color space and process it the same way. ACES 1.0 came out in December 2014, and ACES 2.0 on April 4, 2025.

For computer graphics the important working space is ACEScg, slightly wider than Rec.2020. If a studio writes "ACEScg, EXR" in the brief, it means: work in this space and deliver linear files with no view transform applied, so the colorist can combine them with the shot footage. For advertising, social media and catalogs a full ACES pipeline is usually not needed: Blender's built-in views are enough.

## Why the file format matters

[[png|PNG]] and JPEG save the already transformed picture, what you see on the screen. [[exr|OpenEXR]] stores data in linear scene space with high precision, so it suits compositing, color grading and changing the view transform after the render. If serious finishing or client revisions lie ahead, save EXR and make the final PNG and JPEG from it.

## How to choose in practice

1. **Catalog and marketplace, where the color must match the sample**: try Khronos PBR Neutral and compare with the reference under neutral light.
2. **An atmospheric scene with bright windows, sun, lamps**: AgX.
3. **Stylized graphics, icons, motion design**: Standard.
4. **Film and a studio pipeline**: whatever the brief requires, most often ACES.
5. **Not sure about exposure**: turn on False Color and check for lost detail.

## Common mistakes and myths

**"The material is wrong, since the color doesn't match."** Check the view transform first. AgX can mute saturated colors, and then the same material in Khronos PBR Neutral will match the sample.

**"Standard is the most honest option."** It does not compress brightness, so in scenes with bright sources it honestly clips the highlights. For photorealism that is usually worse than AgX.

**"ACES is always better."** ACES is a standard for a shared film pipeline, not a magic filter. Without need, it complicates work with textures and files.

**"I'll save to PNG and fix the color later."** In a PNG the highlights are already clipped, and heavy correction produces banding. For finishing you need EXR.

:::summary
1. Blender calculates light in linear scene space and converts color textures into it from sRGB; data maps are loaded as Non-Color.
2. The view transform compresses a huge brightness range for the screen: AgX by default for photorealism, Khronos PBR Neutral for accurate product color, Standard for graphics, ACES for film.
3. For finishing and revisions save linear EXR, and check exposure with False Color.
:::

Current as of December 2026. Sources: Blender Manual — Color Spaces (https://docs.blender.org/manual/en/latest/render/color_management/color_spaces.html); Blender Manual — Displays and Views (https://docs.blender.org/manual/en/latest/render/color_management/displays_views.html); Blender 4.0 Release Notes — Color Management (https://developer.blender.org/docs/release_notes/4.0/color_management/); Wikipedia — Academy Color Encoding System (https://en.wikipedia.org/wiki/Academy_Color_Encoding_System); Wikipedia — Tone mapping (https://en.wikipedia.org/wiki/Tone_mapping)
