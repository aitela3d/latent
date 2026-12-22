# Latent — Content Guide

## 1. Principles
- **Balance, not completeness.** A term gets a card only if at least one of these is true:
  a) it regularly appears on X/Twitter, Reddit (r/StableDiffusion, r/comfyui, r/LocalLLaMA, r/ClaudeAI, r/singularity…), Hugging Face pages, GitHub READMEs, the ComfyUI/RunPod UIs or AI news;
  b) the owner needs it to read a model card, a ComfyUI workflow, a RunPod page, Claude Code docs or a client brief;
  c) it is often confused with a term that passes (a) or (b).
  Skip obscure, historical-only or academic-only terms unless they're needed as context. Example: image formats → ~15 cards (PNG, JPEG, WebP, AVIF, HEIC, GIF, SVG, TIFF, PSD, EXR, HDR, RAW/DNG plus concepts), not 60.
- **Levels:** 1 = основа (must know), 2 = полезно, 3 = продвинутое. Aim for roughly 40% / 40% / 20%.
- **Evergreen first.** Volatile facts (model versions, rankings, prices, GPU specs, CLI flags, app features) are marked `volatile`, dated and sourced.
- **One concept = one card.** Variants share a card: `Eval / Evaluation`, `Abliteration / Abliterated`, `I2I / Img2Img / Image-to-Image`.
- **Russian is primary:** natural, precise, friendly — like an engineer friend explaining, with no filler and no translationese. Keep English terms in English inside RU text wherever Russian-speaking practitioners use them (checkpoint, sampler, prompt); the Russian translation goes in the `translation` field.
- **English:** clear, simple English (B1–B2), short sentences, no idioms. The owner will later use EN mode to practise English.
- Target total: ~1000 terms, ~67 articles, ~44 diagrams (§6–§8).

## 2. Files
```
Resources/Content/
  meta.json                                  contentVersion, asOf, changelog[]
  tracks.json                                optional ordered term selections («Подборка»): id, categoryId, sfSymbol, name, description, sections[{name, termIds}]
  categories.json                            categories + subcategories: id, order, sfSymbol, name{ru,en}, description{ru,en}
  terms/<category>/<subcategory>.ru.json     array of Term (neutral fields + RU text)
  terms/<category>/<subcategory>.en.json     object { termId: EnText }
  articles/<category>/<id>.ru.md / <id>.en.md
  diagrams/<category>/<id>.json              labels in both languages inside
```
- Keep each terms file ≤ 40 terms. To change one term, edit it in place; never rewrite the whole file.
- Separate language files let the EN pass write new files without touching RU ones.

## 3. Term schema
RU file entry:
```json
{
  "id": "api",
  "category": "dev",
  "subcategory": "web-api",
  "order": 10,
  "level": 1,
  "names": ["API"],
  "mono": false,
  "expansion": "Application Programming Interface",
  "translation": "Программный интерфейс приложения",
  "gist": "Набор правил, по которым одна программа может запрашивать данные или действия у другой.",
  "deeper": "…",
  "core": "…",
  "example": "Когда Latent отправляет вопрос в OpenRouter, он делает запрос к API: адрес, ключ, модель и текст — а в ответ получает JSON.",
  "code": "curl https://openrouter.ai/api/v1/chat/completions -H \"Authorization: Bearer $KEY\" …",
  "analogy": "Меню в ресторане: ты не идёшь на кухню, а заказываешь по пунктам меню.",
  "etymology": null,
  "confusedWith": [{ "id": "sdk", "note": "API — это правила общения; SDK — готовый набор инструментов, который эти правила использует." }],
  "related": ["endpoint", "json", "api-key", "rest", "rate-limit"],
  "diagramIds": ["api-request-response"],
  "volatility": "evergreen",
  "asOf": null,
  "sources": []
}
```
EN file entry: `"api": { "gist": "…", "deeper": "…", "core": "…", "example": "…", "analogy": "…", "etymology": null, "confusedWithNotes": { "sdk": "…" } }`

