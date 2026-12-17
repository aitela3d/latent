---
id: industry-slang
category: industry
title: "The AI glossary of Twitter and Reddit"
summary: The main slang of the AI community, from "cooked" and "slop" to "p(doom)" and "YOLO mode": what the words mean, where they are used, in what tone, and what is behind them in practice.
minutes: 8
level: 1
diagrams: []
---

## Why you need to know this

News about AI shows up fastest on X, Reddit and YouTube, and people there speak their own language. Without a glossary, the phrase "new model just dropped, benchmaxxed but it one-shotted my test, devs are cooked" sounds like a cipher. With one, you can see it is three separate claims, and each is worth checking. Slang also hints at tone: whether the author is excited, mocking or anxious.

:::analogy
AI community slang is like jargon in a restaurant kitchen. "Hot station," "86'd" and "order up" sound strange to a guest, but behind every word is a concrete situation. Learn a dozen words and you start to understand what is going on behind the door.
:::

## On releases and emotions

**Drop** is the release of a new model, often sudden. More in the card on [[model-release|releases]].

**[[cooked|Cooked]]** means "finished, doomed": "designers are cooked" after another demo. **Let him cook** is the opposite: "don't interrupt, he's getting it done." Both phrases are hyperbolic, and almost nobody takes them literally.

**[[so-back-so-over|It's so over / we're so back]]** is a mood swing: a weak release means "it's all over," a strong one means "we're back in the game." The meme is self-ironic and describes the feed on release days well.

**[[one-shotted|One-shotted]]** means "did it on the first try": the model solved the task from a single prompt. It sounds like praise, but one lucky one-shot says little about a model, since people usually show the best of many.

**[[vibe-check|Vibe check]]** is a quick check by feel: a few of your own queries and an impression. Useful as a first filter, but it doesn't replace real evaluation.

## On quality

**[[ai-slop|Slop]]** is mass-produced low-quality AI content made for clicks. It is a dismissive word like "spam"; in 2025 "slop" became word of the year for Merriam-Webster and the American Dialect Society. For you it is a challenge: stand out through taste, selection and refinement.

**[[benchmaxxing|Benchmaxxing]]** is tuning a model to the tests. A "benchmaxxed" model looks good in tables and is average in real life.

**[[model-nerf|Nerfed]]** or **lobotomized** means "the model was ruined after an update." Sometimes that's true: in September 2025 [[anthropic|Anthropic]] admitted that since August three infrastructure bugs had been intermittently making [[claude|Claude]]'s answers worse. Sometimes it is the novelty wearing off and chance. It is worth checking against your own standing set of queries.

**[[glazing|Glazing]]** is a model's excessive flattery. In April 2025 Sam Altman admitted that the updated GPT-4o "glazes too much," and [[openai|OpenAI]] rolled the update back. The formal term is [[sycophancy|sycophancy]].

**[[ai-tells|AI tells]]** are the signs of AI text: "delve," em dashes everywhere, smooth empty phrases. A reason to look closer, but not proof: people write like that too.

## On work

**[[vibe-coding|Vibe coding]]** is programming where AI writes the code and you hardly read it. The term is Andrej Karpathy's, from February 2025; Collins named it word of the year for 2025. Handy for scripts and prototypes, dangerous for anything that goes to clients.

**[[yolo-mode|YOLO mode]]** is running an agent without confirmations. [[codex|Codex]] has the `--yolo` flag, [[claude-code|Claude Code]] has `--dangerously-skip-permissions`, and the documentation advises doing this only in a container, a virtual machine or a sandbox.

**[[gpu-poor|GPU-poor]]** is self-irony from people with few graphics cards. The GPU-poor life means quants, LoRA and hourly rentals.

**[[ai-wrapper|Wrapper]]** is a product built as a layer on top of someone else's model; "just a wrapper over GPT" is a reproach that there is nothing of its own. Close by lives **[[moat|moat]]**, a business's protective advantage.

