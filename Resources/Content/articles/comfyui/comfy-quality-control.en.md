---
id: comfy-quality-control
category: comfyui
title: How to make a workflow check itself
summary: Why one good frame proves nothing yet, and how checks, selection and targeted repair make a process that gives results reliably.
minutes: 7
level: 2
diagrams: [comfy-quality-loop]
---

## Why you need to know this

Today anyone can get a pretty picture: run a [[workflow|workflow]] ten times and pick the good one. A client or a product needs something else: a good result on **every** new photo, and if it did not work, the system must notice it by itself. The difference between a "demo" and a "tool" is almost never in the model, but in what stands around it.

## The idea: the generator is only one block

:::analogy
A good kitchen is not only the cook. Ingredients are checked at the door, a dish is tasted before serving, a bad one is redone or not served. The cook can be the same, and the restaurant completely different.
:::

Four things are put around the generator: an input check, several attempts, scoring and repair.

{{diagram:comfy-quality-loop}}

## Step 1. Input check

Many failures are decided before generation: two people in the photo instead of one, a face the size of a fingernail, a hard shadow. A [[object-detection|detector]] counts faces in a fraction of a second, and a small [[vlm|VLM]] describes the frame by a schema in [[structured-output|JSON]]: gender, glasses, light, camera angle.

Then there are three outcomes: reject with a clear reason, fix (crop, enlarge) or pass it as it is. The upscaler stands behind a [[lazy-switch|lazy switch]]: it spends time only on small photos.

The description also helps the [[prompt|prompt]]: if there are glasses in the photo, "wearing glasses" goes into the template automatically, and the model does not lose them.

## Step 2. Several attempts

The result depends on the [[seed|seed]], so you make not one version but four. This is the [[best-of-n|best-of-N]] technique: if every second attempt is good, then among four there is at least one good one in 94% of cases. You still have to recognise it, and that is the next step.

Technically it is a [[batch-size|batch]] of four latents. Before scoring it is split into a [[batch-vs-list|list]], so that each picture is checked separately.

## Step 3. Scoring: numbers first, then taste

The order matters. First comes what can be measured: it is fast, cheap and does not depend on the mood of a model:

| What we protect | How we check it |
|---|---|
| A person's face | the distance between faces ([[face-embedding]]) |
| The shape of a product | [[ssim]] inside the mask |
| A brand color | [[delta-e]] |
| A label | [[ocr]] and string comparison |
| A face in a video | the share of frames where it drifted ([[identity-drift]]) |

And only then the [[llm-as-judge|judge model]]: is the light natural, is there a sixth finger, does it match the idea. The judge gets a [[rubric|rubric]] and is asked to answer in JSON: a score and a short reason.

:::warn
A threshold from someone else's workflow is not a law of nature. A distance of 0.60 for a face is a starting point. Take 20–30 of your own pictures, mark them "good" and "no" by hand and see where your border is.
:::

## Step 4. Repair instead of regeneration

Often a version is good except for one detail. Regenerating everything means losing a good face because of a hand. Targeted repair looks like this:

1. the judge names the problem in words: "right hand, an extra finger";
2. [[florence-2|Florence-2]] finds a box from this phrase;
3. [[segmentation|SAM]] turns the box into an exact [[mask|mask]];
4. [[crop-and-stitch|crop & stitch]] cuts out the area, the model redraws it at a large size and pastes it back;
5. the check runs again. If it got worse, the edit is undone.

The last point is forgotten most often. A face repair can make the face prettier and at the same time make it someone else's, so always compare "after" with "before". For simple cases the ready-made [[face-detailer|FaceDetailer]] is enough.

An ordinary [[comfyui|ComfyUI]] graph has no "fix it until it works" loop. Usually two repair passes are placed one after another: if the second did not help, a third one will hardly help either.

## The most reliable trick: do not generate what you do not need

If something must stay exact, do not ask the model to "keep" it: do not let the model touch it. For an ad, the product is cut out, the background is drawn around it, and then the original pixels are put back on top. After that, the metrics check only the assembly, not the model.

The same principle works for faces in a group photo: repair only those that failed the check, and do not touch the others.

## The log: no improvement without it

Every run writes a line to [[jsonl|JSONL]]: input, seed, scores, rejection reason, time. After a hundred runs you can see the weak spot. For example, 70% of rejections are a face in profile; this means you need a different reference, not a different sampler. This is a small [[eval|eval]] that builds itself.

The log also gives you an honest number for the client: the [[pass-rate|success rate]] with one attempt and [[pass-at-k|pass@4]] with four. They answer different questions, and you should name both.

## Common mistakes

- **Picking the best one even when all are bad.** You need a threshold and the right to say "it did not work".
- **Trusting the judge with what code can count.** The model will say "the color matches", and ΔE will show 6.
- **One overall score.** The average of "face 9" and "text 2" is 5.5, but the frame is unusable. Keep the criteria separate.
- **Testing on the same photos you tuned on.** You need new ones, otherwise you are fooling yourself.

:::summary
1. Stability comes not from the model but from the loop: check the input → make several → score → repair → log.
2. First measure with code (face, color, text), then ask a judge about taste. Tune the thresholds on your own pictures.
3. Repair only what is broken and compare with what you had before. And what must stay exact, do not let the model generate at all.
:::