| Field | Rule |
|---|---|
| names | 1–3 strings, primary first, then the full form or variants as people actually write them (`["Eval", "Evaluation"]`, `["Abliteration", "Abliterated"]`). Exact casing. |
| mono | true for file extensions, flags, env vars and code-like names (`.env`, `--lowvram`, `Q4_K_M`). |
| expansion | Full English expansion of an abbreviation/acronym, or of a non-obvious name (GGUF → "GPT-Generated Unified Format"). null otherwise. |
| translation | Russian translation of the expansion or term when a real equivalent exists ("Программный интерфейс приложения", "Низкоранговая адаптация"). null when the term is only used untranslated (ComfyUI, RunPod). |
| gist (Суть) | 1–2 sentences, ≤ 35 words: what it is + why it matters. |
| deeper (Глубже) | 60–160 words: how it works, when it's used, typical values, a practical tip. |
| core (К ядру) | 120–320 words, engineer level: mechanism, internals, intuition behind the maths (at most one formula, only if it clarifies), trade-offs, edge cases, useful history. Required for level 1–2 in comfyui, agents, weights and ai-basics; optional elsewhere (null for trivial terms). |
| example | Concrete, from the owner's world: a ComfyUI graph, a RunPod pod, a Claude Code session, an HF model page, a Blender scene, a freelance brief. Optional `code`: a short snippet or CLI line. |
| analogy | Optional, 1–2 sentences from everyday life. |
| etymology | Optional; only when interesting or helpful (abliteration = ablation + obliterate; what `_0` means in Q8_0). |
| confusedWith | `[{id, note}]`, where note is a one-line difference. The EN note goes in the EN file. |
| related | 3–8 existing ids. |
| order | Curriculum position inside the subcategory; foundational terms first. |
| volatility / asOf / sources | `volatile` requires `asOf` ("2026-12") and ≥ 1 URL in `sources`, preferably a primary source. |

Text formatting: Markdown-lite only — `**bold**`, `` `code` ``, term links `[[term-id]]` or `[[term-id|label]]`. Lists are allowed in deeper and core.

## 4. Accuracy protocol (mandatory)
1. Before writing a batch, list its terms and reason through each mechanism step by step before writing `core`.
2. Verify with WebSearch/WebFetch everything that is volatile or numeric, plus any detail you are not sure of: versions, release status, parameter counts, VRAM needs, prices, GPU specs, CLI flags, env vars, file-format details. Prefer primary sources: official docs, GitHub repos/READMEs/changelogs, Hugging Face model cards, papers (arXiv), vendor docs (RunPod, NVIDIA, Apple). Reddit/X may confirm how the community uses a term, but never serve as the only proof of a fact.
3. If something can't be verified, leave it out or phrase it generally. Never invent model names, versions, benchmarks, prices or flags.
4. After each category is done, spawn a fresh review subagent (no shared context) to fact-check all level 1–2 and all volatile cards against sources. It returns a list of issues; fix them and log it in PROGRESS.md.
5. Run `scripts/validate_content.py` after every batch.

## 5. Language passes (usage-efficient)
- Write the RU batch yourself (main model) and validate it.
- Delegate EN to a subagent with model `sonnet`: it reads the `.ru.json` and writes the matching `.en.json` (and `.en.md` for articles). It adapts rather than translating word for word, in simple English. Spot-check ~10% yourself.

## 6. Categories, subcategories, targets, seed terms
Seeds are the must-include core (~60–70% of each category). Fill the rest with terms that pass §1 — check what is actually common now. "(verify)" means check the current name/status before writing. Categories are listed in priority order; suggested SF Symbols can be swapped for better ones.

