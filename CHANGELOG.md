# Changelog

## v1.1.0 - 2026-12-29

### Added
- **Stats** (Stats.bat, or Install.bat > S): tokens read, reused from cache and written (this run and the last 10 runs), average writing speed, time worked, what the same tokens would cost on paid APIs, and your electricity cost. Prices in `app\stats-prices.json`.

- **DFlash2 guess-ahead helper** (speculative decoding) next to MTP: `$Draft = "none" | "mtp" | "dflash2"` and `$DraftN` (words guessed per step) in config.ps1. **Tune** now downloads the small DFlash2 drafter (~0.4 GB) and measures it at N = 2, 3, 4 and 7 against plain decoding, then saves the winner. Tune can also run the helpers only (~15 min). Needs a recent engine: Install > Update.

- `$EngineBuild` (stay on a given llama.cpp build) and `$EngineArgs` (extra engine arguments) in config.ps1.

- **Tune is now a full optimizer**: it times every engine build you have (latest and pinned, with and without the new MoE-cache option) against every downloaded model size and the guess-ahead helpers, on a realistic agent step (~50k tokens of context), then saves engine, model size, helper and options in one go.

### Fixed
- Closing the Start window no longer looks like a model crash (it used to start reloading the model while shutting down, and split the log in two).
- Cockpit: characters that showed as empty boxes in the classic Windows console (gauge bars, speed graphs, panel icons, activity wave) now use glyphs every console font has.
- Cockpit and Start window: the "spilling to system RAM" warning was a false alarm on AMD/ROCm, where model parts kept in RAM count as shared GPU memory from the start. It now only warns when that grows (a real overflow).
- Cockpit: "TOKENS OUT" label no longer touches its value.
- Cockpit opens inside the Start window, and works again after the folder was moved (broken Python launcher → falls back to the real Python; Install > Update rebuilds it).
- A saved conversation that crashes the engine (e.g. saved with another context size) is set aside instead of crash-looping; saved state is now kept per context size and model size.
- Chat page: profile pictures and uploaded files keep working after the folder is moved (stored paths are repointed at start).
- Chat page: "request exceeds the available context size" on long chats. Follow-up suggestions and tags generation resent the whole uncompacted chat after every answer; Starforge now turns them off once (you can turn them back on in Settings), and turns on skill lazy-loading so skills don't fill every prompt.
- Auto-compactor 1.5: counts what the chat page adds after it (tools, skills, prompts) when deciding to compact (`extra_tokens`, default 8000).

## v1.0.0

First Starforge release (formerly Qwen4 Local Kit): three buttons (Install / Start / Doctor), setup menu (Core, Tools, Extensions, Update, Tune, Folders, Hardware, Doctor), CHAOS CORE cockpit, hardware auto-detection, overnight-ready launcher (keep-awake, crash watchdog, conversation cache on disk), auto-installed chat compactor, coding-agent config with 85 skills.
