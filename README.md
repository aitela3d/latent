<p align="center">
  <img src="docs/icon.png" width="128" height="128" alt="Latent app icon: a white L with a small burgundy star">
</p>

<h1 align="center">Latent</h1>

<p align="center">
  <b>A native macOS app and a phone web app for learning the vocabulary of the AI world.</b><br>
  ComfyUI and generative pipelines, prompts and agents, model weights, GPUs, formats and industry slang.<br>
  Flashcards with spaced repetition, short articles and step-by-step diagrams. Russian and English.<br>
  <sub>Designed by me, built with Claude Code · <a href="#how-it-was-made">how it was made</a> ·
  interesting facts: <a href="docs/latent-facts-en.pdf">EN</a> / <a href="docs/latent-facts-ru.pdf">RU</a> (PDF)</sub>
</p>

<p align="center">
  <img alt="macOS 27+" src="https://img.shields.io/badge/macOS-27%2B-111827?logo=apple&logoColor=white">
  <img alt="Apple silicon" src="https://img.shields.io/badge/Apple%20silicon-arm64-111827">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white">
  <img alt="SwiftUI" src="https://img.shields.io/badge/UI-SwiftUI-5A9BE0">
  <img alt="Terms" src="https://img.shields.io/badge/terms-950-A62B45">
  <img alt="Tests" src="https://img.shields.io/badge/tests-140%2B%20passing-2EA043">
  <a href="LICENSE"><img alt="MIT license" src="https://img.shields.io/badge/code-MIT-blue"></a>
  <a href="#license"><img alt="Content CC BY 4.0" src="https://img.shields.io/badge/content-CC%20BY%204.0-blue"></a>
</p>

<p align="center">
  <a href="https://github.com/aitela3d/latent/releases/latest/download/Latent.dmg"><img alt="Download Latent for Mac" src="https://img.shields.io/badge/Download-Latent%20for%20Mac-2EA043?style=for-the-badge&logo=apple&logoColor=white"></a><br>
  <sub>Free · 5 MB · macOS 27+ on Apple silicon · <a href="#install">first launch steps</a></sub><br><br>
  <a href="https://aitela3d.github.io/latent/"><img alt="Open Latent on a phone" src="https://img.shields.io/badge/Open-Latent%20on%20a%20phone-A62B45?style=for-the-badge&logo=safari&logoColor=white"></a><br>
  <sub>Any phone browser · works offline · <a href="#on-the-phone">about the phone version</a></sub>
</p>

<p align="center">
  <img src="docs/screenshots/term.png" alt="Latent term card for GGUF: gist, example, analogy, where the name comes from and what it is confused with">
</p>

---

## Why Latent

The AI world speaks its own language: checkpoints and LoRAs, GGUF and Q4_K_M, MoE and KV cache,
VRAM, FP8, CFG and denoise. Model cards, ComfyUI graphs and agent docs assume you already know it.
Latent teaches the terms that really come up when you work with these tools, and explains each one
as deep as you want to go.

- **One term, three depths.** Every card has a short **Gist**, a **Deeper** explanation and
  **To the core** for the mechanics. Plus a real example, an analogy, where the name comes from,
  what it is often confused with and related terms.