### 1. `comfyui` — ComfyUI и генеративные пайплайны / ComfyUI & Generative Pipelines · ~150 · `point.3.connected.trianglepath.dotted`
- `basics` Основы: ComfyUI, node, workflow, graph, link, input/output socket, widget, Run/Queue, queue, batch size, seed + control_after_generate, group, reroute, bypass/mute, subgraph, primitive node, note node, workflow JSON vs API-format JSON, workflow embedded in PNG, templates, ComfyUI-Manager, custom nodes, missing nodes, models folder layout (checkpoints, loras, vae, text_encoders, diffusion_models, controlnet, upscale_models, clip_vision), extra_model_paths.yaml, Desktop vs portable install, port 8188, `--listen`
- `gen-types` Виды генерации: T2I, I2I (img2img), T2V, I2V, V2V, FLF2V (first–last frame), TTS, STT/ASR, voice cloning, lip-sync, S2V (audio-driven video), V2A (video-to-audio), text-to-music, inpainting, outpainting, upscaling / super-resolution, instruction-based image editing, relighting, style transfer, face swap, background removal / matting, segmentation (SAM), frame interpolation, image-to-3D
- `core-nodes` Ключевые ноды: Load Checkpoint, Load Diffusion Model, Load CLIP / DualCLIPLoader, Load VAE, CLIP Text Encode, Empty Latent Image, KSampler, KSampler (Advanced), SamplerCustomAdvanced (guider/sigmas), VAE Encode, VAE Decode, Load Image, Save / Preview Image, LoraLoader (model/clip strength), Apply ControlNet, Upscale Image (using Model), ModelSampling (shift), CLIP Set Last Layer (clip skip), FluxGuidance, Load Video / Video Combine (VideoHelperSuite)
- `sampling` Сэмплинг: sampler, scheduler, steps, CFG, denoise, noise, sigma, positive/negative prompt, conditioning, euler, euler_ancestral, dpmpp_2m, dpmpp_2m_sde, uni_pc, lcm, karras, exponential, simple/normal, sgm_uniform, beta, ancestral vs deterministic, shift, step distillation (Turbo / Lightning / Hyper / LCM / "N-step LoRA"), guidance distillation, negative-prompt alternatives for distilled models (verify)
- `components` Модели и компоненты: checkpoint, diffusion model (UNet / DiT), text encoder (CLIP-L, CLIP-G, T5-XXL, LLM-based encoders), VAE, latent, LoRA, LoRA strength, trigger word, LyCORIS (LoHa, LoKr), DoRA, embedding / textual inversion, ControlNet + preprocessors (canny, depth, openpose, lineart, tile), IP-Adapter, identity/style adapters (verify current ones), CLIP Vision, upscale models (ESRGAN family), SD 1.5, SDXL (base/refiner), architecture families as names (link to landscape), model merge
- `video` Видео: frame, fps, frame count, resolution/aspect buckets, temporal consistency, context window / sliding context, first/last frame, extend video, camera control, motion LoRA, block swap, step caching accelerators (verify names), video upscaling, frame interpolation (RIFE, FILM), VideoHelperSuite
- `performance` Производительность и память: VRAM, OOM, offloading, `--lowvram` / `--novram` / `--highvram`, model unloading, tiled VAE, attention backends (SDPA, xformers, FlashAttention, SageAttention), torch.compile, fp8 weights (e4m3fn / e5m2), GGUF in ComfyUI, SVDQuant/Nunchaku (verify), batch vs queue, caching, first-run load time
- `sharing` Промпты и обмен: prompt weighting `(word:1.2)`, wildcards / dynamic prompts, natural-language prompts vs tag-style prompts, Civitai, model hash, PNG metadata, sharing workflows, ComfyUI API (`/prompt`, websocket) as a backend

- `quality` Маски, проверка и ремонт (added in content 1.1): mask, crop & stitch, FaceDetailer / ADetailer, object detection (YOLO), Florence-2, face embedding, identity drift, reference latent, Conditioning Zero Out, batch vs list, If/Else Switch (lazy evaluation), SSIM (PSNR, LPIPS), ΔE

### 2. `agents` — Промпт-инжиниринг и агенты / Prompt Engineering & Agents · ~130 · `sparkles`
- `prompting`: prompt, system prompt, user/assistant messages, role prompting, instruction, zero/one/few-shot, chain-of-thought, extended thinking / reasoning, effort level, XML tags / delimiters, prefill, prompt template, prompt chaining, meta-prompting, structured output (JSON schema), temperature, top-p, top-k, max tokens, stop sequence, hallucination, grounding, sycophancy, refusal, prompt injection, jailbreak, context engineering
- `agents-core`: agent, agentic, agent loop, tool use / function calling, tool call / tool result, harness, scaffold, orchestration / orchestrator, subagent, multi-agent system, ReAct, planning, reflection / self-critique, human-in-the-loop, permission modes, sandbox, computer use, browser agent, coding agent, background agent, long-horizon task, agent memory, workflow vs agent, dynamic workflows / ultracode (Claude Code; verify), handoff
- `ecosystem`: MCP (Model Context Protocol), MCP host / client / server, MCP tools / resources / prompts, transports (stdio vs HTTP), A2A (verify), skills / SKILL.md, plugin, slash command, hook, CLAUDE.md, AGENTS.md, rules files, llms.txt, connector, API key, SDK, Claude Code, Cursor, Codex (verify), OpenAI-compatible API, OpenRouter
- `context`: token, context window, context rot / long-context degradation (verify usage), compaction, prompt caching, RAG, retrieval, embedding, vector, vector database, chunking, semantic search, reranker, hybrid search (BM25), knowledge base, citations, needle-in-a-haystack, memory files
- `evals`: eval / evaluation, benchmark, test set, golden set / ground truth, pass rate / success rate, pass@k, regression, baseline, A/B test, LLM-as-a-judge, VLM judge, rubric, human eval, metric, accuracy / precision / recall / F1, benchmark contamination, overfitting to benchmarks, Elo / arena, leaderboard, well-known benchmarks as names (SWE-bench, GPQA, HLE, ARC-AGI… verify)
- `production`: latency, TTFT, throughput, tokens per second, streaming, batch API, input vs output tokens, price per 1M tokens, rate limit, retries / fallback, guardrails, observability / tracing, preset

