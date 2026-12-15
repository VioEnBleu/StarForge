"""
STARFORGE cockpit  -  spaceship-style live console for the local model (llama-server).

Reads llama-server's log + HTTP API, system stats (psutil) and GPU stats (Windows CIM probe).
Keys: q quit · w open Open WebUI · l open llama.cpp UI · f open logs folder · c clear mission log
"""
from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
import threading
import time
import webbrowser
from collections import deque
from dataclasses import dataclass, field
from datetime import datetime
from pathlib import Path

import httpx
import psutil
from rich.text import Text
from textual.app import App, ComposeResult
from textual.containers import Grid, Horizontal, Vertical
from textual.widgets import Digits, Footer, RichLog, Sparkline, Static
from textual.renderables import sparkline as _sparkline_renderable

_sparkline_renderable.Sparkline.BARS = "  ▄▄▄███"   # only glyphs every Windows console font has

ROOT = Path(__file__).resolve().parent

# ---------------------------------------------------------------- log parsing
RE_LAUNCH = re.compile(r"launch_slot_: id\s+(\d+) \| task (\d+)")
RE_PP = re.compile(r"\| task (\d+) \| prompt processing, n_tokens =\s*(\d+), progress = ([\d.]+).*?/\s*([\d.]+) tokens per second")
RE_TG = re.compile(r"\| task (\d+) \| n_gen =\s*(\d+), tg =\s*([\d.]+) t/s")
RE_PEVAL = re.compile(r"\| task (\d+) \| prompt eval time =\s*([\d.]+) ms /\s*(\d+) tokens.*?([\d.]+) tokens per second\)")
RE_EVAL = re.compile(r"\| task (\d+) \|\s+eval time =\s*([\d.]+) ms /\s*(\d+) tokens.*?([\d.]+) tokens per second\)")
RE_DRAFT = re.compile(r"draft acceptance = ([\d.]+)")
RE_STOP = re.compile(r"\| task (\d+) \| stop processing: n_tokens = (\d+)")
RE_MODEL = re.compile(r"loading model '([^']+)'")
RE_CTX = re.compile(r"n_slots = (\d+), n_ctx_slot = (\d+)")
RE_LISTEN = re.compile(r"listening on (http\S+)")
RE_ERR = re.compile(r"\s(E|ERR)\s|error|failed|exception", re.I)


@dataclass
class State:
    model: str = "-"
    n_slots: int = 0
    n_ctx: int = 0
    server: str = "OFFLINE"          # OFFLINE / LOADING / ONLINE
    phase: str = "IDLE"              # IDLE / INTAKE / THRUST
    task: str = "-"
    progress: float = 0.0
    cur_pp: float = 0.0
    cur_tg: float = 0.0
    n_gen: int = 0
    ctx_used: int = 0
    requests: int = 0
    tok_in: int = 0
    tok_out: int = 0
    draft: float | None = None
    last_summary: str = "-"
    recent: deque = field(default_factory=lambda: deque(maxlen=6))
    tg_hist: deque = field(default_factory=lambda: deque([0.0] * 60, maxlen=60))
    pp_hist: deque = field(default_factory=lambda: deque([0.0] * 60, maxlen=60))
    tg_peak: float = 0.0
    pp_peak: float = 0.0
    tg_samples: list = field(default_factory=list)
    started: float = field(default_factory=time.time)
    last_activity: float = 0.0
    # system
    cpu: float = 0.0
    ram_used: float = 0.0
    ram_total: float = 0.0
    llama_rss: float = 0.0
    vram_used: float | None = None
    vram_total: float | None = None
    shared_used: float | None = None
    shared_base: float | None = None
    gpu_util: float | None = None


