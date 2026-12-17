---
id: dev-terminal
category: dev
title: Terminal without fear
summary: How Terminal and the shell work, which ten commands cover almost all your work with ComfyUI and cloud pods, what PATH and environment variables are, and which commands to be wary of.
minutes: 8
level: 1
diagrams: []
---

## Why you need to know this

Installing [[comfyui|ComfyUI]] by hand, updating nodes, downloading models to a cloud pod, running [[llama-cpp|llama.cpp]], working with agents like [[claude-code|Claude Code]] — all of it is commands in a terminal. The black window with a blinking cursor is scary only at first. In reality it is the same Finder, except that instead of clicks you use short text phrases that you can repeat, save into a script or hand to an agent.

:::analogy
Terminal is talking to your computer over a walkie-talkie. Instead of walking around the building, looking for the right door and pressing buttons, you say a short command — and it gets carried out. You only need to learn a few words and speak clearly.
:::

## Terminal, shell and commands

[[terminal|Terminal]] is the window where you type commands and see the replies. On a Mac it is the Terminal app in the Utilities folder. On cloud pods it is a web terminal in the browser or a connection over [[ssh|SSH]].

The commands inside are carried out by the [[shell|shell]] — a program that understands their language. On a Mac the default is Zsh; on Linux servers it is usually Bash. For simple commands there is almost no difference.

Every program you control from the terminal is a [[cli|CLI]], a command-line interface. A command consists of the program name, a subcommand, arguments and [[command-flags|flags]]:

```bash
hf download [[qwen|Qwen]]/Qwen3-8B --local-dir models/llm
```

Here `hf` is the program, `download` is the subcommand, the model name is the argument, and `--local-dir` is a flag with a value.

## Ten everyday commands

- `pwd` — where am I now.
- `ls -la` — what's in the folder, including hidden files.
- `cd <folder>` — go there; `cd ..` — up one level; `cd ~` — home.
- `mkdir <folder>` — create a folder.
- `cp`, `mv` — copy, move or rename.
- `cat <file>` — show the contents.
- `open .` — open the current folder in Finder.
- `df -h` — how much space is left on the disks.
- `which <program>` — where the program that will run is located.
- `<program> --help` — help.

Three tricks save the most time. The Tab key completes file names. The up arrow brings back previous commands. Ctrl+C stops a running program — for example, the ComfyUI server.

## PATH: why "command not found"

When you type `python3` or `brew`, the shell looks for the program in a list of folders stored in the [[path-variable|PATH]] variable. If the program isn't there, you see "command not found," even if it is installed.

This most often happens right after an installation: the instructions ask you to add a line to the settings file ~/.zshrc or ~/.zprofile. Do that and open a new Terminal window — the shell reads its settings only at startup. On an Apple Silicon Mac, Homebrew lives in /opt/homebrew, and its installer prints the necessary lines at the end.

## Environment variables

[[environment-variable|Environment variables]] are named settings that a program reads at startup. This is how keys and parameters are passed without writing them into the code:

```bash
export HF_TOKEN=hf_...
export HF_HOME=/workspace/hf-cache
```

`export` applies only in the current window and to programs launched from it. To make a variable permanent, put it in ~/.zshrc, and for a project, in a .env file that doesn't go into Git. On cloud pods, variables are set in the template settings.

## Package managers

The most convenient way to install terminal programs on a Mac is through [[homebrew|Homebrew]]: `brew install ffmpeg`, `brew install uv`. Python libraries are installed with [[pip|pip]] or uv, JavaScript tools with npm. These are different levels: Homebrew handles programs on the system, while pip handles libraries inside a Python environment.

## Dangerous commands

Terminal doesn't ask "are you sure you want to delete?" and doesn't put files in the Trash. So there are three rules.

**`rm` deletes immediately.** Be especially careful with `rm -rf`: it deletes a whole folder without asking. Re-read the path before you run it.

**[[sudo|sudo]] means administrator rights.** You need it rarely. `sudo pip install` and `sudo brew` are bad ideas: Homebrew itself warns that you must not use sudo with it.

**`curl … | sh` runs a script from the internet.** Many official tools are installed this way, but do it only for sources you know. With an unfamiliar script, first open and read it — or ask a language model to explain what it does.

## Where to read what went wrong

Almost every program writes [[logs|logs]] — to the terminal window or to a file. When something breaks, look for the first line with the words error or Traceback and what came right before it. `tail -f <file>.log` shows new lines in real time, and `grep -i error <file>.log` finds the lines with errors.

## Common mistakes and myths

**"Terminal is for programmers."** It's just another way to control a computer. Ten commands are enough for most work with neural networks.

**"If a command printed nothing, it didn't work."** The opposite: many commands are silent on success. Messages appear when something is wrong.

**"When I type a password nothing appears — the keyboard must be broken."** That's by design: the characters of a password aren't shown in the terminal. Just type the password and press Enter.

**"You can run a command from the internet without looking."** You can't. Commands with sudo, rm -rf and curl | sh get read first.

:::summary
1. Terminal is the window, the shell is the executor, a command is a program with arguments and flags; Tab, the up arrow and Ctrl+C save the most time.
2. "command not found" is almost always fixed by PATH and a new window, and keys and settings are passed with environment variables.
3. rm, sudo and curl | sh need attention: read what a command does before you run it.
:::

Current as of December 2026. Sources: Terminal User Guide (https://support.apple.com/guide/terminal/welcome/mac); zsh on Mac (https://support.apple.com/en-us/102360); Bash manual (https://www.gnu.org/software/bash/manual/bash.html); Homebrew FAQ (https://docs.brew.sh/FAQ); Hugging Face CLI (https://huggingface.co/docs/huggingface_hub/guides/cli); Hugging Face environment variables (https://huggingface.co/docs/huggingface_hub/package_reference/environment_variables)
