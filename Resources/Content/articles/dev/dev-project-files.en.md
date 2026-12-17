---
id: dev-project-files
category: dev
title: What those files in a repository are
summary: README, requirements.txt, pyproject.toml, package.json, lock files, .gitignore, Dockerfile and compose.yaml — what each file tells you about a project and how to use them to work out how to install and run it.
minutes: 7
level: 1
diagrams: []
---

## Why you need to know this

You open the repository of a new node or tool — and there are a dozen files with unfamiliar names. The good news: most of them are standard, and each answers a specific question. What language is the project in? What does it need? How do you run it? How do you avoid publishing secrets? Once you learn to read these files, you install other people's projects faster and break your own environment less often.

:::analogy
The service files in a repository's root are like the paperwork for a parcel. README is the instructions, requirements.txt is the list of components, a lock file is the exact specification with part numbers, a Dockerfile is a ready-made assembly recipe, and .gitignore is the list of what must not be put in the parcel.
:::

## Where to start: README and LICENSE

[[readme|README]] is the first thing worth reading. It usually has a description, system requirements, installation, a run example and common problems. Most installation errors are solved by carefully reading the Requirements and Installation sections: the needed Python version, the required models and the folders for them.

LICENSE says what you may do with the code. [[open-source-license|Licenses]] like MIT and Apache 2.0 require almost nothing, while GPL and AGPL oblige you to open the code of derived works. No license means no permission to use it.

## A Python project

**[[requirements-txt|requirements.txt]]** is a list of libraries, one per line, often with versions. It is installed with `pip install -r requirements.txt`. Before installing a new node's dependencies into a working [[comfyui|ComfyUI]], look at this file: lines like `torch==…` or `numpy==1.24` can roll back shared libraries and break other nodes.

**[[pyproject-toml|pyproject.toml]]** is the modern description of the whole project: name, version, required Python version, dependencies and tool settings. pip and uv work with it, and the ComfyUI node registry uses it for metadata.

**uv.lock** is a [[lockfile|lock file]] with the exact versions of all packages. `uv sync` installs exactly what is recorded, so the environment can be reproduced on another computer or pod.

**.ipynb** is a [[ipynb|Jupyter notebook]]: cells with code and results. It is opened in JupyterLab, VS Code or Colab.

## A JavaScript project

**[[package-json|package.json]]** is the project's passport: dependencies and commands in the scripts section. A typical launch is `npm install`, then `npm run dev`.

**package-lock.json**, **pnpm-lock.yaml** or **bun.lock** are lock files for different managers.

**[[node-modules|node_modules]]** is a folder with all the installed libraries. It is huge, isn't stored in Git and is recreated by the install command. You can safely delete old node_modules folders if you need space.

## Building and running

A **[[dockerfile|Dockerfile]]** is a recipe for building a Docker image: the base image, installing dependencies, the launch command. This is how templates for cloud pods are made.

**[[docker-compose|compose.yaml]]** starts several containers with one command, `docker compose up -d`. Many services, such as Open WebUI, provide a ready-made file.

A **[[makefile|Makefile]]** is a set of named commands: `make setup`, `make build`. If the README says "run make," the steps are described here.

**CMakeLists.txt** describes how to build a C++ project, for example [[llama-cpp|llama.cpp]].

**.xcodeproj** and **project.yml** are an Apple app project. It is sometimes generated from project.yml with the XcodeGen tool.

## Secrets and junk

**[[gitignore|.gitignore]]** is a list of what Git must not track: .env with keys, model weights, generation results, environment folders. It's best to create it before the first commit: a file that has already made it into the history stays there.

**[[env-file|.env]]** is a file of environment variables, including keys. Next to it there is often a .env.example — a template without real values. Copy it to .env and fill in your own.

**.github/workflows** is a folder with [[github-actions|GitHub Actions]] automation: building and testing on every change. A green checkmark next to a commit on GitHub means the checks passed.

## How to read an unfamiliar project in five minutes

1. README — what it is and how to install it.
2. The files in the root — which language and which package manager.
3. The dependencies file — whether there are dangerous pinned versions.
4. The date of the last commit and the Issues section — whether the project is alive.
5. LICENSE — whether you can use it for your task.

## Common mistakes and myths

**"requirements.txt and a lock file are the same thing."** The first often lists packages without exact versions, while the second pins the exact versions of the entire dependency tree.

**"node_modules needs to be stored in Git."** No, it is restored from package.json and the lock file.

**".env.example can be left alone."** The program reads .env, not the example. Copy the template and fill in your own values.

**"If a file is in .gitignore, the key is safe."** Only if the file wasn't committed earlier. And .gitignore doesn't protect you from sending the key in a chat or in a screenshot.

:::summary
1. README and LICENSE answer "what is it and may I," while the files in the root answer "what language and what to install it with."
2. requirements.txt and pyproject.toml describe Python dependencies, package.json describes JavaScript ones, and lock files pin exact versions.
3. Dockerfile and compose.yaml run a project in containers, while .gitignore and .env keep secrets out of the history.
:::

Current as of December 2026. Sources: About READMEs (https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-readmes); Requirements file format (https://pip.pypa.io/en/stable/reference/requirements-file-format/); Writing pyproject.toml (https://packaging.python.org/en/latest/guides/writing-pyproject-toml/); uv project layout (https://docs.astral.sh/uv/concepts/projects/layout/); package.json (https://docs.npmjs.com/cli/v11/configuring-npm/package-json); gitignore (https://git-scm.com/docs/gitignore); Dockerfile reference (https://docs.docker.com/reference/dockerfile/); Compose application model (https://docs.docker.com/compose/intro/compose-application-model/)
