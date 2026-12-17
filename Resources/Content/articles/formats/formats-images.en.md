---
id: formats-images
category: formats
title: "Image formats: PNG, JPEG, WebP, AVIF, HEIC, SVG, EXR"
summary: Which format to choose for generations, references, datasets, publishing and 3D. How PNG differs from JPEG, why HEIC from an iPhone won't open in services, when you need a vector, and why 3D uses the EXR format.
minutes: 9
level: 1
diagrams: [image-formats]
---

## Why you need to know this

Every generation is saved somewhere, and every reference comes from somewhere. If the format is badly chosen, the workflow gets lost, artifacts appear, a transparent background turns white, and a service refuses to accept a photo from an iPhone.

There are dozens of formats, but in practice you need about seven. They differ by a few properties: whether they are lossy, whether they support transparency and animation, how many bits they use per color, and where they open.

:::analogy
Image formats are like ways of storing food. PNG is freezing: everything is preserved exactly, but it takes a lot of space. JPEG is drying: compact and long-lasting, but the food will never be fresh again. WebP and AVIF are modern vacuum packs. HEIC is the proprietary containers of one kitchen, which don't fit everywhere. And SVG isn't food at all but a recipe: you can cook a portion of any size from it.
:::

## Raster and vector

Almost everything you work with is [[raster-vs-vector|raster]]: a grid of pixels of a fixed size. All image generators produce it. Enlarge it more than the number of pixels allows and you get blur or jagged stairs.

[[svg|SVG]] is a vector: the file describes shapes and curves, and they stay sharp at any magnification. This is how logos, icons and diagrams are stored. Diffusion models draw pixels, so a logo from a generator has to be traced into a vector for a large banner. A language model, on the other hand, can write SVG code right away, because it is just text.

## Seven everyday formats

{{diagram:image-formats}}

**[[png|PNG]]** is lossless, supports transparency and up to 16 bits per channel. [[comfyui|ComfyUI]] saves to PNG by default and embeds the whole workflow in the file. It is the main working format for generations, masks and intermediate results. The downside is size.

**[[jpeg|JPEG]]** is lossy, has no transparency and uses 8 bits. It opens everywhere and weighs several times less than PNG. It suits sending and publishing photos, but not editing: every re-save loses more detail.

**[[webp|WebP]]** is Google's format for the web. It supports lossy and lossless compression, transparency and animation. According to Google, it is 25–34% smaller than JPEG of the same quality. Many sites serve images as WebP, so a reference saved from a browser often turns out to be a .webp.

**[[avif|AVIF]]** is a format based on the AV1 video codec. It usually compresses even better, and stores 10–12 bits and HDR. All modern browsers support it, but it is slower to encode.

**[[heic|HEIC]]** is the default photo format on iPhone. It is compact and convenient inside the Apple ecosystem, but among browsers only Safari opens it, and many services show an error when you upload it. The fix is to export to JPEG or PNG through Preview, or to switch the camera mode to Most Compatible.

**[[gif|GIF]]** is an animation format from the 1980s: at most 256 colors and transparency that is only on or off. For generations it is almost always worse than animated WebP or video.

**[[exr|EXR]]** is a format from film and 3D. It stores floating-point numbers and a huge brightness range, and a single file can hold several render passes. You need it if you render in Blender and then assemble the frame in compositing.

## What to choose for the task

1. **Generations in ComfyUI** — PNG. The workflow is saved and the quality doesn't suffer.
2. **Masks and cut-out objects** — PNG with an [[alpha-channel|alpha channel]]. JPEG doesn't store transparency.
3. **Sending to a client or a messenger** — JPEG at quality 85–90, or WebP.
4. **Website and portfolio** — WebP or AVIF: the page loads faster.
5. **iPhone photos for img2img or a dataset** — convert HEIC to PNG first.
6. **Logos and icons** — SVG.
7. **3D render for compositing** — EXR, and [[tiff|TIFF]] for print.

## Metadata: what else is in the file

Besides pixels, an image carries hidden data. A phone photo contains [[exif|EXIF]]: the camera model, the date and often GPS coordinates. A PNG from ComfyUI contains the whole graph with the prompts. Images from [[gpt|ChatGPT]] carry a [[c2pa|C2PA]] provenance signature and an invisible watermark.

Metadata is easy to lose: re-saving as JPEG, taking a screenshot or uploading to a messenger usually erases it. And conversely, it is easy to expose by accident: before publishing generations, think about whether you want to share your prompts and settings.

## Common mistakes and myths

**"PNG means high quality."** PNG preserves what was there. If a compressed JPEG was re-saved into it, the artifacts stay, and the file just gets bigger.

**"I'll rename .heic to .jpg and it will work."** The extension is only part of the name. Inside it is still HEIC, and the service still won't read it. You need a real conversion.

**"WebP is a bad format, it won't open."** All major browsers, macOS and iOS support it. Problems happen only in old programs, and converting helps there.

**"The higher the DPI, the better the image."** What matters for a file is its size in pixels. The DPI tag only tells the printer what size to print; see the card [[dpi-ppi|DPI and PPI]] for more.

:::summary
1. For work, use lossless PNG with the ComfyUI workflow; for publishing, JPEG, WebP or AVIF.
2. HEIC from an iPhone and GIF cause compatibility and quality problems, so convert them in advance.
3. SVG vector is for logos and icons, EXR for 3D and compositing.
:::

Current as of December 2026. Sources: W3C — PNG, Third Edition (https://www.w3.org/TR/png-3/); Google — WebP (https://developers.google.com/speed/webp); AOMedia — AVIF (https://aomedia.org/specifications/avif/); Apple — HEIF and HEVC (https://support.apple.com/en-us/116944); Can I use — HEIF (https://caniuse.com/heif); Can I use — AVIF (https://caniuse.com/avif); W3C — SVG 2 (https://www.w3.org/TR/SVG2/); OpenEXR (https://openexr.com/en/latest/about.html); OpenAI — C2PA in images (https://help.openai.com/en/articles/8912793-c2pa-in-chatgpt-images); ComfyUI — node source code (https://raw.githubusercontent.com/comfyanonymous/ComfyUI/master/nodes.py).
