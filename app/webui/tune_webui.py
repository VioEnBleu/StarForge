"""Apply Starforge's recommended chat-page settings once (run while the chat page is stopped).

usage: python tune_webui.py <webui.db> <marker file>
- follow-up suggestions and tags generation OFF: they send the WHOLE chat (uncompacted) to the model
  after every answer - slow, wipes the model's cache, and can exceed the context on long chats
- skills lazy loading ON: only skill names/descriptions go in the prompt; the model loads a skill when needed
Done once per install (marker file), so you can turn things back on in Settings if you want them.
"""
import sqlite3
import sys
from pathlib import Path

SETTINGS = {
    "system_model.follow_up.enable": "false",
    "system_model.tags.enable": "false",
    "skills.lazy_loading.enable": "true",
}
VERSION = "1"


def main() -> int:
    db, marker = sys.argv[1], Path(sys.argv[2])
    if marker.exists() and marker.read_text().strip() == VERSION:
        print("settings: already applied")
        return 0
    con = sqlite3.connect(db, timeout=10)
    try:
        if "config" not in {r[0] for r in con.execute("select name from sqlite_master where type='table'")}:
            print("settings: chat page not initialised yet")
            return 0
        cols = [r[1] for r in con.execute("pragma table_info(config)")]
        if "key" not in cols or "value" not in cols:
            print("settings: unknown config format - skipped")
            return 0
        changed = 0
        for k, v in SETTINGS.items():
            cur = con.execute("update config set value=? where key=? and value<>?", (v, k, v))
            changed += cur.rowcount
        con.commit()
        marker.write_text(VERSION)
        print(f"settings: applied Starforge defaults ({changed} changed)")
        return 0
    finally:
        con.close()


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as e:
        print(f"settings: skipped ({type(e).__name__}: {e})")
        sys.exit(0)