### 3. `weights` — Модели, веса и квантование / Weights & Quantization · ~90 · `square.stack.3d.up`
- `model-files`: model, weights, parameters, parameter count (7B / 70B), tensor, layer, checkpoint, safetensors, `.ckpt` / `.pt` / `.pth` / `.bin` (pickle risk), GGUF, ONNX, MLX weights, sharded files (`model-00001-of-0000N`), config.json, tokenizer files, model card, Hugging Face repo, gated model, licences (Apache-2.0, MIT, custom/community, non-commercial), base vs instruct/chat, fine-tune, merge, distilled model, pruning, abliteration / abliterated, uncensored, naming suffixes (Instruct, Thinking, Coder, VL, Omni, -it)
- `precision`: bit, floating point (sign/exponent/mantissa), FP32, FP16, BF16, FP8 (E4M3 / E5M2), FP4 (NVFP4 / MXFP4), INT8, INT4, mixed precision, bpw (bits per weight), the memory ≈ params × bytes rule
- `quantization`: quantization, PTQ, QAT, calibration data, imatrix, legacy GGUF quants (Q4_0, Q4_1, Q5_0, Q5_1, Q8_0 and what `_0` / `_1` mean), K-quants (Q2_K…Q6_K; `_S` / `_M` / `_L`), I-quants (IQ1_S…IQ4_XS, IQ4_NL), Unsloth Dynamic (UD-…, `_XL`), F16/BF16 GGUF, perplexity & KL divergence as quality metrics, GPTQ, AWQ, EXL2/EXL3, bitsandbytes (NF4, int8), fp8 scaled checkpoints, how to pick a quant, KV-cache quantization
- `architecture-names`: dense model, MoE, expert, router / gating, active vs total parameters (`30B-A3B`), shared expert, context-length tags (128K), how to decode a full model name

### 4. `ai-basics` — Как устроен ИИ / How AI Works · ~110 · `cpu`
- `big-picture`: AI, ML, DL, neural network, neuron, layer, weights & biases, activation function, parameters vs hyperparameters, training vs inference, dataset, label, supervised / unsupervised / self-supervised, reinforcement learning, generalization, overfitting / underfitting
- `training`: loss function, gradient, gradient descent, backpropagation, learning rate, epoch, batch, step, optimizer (AdamW), pretraining, fine-tuning, SFT, RLHF, RLAIF, DPO, reward model, RLVR, post-training, alignment, instruction tuning, distillation, synthetic data, scaling laws, compute (FLOPs), catastrophic forgetting, PEFT, LoRA (training view), QLoRA, full fine-tune, dataset captioning (image LoRA), training steps / repeats, overtrained LoRA
- `llm`: LLM, SLM, transformer, attention, self-attention, multi-head attention, token, tokenizer, BPE, vocabulary, embedding, positional encoding (RoPE), next-token prediction, autoregressive, logits, softmax, decoding / sampling, KV cache, decoder-only, encoder (BERT), reasoning model, test-time compute, why hallucinations happen, VLM, multimodal, omni model, foundation model, base model
- `diffusion`: diffusion model, forward / reverse process, noise, denoising, latent diffusion, latent space, VAE, U-Net, DiT, flow matching / rectified flow, conditioning, classifier-free guidance (concept), CLIP (concept), GAN (context), autoregressive image generation, video diffusion (temporal attention), audio codecs/tokens, consistency models / distillation
- `compute`: GPU, CUDA, tensor cores, FLOPs / TFLOPS, memory bandwidth, VRAM (concept), TPU, NPU / Neural Engine, supercomputer / cluster, data centre, inference cost

### 5. `local` — Локальный запуск / Running Models Locally · ~45 · `laptopcomputer`
llama.cpp, llama-server, Ollama, LM Studio, MLX / mlx-lm, unified memory, Metal / MPS, GPU layer offload (`-ngl`), context size (`-c`), KV-cache quantization, flash-attention flag, threads, prompt processing vs generation speed (pp / tg), tokens/sec, chat template (Jinja), OpenAI-compatible local server, localhost / port, vLLM, SGLang, TensorRT-LLM, ExLlamaV2/V3, text-generation-webui, Open WebUI, Jan, KoboldCpp, speculative decoding / draft model, `hf download`, what fits in 16 GB unified memory, Draw Things, ComfyUI on Mac (MPS limits), privacy/offline benefits, uncensored models (link to weights)

