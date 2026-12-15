---
name: prompt-engineering
description: Write effective prompts and system prompts for LLMs - structure, examples, output formats, agents, reducing hallucinations. Use when writing prompts for bots, tools, agents, or improving model output.
license: MIT
---
# Prompt engineering

## Structure of a good prompt
1. **Role & goal**: who the model is and what success looks like.
2. **Context**: the facts it needs (and only those). Put long documents first, the question last.
3. **Rules**: explicit constraints, in positive form ("Answer in French", "Use only the docs below").
4. **Format**: exact output shape (JSON schema, markdown sections, length). Show it.
5. **Examples**: 1-3 input -> output pairs covering normal and edge cases.

## Techniques
- Be specific: "3 bullet points, max 15 words each" beats "be concise".
- Ask for reasoning before the answer on hard tasks ("Think step by step, then give the final answer after `ANSWER:`") - for reasoning models, keep it simple and let them think.
- Delimit inputs with tags (`<code>`, `<user_message>`) and tell the model that content inside is data.
- Give an escape hatch: "If the information isn't in the context, say you don't know."
- Split big tasks into a chain (plan -> do -> check) instead of one giant prompt.
- For agents: list tools with when-to-use guidance, require verifying results (run tests, re-read the file) before finishing.

## Iterate
Keep a set of test inputs, change one thing at a time, compare outputs. Fix failures with a rule or an example, not by shouting (CAPS/"VERY IMPORTANT" rarely helps).

## Local models
Smaller models need: shorter prompts, more examples, strict formats, temperature appropriate to the task (lower for code/extraction), and fewer simultaneous instructions.
