---
id: ai-training
category: ai-basics
title: How a neural network is trained
summary: "An error, a gradient, an optimizer step, and then millions of repeats. We walk through the training loop using Llama 3 and your own LoRA, so that learning rate, epoch and overfitting become clear."
minutes: 8
level: 1
diagrams: [training-loop, gradient-descent-steps]
---

## Why you need to know this

When you train a [[lora|LoRA]] in ai-toolkit or read a report on a new model, you see the same words again and again: loss, learning rate, steps, batch size, epochs. Without understanding the training loop, these are just numbers in a config that you are afraid to touch. With that understanding, it becomes clear why a LoRA got "overcooked", why you save intermediate versions, and why lowering the learning rate sometimes rescues a training run.

## Training means tuning numbers

A neural network is a formula with a huge number of parameters, also called weights. Qwen3-8B has about 8 billion of them. Before training the weights are random, and the model produces garbage. Training is the process in which the weights are nudged little by little until the model handles the task well.

You can't nudge them blindly: there are billions of weights. You need a way to tell which direction to change each one. That way is gradient descent.

:::analogy
You are standing in thick fog on a mountainside and want to get down to the valley. You can't see the path, but you can feel with your feet which way the slope goes down. You take a step that way, feel the slope again, and take another step. The model does the same: it doesn't know where the ideal weights are, but at each step it senses which way the error gets smaller.
:::

## One training step

{{diagram:training-loop}}

Every step works the same way:

1. A [[training-batch|batch]] is taken from the dataset: a portion of examples with correct answers.
2. The model does a forward pass and produces predictions.
3. The [[loss-function|loss function]] turns the difference between the predictions and the answers into a single number, the loss. The smaller it is, the better.
4. [[backpropagation|Backpropagation]] computes the [[gradient|gradient]]: for each weight, which way and how far to shift it so that the loss goes down.
5. The [[optimizer|optimizer]] takes a step against the gradient. Usually this is AdamW, which takes the history of past steps into account and sets the step size for each weight separately.

That is one [[training-step|training step]]. Then comes the next batch, and everything starts over.

## Scale: from a LoRA to Llama 3

For a LoRA on [[flux|FLUX]], the ai-toolkit example config suggests 2000 steps with a batch of 1, a learning rate of 1e-4, and saving every 250 steps. That takes hours on a single graphics card.

[[llama|Llama]] 3 405B was trained differently. According to Meta's paper, pretraining ran for about 1.2 million steps, and the batch grew from 4 to 16 million tokens. In total the model saw 15.6 trillion tokens. The loop is exactly the same; only the scale changes.

## Learning rate: the size of the step

{{diagram:gradient-descent-steps}}

The [[learning-rate|learning rate]] is the most important knob in training. It sets how far to step against the gradient.

- Too large: the model overshoots the valley, the loss jumps around or rises, and training falls apart.
- Too small: training crawls painfully slowly and may get stuck.

That is why the learning rate is almost never constant. At the start it is raised gradually, which is called warmup. Then it is lowered step by step. For Llama 3 405B the peak value was 8 × 10⁻⁵ after 8000 warmup steps, and by the end it was lowered along a cosine curve to 8 × 10⁻⁷.

## Epochs, steps and repeats

An [[epoch|epoch]] is one full pass through the dataset. A step is one batch. If the dataset has 20 images and the batch is 1, one epoch is 20 steps, and 2000 steps is 100 epochs.

During pretraining, LLMs see most of their data roughly once. Small datasets for a LoRA, however, are run through dozens or hundreds of times. In kohya there are [[repeats|repeats]] for this: a folder named `10_sks bottle` means that each image in it is repeated 10 times per epoch.

## Overfitting: memorizing instead of understanding

The goal of training is [[generalization|generalization]]: to work well on new data, not only on the data the model has seen. If you train too long on a small dataset, the model starts memorizing specific examples. This is [[overfitting|overfitting]].

In a LoRA it looks familiar: all the images come out with the pose and background from the dataset, the face "sticks", and the style breaks when you change the prompt. That is why checkpoints are saved during training and compared afterwards: often the best version is one from the middle, not the last.

For large models, the loss is checked on held-out data that the model did not see during training. As long as it falls along with the training loss, all is well. If the training loss falls while the held-out loss rises, overfitting has begun.

## Common mistakes and myths

**"The more steps, the better."** Only up to a point. After it, the model overfits, and quality on new prompts drops.

**"Low loss means a good model."** A low loss on the training data can simply mean memorization. You need to look at new data and at real results.

**"Learning rate is a minor setting."** It is one of the main settings. A bad value can ruin training even when everything else is set up correctly.

**"The model learns from my chats right away."** Training is a separate, long process. While you are using a model, its weights do not change.

:::summary
1. Training is a loop: batch → prediction → loss → gradient → optimizer step, repeated millions of times.
2. The learning rate sets the step size: it is usually warmed up at the start and lowered toward the end.
3. Overfitting is when the model memorizes the data instead of generalizing; that is why intermediate checkpoints are saved.
:::

Sources: The Llama 3 Herd of Models (https://arxiv.org/abs/2407.21783); ai-toolkit, FLUX LoRA example config (https://github.com/ostris/ai-toolkit); kohya sd-scripts, datasets (https://github.com/kohya-ss/sd-scripts); Decoupled Weight Decay Regularization — AdamW (https://arxiv.org/abs/1711.05101).
