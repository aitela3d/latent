---
id: dev-api
category: dev
title: "API: how programs talk to each other"
summary: What happens when an app calls a neural network through an API — HTTP, endpoint, key, JSON, response codes, streaming and webhooks — and how to tell from an error code what to do.
minutes: 8
level: 1
diagrams: [api-request-response]
---

## Why you need to know this

Almost everything you do with neural networks outside your own computer goes through an API: chat apps, generation on cloud services, [[openrouter|OpenRouter]], agents, even the Run button in [[comfyui|ComfyUI]] is a request to the ComfyUI server's API. When something doesn't work, the server's response usually says directly what's wrong: wrong key, out of credits, too many requests. You just need to be able to read it.

:::analogy
An API is the service window at an office. You submit an application in a strict form, show your pass, and get back a result with a stamp: "done," "filled in incorrectly," "no access" or "come back later." You don't need to know what goes on behind the window.
:::

## How a single request works

{{diagram:api-request-response}}

An [[api|API]] is a set of rules by which one program asks another to do something. In the AI world it is almost always a web API that works over [[http|HTTP]], or more precisely over encrypted HTTPS.

Every call is a [[request-response|"request — response"]] pair. A request has four parts:

- **Address** — the [[endpoint|endpoint]], a specific action: for example, `https://openrouter.ai/api/v1/chat/completions`.
- **Method** — most often POST, "send and execute." More in the card on [[http-methods|HTTP methods]].
- **Headers** — service lines, the main one being `Authorization: Bearer <key>`.
- **Body** — data in [[json|JSON]]: the model, messages, parameters.

The server checks the key, balance and limits, does the work and returns a status code and a response body — also JSON.

## The API key

An [[api-key|API key]] is a secret string by which the service recognizes you and charges your account. It is a password tied to a wallet. The rules are simple:

- Store the key in a password manager, an environment variable or a .env file, but not in code, screenshots or shared workflows.
- Create a separate key for each app and set spending limits if the service allows it.
- If a key leaks, revoke it right away in the service's dashboard and create a new one.

Some connections work without a key, through [[oauth|OAuth]]: you click "Allow" on the service's own page, and the app gets temporary access with limited permissions.

## Response codes: what to do

A [[status-codes|status code]] is a three-digit number in the response. The first digit immediately tells you whose problem it is.

- **2xx** — success.
- **4xx** — an error in the request. Repeating it is pointless; you need to fix it.
  - 400 — wrong parameters or broken JSON.
  - 401 — no key, or the key is wrong.
  - 402 — for OpenRouter and some other services it means you are out of credits.
  - 403 — the key is valid, but you have no access to this model or feature.
  - 404 — no such address or model: check for typos and an extra /v1.
  - 429 — too many requests. Wait and try again.
- **5xx** — a problem on the server. Wait and retry with a pause; [[anthropic|Anthropic]] uses a separate code, 529, for overload.

The body of an error response almost always contains an explanation in English — read it first of all.

## Streaming responses

Language models generate text token by token, and waiting for the end takes a long time. So APIs can send the response in pieces through [[sse|SSE]] — a stream of events from the server. That is how text appears word by word in chat apps. For live progress, ComfyUI uses a [[websocket|WebSocket]] — a persistent connection over which the server reports which node is running and how many steps have passed.

## Long tasks and webhooks

Video generation can take minutes, and keeping a request open that long is inconvenient. So the service immediately returns a job number, and you get the result in one of two ways:

1. **Polling** — asking for the status every few seconds.
2. A **[[webhook|webhook]]** — giving the service your address, and it sends you the result itself when it's ready.

[[runpod|RunPod]] Serverless, for example, has the addresses `/run` for asynchronous jobs, `/runsync` for synchronous ones and `/status` for checking.

## Compatible APIs

Many services copy the format of the [[openai|OpenAI]] API. So the same program can talk to OpenRouter, a local Ollama or LM Studio — you only need to change the base address. More in the card on the [[openai-compatible-api|OpenAI-compatible API]]. For convenient work from code, services release [[sdk|SDKs]] — libraries that build the requests, insert the key and retry them on failures.

## Common mistakes and myths

**"I'll open the API address in a browser and see the response."** A browser sends GET, while most neural network endpoints accept only POST with JSON. You'll get 405 or 404.

**"429 means I've been blocked."** It's a temporary limit. Wait, lower the request rate, and everything will work.

**"A key in a web page's code is hidden."** Frontend code is downloaded into the browser, and anyone can read it. Keys are stored only on the server.

**"If a request failed, you have to keep repeating it until it goes through."** Only 429 and 5xx get retried, with a growing pause. 4xx errors won't go away with retries.

:::summary
1. An API call is an HTTP request: endpoint, method, a header with the key and JSON in the body; the response is a status code and JSON.
2. 4xx — fix the request, 429 and 5xx — wait and retry; keep an API key like the password to your wallet.
3. Streaming text arrives through SSE, ComfyUI progress through WebSocket, and long tasks by polling or a webhook.
:::

Current as of December 2026. Sources: RFC 9110 HTTP Semantics (https://www.rfc-editor.org/rfc/rfc9110.html); MDN HTTP status (https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Status); OpenRouter authentication (https://openrouter.ai/docs/api-reference/authentication); OpenRouter errors (https://openrouter.ai/docs/api-reference/errors); Anthropic errors (https://docs.anthropic.com/en/api/errors); ComfyUI server routes (https://docs.comfy.org/development/comfyui-server/comms_routes); RunPod send requests (https://docs.runpod.io/serverless/endpoints/send-requests)
