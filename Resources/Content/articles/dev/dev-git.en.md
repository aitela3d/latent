---
id: dev-git
category: dev
title: Git and GitHub in plain terms
summary: What a repository, commit, branch and pull request are, how to update and roll back custom nodes with git, and why Git is the main safety net when working with coding agents.
minutes: 8
level: 1
diagrams: [git-flow]
---

## Why you need to know this

[[comfyui|ComfyUI]] and almost all custom nodes live on GitHub. Models on [[hugging-face|Hugging Face]] are stored in Git-based repositories. Coding agents make commits and open pull requests. Even if you don't write code, you constantly clone, update and sometimes roll back other people's projects. Understanding a few words from the Git world turns this from shamanism into clear actions.

:::analogy
Git is a time machine for a project folder, with a detailed log. Every snapshot is labeled: who changed what, when and why. You can return to any moment in the past or live through an alternative branch of events, and then decide whether to keep it or forget it.
:::

## The key words

[[git|Git]] is a program that stores a project's history of changes. It was created by Linus Torvalds in 2005 for developing the Linux kernel, and today it is the standard for any code.

A [[repository|repository]] is a project folder together with its whole history. It can be local, on your Mac, or remote, on GitHub.

A [[commit|commit]] is a saved snapshot of changes with a description. Every commit has a unique hash like a1b2c3d, which you can use to go back to it.

A [[branch|branch]] is a separate line of changes. The main one is usually called main, and in older projects master.

[[github|GitHub]] is a service where Git repositories are stored and worked on together: discussions, proposed changes, releases, automatic checks.

## The path of one change

{{diagram:git-flow}}

The project lives on GitHub. You make a [[clone|clone]] — a copy with the full history on your computer. For a task you create a branch, so you don't touch the main version. You save each finished step as a commit. Then you send the branch to GitHub with the push command and open a [[pull-request|pull request]] — a proposal to merge the changes into main. There you can see the [[diff|diff]], and discussion and checks take place. After that the branch is merged, and everyone else gets the change with their own `git pull`.

## What will be useful to you right now

**Installing a node by hand.** You clone it into the custom_nodes folder, install the dependencies and restart ComfyUI:

```bash
cd ComfyUI/custom_nodes
git clone https://github.com/<author>/<node>
pip install -r <node>/requirements.txt
```

**Updating.** In the ComfyUI or node folder, run `git pull` — only the changes are fetched.

**Rolling back a broken update.** `git log --oneline` shows the history. You find the commit where everything worked and switch to it: `git checkout a1b2c3d`. To return to the latest version, use `git checkout main` and `git pull`.

**Finding a solution to a problem.** The [[issue|Issues]] section on the repository page is the first place to search. Search by the text of the last line of the error, including closed discussions.

**Downloading a ready-made program.** The Releases section on the right of the repository page: it holds built files for Mac, Windows and Linux and notes on what changed.

## Git and agents

A coding agent can rewrite a dozen files in a minute — and break them just as fast. Git makes this safe. The rule is simple: before giving an agent a task, commit the working state. If you don't like the result, go back to the commit.

A good practice is to assign the task in a separate branch. When the agent is done, look at the diff: were only the necessary files changed, did anything important disappear, are there keys in the code. If everything is fine, merge into main.

## Conflicts

If two branches changed the same lines in different ways, Git doesn't guess which version is right and stops with a [[merge-conflict|merge conflict]]. The markers `<<<<<<<`, `=======` and `>>>>>>>` appear in the file. You need to keep the right version, delete the markers and finish the merge. If you're not sure, `git merge --abort` puts everything back as it was.

To run into conflicts less often during `git pull`, don't edit by hand files in folders you update through git — for example, the code of the nodes themselves. Keep your own settings separately.

## Large files

Git handles large binary files badly: every version stays in the history forever. That is why model weights, videos and generation results don't go into plain Git. For them there is [[git-lfs|Git LFS]] and Hugging Face's Xet storage, and in your own projects such files are listed in [[gitignore|.gitignore]]. The same goes for .env files with keys: a secret that was once committed stays in the history even after you delete it.

## Common mistakes and myths

**"Git and GitHub are the same thing."** Git is a program on your computer, and it works without the internet. GitHub is a service where repositories are stored.

**"Downloading a ZIP is the same as cloning."** A ZIP is a snapshot with no history. A clone can be updated with `git pull` and rolled back.

**"I deleted the file with the key in a new commit, so the key is safe."** No: the key stays in the history. The only reliable action is to revoke the key and issue a new one.

**"git push --force is a normal way to fix an error."** It overwrites history on the server and can erase other people's work. If an agent suggests a force push, ask why.

:::summary
1. A repository is a project with history, a commit is a snapshot, a branch is a separate line, a pull request is a proposal to merge changes.
2. git clone, git pull and git checkout to a particular commit cover installing, updating and rolling back nodes.
3. Commit before an agent works and review the diff afterward; keys and large files don't go into Git.
:::

Current as of December 2026. Sources: A Short History of Git (https://git-scm.com/book/en/v2/Getting-Started-A-Short-History-of-Git); git-merge (https://git-scm.com/docs/git-merge); About pull requests (https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/proposing-changes-to-your-work-with-pull-requests/about-pull-requests); About releases (https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases); Git LFS (https://git-lfs.com/); Hugging Face repositories (https://huggingface.co/docs/hub/repositories)
