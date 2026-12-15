"""
title: Auto Compactor
author: Vio's Lair (Starforge)
version: 1.5.0
description: Claude/OpenCode-style auto-compaction. When a chat gets close to the model's context limit, older messages are summarized by the model itself and replaced by that summary; recent messages stay word-for-word. The stored chat is never modified, and the summary is cached per chat so it is only rebuilt when needed.
"""

import hashlib
import json
import os
import re
import time
from typing import Any, Optional

import httpx
from pydantic import BaseModel, Field

SUMMARY_TAG = "[COMPACTED CONVERSATION SUMMARY]"

SUMMARIZER_PROMPT = """You compress long conversations between a user and an AI assistant so the assistant can keep working without the full history.

Write a dense, factual summary in the same language as the conversation. Keep:
- the user's goals, preferences, constraints and decisions (and who decided what)
- project facts: names, paths, file names, versions, commands, settings, IDs, URLs, numbers
- what was done, what works, what failed and why, current status and open problems
- important code: keep exact function/class names and short critical snippets; describe the rest
- the next steps that were agreed
Drop: greetings, repetition, abandoned ideas (unless the reason matters), long outputs that can be regenerated.
Use short headings and bullet points. Do not invent anything. Do not address the user. Be brief: every line must carry a fact."""


class Filter:
    class Valves(BaseModel):
        priority: int = Field(default=0, description="Filter order (lower runs first).")
        api_base: str = Field(default="http://127.0.0.1:8080/v1", description="OpenAI-compatible endpoint used to write summaries.")
        api_key: str = Field(default="sk-local", description="API key for the endpoint (any value for llama.cpp).")
        summary_model: str = Field(default="", description="Model id for summaries. Empty = same model as the chat.")
        context_limit: int = Field(default=262144, description="Context size of the model, in tokens (match $Context in config.ps1).")
        trigger_ratio: float = Field(default=0.80, description="Compact when the request is estimated above this share of the context.")
        keep_recent_tokens: int = Field(default=20000, description="Most recent part of the chat kept word-for-word.")
        summary_max_tokens: int = Field(default=1500, description="Max length of each new summary part (written token by token - the slow part of compacting).")
        summary_consolidate_tokens: int = Field(default=6000, description="When the summary parts together get longer than this, they are merged into one shorter summary.")
        chunk_tokens: int = Field(default=40000, description="Long histories are summarized in chunks of this size (rolling summary).")
        extra_tokens: int = Field(default=8000, description="Tokens the chat page adds after this filter (tool definitions, skills, its own prompts). Counted when deciding to compact.")
        chars_per_token: float = Field(default=3.2, description="Token estimate: characters per token (lower = more cautious).")
        timeout_seconds: int = Field(default=1800, description="Max time for one summary request.")
        show_status: bool = Field(default=True, description="Show 'Compacting...' status in the chat.")
        prune_old_tool_output: bool = Field(default=True, description="Replace tool results (file dumps, web pages) older than the last few turns with a short note. Big speed win for tool-heavy chats.")
        keep_tool_results: int = Field(default=6, description="How many of the most recent tool results stay complete (older ones become a short note).")
        prune_step_tokens: int = Field(default=30000, description="Old tool results are trimmed in batches once this many tokens of them pile up. Batches keep the start of the chat unchanged between turns, so the model doesn't re-read it every time.")
        debug: bool = Field(default=True, description="Write one diagnostic line per request to the Open WebUI log (logs\\openwebui.out.log).")

    def __init__(self):
        self.valves = self.Valves()

    # ------------------------------------------------------------------ helpers
    def _storage_dir(self) -> str:
        base = os.environ.get("DATA_DIR") or os.getcwd()
        d = os.path.join(base, "compactor")
        os.makedirs(d, exist_ok=True)
        return d

    def _load(self, chat_id: str) -> Optional[dict]:
        p = os.path.join(self._storage_dir(), f"{chat_id}.json")
        try:
            with open(p, "r", encoding="utf-8") as f:
                return json.load(f)
        except (OSError, ValueError):
            return None

    def _save(self, chat_id: str, data: dict) -> None:
        p = os.path.join(self._storage_dir(), f"{chat_id}.json")
        tmp = p + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False)
        os.replace(tmp, p)

    @staticmethod
    def _text(content: Any) -> str:
        if isinstance(content, str):
            return content
        if isinstance(content, list):
            parts = []
            for p in content:
                if isinstance(p, dict):
                    if p.get("type") == "text":
                        parts.append(p.get("text", ""))
                    elif p.get("type") in ("image_url", "input_image"):
                        parts.append("[image]")
            return "\n".join(parts)
        return "" if content is None else str(content)

    def _msg_tokens(self, m: dict) -> int:
        n = len(self._text(m.get("content")))
        if m.get("tool_calls"):
            n += len(json.dumps(m["tool_calls"], ensure_ascii=False))
        if isinstance(m.get("content"), list):
            n += sum(3000 for p in m["content"] if isinstance(p, dict) and p.get("type") in ("image_url", "input_image"))
        return int(n / self.valves.chars_per_token) + 8

    def _tokens(self, msgs: list) -> int:
        return sum(self._msg_tokens(m) for m in msgs)

    @staticmethod
    def _fingerprint(msgs: list) -> str:
        h = hashlib.sha256()
        for m in msgs:
            h.update((m.get("role", "") + "\x00").encode())
            c = m.get("content")
            h.update((c if isinstance(c, str) else json.dumps(c, sort_keys=True, ensure_ascii=False)).encode("utf-8", "replace"))
            h.update(b"\x01")
        return h.hexdigest()

    @staticmethod
    def _clean_for_summary(text: str) -> str:
        # drop hidden reasoning blocks Open WebUI keeps in assistant messages
        text = re.sub(r"<details[^>]*type=\"reasoning\"[^>]*>.*?</details>", "", text, flags=re.S)
        text = re.sub(r"<think>.*?</think>", "", text, flags=re.S)
        # tool calls stored by Open WebUI: keep only "which tool was called", not the dumped results
        text = re.sub(r'<details[^>]*type="tool_calls"[^>]*?name="([^"]*)"[^>]*>.*?</details>', r"[used tool: \1]", text, flags=re.S)
        text = re.sub(r'<details[^>]*type="tool_calls"[^>]*>.*?</details>', "[used a tool]", text, flags=re.S)
        return text.strip()

    def _render(self, msgs: list) -> str:
        out = []
        for m in msgs:
            role = m.get("role", "?")
            t = self._clean_for_summary(self._text(m.get("content")))
            if m.get("tool_calls"):
                calls = ", ".join(
                    f"{c.get('function', {}).get('name', '?')}({c.get('function', {}).get('arguments', '')[:300]})"
                    for c in m["tool_calls"] if isinstance(c, dict)
                )
                t = (t + f"\n[called tools: {calls}]").strip()
            if role == "tool" and len(t) > 1500:
                t = t[:1000] + "\n[... tool output truncated ...]\n" + t[-300:]
            if t:
                out.append(f"### {role.upper()}\n{t}")
        return "\n\n".join(out)

    @staticmethod
    def _prune_text(text: str) -> str:
        def short(m):
            tag = m.group(0)
            name = re.search(r'name="([^"]*)"', tag[:2000])
            return f'[earlier tool call: {name.group(1) if name else "tool"} - full output removed to save context; call it again if needed]'
        return re.sub(r'<details[^>]*type="tool_calls"[^>]*>.*?</details>', short, text, flags=re.S)

    @staticmethod
    def _tool_indexes(convo: list) -> list:
        return [i for i, m in enumerate(convo)
                if m.get("role") == "tool"
                or (m.get("role") == "assistant" and isinstance(m.get("content"), str) and 'type="tool_calls"' in m["content"])]

    def _next_prune_upto(self, convo: list, prune_upto: int) -> int:
        """Batched pruning: move the 'trimmed up to here' line only when enough untrimmed old tool output piled up.
        Between moves, the start of the chat stays byte-identical, so llama.cpp reuses its cache instead of re-reading."""
        tool_idx = self._tool_indexes(convo)
        k = self.valves.keep_tool_results
        protected = tool_idx[-k:] if k > 0 else []
        boundary = protected[0] if protected else len(convo)
        pending = [i for i in tool_idx if prune_upto <= i < boundary]
        if pending and sum(self._msg_tokens(convo[i]) for i in pending) >= self.valves.prune_step_tokens:
            return boundary
        return prune_upto

    def _prune_old_tools(self, convo: list, prune_upto: int) -> list:
        """Shrink tool results before index `prune_upto`."""
        tool_idx = set(self._tool_indexes(convo))
        out = []
        for i, m in enumerate(convo):
            if i in tool_idx and i < prune_upto:
                if m.get("role") == "tool":
                    t = self._text(m.get("content"))
                    if len(t) > 400:
                        m = dict(m); m["content"] = t[:300] + "\n[... old tool output removed to save context - call the tool again if needed ...]"
                else:
                    m = dict(m); m["content"] = self._prune_text(m["content"])
            out.append(m)
        return out

    def _cut_index(self, convo: list) -> int:
        """Where the word-for-word tail starts (~keep_recent_tokens). Cuts only at a user message or at the
        start of an assistant round, so a tool call is never separated from its result."""
        acc, idx = 0, len(convo)
        for i in range(len(convo) - 1, -1, -1):
            acc += self._msg_tokens(convo[i])
            idx = i
            if acc >= self.valves.keep_recent_tokens:
                break
        while idx < len(convo) and convo[idx].get("role") not in ("user", "assistant"):
            idx += 1
        return min(idx, len(convo))

    async def _ask(self, client, model: str, system: str, user: str, max_tokens: int) -> str:
        payload = {
            "model": model,
            "messages": [{"role": "system", "content": system}, {"role": "user", "content": user}],
            "max_tokens": max_tokens,
            "temperature": 0.3,
            "stream": False,
            # no thinking for summaries: thinking tokens are slow to generate and get thrown away anyway
            "chat_template_kwargs": {"enable_thinking": False, "reasoning_effort": "off"},
        }
        url = self.valves.api_base.rstrip("/") + "/chat/completions"
        headers = {"Authorization": f"Bearer {self.valves.api_key}"}
        r = await client.post(url, headers=headers, json=payload)
        if r.status_code >= 400:            # model/template without these switches: retry plain
            payload.pop("chat_template_kwargs", None)
            r = await client.post(url, headers=headers, json=payload)
        r.raise_for_status()
        msg = r.json()["choices"][0]["message"]
        text = (msg.get("content") or "").strip()
        text = re.sub(r"<think>.*?</think>", "", text, flags=re.S).strip()
        if not text:
            raise RuntimeError("empty summary returned")
        return text

    async def _summarize(self, previous: str, msgs: list, model: str, emit) -> str:
        """Summarize only the NEW messages and append that part to the existing summary (short output = fast).
        The parts are merged into one only when they grow past summary_consolidate_tokens."""
        summary = previous
        # rolling chunks
        chunks, cur, cur_t = [], [], 0
        for m in msgs:
            t = self._msg_tokens(m)
            if cur and cur_t + t > self.valves.chunk_tokens:
                chunks.append(cur)
                cur, cur_t = [], 0
            cur.append(m)
            cur_t += t
        if cur:
            chunks.append(cur)

        async with httpx.AsyncClient(timeout=self.valves.timeout_seconds) as client:
            for n, chunk in enumerate(chunks, 1):
                if emit and len(chunks) > 1:
                    await emit(f"Compacting conversation... part {n}/{len(chunks)}")
                user = f"<conversation_part>\n{self._render(chunk)}\n</conversation_part>\n\n"
                if summary:
                    user += (f"<summary_so_far>\n{summary}\n</summary_so_far>\n\n"
                             "Summarize ONLY what is new in <conversation_part> (the summary so far is already kept). "
                             "Don't repeat facts already in it; note any decision or fact that changed.")
                else:
                    user += "Write the summary."
                part = await self._ask(client, model, SUMMARIZER_PROMPT, user, self.valves.summary_max_tokens)
                summary = (summary.rstrip() + "\n\n---\n" + part) if summary else part
                if len(summary) / self.valves.chars_per_token > self.valves.summary_consolidate_tokens:
                    if emit:
                        await emit("Compacting conversation... merging the summary")
                    summary = await self._ask(
                        client, model, SUMMARIZER_PROMPT,
                        f"<summary_parts>\n{summary}\n</summary_parts>\n\nMerge these summary parts (oldest first) into one "
                        "shorter summary. Later parts override earlier ones. Keep every fact still relevant.",
                        int(self.valves.summary_consolidate_tokens * 0.6))
        return summary

    @staticmethod
    def _tail(convo: list, cut: int) -> list:
        """Messages kept word-for-word; if the user's latest request was compacted away (long tool loop), keep it first."""
        tail = convo[cut:]
        if not any(m.get("role") == "user" for m in tail):
            last_user = next((m for m in reversed(convo[:cut]) if m.get("role") == "user"), None)
            if last_user:
                tail = [last_user] + tail
        return tail

    def _apply(self, system_msgs: list, summary: str, tail: list) -> list:
        block = f"{SUMMARY_TAG}\nEarlier parts of this conversation were compacted to save context. Summary of everything before the messages below:\n\n{summary}"
        if system_msgs:
            first = dict(system_msgs[0])
            first["content"] = self._text(first.get("content")).rstrip() + "\n\n" + block
            sys_out = [first] + system_msgs[1:]
        else:
            sys_out = [{"role": "system", "content": block}]
        return sys_out + tail

    # ------------------------------------------------------------------ main
    async def inlet(self, body: dict, __user__: Optional[dict] = None, __metadata__: Optional[dict] = None,
                    __event_emitter__=None) -> dict:
        msgs = body.get("messages") or []
        if len(msgs) < 4:
            return body

        async def emit(text: str, done: bool = False):
            if __event_emitter__ and self.valves.show_status:
                await __event_emitter__({"type": "status", "data": {"description": text, "done": done}})

        meta = __metadata__ or body.get("metadata") or {}
        chat_id = meta.get("chat_id") or body.get("chat_id")
        if not chat_id:
            first_user = next((self._text(m.get("content")) for m in msgs if m.get("role") == "user"), "")
            chat_id = "anon-" + hashlib.sha1(first_user.encode("utf-8", "replace")).hexdigest()[:16]
        chat_id = re.sub(r"[^A-Za-z0-9_-]", "_", str(chat_id))

        n_sys = 0
        while n_sys < len(msgs) and msgs[n_sys].get("role") == "system":
            n_sys += 1
        system_msgs, convo = msgs[:n_sys], msgs[n_sys:]
        raw_tokens = self._tokens(msgs)
        orig_convo = convo                      # fingerprints use the untouched history (stable cache keys)
        state = self._load(chat_id) or {}
        if self.valves.prune_old_tool_output:
            pu = state.get("prune_upto", 0)
            if not (0 < pu <= len(orig_convo) and state.get("prune_fp") == self._fingerprint(orig_convo[:pu])):
                pu = 0
            new_pu = self._next_prune_upto(orig_convo, pu)
            if new_pu != pu or state.get("prune_upto", 0) != pu:
                state["prune_upto"], state["prune_fp"] = new_pu, self._fingerprint(orig_convo[:new_pu])
                self._save(chat_id, state)
            if new_pu:
                convo = self._prune_old_tools(orig_convo, new_pu)
                msgs = system_msgs + convo
                body["messages"] = msgs
        model = self.valves.summary_model or body.get("model") or ""
        limit = int(self.valves.context_limit * self.valves.trigger_ratio) - self.valves.extra_tokens

        covered, summary = 0, ""
        if state and 0 < state.get("covered", 0) <= len(convo) and state.get("fp") == self._fingerprint(orig_convo[: state["covered"]]):
            covered, summary = state["covered"], state.get("summary", "")

        current = self._apply(system_msgs, summary, self._tail(convo, covered)) if covered else msgs
        if self.valves.debug:
            roles = {}
            for m in msgs:
                roles[m.get("role", "?")] = roles.get(m.get("role", "?"), 0) + 1
            biggest = max((len(self._text(m.get("content"))) for m in msgs), default=0)
            tooltags = sum(self._text(m.get("content")).count('type="tool_calls"') for m in msgs)
            print(f"[compactor] chat={chat_id} msgs={len(msgs)} roles={roles} raw_tokens={raw_tokens} est_tokens={self._tokens(current)} "
                  f"limit={limit} covered={covered} biggest_msg_chars={biggest} tool_blocks={tooltags} "
                  f"body_keys={sorted(k for k in body.keys() if k != 'messages')}", flush=True)
        if self._tokens(current) < limit:
            if covered:
                body["messages"] = current      # keep using the same compacted prefix (cache-friendly)
            return body

        cut = self._cut_index(convo)
        if cut <= covered:
            return body

        before = self._tokens(current)
        await emit("Compacting conversation... (the model is summarizing older messages)")
        t0 = time.time()
        try:
            summary = await self._summarize(summary, convo[covered:cut], model, emit)
        except Exception as e:  # never break the chat because of the compactor
            await emit(f"Compaction failed ({type(e).__name__}): sending the full history", done=True)
            print(f"[compactor] FAILED chat={chat_id} after {time.time() - t0:.0f}s: {type(e).__name__}: {e}", flush=True)
            return body

        state.update({"covered": cut, "fp": self._fingerprint(orig_convo[:cut]), "summary": summary,
                      "updated": int(time.time())})
        self._save(chat_id, state)
        body["messages"] = self._apply(system_msgs, summary, self._tail(convo, cut))
        after = self._tokens(body["messages"])
        await emit(f"Compacted {cut} messages: ~{before:,} -> ~{after:,} tokens in {time.time() - t0:.0f}s", done=True)
        if self.valves.debug:
            print(f"[compactor] compacted chat={chat_id} {before} -> {after} tokens, covered={cut}, took {time.time() - t0:.0f}s", flush=True)
        return body