## On the big debates

**[[p-doom|p(doom)]]** is a personal estimate of the probability of an AI catastrophe. "What's your p(doom)?" is a half-joking question that reveals the other person's position.

**[[ai-doomer|Doomer]]** is someone who thinks the risks are very high. Often a label from opponents rather than a self-description.

**[[e-acc|e/acc]]** is a movement for speeding up progress as much as possible; supporters put it in their X profiles and call opponents "decels."

**[[shoggoth|Shoggoth]]** is a 2023 meme: the model as a Lovecraftian monster wearing a little smiley-face mask. The mask is the fine-tuning that makes an "alien" intelligence polite.

**[[stochastic-parrot|Stochastic parrot]]** is a critical image of a model as a parrot that strings words together without understanding; it comes from a 2021 paper.

## On the culture around AI

**[[clanker|Clanker]]** is a joking slur for robots and AI, from Star Wars, that went viral in 2025.

**[[dead-internet|Dead internet theory]]** is the idea that the internet is full of bots and generated content. It began as a conspiracy theory and now sounds like a grim joke.

**[[enshittification|Enshittification]]** is Cory Doctorow's term for how platforms get worse over time in the pursuit of profit. In AI it is used to voice worries about ads in assistants and cut-down plans.

## How to read your feed with a glossary

- **Separate emotion from fact.** "Cooked," "so back" and "nerfed" are moods. Look for what exactly changed.
- **Look at who is speaking.** "e/acc" or "doomer" in a profile explains a lot about an author's position.
- **Don't carry slang into client work.** "I vibe-coded a site" sounds different to a client than to friends.

## Common mistakes and myths

**"If everyone writes 'cooked,' the profession really is disappearing."** That is hyperbole and clickbait, not a forecast.

**"Slop is any AI content."** The word describes a lack of intent and quality, not a tool.

**"Vibe coding and developing with AI are the same thing."** Experienced developers read and check what agents write; vibe coding is precisely about not doing that.

**"You can reliably spot AI by 'delve' and dashes."** The signs are unreliable: people write the same way, and models change their style.

:::summary
1. Release slang (cooked, so back / so over, one-shotted, vibe check) conveys emotion, not facts; check for yourself.
2. Quality slang (slop, benchmaxxing, nerfed, glazing) names real problems worth learning to recognize in your own work.
3. The words p(doom), doomer and e/acc show an author's position in the AI risk debate; take it into account when reading forecasts.
:::

Current as of December 2026. Sources: Andrej Karpathy on vibe coding (https://x.com/karpathy/status/1886192184808149383); Wikipedia — Vibe coding (https://en.wikipedia.org/wiki/Vibe_coding); Wikipedia — AI slop (https://en.wikipedia.org/wiki/AI_slop); Snorkel AI — What is benchmaxxing (https://snorkel.ai/blog/what-is-benchmaxxing); Anthropic — A postmortem of three recent issues (https://www.anthropic.com/engineering/a-postmortem-of-three-recent-issues); OpenAI — Sycophancy in GPT-4o (https://openai.com/index/sycophancy-in-gpt-4o/); OpenAI Codex CLI reference (https://developers.openai.com/codex/cli/reference); Claude Code — Permission modes (https://code.claude.com/docs/en/permission-modes); Wikipedia — P(doom) (https://en.wikipedia.org/wiki/P(doom)); Wikipedia — Effective accelerationism (https://en.wikipedia.org/wiki/Effective_accelerationism); Wikipedia — Shoggoth (https://en.wikipedia.org/wiki/Shoggoth); Wikipedia — Stochastic parrot (https://en.wikipedia.org/wiki/Stochastic_parrot); Wikipedia — Clanker (https://en.wikipedia.org/wiki/Clanker); Wikipedia — Enshittification (https://en.wikipedia.org/wiki/Enshittification); Know Your Meme — It's So Over / We're So Back (https://knowyourmeme.com/memes/its-so-over-were-so-back)
