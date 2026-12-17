---
id: comfy-custom-nodes
category: comfyui
title: Custom nodes and Manager: how not to break your install
summary: What custom nodes are, how to install them with Manager, why an install breaks after another pack, and how to keep ComfyUI in working order.
minutes: 7
level: 1
diagrams: [comfy-folders]
---

## Why you need to know this

The ComfyUI core can do a lot, but almost every interesting workflow from the internet uses [[custom-nodes|custom nodes]], which are extensions from the community. Video, face detection, [[gguf|GGUF]] and interface conveniences are all node packs. You cannot do without them. But they are also what breaks an install most often: after yet another pack, ComfyUI stops starting, or half of the graph turns red. A few habits protect you from this almost completely.

## The idea: a pack is someone else's program in your folder

A custom nodes pack is a folder with [[python|Python]] code inside `ComfyUI/custom_nodes`. At start, ComfyUI loads each such folder one by one and registers its nodes. After you install a pack, you need a restart. Then the new nodes appear in the search.

{{diagram:comfy-folders}}

Two important results follow from this.

**Dependencies are shared.** Packs install their Python libraries into the same environment as ComfyUI itself. If two packs need different versions of one library, updating one of them can break the other. The more packs you have, the higher the chance of a conflict.

**The code runs with your rights.** A pack can read and write your files and go to the internet. This is not a sandbox. Almost all popular packs are safe, but installing a random pack with a strange name from an unclear source is a risk.

:::analogy
Custom nodes are like plugins in Blender or browser extensions. Each one adds abilities, but each one is someone else's code, and a dozen extra plugins make the system fragile.
:::

## Manager: installing without a terminal

[[comfyui-manager|ComfyUI-Manager]] is an extension manager that is now part of ComfyUI as an optional part. In [[comfyui-desktop|Desktop]] it is already set up. In a manual install you turn it on with the flag `--enable-manager`. The main functions:
- **Install Missing Custom Nodes** finds which nodes are missing in the open graph and suggests packs;
- **Custom Nodes Manager** lets you search, install, disable and remove packs;
- **Install Models** is a catalog of popular models that downloads them to the right folder;
- **Update All** updates ComfyUI and all packs at once;
- **Snapshot** saves the state of the install so you can roll back to it later.

On servers, [[comfy-cli|comfy-cli]] does the same: `comfy node install` installs a pack with one command, and you can describe the install in a script.

## Someone else's workflow: what to do

1. Open the graph. ComfyUI shows a list of [[missing-nodes|missing nodes]].
2. In Manager, click **Install Missing Custom Nodes**, install the suggested packs and restart ComfyUI.
3. If the nodes are still red, update ComfyUI. Some nodes appear only in newer versions of the core.
4. If that did not help, look at the console. The line "IMPORT FAILED" means that the pack crashed on loading, usually because of dependencies.
5. Check the models. Loaders with a red frame wait for files that you do not have. The links are often in the notes inside the graph.

If the pack is not found in Manager or by searching for the node name, the author of the graph may have used a rare or abandoned pack. Then it is easier to replace this node with a similar one from the core or from a popular pack.

## How not to break your install

- **Make a snapshot before big changes.** Snapshot in Manager saves the state of the install. If an update broke everything, you can roll back. According to the Manager documentation, `Update All` also saves a snapshot by itself.
- **Install only what you need.** A pack for one node from someone else's graph is often easier to replace with a core node.
- **Prefer popular packs.** VideoHelperSuite, KJNodes, rgthree, Impact Pack and GGUF are checked by thousands of users and are quickly updated for new versions.
- **Update on purpose.** Before an important project, do not press Update All. Update when you have time to check everything.
- **Disable, do not delete.** If you suspect a pack, disable it in Manager and restart. This is a quick way to find the cause.
- **Different tasks, different installs.** For experiments it is useful to keep a separate copy of ComfyUI, so you do not risk the working one.

:::tip
On a rented server, the install does not live long. Describe it with a comfy-cli script: which packs and models to install. Then a new pod is set up in minutes and always in the same way.
:::

## Myths and mistakes

- **"Manager installs only checked code."** Manager is a convenient installer, not an antivirus. It has security levels in its settings, but the responsibility for choosing a pack is yours.
- **"More packs means more abilities."** It also means more conflicts. A working install with a dozen needed packs is better than a "combine" of a hundred.
- **"A red node means the workflow is broken."** Usually a pack or a model is just missing. You fix this by installing, not by rebuilding the graph.
- **"An update is always for the better."** A new version of a pack can change the inputs of nodes, and old graphs stop working.

:::summary
1. A custom nodes pack is someone else's code in the custom_nodes folder with shared dependencies. The more packs, the higher the risk of conflicts.
2. Manager installs, updates and disables packs, and finds the missing nodes for someone else's workflow.
3. Make a snapshot before updating, install only what you need and keep a separate copy for experiments.
:::

Current as of December 2026. Sources: ComfyUI-Manager (https://github.com/Comfy-Org/ComfyUI-Manager), ComfyUI installation guide (https://github.com/Comfy-Org/ComfyUI/blob/master/docs/installation.md).