class LogTail:
    """Incrementally reads llama-server.log, survives restarts (truncation)."""

    def __init__(self, path: Path):
        self.path = path
        self.pos = 0
        self.buf = ""

    def seed(self, max_bytes: int = 200_000) -> list[str]:
        try:
            return self._seed(max_bytes)
        except OSError:
            return []

    def _seed(self, max_bytes: int) -> list[str]:
        if not self.path.exists():
            return []
        size = self.path.stat().st_size
        with open(self.path, "r", encoding="utf-8", errors="replace") as f:
            f.seek(max(0, size - max_bytes))
            data = f.read()
            self.pos = f.tell()
        lines = data.splitlines()
        return lines[1:] if size > max_bytes else lines

    def read_new(self) -> list[str]:
        try:
            return self._read_new()
        except OSError:                           # file locked/rotating: try again next tick
            return []

    def _read_new(self) -> list[str]:
        if not self.path.exists():
            return []
        size = self.path.stat().st_size
        if size < self.pos:                      # server restarted -> new log
            self.pos, self.buf = 0, ""
        if size == self.pos:
            return []
        with open(self.path, "r", encoding="utf-8", errors="replace") as f:
            f.seek(self.pos)
            data = f.read()
            self.pos = f.tell()
        data = self.buf + data
        lines = data.split("\n")
        self.buf = lines.pop()                    # keep partial line
        return [l.rstrip("\r") for l in lines]


# ---------------------------------------------------------------- GPU probe (Windows)
GPU_PROBE = r"""
$ErrorActionPreference = 'SilentlyContinue'
$total = $null
Get-ItemProperty 'HKLM:\SYSTEM\ControlSet001\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}\0*' |
  ForEach-Object { $v = $_.'HardwareInformation.qwMemorySize'; if ($v -and $v -gt $total) { $total = [double]$v } }
while ($true) {
  $mem = Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUAdapterMemory |
         Sort-Object DedicatedUsage -Descending | Select-Object -First 1
  $eng = Get-CimInstance Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine
  $util = 0
  if ($eng) {
    $groups = $eng | Where-Object { $_.Name -match 'engtype_(3D|Compute)' } |
      Group-Object { ($_.Name -replace '^.*?(luid_\w+?_phys_\d+).*?engtype_(\w+).*$', '$1_$2') }
    foreach ($g in $groups) { $s = ($g.Group | Measure-Object UtilizationPercentage -Sum).Sum; if ($s -gt $util) { $util = $s } }
  }
  $o = @{ ded = [double]$mem.DedicatedUsage; shared = [double]$mem.SharedUsage; util = [math]::Min(100, $util); total = $total }
  ($o | ConvertTo-Json -Compress)
  Start-Sleep -Milliseconds 1500
}
"""


def start_gpu_probe(state: State) -> None:
    if os.name != "nt":
        return

    def run():
        try:
            p = subprocess.Popen(
                ["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", GPU_PROBE],
                stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True,
                creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0),
            )
            for line in p.stdout:
                try:
                    d = json.loads(line)
                except ValueError:
                    continue
                state.vram_used = d.get("ded") or 0.0
                state.shared_used = d.get("shared") or 0.0
                if state.shared_base is None:
                    state.shared_base = state.shared_used
                state.gpu_util = d.get("util") or 0.0
                if d.get("total"):
                    state.vram_total = d["total"]
        except OSError:
            pass

    threading.Thread(target=run, daemon=True).start()


# ---------------------------------------------------------------- rendering helpers
GB = 1024 ** 3


def bar(frac: float | None, width: int = 26, high_ok: bool = False) -> Text:
    t = Text()
    if frac is None:
        t.append("░" * width, style="#2a3b4d")
        t.append("  n/a", style="#4f6b85")
        return t
    frac = max(0.0, min(1.0, frac))
    filled = round(frac * width)
    if high_ok:   # e.g. VRAM: llama.cpp fills it on purpose, full = good
        color = "#3cf2c4" if frac < 0.985 else "#ffb347"
    else:
        color = "#3cf2c4" if frac < 0.7 else "#ffb347" if frac < 0.9 else "#ff4f6d"
    t.append("█" * filled, style=f"bold {color}")
    t.append("░" * (width - filled), style="#2a3b4d")
    t.append(f" {frac * 100:5.1f}%", style=color)
    return t


def gauge_line(label: str, frac: float | None, detail: str, high_ok: bool = False) -> Text:
    t = Text()
    t.append(f" {label:<8}", style="bold #7fd8ff")
    t.append_text(bar(frac, high_ok=high_ok))
    t.append(f"  {detail}", style="#8aa4bd")
    return t


def kv(label: str, value: str, vstyle: str = "#e6f1ff") -> Text:
    t = Text()
    t.append(f" {label:<11}", style="#4f8fbf")
    t.append(value, style=vstyle)
    return t


