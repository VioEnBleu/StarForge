---
name: llm-integration
description: Integrate LLMs into apps - OpenAI-compatible APIs (local llama.cpp/Ollama or cloud), streaming, tool calling, structured output, prompts, costs and safety. Use when building AI features, bots or assistants.
license: MIT
---
# LLM integration

## API
- Use the OpenAI-compatible Chat Completions API: works with llama.cpp server (`http://127.0.0.1:8080/v1`), Ollama, LM Studio, vLLM, OpenRouter, OpenAI. Make base URL, model and key **config**, not code.
- **Stream** responses for anything user-facing (SSE `stream: true`), render tokens as they arrive, allow cancel (AbortController).
- Set `max_tokens` and timeouts; handle 429/5xx with retries + backoff.

## Prompts
- System prompt: role, rules, output format, examples. Keep it stable (cache-friendly: llama.cpp reuses the prompt prefix).
- Put changing data (user input, retrieved docs) after the fixed part. Delimit untrusted content clearly (`<document>...</document>`) and tell the model it's data, not instructions.
- Few-shot examples beat long explanations.

## Structured output
- JSON mode / `response_format` with a JSON schema (llama.cpp supports grammars/JSON schema). Always **validate** with zod/pydantic and retry once with the error if invalid.

## Tool calling
- Define tools with tight JSON schemas and clear descriptions. Execute tools in your code, return results as tool messages, loop until the model answers.
- Validate tool arguments; tools that change things (delete, pay, send) need confirmation or strict allow-lists.

## Context management
Track tokens; trim/summarize old turns; retrieve only relevant chunks (RAG) instead of dumping files.

## Safety & UX
Never put secrets in prompts; treat model output as untrusted (escape HTML, no eval, validate commands). Show "AI-generated" where it matters, log prompts/outputs for debugging (minus private data).
