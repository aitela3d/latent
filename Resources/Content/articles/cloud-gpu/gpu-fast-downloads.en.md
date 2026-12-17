---
id: gpu-fast-downloads
category: cloud-gpu
title: Fast model downloads to a server
summary: How to download models of tens of gigabytes to a pod quickly and only once — hf download with Xet, the right folders, tokens for gated models, wget and aria2c for direct links — and stop paying for minutes of waiting.
minutes: 8
level: 2
diagrams: []
---

## Why you need to know this

Downloading models to a cloud server is paid GPU time. While a pod with an RTX 4090 spends half an hour downloading 60 GB for video, you are paying almost half a dollar just to wait. If you download everything from scratch every time, it adds up to a noticeable sum over a month. And if you download to the wrong place, the model disappears after the pod's first stop, and you have to do it all over again.

The good news: Hugging Face has fast tools, and a sensible folder layout lets you download each model once.

## How long it takes

Estimate it in advance. A 20 GB model at 100 MB/s downloads in 200 seconds, and at 1 GB/s in 20. Don't mix up the units: providers often quote network speed in megabits, while files are measured in megabytes. A 1 Gbit/s connection is about 125 MB/s.

Speed depends on three things: the network of the particular machine, the downloader, and the disk you write to. On marketplaces like Vast.ai the network varies a lot from machine to machine, so check it when you pick an offer.

:::analogy
Downloading a model is like moving a warehouse. You can haul boxes in one passenger car or in a convoy of trucks. But if the trucks go to the wrong address, a temporary hangar that gets demolished by morning, you have to redo all the work.
:::

## The main tool: hf download

[[hf-download|hf download]] is a command from the huggingface_hub package for downloading from [[hugging-face|Hugging Face]]. It understands repositories, can resume downloads and can filter files.

The most useful form downloads a specific file straight into the [[comfyui|ComfyUI]] folder:

`hf download Comfy-Org/Qwen-Image split_files/vae/qwen_image_vae.safetensors --local-dir /workspace/ComfyUI/models/vae`

Note the path: with --local-dir, the file is saved together with the repository's subfolders, so it will end up in models/vae/split_files/vae/. ComfyUI will find it, but it will appear in the list with the subfolder in its name. If that bothers you, move the file with mv.

**Don't download a whole repository without a filter.** For example, the Comfy-Org/Qwen-Image repository holds [[bf16|BF16]], [[fp8|FP8]] and NVFP4 versions of the model, almost 280 GB together. You need one 20 GB version. Pick files with the --include and --exclude flags, or name the file explicitly.

## Turn on Xet fast mode

All Hugging Face downloads now go through [[hf-xet|Xet]] storage, and the hf_xet client is installed together with a recent huggingface_hub. To make it use the whole connection and all CPU cores, set this variable:

`export HF_XET_HIGH_PERFORMANCE=1`

It is handy to put it in the template's environment variables so it is set every time the pod starts.

If an old guide tells you to `pip install hf_transfer` and set `HF_HUB_ENABLE_HF_TRANSFER=1`, that is an outdated approach. The Hugging Face documentation calls HF_XET_HIGH_PERFORMANCE its counterpart for hf_xet.

## Download to where models survive

A pod has a temporary [[container-disk|container disk]] and a persistent /workspace. Anything downloaded outside /workspace will vanish after a stop.

The trap is that the Hugging Face cache by default is ~/.cache/huggingface, which is on the temporary disk. Two solutions:

- point --local-dir at /workspace;
- set `HF_HOME=/workspace/.cache/huggingface` so the cache lives on the volume too.

If you work regularly, keep your models on a [[network-volume|network volume]]: it survives even deleting the pod, and a new pod in the same data center gets all the models at once. Keep in mind that a network volume reads at roughly 200–400 MB/s, so the first load of a large model into video memory will take longer than from a local disk.

Check the free space before downloading: `df -h /workspace`. A download that breaks off at 90% because the disk is full is the most annoying waste of money. More in the card [[df-du|df and du]].

## Gated models and tokens

Some models on Hugging Face are locked behind terms: you first have to accept them on the model page in a browser, then download with a token. Without this, hf download returns a 401 or 403 error.

A [[hf-token|token]] is created in the Hugging Face settings, and the read role is enough for pods. You can pass it through the HF_TOKEN variable, and on RunPod it is better to use secrets so the token isn't sitting in the template in plain text. Or use the command `hf auth login`, but then make sure HF_HOME is on a persistent disk, otherwise you will have to log in again after every stop.

## Direct links: wget, curl, aria2c

Not everything lives on Hugging Face. For Civitai, [[github|GitHub]] and authors' own sites you need ordinary downloaders.

- [[wget|wget and curl]] download from a direct link over a single connection. For curl the -L flag is essential, because it follows redirects.
- [[aria2c|aria2c]] downloads one file over several connections, for example `-x 8 -s 8`. This helps when the server limits the speed of a single connection.

A sign that something went wrong: instead of a multi-gigabyte file you got a few kilobytes. That is an HTML page, a login page, an error page or a redirect the downloader did not follow.

## Don't lose a download when the connection drops

If you start a download in an SSH session and the connection drops, the process usually dies. Run long downloads inside [[tmux|tmux]]: disconnect, close your laptop, and the download keeps going.

Both hf download and wget with the -c flag can resume an interrupted download instead of starting over.

## Common mistakes and myths

**"You need to install hf_transfer for speed."** Outdated: everything now goes through hf_xet, and the speedup is switched on with HF_XET_HIGH_PERFORMANCE.

**"I'll download the whole repository and sort it out later."** A repository can weigh ten times more than the file you need. That is time, money and disk space.

**"If it downloaded, it's saved."** Only if it downloaded to /workspace or a network volume.

**"The more powerful the GPU, the faster the download."** The GPU has nothing to do with it. The machine's network, the downloader and the disk decide.

:::summary
1. A download is paid GPU time: download only the files you need, and with HF_XET_HIGH_PERFORMANCE=1.
2. Save models to /workspace or a network volume, otherwise they vanish after Stop.
3. For gated models, accept the terms and pass HF_TOKEN; run long downloads in tmux.
:::

Current as of December 2026. Sources: Hugging Face — Download files (https://huggingface.co/docs/huggingface_hub/guides/download); Hugging Face — CLI (https://huggingface.co/docs/huggingface_hub/guides/cli); Hugging Face — Environment variables (https://huggingface.co/docs/huggingface_hub/package_reference/environment_variables); Hugging Face — User access tokens (https://huggingface.co/docs/hub/security-tokens); Comfy-Org — Qwen-Image (https://huggingface.co/Comfy-Org/Qwen-Image); Runpod — Network volumes (https://docs.runpod.io/storage/network-volumes); Runpod — Secrets (https://docs.runpod.io/pods/templates/secrets); aria2c manual (https://aria2.github.io/manual/en/html/aria2c.html).