- **Spaced repetition that works.** Reviews are scheduled with **FSRS-6** through the official
  [swift-fsrs](https://github.com/open-spaced-repetition/swift-fsrs) package. Sessions mix flip
  cards, quizzes in both directions and abbreviation drills.
- **Read and see, not only memorize.** 68 short articles and 45 animated diagrams that you step
  through: how a LoRA plugs into a graph, what is inside a model file, how an agent loop runs.
- **Two languages.** All content exists in Russian and English. The interface switches instantly,
  and any card or article can be shown in the other language with one click.
- **Checked facts.** Volatile facts (model versions, prices, GPU specs, CLI flags) were checked
  against primary sources. Cards and articles list their sources and the date they are current as of.
- **Native and calm.** SwiftUI with a solid custom interface, light and dark themes, accent colors,
  soft sounds and full keyboard control.

## Features

| | |
|---|---|
| **Today**: one button starts the daily session: due reviews first, then new terms from your focus topics. Streak, level and a term of the day. | **Categories**: 12 topics and 58 sub-topics. Each topic has its terms in a learning order, articles, diagrams and an exam. A **track** puts the terms for one goal first in the queue. |
| <img src="docs/screenshots/today.png" alt="Today screen"> | <img src="docs/screenshots/categories.png" alt="Categories screen"> |
| **Topic page**: terms grouped by sub-topic with levels Basic, Useful and Advanced, plus "Study now" for this topic only. | **Articles**: 68 short reads of 6 to 9 minutes. Diagrams live inside the text; Space opens one full screen. Terms are links. |
| <img src="docs/screenshots/category.png" alt="Weights and Quantization topic page"> | <img src="docs/screenshots/article.png" alt="An article with a live diagram"> |
| **Diagrams**: 45 diagrams of five kinds: flows, stacks, sequences, comparisons and matrices. | **Step by step**: walk through a diagram with ← → or A D. Each step highlights one part and explains it. |
| <img src="docs/screenshots/diagrams.png" alt="Diagrams library"> | <img src="docs/screenshots/diagram.png" alt="A diagram at step 2 of 4"> |

Also inside:

- **Study sessions**: classic flip cards rated 1 to 4, quizzes term → gist and gist → term,
  abbreviation → expansion, and a matching warm-up. Each answer button shows its next interval.
- **Exams** per topic and sub-topic, with a "hard" variant. Exams never touch your review schedule.
- **Library**: favorites, hard cards, notes, recently viewed and **your own terms**, which take part
  in reviews, search and exams.
- **Search** (⌘K) across terms, articles and diagrams in both languages, with typo tolerance.
- **Statistics**: activity heatmap, reviews per day, forecast, retention, time per week.
- **21 achievements**, levels and XP.
- **AI explanations** (optional, off by default): "explain simpler", "give an analogy", "compare"
  or your own question about a term, through [OpenRouter](https://openrouter.ai) with your own key.

## On the phone

**[aitela3d.github.io/latent](https://aitela3d.github.io/latent/)** is Latent as a web app: the same
950 terms, articles and diagrams in both languages, made for one hand and a phone screen.

| | | | |
|---|---|---|---|
| <img src="docs/screenshots/phone-today.png" alt="Today on the phone"> | <img src="docs/screenshots/phone-card.png" alt="A card with its answer and four grades"> | <img src="docs/screenshots/phone-term.png" alt="A term page"> | <img src="docs/screenshots/phone-diagram.png" alt="A diagram turned to fit the phone"> |

- **Install it:** open the link in Safari on the iPhone, tap **Share → Add to Home Screen**. On
  Android use **Install app** in the browser menu. It then opens like an app and works offline.
- **The same schedule:** the queue, the day that starts at 04:00 and the FSRS-6 dates are computed
  exactly as on the Mac. Shared test data checks both.
- **Inside:** the daily session, topics, tracks, search, articles, diagrams, exams, library,
  settings, export and import. A backup of the Mac app can be loaded too.
- **Only on the Mac:** AI explanations, editing your own terms, statistics and achievements.

Without sync, progress stays in the browser of the phone. iOS may clear the storage of a page that
is not on the Home Screen, so install it or turn on sync.

## Sync

Sync is optional and off by default. It shares progress between the Mac and the phone through
**your own private GitHub repository**. There is no server of ours in between.

1. Create a **private** repository named `latent-data` in your GitHub account, with a README.
2. In Latent open **Settings → Sync** and choose **Create a key on GitHub**. The name, the rights and
   the expiry date are filled in. Pick **Only select repositories → latent-data** and generate the key.
3. Paste the key in the settings on the Mac and on the phone.

How it works: every device appends its answers to its own files and reads the files of the others.
Cards are recalculated from the shared list of answers, so two devices that worked offline end with
the same schedule and nothing is lost. The first sync makes a backup and only ever adds. Latent
refuses to sync with a repository that is not private.

## What's inside

| | |
|---|---|
| Terms | **950** in 12 topics and 58 sub-topics: 325 Basic, 458 Useful, 167 Advanced |
| Articles | **68** in each language, 524 minutes of reading |
| Diagrams | **45**, 169 steps in total |
| Links | 7,571 links between terms and articles |
| Sources | 1,404 unique source links |
| Text | about 722,000 words in Russian and English together |

| Topic | Terms |
|---|---:|
| ComfyUI & Generative Pipelines | 161 |
| Prompt Engineering & Agents | 119 |
| Programming & Dev Tools | 104 |
| How AI Works | 89 |
| 3D / CGI | 82 |
| File & Media Formats | 77 |
| Cloud GPU | 68 |
| Weights & Quantization | 59 |
| Industry & Slang | 58 |
| Model Landscape | 48 |
| Business & Startups | 46 |
| Running Models Locally | 39 |

Facts that change quickly are current as of **December 2026**.

## Privacy

- No account, no analytics, no ads.
- Your progress stays on your device: on the Mac in the app's sandbox container
  (`~/Library/Containers/app.latent.Latent`), on the phone in the browser's storage. Settings has
  backup export and import.
- The Mac app goes online only for two things, both off by default. **AI explanations** send the
  term's text and your question to OpenRouter with your own API key. **Sync** talks to GitHub and to
  your private repository only.
- The phone version is loaded from GitHub Pages and then talks to nobody, except GitHub if you turn
  on sync.
- Keys are never written to files, logs, backups or the repository. The Mac keeps them in the
  Keychain. The phone keeps the GitHub key in the browser's storage, so give that key access to
  `latent-data` only.

## Install

### Download

You need a Mac with Apple silicon and macOS 27 or later.

1. Download **[Latent.dmg](https://github.com/aitela3d/latent/releases/latest/download/Latent.dmg)**
   from the [latest release](https://github.com/aitela3d/latent/releases/latest).
2. Open it and drag **Latent** into **Applications**.
3. Open Latent. The first time, macOS says it could not verify the app, because Latent is a free
   app that is not notarized by Apple. Click **Done**, then go to
   **System Settings → Privacy & Security**, scroll down and click **Open Anyway** next to the
   message about Latent. Confirm with your password or Touch ID.

You only need to do this once. To update, download the new version and replace the app. Your
progress is kept. If you use AI explanations, after an update macOS may ask once whether Latent can
use its saved key: click **Always Allow**.

### Build from source

**Requirements:** a Mac with Apple silicon, macOS 27 or later, Xcode 27 and
[XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).

```bash
git clone https://github.com/aitela3d/latent.git
cd latent
```

Open `project.yml` and set `DEVELOPMENT_TEAM` to your own team ID (any free Apple ID works:
Xcode → Settings → Accounts). A stable signature keeps the Keychain key and the app's data container
working between builds. Then build and install:

```bash
scripts/install.sh
```

Other scripts:

| Script | What it does |
|---|---|
| `scripts/check.sh` | Debug build with warnings as errors, all tests, content validation, types, tests and build of the phone version |
| `scripts/e2e_sync.sh` | The Mac code and the web app exchange answers through a simulated GitHub |
| `scripts/make_fixtures.sh` | Shared test data made by the Mac code for the phone version |
| `scripts/clean_builds.sh` | Removes the app copies that builds leave behind; the other scripts call it |
| `scripts/publish_web.sh` | Builds the phone version and publishes it to GitHub Pages |
| `scripts/release.sh` | Ad-hoc signed, stripped `Latent.dmg` for a release |
| `scripts/validate_content.py` | Checks every term, article and diagram: schema, links, ids, both languages |

### Phone version

Needs [Node.js](https://nodejs.org) 22 or later.

```bash
cd web
npm install
npm run content   # packs Resources/Content for the web
npm run dev
```

## Keyboard

| Keys | Action |
|---|---|
| ⌘K | Search |
| ⌘1 … ⌘9 | Today, Study, Categories, Articles, Diagrams, Exams, Library, Statistics, Achievements |
| ⌘[ | Back |
| ⌘N | New own term |
| ⌃⌘S | Show or hide the sidebar |
| ⌘, | Settings |
| Space | Flip a card; in an article, open the diagram full screen |
| 1 2 3 4 | Again, Hard, Good, Easy |
| D | One level deeper on a term card |
| ← → or A D | Previous or next diagram step |
| Esc | Close the full-screen diagram or the search |

## Architecture

- **Swift 6** with strict concurrency, **SwiftUI**, `@Observable` state.
- **User data** in SwiftData with a `VersionedSchema`, so progress survives future updates.
- **Content** is read-only JSON and Markdown in `Resources/Content`, loaded at launch into an
  immutable in-memory store with a search index.
- **Interface strings** go through a small in-app localization layer, so the language switches
  without a restart.
- **Design system**: colors, spacing, fonts, motion and sounds come from tokens in
  `Latent/DesignSystem`. The controls are custom and solid, without system translucency.
- **One dependency:** [swift-fsrs](https://github.com/open-spaced-repetition/swift-fsrs) 6.0.0.
- **Phone version** in `web/`: React and TypeScript, built with Vite as an installable web app. The
  content comes from the same `Resources/Content` through a build step.

| Folder | Lines | What is there |
|---|---:|---|
| `Latent/App`, `Home`, `Library`, `Settings` | 3,565 | Window, navigation and the main screens |
| `Latent/Content`, `Reader`, `Diagrams` | 3,183 | Content store, search, article reader, diagram engine |
| `Latent/Persistence`, `Stats` | 2,351 | SwiftData models, backups, statistics, achievements |
| `Latent/SRS`, `Study`, `Exams` | 2,236 | FSRS scheduler, review queue, study modes, exams |
| `Latent/DesignSystem` | 1,465 | Tokens and custom components |
| `Latent/AI` | 1,058 | OpenRouter client, Keychain, explanation threads |
| `Latent/Sync` | 1,710 | Records, merging, GitHub client |
| `Latent/L10n` | 862 | Russian and English interface strings |
| `LatentTests` | 1,908 | 104 tests in 21 suites |
| `web/src` | 4,511 | The phone version |
| `web/tests`, `web/e2e` | 1,029 | 42 unit tests and browser tests in WebKit |
| `Resources/Content` | 70,456 | 950 terms, 136 article files, 45 diagrams |

## How it was made

I designed Latent: the idea, the product and content specs ([SPEC](docs/SPEC.md),
[CONTENT](docs/CONTENT.md)) and the decisions along the way. Claude Code (Claude Opus 5.5) built it:
the code, the tests and all the learning content. Sonnet helpers translated the content into English
and double-checked facts.

The phone version and sync came a few days later, built by Claude Opus 5.6.

Version 1.0 took about 10 hours of active work over three days: 16,308 lines of code and 68,799 lines of content.
The numbers behind it are in the interesting facts PDF:
[English](docs/latent-facts-en.pdf) · [Russian](docs/latent-facts-ru.pdf).

## Credits

- [swift-fsrs](https://github.com/open-spaced-repetition/swift-fsrs) by the
  open-spaced-repetition project (MIT): the FSRS scheduler. The phone version repeats its calculations.
- [React](https://react.dev) and [Workbox](https://developer.chrome.com/docs/workbox) (MIT) in the phone version.
- Every term and article lists the primary sources it was checked against.
- Product names and trademarks (ComfyUI, NVIDIA, Hugging Face and others) belong to their owners.
  Latent is an independent learning app and is not affiliated with them.

## License

- **Code:** [MIT](LICENSE).
- **Learning content** in `Resources/Content` (terms, articles, diagrams):
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