BANNER_BIG = [
    "███████╗████████╗ █████╗ ██████╗ ███████╗ ██████╗ ██████╗  ██████╗ ███████╗ ",
    "██╔════╝╚══██╔══╝██╔══██╗██╔══██╗██╔════╝██╔═══██╗██╔══██╗██╔════╝ ██╔════╝ ",
    "███████╗   ██║   ███████║██████╔╝█████╗  ██║   ██║██████╔╝██║  ███╗█████╗   ",
    "╚════██║   ██║   ██╔══██║██╔══██╗██╔══╝  ██║   ██║██╔══██╗██║   ██║██╔══╝   ",
    "███████║   ██║   ██║  ██║██║  ██║██║     ╚██████╔╝██║  ██║╚██████╔╝███████╗ ",
    "╚══════╝   ╚═╝   ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝      ╚═════╝ ╚═╝  ╚═╝ ╚═════╝ ╚══════╝ ",
]
BANNER_SMALL = [
    "┏━┓╺┳╸┏━┓┏━┓┏━╸┏━┓┏━┓┏━╸┏━╸  ",
    "┗━┓ ┃ ┣━┫┣┳┛┣╸ ┃ ┃┣┳┛┃╺┓┣╸   ",
    "┗━┛ ╹ ╹ ╹╹┗╸╹  ┗━┛╹┗╸┗━┛┗━╸  ",
    "                             ",
    "                             ",
    "                             ",
]


def make_banner(gpu: str, backend: str) -> str:
    short = re.sub(r"\((?:r|tm)\)", "", gpu, flags=re.I)
    short = re.sub(r"(?i)\b(nvidia|geforce|amd|radeon|intel|graphics)\b", "", short)
    short = re.sub(r"\s+", " ", short).strip() or gpu
    sub = f"{backend} · {short}".lower()[:24]
    box = ["┌─ CHAOS CORE ─────────────┐",
           "│ local inference reactor  │",
           f"│ {sub:<24} │",
           "└──────────────────────────┘",
           "",
           ""]
    try:
        width = os.get_terminal_size().columns
    except OSError:
        width = 120
    art = BANNER_BIG if width >= 140 else BANNER_SMALL      # big logo only when the window is wide enough
    return "\n".join(a + b for a, b in zip(art, box))

SPIN = ["|", "/", "-", "\\"]
_WAVE = "░░▒▒▓▓██▓▓▒▒░░"
RADAR = [_WAVE[k:] + _WAVE[:k] for k in range(len(_WAVE))]


