---
id: comfy-how-it-works
category: comfyui
title: How ComfyUI turns a graph of nodes into an image
summary: What happens between pressing Run and getting a finished file: the server, graph validation, the queue, execution order and the cache.
minutes: 6
level: 1
diagrams: [comfy-folders]
---

## Why you need to know this

[[comfyui|ComfyUI]] looks like a board with rectangles and wires. While everything works, you do not need to look inside. But when something goes wrong, you need to understand what happens under the hood. Examples are a red frame on a node, "the model is not in the list", or a second run that does nothing. Then you can read the error in a minute instead of spending an evening on forums.

The good news is that ComfyUI is simple inside. It has only four parts: the server, the interface in the browser, the folders with models, and the graph.

## The idea: a graph is a recipe

A [[workflow|workflow]] is a graph of [[node|nodes]]. Each node does one operation: load a model, encode text, run the denoising steps, save an image. A node has inputs and outputs, called [[socket|sockets]]. [[link|Links]] carry data from the output of one node to the input of another.

Data is typed. The `MODEL` wire carries the diffusion model, `CLIP` carries the text encoder, `CONDITIONING` carries the encoded prompt, `LATENT` carries the latent, and `IMAGE` carries pixels. The color of a socket shows its type, and ComfyUI does not let you connect incompatible inputs. The parameters you type by hand, such as seed, number of steps or file name, are [[widget|widgets]].

:::analogy
A graph is like a kitchen with a recipe card. Each node is a cook with one operation. The wires pass prepared items from one table to the next. A cook starts work only after all the items have arrived.
:::

## What happens after you press Run

1. **The interface builds the job.** The interface in the browser converts the graph to [[api-format|API format]]: for each node, its class and the values of its inputs. Node positions, colors and groups are not included.
2. **The server checks the graph.** The job goes to the ComfyUI server. This is a [[python|Python]] program that listens on [[port-8188|port 8188]] by default. The server checks that all nodes exist, that required inputs are connected, and that the selected files are in the folders. If something is wrong, the node gets a red frame and the job does not start.
3. **The job joins the [[queue|queue]].** If you press Run five times, you get five jobs, and they run in order. You can change the graph right away: the queue keeps a snapshot from the moment you pressed Run.
4. **The executor walks the graph.** It does not go from left to right. It starts at the output nodes, for example [[save-image|Save Image]], and goes back along the wires to collect everything they need. A node that does not lead to any output does not run at all.
5. **The result is saved.** The image goes to the `output` folder, and the whole graph is written into its metadata. This is why you can drag a [[png|PNG]] back into the window and get the [[png-workflow|original workflow]].

The diagram shows where the models, input images and results are stored.

{{diagram:comfy-folders}}

## The cache: why the second run is faster

The server remembers the results of nodes. On the next run, it executes again only the nodes whose inputs changed, and everything after them. If you change the [[seed|seed]], then [[ksampler|KSampler]], the decoder and saving run again, but model loading and prompt encoding come from the cache. If you change the prompt, text encoding is added. The models stay in memory and are not loaded again.

This gives a rule: if nothing changed in the graph, pressing Run again does nothing, because the result already exists. To get a new image, something must change. Most often this is the seed. For this, the seed has a randomize mode: after each job is queued, it changes the value by itself.

The cache also has a downside: memory is occupied by models that are no longer needed. The cards [[execution-cache|execution cache]] and [[oom|OOM]] explain how to free memory.

## Where you will meet this

- **A red frame on a node.** This is a validation error from step 2: a file is not selected, a file is not found in the folder, or a required input is not connected. The error text names the exact input.
- **Red nodes after loading someone else's workflow.** These are [[missing-nodes|missing nodes]]: the graph refers to [[custom-nodes|custom nodes]] that you do not have. ComfyUI shows you a list of them.
- **A model is not in the list.** The file is in the wrong folder. Each loader node sees only its own subfolder in `models`.
- **Disabled parts of a graph.** [[bypass|Bypass]] passes data around a node. It is useful for removing something temporarily, for example a LoRA. [[mute|Mute]] turns the node off completely: everything that only this node needs is not computed either.
- **A cloud server.** A rented GPU runs the same server. You open its interface in the browser, and the graph runs on the remote graphics card.

## Myths and mistakes

- **"ComfyUI is a model."** No. ComfyUI is a shell that runs models. The model and the settings decide the quality of the image.
- **"The graph runs from left to right."** The position of nodes on the canvas changes nothing. Only the wires set the order.
- **"The more nodes, the better the result."** A big graph is harder to debug. Start with an official [[templates|template]] and add nodes one at a time.
- **"Pressing Run again recalculates everything."** No. Without changes, ComfyUI takes the result from the cache.

:::summary
1. A workflow is a graph of nodes connected by typed wires. The interface sends it to the server in API format.
2. The server checks the graph, puts it in the queue and runs only what the output nodes need.
3. The cache recalculates only the changed nodes, so you must change at least the seed to get a new image.
:::
