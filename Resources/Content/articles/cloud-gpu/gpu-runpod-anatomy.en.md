---
id: gpu-runpod-anatomy
category: cloud-gpu
title: "Anatomy of a pod: disks, ports, templates"
summary: What a RunPod pod is made of (a template, a container, three kinds of disks, HTTP and TCP ports) and what survives a stop, a restart and a deletion. So you don't lose models or pay for things you don't need.
minutes: 9
level: 2
diagrams: [runpod-pod-anatomy]
---

## Why you need to know this

The most common misfortune for a RunPod newcomer: everything worked in the evening, then in the morning you start the pod and the models are gone, custom nodes won't load, or the pod started without a GPU. Almost always the cause is not knowing which part of a pod is temporary and which is permanent.

Once you understand how a [[pod|pod]] is put together, most of these surprises disappear. You will also see where the money goes while a pod sits idle.

## A pod is a container with a GPU

A pod is not a whole virtual computer but a [[container|container]] running on someone else's server. You get the entire GPU and a share of the CPU and memory. Inside is Linux and the software from a [[docker-image|Docker image]].

:::analogy
A pod is like a rented workshop in a big building. The machines and electricity come from the building's owner. The workbench with a standard set of tools is set up the same for everyone from a blueprint: that is the template. You keep your own materials in a personal locker: that is /workspace. If you leave something on the workbench, by morning the cleaner will have put it back to its original state.
:::

{{diagram:runpod-pod-anatomy}}

## The template: what a pod is built from

A [[pod-template|template]] is the recipe for a pod. It specifies:

- which Docker image to run, for example one with [[comfyui|ComfyUI]] and PyTorch for a particular CUDA version;
- default disk sizes;
- where to mount the persistent volume, usually /workspace;
- which ports to open: 8188 for ComfyUI, 8888 for JupyterLab, 22 for SSH;
- environment variables and the startup command.

The main thing to check in a template is the CUDA version. For [[blackwell|Blackwell]] cards such as the RTX 5090 you need an image built for [[cuda|CUDA]] 12.8 or newer, otherwise PyTorch won't see the GPU as compatible.

## Three kinds of disks

This is where most data loss happens.

**[[container-disk|Container disk]]** is the container's file system: everything outside /workspace. It is wiped when the pod is stopped. This is where system packages go, along with anything you installed with [[pip|pip]] without a virtual environment in /workspace. And, most insidiously, the [[hugging-face|Hugging Face]] cache by default: ~/.cache/huggingface.

**[[volume-disk|Volume disk]]** is a persistent disk at /workspace. It survives a stop and disappears when the pod is deleted. It costs $0.10 per GB per month while the pod is running and $0.20 while it is stopped.

**[[network-volume|Network volume]]** is a network volume independent of the pod. It attaches in place of the volume disk at the same /workspace, survives the pod's deletion, and costs $0.09 per GB per month on the standard tier. It is tied to a single data center and available only in Secure Cloud.

A practical rule: keep everything valuable (models, workflows, results, the [[python|Python]] virtual environment) in /workspace. If you use Hugging Face, set the HF_HOME variable to a path inside /workspace or download models with the --local-dir flag.

## Ports: how you get inside

A service on the pod listens on an internal port. There are two ways to expose it to the outside.

**HTTP through a proxy.** RunPod gives you a link like https://POD_ID-8188.proxy.runpod.net. This is the easiest route to ComfyUI and JupyterLab: the links are in the Connect menu. The limitations: the connection goes through Cloudflare with a 100-second timeout (a long request gets a 524 error), and the link is public, so anyone who knows it can open it. More in the [[proxy-url|proxy URL]] card.

**TCP over a public IP.** A direct port with no middleman. The external number usually differs from the internal one: for example, 17445 outside and 22 inside. This is how full [[ssh|SSH]] works, with file copying via scp and rsync, as well as [[ssh-tunnel|tunnels]] that let you open ComfyUI on your Mac at localhost. Pods do not support UDP.

There is also Basic SSH through the RunPod proxy, with no public IP but also no file copying, and a [[web-terminal|web terminal]] right in the browser.

## Lifecycle: what survives each action

- **Restart**: a reboot of the container on the same machine. The GPU stays yours, so this is a safe way to restart a hung process.
- **Stop**: the GPU is released and GPU billing stops. The container disk is wiped, /workspace stays. You pay for the disk at the stopped-pod rate.
- **Start**: the pod gets a GPU again on the same machine. If another customer has taken it in the meantime, the pod will start with zero GPUs: your data is intact, but you can't work.
- **Terminate**: the pod is deleted completely, along with the volume disk. A network volume stays.

Two conclusions follow. Before Terminate, download everything you need. And if it matters to be guaranteed to come back to the same machine after a Stop, either don't stop the pod for a short break, or keep your data on a network volume so you can create a new pod in the same data center when needed.

## A typical workflow

1. Create a pod: GPU, template, size of the volume disk or a network volume.
2. Open ComfyUI via the link in Connect, and a terminal via SSH or the web terminal.
3. Download models to /workspace, fastest with the [[hf-download|hf download]] command.
4. Work. Run long processes in [[tmux|tmux]] so they don't depend on your connection.
5. Collect your results: through JupyterLab, [[runpodctl|runpodctl]] or rsync.
6. Stop if you'll be back soon, or Terminate if you're done.

## Common mistakes and myths

**"Stop is like turning off a computer: everything is saved."** Only /workspace is saved. Everything outside it is lost.

**"A stopped pod is free."** For a stopped pod's volume disk you pay twice as much as for a running one. A hundred gigabytes is about $20 a month.

**"The ComfyUI link is secret."** It is public. Knowing the pod ID is the only protection.

**"A pod always comes back with the same GPU."** After a Stop, another customer may take the card. Restart carries no such risk, Start does.

:::summary
1. A pod is a container built from a template: everything outside /workspace is temporary and is wiped on Stop.
2. A volume disk lives until Terminate, a network volume outlives the pod; both are billed even while stopped.
3. The HTTP proxy is the easiest access but public and with a 100-second timeout; for SSH and files you need a TCP port.
:::

Current as of December 2026. Sources: Runpod — Pods overview (https://docs.runpod.io/pods/overview); Runpod — Pricing (https://www.runpod.io/pricing); Runpod — Manage Pods (https://docs.runpod.io/pods/manage-pods); Runpod — Pricing for Pods (https://docs.runpod.io/pods/pricing); Runpod — Expose ports (https://docs.runpod.io/pods/configuration/expose-ports); Runpod — Use SSH (https://docs.runpod.io/pods/configuration/use-ssh); Runpod — Network volumes (https://docs.runpod.io/storage/network-volumes); Runpod — Templates (https://docs.runpod.io/pods/templates/overview).
