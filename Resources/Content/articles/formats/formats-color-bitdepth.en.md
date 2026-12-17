---
id: formats-color-bitdepth
category: formats
title: Bit depth and color spaces
summary: Why bands appear in the sky of a generation, how 8 bits differ from 10 and 16, what sRGB, Display P3 and linear color in 3D are, and how not to ruin colors when moving images and video between iPhone, ComfyUI, Blender and the web.
minutes: 9
level: 2
diagrams: []
---

## Why you need to know this

Two similar troubles come up all the time when working with images. The first is banding in smooth gradients after color-correcting a generation. The second is colors that look rich on a laptop and dull in a browser or at the client's end. Bit depth is behind the first, and the color space behind the second.

Both topics seem technical, but in practice they come down to a few rules. Everyone who generates, retouches or renders should know them.

:::analogy
Bit depth is how many steps there are on a staircase from dark to light. The color space is how tall the staircase itself is and where it stands. You can divide a short staircase into a thousand tiny steps, or a long one into a hundred big ones. And if you don't know which wall the staircase leans against, it is easy to climb to the wrong place.
:::

## Bit depth: how many steps

[[bit-depth|Bit depth]] is how many bits are stored per color value. 8 bits per channel give 256 shades each of red, green and blue, about 16.7 million colors in total. For a finished image that is usually enough.

Problems start on smooth transitions (sky, fog, a dark background) and with heavy editing. The 256 steps get stretched, and visible bands appear between them. This is called banding.

- **8 bits** — JPEG, ordinary PNG, almost all generator output, H.264.
- **10 bits** — about a billion colors: the MacBook Pro screen, HDR video, H.265, AVIF, HEIC.
- **16 bits** — PNG and TIFF for processing, depth maps.
- **16 and 32 bits floating point** — [[exr|EXR]] and 3D rendering: values brighter than white fit in them.

## How to fight banding

1. Don't push the color of an 8-bit generation too hard. If you need serious correction, convert the image to 16 bits before editing.
2. Add light grain or noise. This is dithering: it masks the steps, and the eye sees a smooth transition.
3. For depth maps in [[controlnet|ControlNet]] and 3D, use 16-bit PNG or EXR: 8 bits give only 256 distance levels, and terraces show on smooth surfaces.
4. For video with smooth gradients, choose a 10-bit codec: H.265 or ProRes.

## Color space: which colors exist at all

The number 255 in the red channel means nothing by itself. The [[color-space|color space]] defines which actual red stands behind it and how brightness is distributed between dark and light.

**sRGB** is the internet standard since 1996. Almost all images on the web, and therefore the training data of generative models, are in sRGB. Save everything that goes to the web, to social media and to a client in sRGB.

**Display P3** is a wider gamut: more saturated reds and greens. Mac and iPhone screens display it, and the iPhone camera shoots in it.

To let programs know which space a file is in, an ICC profile is embedded in it. If the profile is lost, a P3 image will be displayed as sRGB, and the colors will fade. Hence the common situation: a photo is rich on a laptop and dull after uploading to a service.

## Linear color and 3D

In ordinary images, brightness is encoded with a gamma curve: more levels are given to dark tones, since the eye is more sensitive to them. In a 3D render and in EXR the data is linear: the numbers are proportional to physical light, and lighting adds up correctly.

From this follows a rule that beginners in Blender stumble on: a color texture needs the sRGB mode, while roughness, metalness and normal maps need Non-Color. Mix them up and the material looks wrong. And an EXR render looks dark or washed out in an ordinary viewer not because of an error, but because it hasn't yet been converted from its linear form to a display form.

## HDR: when brighter than white

[[hdr-video|HDR video]] stores a much larger brightness range and requires 10 bits. The standards are HDR10, Dolby Vision and HLG. iPhone shoots video in Dolby Vision HDR by default, and on the bright MacBook Pro screen it looks spectacular.

The problem starts when you mix. Video models usually output SDR in 8 bits. Put an iPhone clip next to it and it will blind with brightness. There are two solutions: turn HDR off when shooting in the camera settings, or convert the whole project to a single mode during editing.

## Practical rules

1. Generations and everything for the web: sRGB, 8 bits; for serious editing, 16 bits.
2. iPhone photos for [[comfyui|ComfyUI]] and datasets: convert to sRGB PNG.
3. Depth maps: 16 bits or EXR.
4. In Blender: color textures are sRGB, utility maps are Non-Color.
5. Don't mix HDR clips from iPhone with SDR generations without bringing them to a common form.

## Common mistakes and myths

**"16 bits means a higher-quality image."** Bit depth doesn't add detail. An 8-bit generation saved in 16 bits looks the same; editing just becomes safer.

**"P3 is better than sRGB, so I'll save everything in P3."** For Apple screens, yes, but many services and programs throw the profile away, and the colors shift. For the web and for exchange, sRGB is safer.

**"A model's bit depth and an image's bit depth are the same thing."** An "8-bit model" is about the [[bits-per-weight|precision of the neural network's weights]], not about pixel color. These are different concepts with one word.

**"The EXR is broken, it's dark."** It is linear. You need the right color transform when viewing: in Blender, in compositing, or in a viewer that supports EXR.

:::summary
1. Bit depth is how many steps are in a gradient: 8 bits is enough for display, while editing and depth maps need 16 and more.
2. The color space is what colors the numbers mean: sRGB for the web and generations, P3 for Apple screens, linear for 3D.
3. Banding is cured with higher bit depth and grain, dull colors with the right profile, and iPhone HDR is brought to a common form with SDR generations.
:::

Current as of December 2026. Sources: W3C — sRGB (https://www.w3.org/Graphics/Color/sRGB.html); Apple — MacBook Pro 16″ with M2 Pro specifications (https://support.apple.com/en-us/111838); Apple — HDR video on iPhone (https://support.apple.com/guide/iphone/record-hdr-video-iph2cafe2ebc/ios); W3C — PNG, Third Edition (https://www.w3.org/TR/png-3/); OpenEXR (https://openexr.com/en/latest/about.html); Apple — ProRes (https://support.apple.com/en-us/102207).
