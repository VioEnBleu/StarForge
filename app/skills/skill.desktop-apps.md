---
name: desktop-apps
description: Build desktop apps - Electron, Tauri, PyWebView, packaging installers, auto-update, tray icons, native features, Windows specifics. Use for any desktop application with a web or Python UI.
license: MIT
---
# Desktop apps

## Choose
- **Tauri** (Rust core + web UI): small binaries, low RAM, secure by default. Good default for new apps.
- **Electron**: biggest ecosystem, Node in the main process, heavier. Use when you need its libraries.
- **PyWebView**: Python backend + HTML UI in the system webview (WebView2 on Windows). Great when the logic is Python (audio, AI, scripts).
- Pure native/terminal UI when no web skills needed (Textual for TUIs).

## Architecture
- UI (web) <-> bridge <-> backend. Keep the bridge small and typed: Tauri commands, Electron IPC with `contextBridge` (contextIsolation on, nodeIntegration off), PyWebView `js_api` class / `window.pywebview.api`.
- Long work off the UI thread: Rust async tasks, worker threads, Python threads/asyncio + events back to the UI.
- Settings in the user config dir (`%APPDATA%` on Windows via platform dirs libs), not next to the exe.

## Windows specifics
- WebView2 runtime (present on Win 11; bundle the bootstrapper for Win 10).
- Code signing avoids SmartScreen warnings; unsigned apps will warn.
- Tray icon, single-instance lock, start with Windows (registry Run key or startup folder), file associations.
- Audio/video/devices: handle device lists changing, permissions.

## Packaging
- Tauri: `tauri build` -> MSI/NSIS. Electron: electron-builder / Forge. PyWebView: PyInstaller/Nuitka (one-folder is more reliable than one-file; include webview + assets), then Inno Setup/NSIS for an installer.
- Auto-update: Tauri updater / electron-updater with signed releases (GitHub releases as feed).

## Check
Test a clean install on a fresh user/VM, check first-run without internet, and memory use after an hour.
