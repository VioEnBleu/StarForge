# Tools – setup in the chat page (2 minutes)

Before: start **Docker Desktop** (for web search) and install **Node.js LTS** (for the files tool), then run **Install.bat → 2 (Tools)** once and restart **Start.bat**.
While starting, the Start window lists the tools and how many folders the files tool can use.

Where things are in Open WebUI: avatar menu (bottom-left) -> **Settings** (or `Ctrl` + `.`). Admin settings are in the lower part of the Settings list. Older versions call it "Admin Panel -> Settings".

## 1. Web search (SearXNG)
Settings -> **Web Search**
- Enable Web Search: **on**
- Web Search Engine: **searxng**
- Searxng Query URL: `http://127.0.0.1:8888/search?q=<query>`
- Save. In a chat, click **+** -> turn on **Web Search**.

## 2. Tools (fetch web pages, time, files)
Check first that `http://127.0.0.1:8000/files/docs` opens in your browser (if not: Start.bat isn't running, or run Install.bat → 2 again).

Settings -> **External Tools** (may be named "Tools" or "Integrations") -> **+** (Add connection). One connection per tool:
| Name  | Type    | URL |
|-------|---------|-----|
| Files | OpenAPI | `http://127.0.0.1:8000/files` |
| Fetch | OpenAPI | `http://127.0.0.1:8000/fetch` |
| Time  | OpenAPI | `http://127.0.0.1:8000/time`  |
Auth: **None**. Click 🔄 to test, then **Save**.

`Files` can only read/write in the folders you chose with **Install.bat → 6 (Folders)** (by default: the `workspace` folder). A *project root* such as `D:\Projects` gives it every project folder inside.

## 3. Context7 (up-to-date library docs)
Same place -> **+** -> Type **MCP (Streamable HTTP)** -> URL `https://mcp.context7.com/mcp` -> Save.
The coding agent (OpenCode) already has it. Free without a key (a free key at context7.com gives higher limits).

## 4. Give the tools to your model
Workspace -> **Models** -> ✏️ on your model:
- **Tools**: tick Files, Fetch, Time, Context7
- **Advanced Params -> Function Calling: Native** (important: without it local models ignore tools)
- **Save & Update**

## 5. Use them
New chat -> make sure the tools are switched on (**+** / 🔧 next to the message box), then try:
- *"What time is it?"*
- *"Use the files tool to list D:\Projects\MyGame and summarize its README."* (always give full paths)
- *"Search the web for the latest Fabric API version and fetch its changelog."*

A small "tool call" block appears in the answer when a tool is used.