### 6. `cloud-gpu` — Облачные GPU / Cloud GPU · ~70 · `server.rack`
- `hardware`: GPU, CPU, vCPU, RAM, VRAM, NVIDIA, CUDA & driver versions, tensor cores, consumer cards (RTX 3090 / 4090 / 5090), workstation cards (RTX A6000, RTX 6000 Ada, RTX PRO 6000 Blackwell), datacentre cards (A100, H100, H200, B200, L40S, L4, A40), generations (Ampere, Ada Lovelace, Hopper, Blackwell — verify), AMD Instinct / ROCm, NVLink, PCIe vs SXM, HBM vs GDDR, memory bandwidth, FP8/FP4 support by generation, multi-GPU — specs and prices volatile
- `renting`: cloud GPU, GPU marketplace, RunPod, Vast.ai, other providers (verify), inference APIs (fal, Replicate, Together…), on-demand vs spot/interruptible, Secure vs Community Cloud, pod, template, Docker image, container, container disk vs volume disk vs network volume, persistent storage, serverless (endpoint, worker, cold start), per-second/hourly billing, region / data centre, availability, stop vs terminate, idle cost
- `working`: SSH, SSH key, web terminal, JupyterLab, HTTP ports / proxy URL, TCP port, environment variables, HF token, `hf download`, fast HF downloads (hf_transfer → Xet; env vars such as `HF_XET_HIGH_PERFORMANCE` — verify exact names), wget / curl / aria2c, git-lfs, tmux / screen, nvidia-smi, nvtop, `df -h` / `du`, pip / uv / venv, runpodctl send/receive, rsync / scp, CUDA OOM on a server

### 7. `industry` — Индустрия и сленг / Industry & Slang · ~80 · `globe`
AI, AGI, ASI / superintelligence, narrow AI, frontier, frontier lab, frontier model, SOTA, open source vs open weights vs closed weights, proprietary / API-only, release / drop, leak, system card, alignment, AI safety, interpretability, red teaming, p(doom), doomer, e/acc, AI winter, hype cycle, scaling, "the bitter lesson", compute, GPU-poor / GPU-rich, data wall, model collapse, distillation (industry sense), moat, wrapper, copilot, vibe coding, vibe check, slop / AI slop, benchmaxxing, one-shot (slang), cooked / cooking, "we're so back / it's so over", deepfake, watermarking (C2PA, SynthID), EU AI Act, Hugging Face as a hub, arXiv, paper / preprint, demo vs product. Slang cards: say where it is used and the tone (ironic, pejorative).

### 8. `landscape` — Ландшафт моделей / Model Landscape · ~70 · `map` — every card volatile and web-verified
One card per lab or model family, not per version. Write the evergreen "what it is" part first; put the current version/ranking in one clearly dated paragraph.
- `labs`: Anthropic, OpenAI, Google DeepMind, Meta, xAI, Mistral AI, DeepSeek, Alibaba (Qwen team), Moonshot AI, Zhipu / Z.ai, MiniMax, ByteDance Seed, Tencent Hunyuan, Kuaishou, Black Forest Labs, Stability AI, Runway, Luma AI, Lightricks, ElevenLabs, NVIDIA (open models), Microsoft (Phi)
- `llm`: Claude, GPT, Gemini, Grok, Llama, Mistral family, DeepSeek, Qwen, Kimi, GLM, MiniMax
- `image`: GPT Image, Nano Banana / Gemini image, Imagen, FLUX, Qwen-Image, Seedream, Hunyuan Image, Midjourney, Ideogram, Recraft, Stable Diffusion family
- `video`: Veo, Sora, Kling, Seedance, Wan, Hailuo, Runway Gen, LTX, HunyuanVideo, Luma Ray
- `audio` / `3d`: ElevenLabs, Suno, Udio, open TTS families; Hunyuan3D, TRELLIS, Tripo, Meshy, Rodin (verify which still matter)
- `platforms`: Hugging Face, Civitai, OpenRouter, fal, Replicate, Higgsfield, Krea, Freepik AI (verify)

### 9. `formats` — Форматы файлов и медиа / File & Media Formats · ~80 · `doc.on.doc`
- `data`: CSV, TSV, JSON, JSONL, YAML, TOML, XML, Markdown, `.env`, `.txt`, Parquet, SQLite, `.plist`, `.log`, UTF-8 / encoding
- `images`: raster vs vector, PNG, JPEG, WebP, AVIF, HEIC/HEIF, GIF, SVG, TIFF, PSD, EXR, HDR (`.hdr`), RAW/DNG, bit depth, colour space (sRGB, Display P3), alpha channel, lossy vs lossless, EXIF metadata, resolution / DPI / PPI
- `video`: container vs codec, MP4, MOV, MKV, WebM, H.264/AVC, H.265/HEVC, AV1, VP9, ProRes, bitrate (CBR/VBR), frame rate, resolution names (1080p, 4K), keyframe / GOP, encode / decode, transcoding, hardware encoding (VideoToolbox, NVENC), chroma subsampling, 8-bit vs 10-bit, HDR video (HDR10, Dolby Vision, HLG), FFmpeg, image sequences
- `audio`: WAV, MP3, AAC, FLAC, Opus, OGG, M4A, sample rate, bit depth, mono/stereo, audio bitrate
- `3d-files`: OBJ, FBX, glTF/GLB, USD/USDZ, STL, `.blend`, Alembic, PLY (point clouds / splats)
- `system`: PDF, ZIP, tar.gz, DMG, `.app` bundle, `.pkg`