# ---------------------------------------------------------------- app
class StarforgeConsole(App):
    TITLE = "STARFORGE // cockpit"
    CSS = """
    Screen { background: #05080d; color: #cfe6ff; }
    #banner { height: 7; color: #3cf2c4; content-align: left middle; padding: 0 1; }
    #topbar { height: 7; }
    #clock { width: 34; height: 7; content-align: right middle; padding: 0 2; color: #7fd8ff; }
    Grid#main { grid-size: 3 2; grid-columns: 1fr 1fr 1fr; grid-rows: 13 1fr; grid-gutter: 0 1; padding: 0 1; }
    .panel { border: heavy #1f6f8b; border-title-color: #3cf2c4; border-title-style: bold;
             border-subtitle-color: #4f8fbf; background: #070d15; padding: 0 1; }
    .panel:focus-within { border: heavy #3cf2c4; }
    #reactor { }
    .speed Sparkline { height: 6; margin: 0 0; }
    #thrust Sparkline > .sparkline--max-color { color: #3cf2c4; }
    #thrust Sparkline > .sparkline--min-color { color: #0f4c5c; }
    #intake Sparkline > .sparkline--max-color { color: #ffb347; }
    #intake Sparkline > .sparkline--min-color { color: #5c3a0f; }
    .bignum { height: 2; content-align: left middle; }
    #tg_digits { color: #3cf2c4; text-style: bold; width: auto; }
    #pp_digits { color: #ffb347; text-style: bold; width: auto; }
    .digitrow { height: 3; }
    .unit { width: auto; height: 3; content-align: left bottom; padding: 0 1; }
    #systems { column-span: 2; }
    #missionlog { background: #070d15; border: heavy #1f6f8b; border-title-color: #3cf2c4; scrollbar-size: 1 1; }
    #telemetry { }
    Footer { background: #0a1520; color: #7fd8ff; }
    """
    BINDINGS = [
        ("q", "quit", "Disengage"),
        ("w", "webui", "Open WebUI"),
        ("l", "llamaui", "llama.cpp UI"),
        ("f", "folder", "Logs folder"),
        ("c", "clear", "Clear log"),
    ]

    def __init__(self, log_path: Path, url: str, webui: str, name: str = "", gpu: str = "gpu", backend: str = ""):
        super().__init__()
        self.display_name = name
        self.banner = make_banner(gpu, backend)
        self.st = State()
        self.tail = LogTail(log_path)
        self.url = url.rstrip("/")
        self.webui = webui
        self.log_path = log_path
        self.tick = 0
        self.client = httpx.Client(timeout=1.5)
        self._seeding = True

    # ---------- layout
    def compose(self) -> ComposeResult:
        with Horizontal(id="topbar"):
            yield Static(Text(self.banner, style="bold #3cf2c4"), id="banner")
            yield Static(id="clock")
        with Grid(id="main"):
            r = Static(id="reactor", classes="panel"); r.border_title = "◆ REACTOR"
            yield r
            with Vertical(id="thrust", classes="panel speed") as v:
                v.border_title = "▲ THRUST · generation tok/s"
                with Horizontal(classes="digitrow"):
                    yield Digits("0.0", id="tg_digits")
                    yield Static(Text("tok/s", style="#3cf2c4"), classes="unit")
                yield Static(id="thrust_num", classes="bignum")
                yield Sparkline(list(self.st.tg_hist), id="tg_spark")
            with Vertical(id="intake", classes="panel speed") as v:
                v.border_title = "▼ INTAKE · prompt reading tok/s"
                with Horizontal(classes="digitrow"):
                    yield Digits("0", id="pp_digits")
                    yield Static(Text("tok/s", style="#ffb347"), classes="unit")
                yield Static(id="intake_num", classes="bignum")
                yield Sparkline(list(self.st.pp_hist), id="pp_spark")
            with Vertical(id="systems", classes="panel") as v:
                v.border_title = "♦ SYSTEMS"
                yield Static(id="gauges")
                ml = RichLog(id="missionlog", max_lines=400, markup=False, wrap=False)
                ml.border_title = "● MISSION LOG"
                yield ml
            t = Static(id="telemetry", classes="panel"); t.border_title = "◇ TELEMETRY"
            yield t
        yield Footer()

    def on_mount(self) -> None:
        start_gpu_probe(self.st)
        psutil.cpu_percent(None)
        for line in self.tail.seed():
            self.parse(line)
        self._seeding = False
        self.logmsg("◆", "console online · telemetry link established", "#3cf2c4")
        if self.display_name:
            self.logmsg("◆", f"{self.display_name} reporting for duty", "#ffb347")
        self.set_interval(0.5, self.poll_log)
        self.set_interval(1.0, self.sample)
        self.set_interval(2.0, self.poll_server)
        self.set_interval(0.25, self.animate)
        self.poll_server()
        self.sample()

    # ---------- data
    def logmsg(self, icon: str, msg: str, color: str = "#cfe6ff") -> None:
        if self._seeding:
            return
        t = Text()
        t.append(datetime.now().strftime("%H:%M:%S "), style="#4f6b85")
        t.append(f"{icon} ", style=f"bold {color}")
        t.append(msg, style=color)
        self.query_one("#missionlog", RichLog).write(t)

    def parse(self, line: str) -> None:
        s = self.st
        if m := RE_PP.search(line):
            s.phase, s.task = "INTAKE", m.group(1)
            s.progress, s.cur_pp = float(m.group(3)), float(m.group(4))
            s.pp_peak = max(s.pp_peak, s.cur_pp); s.last_activity = time.time()
        elif m := RE_TG.search(line):
            s.phase, s.task = "THRUST", m.group(1)
            s.n_gen, s.cur_tg = int(m.group(2)), float(m.group(3))
            s.tg_peak = max(s.tg_peak, s.cur_tg); s.last_activity = time.time()
        elif m := RE_LAUNCH.search(line):
            s.phase, s.task, s.progress, s.n_gen = "INTAKE", m.group(2), 0.0, 0
            s.requests += 1; s.last_activity = time.time()
            self.logmsg("►", f"request #{s.requests} engaged · slot {m.group(1)} · task {m.group(2)}", "#7fd8ff")
        elif m := RE_PEVAL.search(line):
            n, sec, rate = int(m.group(3)), float(m.group(2)) / 1000, float(m.group(4))
            s.tok_in += n; s.pp_peak = max(s.pp_peak, rate)
            self._last_in = (n, sec, rate)
        elif m := RE_EVAL.search(line):
            n, sec, rate = int(m.group(3)), float(m.group(2)) / 1000, float(m.group(4))
            s.tok_out += n; s.tg_samples.append(rate); s.tg_peak = max(s.tg_peak, rate)
            pin = getattr(self, "_last_in", (0, 0.0, 0.0))
            s.last_summary = f"in {pin[0]:,} tok ({pin[1]:.1f}s) · out {n:,} tok @ {rate:.1f} t/s"
            s.recent.appendleft((datetime.now().strftime("%H:%M"), pin[0], pin[1], n, rate))
            self.logmsg("✔", f"complete · {s.last_summary}", "#3cf2c4")
        elif m := RE_DRAFT.search(line):
            s.draft = float(m.group(1))
        elif m := RE_STOP.search(line):
            s.ctx_used = int(m.group(2)); s.phase = "IDLE"; s.cur_pp = s.cur_tg = 0.0
        elif m := RE_MODEL.search(line):
            if "mmproj" not in m.group(1) and "mtp-" not in m.group(1):
                s.model = Path(m.group(1).replace("\\", "/")).name.removesuffix(".gguf")
                s.server = "LOADING"; s.started = time.time()
                self.logmsg("○", f"loading core: {s.model}", "#ffb347")
        elif m := RE_CTX.search(line):
            s.n_slots, s.n_ctx = int(m.group(1)), int(m.group(2))
        elif RE_LISTEN.search(line):
            s.server = "ONLINE"
            self.logmsg("◆", "reactor online · listening", "#3cf2c4")
        elif RE_ERR.search(line) and " W " not in line:
            self.logmsg("✖", line.strip()[-160:], "#ff4f6d")

    def poll_log(self) -> None:
        for line in self.tail.read_new():
            self.parse(line)

    def poll_server(self) -> None:
        s = self.st
        try:
            r = self.client.get(f"{self.url}/health")
            new = "ONLINE" if r.status_code == 200 else "LOADING"
        except httpx.HTTPError:
            new = "OFFLINE"
        if new != s.server and not (new == "LOADING" and s.server == "ONLINE"):
            if new == "OFFLINE" and s.server != "OFFLINE":
                self.logmsg("✖", "reactor offline · no response from llama-server", "#ff4f6d")
            s.server = new
        # idle detection if log stopped mid-way
        if s.phase != "IDLE" and time.time() - s.last_activity > 30 and s.server != "ONLINE":
            s.phase = "IDLE"

    def sample(self) -> None:
        s = self.st
        s.cpu = psutil.cpu_percent(None)
        vm = psutil.virtual_memory()
        s.ram_used, s.ram_total = vm.used, vm.total
        rss = 0
        for p in psutil.process_iter(["name", "memory_info"]):
            if (p.info["name"] or "").lower().startswith("llama-server"):
                rss += p.info["memory_info"].rss if p.info["memory_info"] else 0
        s.llama_rss = rss
        active = s.phase != "IDLE" and time.time() - s.last_activity < 6
        s.tg_hist.append(s.cur_tg if active and s.phase == "THRUST" else 0.0)
        s.pp_hist.append(s.cur_pp if active and s.phase == "INTAKE" else 0.0)
        self.query_one("#tg_spark", Sparkline).data = list(s.tg_hist)
        self.query_one("#pp_spark", Sparkline).data = list(s.pp_hist)
        self.render_all()

    def animate(self) -> None:
        self.tick += 1
        self.render_clock()
        self.render_reactor()

    # ---------- panels
    def render_all(self) -> None:
        self.render_speed()
        self.render_gauges()
        self.render_telemetry()

    def render_clock(self) -> None:
        s = self.st
        light = {"ONLINE": "#3cf2c4", "LOADING": "#ffb347", "OFFLINE": "#ff4f6d"}[s.server]
        blink = (self.tick // 2) % 2 == 0
        t = Text(justify="right")
        t.append(datetime.now().strftime("%H:%M:%S") + "\n", style="bold #e6f1ff")
        t.append(datetime.now().strftime("%a %d %b %Y").upper() + "\n\n", style="#4f8fbf")
        t.append("● " if blink or s.server == "ONLINE" else "○ ", style=f"bold {light}")
        t.append(s.server, style=f"bold {light}")
        up = int(time.time() - s.started)
        t.append(f"\nuptime {up // 3600:02d}:{up % 3600 // 60:02d}:{up % 60:02d}", style="#4f6b85")
        self.query_one("#clock", Static).update(t)

    def render_reactor(self) -> None:
        s = self.st
        busy = s.phase != "IDLE" and time.time() - s.last_activity < 6
        t = Text()
        if self.display_name:
            t.append_text(kv("PILOT", self.display_name, "bold #ffb347")); t.append("\n")
        t.append_text(kv("CORE", s.model, "bold #e6f1ff")); t.append("\n")
        t.append_text(kv("CONTEXT", f"{s.n_ctx:,} tok · {s.n_slots} slot(s)" if s.n_ctx else "-")); t.append("\n")
        t.append_text(kv("ENDPOINT", self.url, "#8aa4bd")); t.append("\n\n")
        if busy:
            spin = SPIN[self.tick % 4]
            col = "#ffb347" if s.phase == "INTAKE" else "#3cf2c4"
            t.append(f" {spin} {s.phase:<7}", style=f"bold {col}")
            t.append(f" task {s.task}\n", style="#8aa4bd")
            wave = RADAR[self.tick % len(RADAR)]
            t.append(f" {wave}{wave[:12]}\n", style=col)
            if s.phase == "INTAKE":
                t.append(" reading ", style="#8aa4bd"); t.append_text(bar(s.progress, 18, high_ok=True))
            else:
                t.append(f" writing {s.n_gen:,} tokens…", style="#8aa4bd")
        else:
            t.append(" ◇ STANDBY", style="bold #4f8fbf")
            t.append("  awaiting orders\n", style="#4f6b85")
            t.append(" " + "·" * 26 + "\n", style="#1f3b52")
            t.append(" last: ", style="#4f6b85"); t.append(s.last_summary, style="#8aa4bd")
        self.query_one("#reactor", Static).update(t)

    def render_speed(self) -> None:
        s = self.st
        avg = sum(s.tg_samples[-20:]) / len(s.tg_samples[-20:]) if s.tg_samples else 0.0
        active = s.phase != "IDLE" and time.time() - s.last_activity < 6
        tg = s.cur_tg if active and s.phase == "THRUST" else 0.0
        pp = s.cur_pp if active and s.phase == "INTAKE" else 0.0
        self.query_one("#tg_digits", Digits).update(f"{tg:.1f}")
        self.query_one("#pp_digits", Digits).update(f"{pp:.0f}")
        self.query_one("#thrust_num", Static).update(
            Text(f"peak {s.tg_peak:.1f} · avg {avg:.1f} · {s.n_gen:,} tok this burn" if active and s.phase == "THRUST"
                 else f"peak {s.tg_peak:.1f} · avg {avg:.1f}", style="#4f8fbf"))
        self.query_one("#intake_num", Static).update(
            Text(f"peak {s.pp_peak:.0f} · {s.progress * 100:.0f}% of prompt" if active and s.phase == "INTAKE"
                 else f"peak {s.pp_peak:.0f}", style="#8a6a3f"))

    def render_gauges(self) -> None:
        s = self.st
        lines = []
        if s.vram_used is not None:
            tot = s.vram_total or 24 * GB
            lines.append(gauge_line("VRAM", s.vram_used / tot, f"{s.vram_used / GB:5.1f} / {tot / GB:.0f} GB dedicated", high_ok=True))
            sh = (s.shared_used or 0) / GB
            extra = max(0.0, sh - (s.shared_base or 0) / GB)        # growth since start = real overflow
            warn = "  ⚠ overflowing into system RAM" if extra > 1.5 else "  model parts kept in RAM"
            lines.append(gauge_line("SHARED", min(1.0, extra / 8), f"{sh:5.1f} GB{warn}"))
            lines.append(gauge_line("GPU", (s.gpu_util or 0) / 100, "engine load"))
        else:
            lines.append(gauge_line("VRAM", None, "GPU probe unavailable"))
        lines.append(gauge_line("RAM", s.ram_used / s.ram_total if s.ram_total else None,
                                f"{s.ram_used / GB:5.1f} / {s.ram_total / GB:.0f} GB · llama {s.llama_rss / GB:.1f} GB"))
        lines.append(gauge_line("CPU", s.cpu / 100, f"{psutil.cpu_count()} threads"))
        lines.append(gauge_line("CONTEXT", s.ctx_used / s.n_ctx if s.n_ctx else None,
                                f"{s.ctx_used:,} / {s.n_ctx:,} tok (last chat)"))
        out = Text("\n").join(lines)
        self.query_one("#gauges", Static).update(out)

    def render_telemetry(self) -> None:
        s = self.st
        t = Text()
        t.append_text(kv("REQUESTS", f"{s.requests:,}")); t.append("\n")
        t.append_text(kv("TOKENS IN", f"{s.tok_in:,}")); t.append("\n")
        t.append_text(kv("TOKENS OUT", f"{s.tok_out:,}")); t.append("\n")
        t.append_text(kv("DRAFT ACC", f"{s.draft * 100:.0f}%" if s.draft is not None else "MTP off")); t.append("\n\n")
        t.append(" RECENT BURNS\n", style="bold #4f8fbf")
        if not s.recent:
            t.append(" none yet\n", style="#4f6b85")
        for hhmm, pin, psec, n, rate in s.recent:
            t.append(f" {hhmm} ", style="#4f6b85")
            t.append(f"{pin:>7,}▼", style="#ffb347"); t.append(f" {psec:5.1f}s ", style="#8a6a3f")
            t.append(f"{n:>7,}▲", style="#3cf2c4"); t.append(f" {rate:5.1f} t/s\n", style="#4f8fbf")
        t.append("\n SHIP STATUS\n", style="bold #4f8fbf")
        checks = [
            ("reactor", s.server == "ONLINE"),
            ("vram nominal", s.shared_used is None or (s.shared_used or 0) - (s.shared_base or 0) < 1.5 * GB),
            ("ram headroom", not s.ram_total or s.ram_used / s.ram_total < 0.92),
            ("context room", not s.n_ctx or s.ctx_used / s.n_ctx < 0.85),
        ]
        for name, ok in checks:
            t.append(" ✔ " if ok else " ✖ ", style="bold #3cf2c4" if ok else "bold #ff4f6d")
            t.append(f"{name}\n", style="#8aa4bd" if ok else "#ff4f6d")
        self.query_one("#telemetry", Static).update(t)

    # ---------- actions
    def action_webui(self) -> None:
        webbrowser.open(self.webui)

    def action_llamaui(self) -> None:
        webbrowser.open(self.url)

    def action_folder(self) -> None:
        if os.name == "nt":
            os.startfile(self.log_path.parent)  # type: ignore[attr-defined]

    def action_clear(self) -> None:
        self.query_one("#missionlog", RichLog).clear()


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--log", default=str(ROOT.parent.parent / "data" / "logs" / "llama-server.log"))
    ap.add_argument("--url", default="http://127.0.0.1:8080")
    ap.add_argument("--webui", default="http://127.0.0.1:3000")
    ap.add_argument("--name", default="Starforge")
    ap.add_argument("--gpu", default="gpu")
    ap.add_argument("--backend", default="")
    a = ap.parse_args()
    gpu = re.sub(r"\s*\(.*\)$", "", a.gpu)
    try:
        StarforgeConsole(Path(a.log), a.url, a.webui, a.name, gpu, a.backend).run()
    except Exception:
        import traceback
        err = Path(a.log).with_name("cockpit-error.log")
        err.write_text(traceback.format_exc(), encoding="utf-8")
        print(f"The cockpit crashed - details in {err}")
        raise


if __name__ == "__main__":
    main()
