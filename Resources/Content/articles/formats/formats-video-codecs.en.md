---
id: formats-video-codecs
category: formats
title: "Container vs codec: why MP4 ≠ H.264"
summary: What a video file is made of, why two MP4s can behave differently, how to find out what's inside, and what to save ComfyUI video generations in so they open everywhere and don't lose quality during editing.
minutes: 9
level: 1
diagrams: [video-file-anatomy]
---

## Why you need to know this

Video generation means constantly working with files: saving a result from [[comfyui|ComfyUI]], editing several clips together, sending to a client, uploading to social media. And almost every time one of the problems comes up: the file won't open, a service won't accept it, editing stutters, or quality drops after re-saving.

Almost all of these problems come down to one idea: a video file has a container and a codec, and they are different things.

:::analogy
A video file is a parcel. The container is the box with a label: MP4, MOV, MKV. The codec is the way things are packed inside: they can be laid out neatly, or squeezed down with a vacuum. The post office accepts the box by its label, but the recipient can open it only if they know how to unpack the contents.
:::

## What's inside a video file

{{diagram:video-file-anatomy}}

The [[container-vs-codec|container]] is the "box" of the file. It holds several tracks: video, audio, sometimes subtitles and metadata. The file extension names the container.

Each track is compressed with its own codec. Video uses [[h264|H.264]], [[h265|H.265]], [[av1|AV1]] or [[prores|ProRes]]. Audio uses [[aac|AAC]], Opus or MP3. When you watch, the player [[encode-decode|decodes]] the tracks back into frames and sound.

That is why an [[mp4|MP4]] with H.264 plays on any phone, while an MP4 with AV1 may fail to play on an old device. The "format not supported" error most often means an unsuitable codec, not an unsuitable container.

## How to find out what's inside

- In Finder, select the file and press Cmd+I: the codecs are listed in the More Info section.
- In QuickTime Player: Window → Show Movie Inspector.
- In Terminal, the command `ffprobe clip.mp4` shows the container, codecs, resolution, frame rate and bitrate.

[[ffmpeg|FFmpeg]] and ffprobe install on a Mac with one command through [[homebrew|Homebrew]], and they are convenient to work with even if you are not a programmer: a language model will write the command you need from a description of the task.

## The main codecs

**H.264** is the most compatible. Everything understands it: phones, browsers, messengers, social networks. It is the default choice for sending and publishing.

**H.265** gives a noticeably smaller file at the same quality, and supports 10 bits and HDR. iPhone shoots with it. It works perfectly on a Mac, but there are problems in browsers and on old devices.

**AV1** is open and the most efficient of the popular ones. YouTube and streaming services use it. What matters for a Mac: the media engine of the M1 Pro and M2 Pro handles H.264, HEVC and ProRes in hardware, while AV1 is hardware-decoded only by chips starting from M3.

**ProRes** is Apple's editing codec. The files are huge, but editing is smooth and quality barely suffers across repeated saves. The 4444 versions store transparency.

## Remux and transcoding

There are two different operations, and it is important not to confuse them.

**Repackaging, or remux**, means moving the same tracks into another container, for example MKV to MP4. It takes seconds and doesn't touch the quality: in FFmpeg this is the `-c copy` flag.

**[[transcoding|Transcoding]]** means unpacking the video and compressing it again with a different codec or different settings. It is slow, and with lossy compression it degrades the picture a little each time.

The rule is simple: if the codec inside is suitable, change only the container. Transcode when you need a different codec, size or quality.

## What to choose for video generations

1. **Saving from ComfyUI for viewing** — MP4 with H.264. The Save Video node does this by default.
2. **Saving for editing** — ProRes in MOV, or PNG frames. The Save Video node can do ProRes too.
3. **Video with a transparent background** — ProRes 4444 in MOV for editing software, or [[webm|WebM]] with [[vp9|VP9]] for a website.
4. **Sending to a client** — MP4 with H.264, the yuv420p pixel format and the `-movflags +faststart` flag, so the clip starts playing in the browser right away.
5. **Archive** — H.265: it takes less space, and a Mac encodes it [[hardware-encoding|in hardware]] and fast.

It is more convenient to set quality when encoding not by [[bitrate|bitrate]] but with the [[crf|CRF]] parameter: a lower number means a better picture. For H.264, a value of 18 is almost indistinguishable from the original, and 23 is the default.

## Common mistakes and myths

**"MP4 and H.264 are the same thing."** MP4 is the box, H.264 is the way of packing. An MP4 can hold AV1, and H.264 can sit in MOV or MKV.

**"I'll rename .mkv to .mp4 and it will work."** Renaming changes nothing inside. You need a remux, which is just as fast but is done with a command.

**"The higher the bitrate, the better the video."** You can compare bitrates only within one codec. AV1 at a lower bitrate looks better than H.264, and ProRes needs several times more data in exchange for easy editing.

**"Hardware encoding is worse."** It loses slightly to software encoding in quality per megabyte, but it is several times faster. For previews and drafts it is the best choice; for the final, it depends on the situation.

:::summary
1. The container is a box with tracks, the codec is the compression method inside. The extension names only the container.
2. Changing the container is a fast, lossless remux; changing the codec is a slow, lossy transcode.
3. For viewing, MP4 with H.264; for editing, ProRes; for an archive on a Mac, H.265.
:::

Current as of December 2026. Sources: FFmpeg — documentation (https://ffmpeg.org/ffmpeg.html); FFmpeg — codecs (https://ffmpeg.org/ffmpeg-codecs.html); FFmpeg — download (https://ffmpeg.org/download.html); ITU-T H.264 (https://www.itu.int/rec/T-REC-H.264); ITU-T H.265 (https://www.itu.int/rec/T-REC-H.265); AOMedia — AV1 release (https://aomedia.org/press%20releases/the-alliance-for-open-media-kickstarts-video-innovation-era-with-av1-release/); Apple — M2 Pro and M2 Max (https://www.apple.com/newsroom/2023/01/apple-unveils-m2-pro-and-m2-max-next-generation-chips-for-next-level-workflows/); Apple — M3 chips (https://www.apple.com/newsroom/2023/10/apple-unveils-m3-m3-pro-and-m3-max-the-most-advanced-chips-for-a-personal-computer/); Apple — ProRes (https://support.apple.com/en-us/102207); ComfyUI — video nodes (https://raw.githubusercontent.com/comfyanonymous/ComfyUI/master/comfy_extras/nodes_video.py).