### 10. `dev` — Программирование и инструменты / Programming & Dev Tools · ~100 · `chevron.left.forwardslash.chevron.right`
- `languages`: programming language, compiled vs interpreted, static vs dynamic typing, runtime, memory safety, garbage collection, Python, JavaScript, TypeScript, HTML (markup), CSS (styles), Swift, Rust, Go, C, C++, C#, Java, Kotlin, SQL, Bash/Zsh, CUDA C++, Mojo (verify), PHP — for each: what it's for and why people choose it
- `project-files`: `.py`, `.js` / `.ts` / `.tsx`, `.swift`, `.rs`, `.sh`, `.ipynb`, requirements.txt, pyproject.toml, package.json, node_modules, lockfiles, `.gitignore`, README.md, LICENSE, Dockerfile, docker-compose.yml, Makefile, `.xcodeproj`
- `tools`: terminal, shell, CLI, command, flags/arguments, PATH, environment variable, Homebrew, pip, uv, conda, venv, Node.js, npm/pnpm, package manager, dependency, library vs framework, SDK, IDE (Xcode, VS Code, Cursor), compiler, build, linter/formatter, debugger, stack trace, logs
- `git`: git, repository, commit, branch, merge, pull request, clone, fork, push/pull, diff, merge conflict, issue, release/tag, GitHub, GitHub Actions / CI/CD, git LFS
- `web-api`: API, REST, endpoint, HTTP methods, status codes (200, 401, 403, 404, 429, 500), request/response, header, API key / bearer token, OAuth, webhook, rate limit, localhost, port, URL, frontend / backend / full-stack, server/client, database (SQL / NoSQL), Docker, deploy, hosting, domain, WebSocket, SSE streaming
- `concepts`: open-source licence (MIT / Apache / GPL), SemVer, bug, refactor, technical debt, unit test, prod / staging, algorithm

### 11. `business` — Бизнес и стартапы / Business & Startups · ~45 · `briefcase`
B2B, B2C, C2C, C2B, B2B2C, D2C, P2P, SaaS, PaaS, IaaS, HaaS, AIaaS / MaaS, API-first, freemium, subscription, usage-based pricing, pay-as-you-go, MVP, PMF, pivot, startup, seed / Series A, VC, valuation, unicorn, burn rate, runway, MRR/ARR, churn, CAC, LTV, KPI, ROI, OKR, GTM, SLA, NDA, ToS, white-label, marketplace. Small `freelance` subcategory: brief, deliverables, milestone, revision round, retainer, scope creep, invoice.

### 12. `cgi` — 3D / CGI · ~70 · `cube.transparent`
- `modeling`: mesh, vertex/edge/face, polygon (quad / tri / n-gon), topology, edge loop, SubD, high-poly / low-poly, retopology, normals, bevel, boolean, modifier, non-destructive workflow, Geometry Nodes / procedural modelling, sculpting, LOD, UV unwrapping, seams, texel density, UDIM
- `materials`: PBR, shader, BSDF (Principled BSDF), base colour/albedo, roughness, metallic, normal map, bump / height map, displacement, AO, specular, IOR, subsurface scattering, emission, transmission, texture baking, procedural textures, tileable texture, trim sheet, Non-Color vs sRGB
- `render`: render engine, path tracing, ray tracing, rasterization, Cycles, EEVEE, Octane, Redshift, V-Ray, Arnold, Unreal Engine (real-time), samples, denoising (OIDN / OptiX), light bounces, global illumination, HDRI, three-point lighting (key/fill/rim), area light, caustics, depth of field, motion blur, exposure, colour management (AgX, Filmic, ACES), tone mapping, render passes / AOVs, compositing, Cryptomatte, render farm
- `product-viz`: product visualization, packshot, hero shot, turntable, cyclorama / infinity cove, CMF, lookdev, art direction, mockup, photoreal, retouch
- `ai-3d`: Gaussian splatting, NeRF, photogrammetry, image-to-3D, text-to-3D, AI texturing, depth map → ControlNet (link to comfyui)

