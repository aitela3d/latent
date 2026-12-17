---
id: formats-audio
category: formats
title: Audio formats for working with AI
summary: What format to record your voice in for cloning, what to give to speech recognition, and how to store the results of voice synthesis and music generation. WAV, FLAC, MP3, AAC, Opus and the audio parameters that matter to neural networks.
minutes: 8
level: 2
diagrams: []
---

## Why you need to know this

Neural networks for audio (speech recognition, voice synthesis, cloning, music generation) work with files, and the format affects the result more than it seems. Recognition barely cares what you give it. Voice cloning, on the contrary, will learn both the noise and the compression artifacts. And editing a clip with audio from different sources breaks on mismatched sample rates.

It is enough to understand three things: whether the compression is lossy, what the sample rate is, and how many channels there are.

:::analogy
An audio file is a record of speech on paper. WAV is a word-for-word transcript, and FLAC is the same transcript folded into an archive. MP3, AAC and Opus are good summaries: the meaning is conveyed and the volume is smaller, but some nuances can no longer be restored. The sample rate is how often the stenographer took notes, and the channels are how many stenographers sat in the hall.
:::

## Lossless: WAV and FLAC

[[wav|WAV]] stores sound uncompressed: every value of the sound wave is written as is. One minute of stereo at 48 kHz and 24 bits is about 17 MB. It is a working format: you record voice in it, edit in it, and prepare training samples in it.

[[flac|FLAC]] compresses sound losslessly, usually by about half. After unpacking you get exactly the same samples as in the WAV. FLAC is convenient for archives and transfer, and audio datasets on [[hugging-face|Hugging Face]] are often stored in it.

## Lossy: MP3, AAC, Opus

[[mp3|MP3]] is the most compatible compressed audio format. At 192–320 kbit/s it is hard to tell music from the original, and for speech a much lower bitrate is enough.

[[aac|AAC]] is its successor: at the same bitrate it usually sounds better. It is the standard audio in MP4 video. Files with the [[m4a|M4A]] extension are the same MP4 without video, usually with AAC inside: this is how Voice Memos on iPhone saves recordings.

[[opus|Opus]] is a modern open codec, the best at low bitrates. It works from 6 to 510 kbit/s and is equally good for speech and music. Messenger voice messages often arrive as Opus inside an [[ogg|Ogg]] container.

## Parameters that matter to neural networks

**[[sample-rate|Sample rate]]** is how many times per second the wave is measured. 44.1 kHz is music, 48 kHz is video. Whisper works at 16 kHz and converts audio to that rate on its own. Speech synthesis models often output 22.05, 24 or 44.1 kHz.

**[[bit-depth|Bit depth]]** is the precision of each measurement. 16 bits is enough for finished audio, and 24 bits give headroom when recording.

**[[audio-channels|Channels]]** means mono or stereo. A voice from a single microphone is essentially mono, and many voice models expect exactly mono.

## How to find out a file's parameters

The quickest way is to select the file in Finder and press Cmd+I: the More Info section shows the codec, the sample rate and the number of channels. Terminal shows it more precisely: the command `ffprobe voice.m4a` prints a line like "Audio: aac, 48000 Hz, mono", which gives you the codec, rate and channels at once.

It is worth checking before you hand a recording over for training or editing. A common find is a voice recorded in stereo with one empty channel, or a file that looks like a WAV but inside was long ago squeezed into MP3 and saved again.

## What to choose for the task

1. **Speech recognition** — almost any format works: MP3, M4A, Opus. The model will convert the audio itself. Intelligibility and the absence of background music matter more.
2. **Voice cloning and TTS training** — uncompressed WAV, mono, 44.1 or 48 kHz, 24 bits, a quiet room, no noise suppression. The model may learn MP3 artifacts along with the voice.
3. **The result of speech synthesis and music generation** — save WAV if you are going to edit, and MP3 or AAC for listening and sending.
4. **Audio for video** — 48 kHz. It is better to resample 24 kHz narration to 48 in advance, to avoid surprises at export.
5. **Archive of recordings** — FLAC.

One utility does almost all of this: FFmpeg. It can convert M4A to WAV, change the rate with the `-ar 48000` command, and mix down to mono with the `-ac 1` flag.

## Common mistakes and myths

**"I'll re-save the MP3 as WAV and the quality will come back."** The WAV made from an MP3 will be big, but the losses that already happened during compression won't go anywhere.

**"The higher the sample rate, the better for the neural network."** The model will convert the audio to its own rate anyway. Raising the rate doesn't add high frequencies that weren't in the recording.

**"Stereo is better than mono."** For a voice, stereo usually gives nothing except double the size. And if one channel of the recording is empty, a careless mixdown will make the voice quieter.

**"Noise suppression is always good for cloning."** Aggressive noise suppression distorts the voice, and the model will learn those distortions. It is better to record cleanly than to clean up afterward.

:::summary
1. For work and training, use lossless WAV or FLAC; for listening and sending, MP3, AAC or Opus.
2. Three parameters matter: sample rate, bit depth and number of channels; for a voice you usually need mono.
3. Speech recognition barely cares about the format, while voice cloning needs a clean, uncompressed recording.
:::

Current as of December 2026. Sources: Library of Congress — WAVE (https://www.loc.gov/preservation/digital/formats/fdd/fdd000001.shtml); RFC 9639 — FLAC (https://www.rfc-editor.org/rfc/rfc9639.html); RFC 6716 — Opus (https://datatracker.ietf.org/doc/html/rfc6716); Fraunhofer IIS — MP3 (https://www.iis.fraunhofer.de/en/ff/amm/consumer-electronics/mp3.html); Library of Congress — AAC (https://www.loc.gov/preservation/digital/formats/fdd/fdd000114.shtml); OpenAI Whisper — audio processing (https://raw.githubusercontent.com/openai/whisper/main/whisper/audio.py); FFmpeg — documentation (https://ffmpeg.org/ffmpeg.html); Xiph — Ogg (https://wiki.xiph.org/Ogg).
