---
id: dev-project-files
category: dev
title: Что за файлы в репозитории
summary: README, requirements.txt, pyproject.toml, package.json, lock-файлы, .gitignore, Dockerfile и compose.yaml — какой файл что говорит о проекте и как по ним понять, как его поставить и запустить.
minutes: 7
level: 1
diagrams: []
---

## Зачем это знать

Открываешь репозиторий новой ноды или инструмента — а там десяток файлов с непонятными именами. Хорошая новость: большая часть из них — стандартные, и каждый отвечает на конкретный вопрос. На каком языке проект? Что ему нужно? Как его запустить? Как не опубликовать секреты? Научившись читать эти файлы, ты ставишь чужие проекты быстрее и реже ломаешь своё окружение.

:::analogy
Служебные файлы в корне репозитория — как документы на посылку. README — инструкция, requirements.txt — список комплектующих, lock-файл — точная спецификация с номерами деталей, Dockerfile — готовый рецепт сборки, а .gitignore — опись того, что в посылку класть нельзя.
:::

## С чего начать: README и LICENSE

[[readme|README]] — первое, что стоит прочитать. Обычно там описание, требования к системе, установка, пример запуска и частые проблемы. Большая часть ошибок установки решается внимательным чтением разделов Requirements и Installation: нужная версия Python, обязательные модели и папки для них.

LICENSE говорит, что можно делать с кодом. [[open-source-license|Лицензии]] вроде MIT и Apache 2.0 почти ничего не требуют, а GPL и AGPL обязывают открывать код производных работ. Нет лицензии — нет разрешения на использование.

## Python-проект

**[[requirements-txt|requirements.txt]]** — список библиотек по одной на строку, часто с версиями. Ставится командой `pip install -r requirements.txt`. Прежде чем ставить зависимости новой ноды в рабочий [[comfyui|ComfyUI]], загляни в этот файл: строки вроде `torch==…` или `numpy==1.24` могут откатить общие библиотеки и сломать другие ноды.

**[[pyproject-toml|pyproject.toml]]** — современное описание проекта целиком: имя, версия, нужная версия Python, зависимости и настройки инструментов. С ним работают pip и uv, а реестр нод ComfyUI использует его для метаданных.

**uv.lock** — [[lockfile|lock-файл]] с точными версиями всех пакетов. `uv sync` ставит ровно то, что записано, — так окружение повторяется на другом компьютере или поде.

**.ipynb** — [[ipynb|ноутбук Jupyter]]: ячейки с кодом и результатами. Открывают в JupyterLab, VS Code или Colab.

## JavaScript-проект

**[[package-json|package.json]]** — паспорт проекта: зависимости и команды в разделе scripts. Типичный запуск — `npm install`, затем `npm run dev`.

**package-lock.json**, **pnpm-lock.yaml** или **bun.lock** — lock-файлы для разных менеджеров.

**[[node-modules|node_modules]]** — папка со всеми установленными библиотеками. Огромная, в Git не хранится и пересоздаётся командой установки. Старые node_modules можно смело удалять, если нужно место.

## Сборка и запуск

**[[dockerfile|Dockerfile]]** — рецепт сборки Docker-образа: базовый образ, установка зависимостей, команда запуска. Так делают шаблоны для облачных подов.

**[[docker-compose|compose.yaml]]** — запуск нескольких контейнеров одной командой `docker compose up -d`. Многие сервисы вроде Open WebUI дают готовый файл.

**[[makefile|Makefile]]** — набор именованных команд: `make setup`, `make build`. Если README говорит «запусти make», шаги описаны здесь.

**CMakeLists.txt** — описание сборки проекта на C++, например [[llama-cpp|llama.cpp]].

**.xcodeproj** и **project.yml** — проект приложения Apple. Его иногда генерируют из project.yml инструментом XcodeGen.

## Секреты и мусор

**[[gitignore|.gitignore]]** — список того, что Git не должен отслеживать: .env с ключами, веса моделей, результаты генераций, папки окружений. Создавать его стоит до первого коммита: файл, который уже попал в историю, там и останется.

**[[env-file|.env]]** — файл с переменными окружения, в том числе с ключами. Часто рядом лежит .env.example — шаблон без настоящих значений. Скопируй его в .env и впиши свои.

**.github/workflows** — папка с автоматизацией [[github-actions|GitHub Actions]]: сборка и тесты при каждом изменении. Зелёная галочка у коммита на GitHub значит, что проверки прошли.

## Как читать незнакомый проект за пять минут

1. README — что это и как ставить.
2. Файлы в корне — какой язык и какой менеджер пакетов.
3. Файл зависимостей — нет ли опасных жёстких версий.
4. Дата последнего коммита и раздел Issues — живой ли проект.
5. LICENSE — можно ли использовать для твоей задачи.

## Частые ошибки и мифы

**«requirements.txt и lock-файл — одно и то же».** Первый часто перечисляет пакеты без точных версий, второй фиксирует точные версии всего дерева зависимостей.

**«node_modules нужно хранить в Git».** Нет, её восстанавливают по package.json и lock-файлу.

**«.env.example можно не трогать».** Программа читает .env, а не пример. Скопируй шаблон и впиши свои значения.

**«Раз файл есть в .gitignore, ключ в безопасности».** Только если файл не был закоммичен раньше. И .gitignore не защищает от отправки ключа в чат или на скриншот.

:::summary
1. README и LICENSE отвечают на «что это и можно ли», файлы в корне — на «какой язык и чем ставить».
2. requirements.txt и pyproject.toml описывают зависимости Python, package.json — JavaScript, lock-файлы фиксируют точные версии.
3. Dockerfile и compose.yaml запускают проект в контейнерах, а .gitignore и .env держат секреты вне истории.
:::

Актуально на декабрь 2026. Источники: About READMEs (https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/customizing-your-repository/about-readmes); Requirements file format (https://pip.pypa.io/en/stable/reference/requirements-file-format/); Writing pyproject.toml (https://packaging.python.org/en/latest/guides/writing-pyproject-toml/); uv project layout (https://docs.astral.sh/uv/concepts/projects/layout/); package.json (https://docs.npmjs.com/cli/v11/configuring-npm/package-json); gitignore (https://git-scm.com/docs/gitignore); Dockerfile reference (https://docs.docker.com/reference/dockerfile/); Compose application model (https://docs.docker.com/compose/intro/compose-application-model/)