## 7. Articles (~67)
Front matter in both language files:
```
---
id: rag-explained
category: agents
title: RAG простыми словами
summary: Одна-две фразы о чём статья.
minutes: 7
level: 1
diagrams: [rag-pipeline]
---
```
Length: 700–1300 words RU. Structure: why it matters to the owner → the core idea with an analogy → diagram → how it shows up in practice (ComfyUI / Claude Code / RunPod / Blender) → common mistakes and myths → a callout "Итог в 3 пунктах". Link every term that has a card on first mention with `[[id]]`. Volatile articles carry "актуально на …" and sources at the end.

- **comfyui (10):** comfy-quality-control «Как заставить workflow проверять самого себя» · comfy-how-it-works «Как ComfyUI превращает граф нод в картинку» · comfy-anatomy-txt2img «Анатомия базового workflow: от промпта до PNG» · comfy-generation-types «Карта видов генерации: T2I, I2V, V2V, TTS и остальные» · comfy-samplers-schedulers «Сэмплеры и шедулеры без магии» · comfy-cfg-denoise-seed «CFG, denoise и seed: три ручки, которые решают всё» · comfy-lora-controlnet-ipadapter «LoRA, ControlNet, IP-Adapter: как управлять генерацией» · comfy-video-pipelines «Видео в ComfyUI: кадры, контекст и почему это так тяжело» · comfy-vram-survival «Не хватает VRAM: offload, fp8, GGUF, tiled VAE» · comfy-custom-nodes «Кастомные ноды и Manager: как не сломать установку»
- **agents (9):** prompt-anatomy «Анатомия хорошего промпта» · prompt-cot-reasoning «Chain of Thought и думающие модели» · agents-what-is-agent «Агент vs чат-бот» · agents-harness «Harness: почему одна модель работает по-разному в разных программах» · agents-mcp «MCP — USB-порт для ИИ» · agents-skills-subagents «Skills, сабагенты и CLAUDE.md» · context-engineering «Контекстное окно и контекст-инжиниринг» · rag-explained «RAG простыми словами» · evals-explained «Evals: как понять, что стало лучше»
- **weights (6):** weights-model-file «Что лежит в файле модели» · weights-precision «FP32, FP16, BF16, FP8: числа, на которых держится ИИ» · weights-quantization «Квантование: сжать модель в 4 раза и не сломать» · weights-gguf-names «Как читать Q4_K_M, IQ3_XXS, UD-Q4_K_XL» · weights-moe «Mixture of Experts: почему 30B работает как 3B» · weights-model-card «Как читать страницу модели на Hugging Face»
- **ai-basics (7):** ai-map «ИИ, ML, DL, LLM — что во что вложено» · ai-training «Как обучается нейросеть» · ai-transformer «Трансформер и attention на пальцах» · ai-llm-lifecycle «Жизнь LLM: pretraining → SFT → RLHF → релиз» · ai-diffusion «Как диффузия делает картинку из шума» · ai-tokens «Токены: почему модель не видит буквы» · ai-multimodal «Как модель видит и слышит»
- **local (3):** local-mac «Что реально тянет Mac M2 Pro с 16 ГБ» · local-tools «llama.cpp, Ollama, LM Studio, MLX — кто есть кто» · local-speed «Почему модель тормозит: память и скорость токенов»
- **cloud-gpu (6):** gpu-vram-why «Почему для ИИ важна VRAM, а не "мощность"» · gpu-choose «Как выбрать видеокарту под задачу» · gpu-runpod-anatomy «Анатомия пода: диски, порты, шаблоны» · gpu-fast-downloads «Быстрая загрузка моделей на сервер» · gpu-save-money «Как не сжечь деньги на аренде» · gpu-serverless «Pods vs serverless»
- **industry (4):** industry-agi-asi «AGI, ASI и споры о сверхинтеллекте» · industry-open-vs-closed «Open source, open weights, closed» · industry-frontier-sota «Frontier, SOTA и гонка лабораторий» · industry-slang «Словарь Твиттера и Reddit про ИИ»
- **landscape (3, volatile):** landscape-labs «Кто есть кто: лаборатории и их модели» · landscape-image-video «Лидеры генерации изображений и видео» · landscape-china «Китайские лаборатории и почему они важны»
- **formats (5):** formats-data «CSV, JSON, YAML, .env: языки обмена данными» · formats-images «PNG, JPEG, WebP, AVIF, HEIC, SVG, EXR» · formats-video-codecs «Контейнер vs кодек: MP4 ≠ H.264» · formats-audio «Аудиоформаты для работы с ИИ» · formats-color-bitdepth «Битность и цветовые пространства»
- **dev (7):** dev-languages-map «Карта языков: кто для чего» · dev-why-python-ai «Почему ИИ говорит на Python» · dev-rust-swift-go «Зачем Rust, Swift и Go» · dev-terminal «Терминал без страха» · dev-git «Git и GitHub на пальцах» · dev-api «API: как программы разговаривают» · dev-project-files «Что за файлы в репозитории»
- **business (3):** business-as-a-service «SaaS, PaaS, IaaS: всё "как сервис"» · business-b2b-b2c «B2B, B2C, C2C: кто кому продаёт» · business-ai-economics «Экономика ИИ-продукта: токены, обёртки, moat»
- **cgi (5):** cgi-pbr «PBR: почему материалы выглядят реально» · cgi-render-engines «Path tracing vs растеризация; Cycles vs EEVEE» · cgi-product-viz «Продуктовая визуализация: язык клиентов» · cgi-color-management «AgX, Filmic, ACES» · cgi-ai-meets-3d «Где ИИ встречается с 3D»

