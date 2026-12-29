# ✦ Starforge

**Your own private AI, forged on your own PC.**

Starforge installs a ChatGPT-style AI that runs **entirely on your computer**. No account with any company, no subscription, and your conversations never leave your PC.

This guide goes from the zip to your first message: about 10 minutes of clicking, plus download time.

---

## What it is, in plain words

Three pieces, all free and open-source:

| Piece | What it is | Where it comes from |
|---|---|---|
| **The model** | The "brain": one big file (20–50 GB, depending on your PC) that holds the AI | Hugging Face (the main site for sharing AI models) |
| **llama.cpp** | The engine that runs the brain on your graphics card | GitHub, from its official project (ggml-org) |
| **Open WebUI** | The chat page you use in your browser, like ChatGPT's | The official Python package |

Starforge's own files (in `app\`) only download and connect these pieces. They are plain text: open any of them in Notepad to see exactly what they do.

**Privacy:** everything runs on `127.0.0.1`, which means "this computer only". Other devices can't reach it and nothing is sent to anyone, including whoever gave you Starforge. The internet is used only to download the pieces above, plus a small helper model the chat page fetches the first time it starts.

> The model is uncensored: it doesn't refuse topics the way online AIs do. You're responsible for how you use it.

---

## Before you start

- **Windows 10 or 11**, 64-bit.
- **Update your graphics driver** (NVIDIA app, AMD Adrenalin or Intel Arc Control). An old driver is the #1 cause of problems. No graphics card? It still works on the processor, just slower.
- **20–60 GB free, ideally on an SSD.** Starforge picks the model size for your PC, so the space needed varies. A hard disk works but makes loading very slow.
- **Memory:** 32 GB of RAM or more is comfortable; 16 GB is too little for this model. The installer checks your PC and says what fits and how fast it will be.

---

## Step 1 – Unzip in a simple place

1. **Right-click the zip → Properties → tick "Unblock" → OK.** Windows marks downloaded files as "from the internet"; this stops it from asking about every file.
2. Extract it to a short path on your SSD, for example `D:\Starforge`.
   - Not on a Desktop or Documents folder synced with **OneDrive**: it would try to upload 50 GB.
   - No accents or special characters in the path (é, è, &).

Inside you'll find just four buttons:

| | |
|---|---|
| **Install.bat** | the setup menu: install, update, tune, fix |
| **Start.bat** | launches your AI and shows what it's doing |
| **Doctor.bat** | checks everything when something goes wrong |
| **Stats.bat** | tokens read and written, and what they would have cost on a paid AI |

## Step 2 – Install.bat → 1 (Core)

Double-click **Install.bat**. A menu opens; press **1** then Enter. The window shows each step as it goes:

1. **Checking this PC:** Windows version, internet access, free space, and the Microsoft Visual C++ runtime (installed for you if missing).
2. **Looking at your hardware:** graphics card, RAM and processor. It picks the biggest model your PC runs well, then shows what it chose and the speed to expect.
3. **The engine:** downloads llama.cpp for your kind of graphics card and checks that it really sees it.
4. **The model:** the long part (20–50 GB). If it's interrupted, press 1 again: it continues where it stopped.
5. **The chat page:** installs Open WebUI inside the Starforge folder only. Nothing else on your PC is touched.

When it says **"Core ready!"**, press Enter and leave the menu with **0**.

> If Windows shows "Windows protected your PC", click **More info → Run anyway**. It appears for any script that isn't from a big publisher.

## Step 3 – Start.bat

Double-click **Start.bat**:

- It loads the model into your graphics card and RAM (1–2 minutes, slower from a hard disk),
- starts the chat page, then **opens your browser** at `http://127.0.0.1:3000` by itself,
- and opens the **CHAOS CORE cockpit** in its own window: a live console showing whether the AI is reading or writing, its speed, how full the conversation is, memory and graphics card use, and a log of what happens.

**Keep the Start window open** while you use the AI: it runs everything. Press **Q** there (or close it) to stop everything and free the memory, especially before playing games. **C** reopens the cockpit if you closed it, **W** opens the chat. Closing the cockpit alone doesn't stop the AI.

## Step 4 – Create your account (local only)

The first time, the chat page asks you to **sign up**:

- **This account only exists on your PC.** It's like the password of a local app; nothing is sent online.
- Name, email and password can be anything. The email is only a login name and is never checked or used, so `me@home.local` works.
- The first account becomes the **admin** (the owner of this installation).
- Write the password down: there's no "forgot password" email, because nothing is online.

Next times: Start.bat → log in with that email and password.

## Step 5 – Say hi 👋

Type a message at the bottom and press Enter. The first answer can take a few seconds while everything warms up; then it writes in real time.

---

## What you can do with it

- **Chat about anything**, as with ChatGPT: questions, explanations, ideas, writing, translation.
- **Code:** write, explain or fix code, in any language.
- **Images:** drop a picture into the chat and ask about it.
- **Files:** drop a PDF or text file and ask questions about it.
- **Endless chats:** long conversations are summarized automatically when they get full (from the second start on).
- **Make it yours:** in Workspace → Models, give the AI a name, an avatar and a personality.
- **Private by design:** works offline once installed, no limits, no subscription.

### The rest of the menu

| Key | Part | What it does |
|---|---|---|
| **2** | Tools | web search, letting the AI read/write chosen folders, live library docs |
| **3** | Extensions | a UI-design skill for the coding agent + Strix, an AI security scanner for your own projects |
| **4** | Update | updates everything installed |
| **5** | Tune | measures the fastest settings for your PC (~25 min) |
| **6** | Folders | chooses which folders the AI may use |
| **7** | Hardware | detects your PC again after a GPU/RAM change |
| **8** | Doctor | same as Doctor.bat |

More (coding agent, overnight runs, settings): **docs\ADVANCED.md**.

---

## If something goes wrong

- Double-click **Doctor.bat**: it checks everything and explains the fix in plain words. It also writes `data\logs\doctor.txt`, which you can send to whoever helps you.
- **Slow?** Close games and big apps: the AI needs most of your graphics card's memory.

## Uninstall

Press Q in Start.bat, then delete the Starforge folder. Outside it, Starforge only added small, harmless things: the Microsoft Visual C++ runtime, the `uv` Python tool (in your user folder), and the coding agent's settings (`C:\Users\<you>\.config\opencode`). You can delete those too.

## What's in the folder

```
Starforge\
├─ Install.bat  Start.bat  Doctor.bat  Stats.bat   the buttons
├─ README.md  QUICKSTART.txt            this guide, and the 1-minute version
├─ config.ps1                           your settings (made by the installer)
├─ workspace\                           a folder the AI may read and write
├─ app\                                 Starforge itself (scripts, chat add-ons, skills)
├─ docs\                                advanced guides
└─ data\                                everything downloaded: model, engine, chats, logs
```

## Co-created by Allie, my local tuned AI
