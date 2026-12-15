# Starforge – advanced guide

Everything beyond the basic install. Start with the README first.

## How Starforge adapts to each PC

Install → Core (or Install → 7 Hardware) looks at the PC and writes `config.ps1`:

| Detected | Chosen |
|---|---|
| NVIDIA card | CUDA engine |
| AMD card + AMD **HIP SDK** installed | ROCm engine (reads prompts ~2× faster than Vulkan) |
| AMD without HIP SDK, Intel Arc, other | Vulkan engine |
| No usable graphics card | processor-only engine (slow) |
| VRAM + RAM | model size: Q6_K (51 GB, best) → Q4_K_M (37 GB) → IQ2_XXS (22 GB, smallest) |

If the engine can't see the graphics card, the installer falls back to Vulkan by itself.
AMD owners: install "AMD HIP SDK for Windows", reboot, then Install → 7 (Hardware) → 4 (Update).

## Settings (`config.ps1`)

Edit with Notepad, then restart Start.bat. The most useful ones:

| Setting | What it does |
|---|---|
| `$ModelName` | the AI's name in the Start window |
| `$Context` | conversation memory in tokens. More = longer chats but slower and more memory. 131072 is plenty |
| `$ReasoningEffort` | how much it thinks first: `xhigh` / `high` / `low` / `off`. `low` = faster agent steps |
| `$UBatch`, `$KvType`, `$UseMTP` | speed settings – let **Install → 5 (Tune)** pick them |
| `$CacheRamMB` | RAM that keeps recent conversations ready (no full re-read when switching chats) |
| `$KeepAwake`, `$AutoRestart` | for long unattended runs (see below) |
| `$Dashboard` | `cockpit`: the CHAOS CORE cockpit opens in its own window · `simple`: no cockpit, the Start window shows a text dashboard |
| `$AllowedFolders`, `$ProjectRoots` | folders the files tool may use – easier with **Install → 6 (Folders)** |

Install → 7 (Hardware) rewrites the hardware part but keeps your name, folders and tuned values.

## Chat page tips (Open WebUI)

Settings are in the avatar menu (bottom-left) → **Settings** (or `Ctrl` + `.`). Admin options are lower in the list.

1. **Fewer interruptions:** Settings → **Interface** → turn off *Title*, *Tags* and *Follow-up* generation and *Autocomplete*. Each of those is an extra request to the model, which then re-reads your chat.
2. **Your AI:** Workspace → **Models** → ✏️ – name, avatar, **System Prompt**, and **Advanced Params → Function Calling: Native** (needed for tools). Save & Update.
3. **Auto-compaction:** installed and switched on automatically from the second start (after your account exists). Its settings: Settings → **Functions** → Auto Compactor → ⚙️. `context_limit` = when to compact (default: up to 65,536 tokens, the fast zone).
4. **Skills:** Workspace → **Skills** → Import → the `skill.*.md` files in `app\skills`.

Example system prompt:
```
You are <name>, my local assistant.
My projects live in D:\Projects (one folder per project).
When a question is about my code, use the files tool: list, search and read the relevant files before answering. Never guess file contents.
Keep edits minimal and say what you changed. Answer in the language I write in.
```

## Coding agent (like Claude Code)

Install **OpenCode** (https://opencode.ai/download). Starforge already configured it: provider "Starforge (local)", 85 skills, working rules (`AGENTS.md`), live library docs (Context7).
Open a project folder and ask it to build or fix things. Put an `AGENTS.md` in each project (stack, build command, rules).

## Long / overnight runs

- Use **OpenCode** for long unattended work: it compacts its own conversation at ~98k tokens and never times out on long prompts.
- Start the task with: *"work autonomously, keep PROGRESS.md updated"* – the agent rules tell it to keep a checklist it can resume from after compaction, never stop to ask, and change approach after 3 failures.
- Start.bat keeps the PC awake, restarts the model if it crashes (max 5 per hour), and saves the conversation cache to disk so a restart doesn't re-read everything.
- Long conversations are always slower than short ones (this model can't use flash attention yet): compacting early keeps it fast.

## Tools (Install → 2)

- **Web search** needs **Docker Desktop**: install it from docker.com (keep *Per-user* + *WSL 2*), turn on *Start Docker Desktop when you sign in*. If "WSL missing": PowerShell (admin) → `wsl --install`, reboot.
  Keep Docker small so the model has the RAM – create `C:\Users\<you>\.wslconfig`:
  ```ini
  [wsl2]
  memory=4GB
  processors=4
  swap=2GB
  ```
  then `wsl --shutdown` and restart Docker Desktop.
- **Files tool** needs **Node.js LTS** (nodejs.org).
- Then follow **docs\TOOLS.md** (2 minutes in the chat page).

## Extensions (Install → 3)

- **unslop** – a skill that makes the coding agent design cleaner, less generic interfaces (CC BY 4.0, github.com/heydamir/unslop).
- **Strix** – an AI security scanner (Apache-2.0, github.com/usestrix/strix) driven by your local model. Install → 9. **Only scan things you own** or have written permission to test.

## Files and folders

| Path | What |
|---|---|
| `app\scripts\` | all the PowerShell behind the three buttons (`menu`, `install-*`, `start`, `doctor`, `tune`, `folders`...) |
| `app\console\` | the full-screen cockpit (key C in the Start window) |
| `app\webui\` | the auto-compactor for the chat page and its installer |
| `app\opencode\` | coding agent template + working rules |
| `app\skills\` | 85 skills for the coding agent and the chat page |
| `data\models\` | the model files |
| `data\engine\` | llama.cpp builds (one folder per engine type) |
| `data\webui\` | **your chats, account and chat-page settings** – back this up |
| `data\venv\`, `data\cache\` | Python environments and download caches (safe to delete: Install → 4 rebuilds them) |
| `data\logs\` | logs of the current run; `old\` keeps the last 10 runs |
| `data\kvcache\` | the last conversation's state, restored at start |

## Troubleshooting

Run **Doctor.bat** first: it finds most problems and says what to do.

| Symptom | Fix |
|---|---|
| "request exceeds the available context size" | Chat too long: new chat, or wait for the compactor (second start), or raise `$Context` |
| First answer in a long chat takes minutes | It re-reads the whole chat once after a restart; the dashboard shows the progress |
| Dashboard says "spilling … to RAM" | Graphics memory overflow: lower `$Context`, close other GPU apps |
| Dashboard shows VRAM ~2–4 GB while answering | Running on the processor: GPU driver / HIP SDK problem → Doctor.bat |
| "invalid argument: ...gguf" at start | Path problem: move Starforge to e.g. `D:\Starforge` |
| "Port 8080 is already used" | Start.bat already open elsewhere, or LM Studio / Ollama running |
| Chat page doesn't start | Install → 4 (Update) rebuilds it; chats in `data\webui` are kept |
| Tools don't respond | Start.bat running? `http://127.0.0.1:8000/files/docs` opens? Function Calling = Native? |
| Games stutter | Press Q in Start.bat before gaming |