## 8. Diagrams (~44)
Schema (one renderer per type; grid coordinates keep layouts deterministic):
```json
{
  "id": "rag-pipeline", "category": "agents", "type": "flow",
  "title": {"ru": "…", "en": "…"}, "caption": {"ru": "…", "en": "…"},
  "nodes": [{"id": "docs", "label": {"ru": "Документы", "en": "Documents"}, "role": "input", "x": 0, "y": 0, "termId": "knowledge-base"}],
  "edges": [{"from": "docs", "to": "chunk", "label": {"ru": "…", "en": "…"}, "animated": true}],
  "steps": [{"highlight": ["docs", "chunk"], "text": {"ru": "…", "en": "…"}}]
}
```
- Types: `flow` (nodes + arrows; roles input / model / process / output / note), `stack` (layers, optionally nested), `compare` (bars/blocks with values + units), `sequence` (frames stepped with ← →), `matrix` (rows × columns, highlighted cells).
- Planned: comfy-graph-txt2img (flow) · comfy-quality-loop (flow) · comfy-img2img-denoise (sequence) · comfy-sampling-steps (sequence) · comfy-cfg-scale (compare) · comfy-lora-injection (flow) · comfy-controlnet (flow) · comfy-video-pipeline (flow) · comfy-vram-budget (compare) · comfy-folders (stack) · gen-types-map (matrix input×output) · agent-loop (flow) · harness-layers (stack) · mcp-architecture (flow) · rag-pipeline (flow) · eval-loop (flow) · context-window (stack) · prompt-anatomy (stack) · subagents-orchestration (flow) · model-file-anatomy (stack) · precision-bits (stack: sign/exponent/mantissa) · quant-size (compare: 8B at FP16/Q8/Q4) · gguf-name-decoder (matrix) · moe-routing (flow) · ai-nesting (stack, nested) · training-loop (flow) · gradient-descent (sequence) · transformer-block (stack) · attention (flow) · llm-lifecycle (sequence) · diffusion-forward-reverse (sequence) · latent-vae (flow) · tokenization (sequence) · local-stack (stack) · gpu-memory (compare) · runpod-pod-anatomy (stack) · pods-vs-serverless (matrix) · container-vs-codec (stack) · lossy-vs-lossless (compare) · api-request-response (flow) · git-flow (flow) · saas-paas-iaas (matrix: who manages what) · pbr-channels (stack) · path-tracing (sequence) · three-point-lighting (flow)

## 9. Exams
Generated automatically from terms (SPEC §5.8); no extra content needed. Quality depends on `gist` being distinct between neighbouring terms and on good `confusedWith`.

## 10. Validator (`scripts/validate_content.py`)
Checks: JSON parses; ids unique across all content; required fields per level (core required where §3 says); length limits (warn); `related` / `confusedWith` / `diagramIds` / article `[[links]]` / `{{diagram:…}}` all resolve; every RU term has an EN entry and vice versa; every article has both language files with matching front matter; volatile terms have `asOf` + `sources`; no empty strings; names starting with `.` or `-` have `mono: true`. Prints counts per category/level and a list of warnings. Exit code ≠ 0 on errors.

## 11. Maintenance (every 2–3 months, when the owner says "обнови волатильный контент")
1. List volatile cards with `asOf` older than 60 days → re-verify → update → bump `asOf`.
2. Propose ≤ 30 new terms that have become common (check ComfyUI changelog, HF trending, Claude Code docs, r/LocalLLaMA, r/StableDiffusion). The owner approves → add them.
3. Bump `meta.json` contentVersion and add changelog entries (they drive the in-app "Что нового" sheet).
