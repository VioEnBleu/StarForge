"""Install or update the Auto Compactor filter in Open WebUI's database (run while Open WebUI is stopped).

usage: python install_compactor.py <webui.db> <compactor.py> <context_limit>
- no admin account yet (first start)  -> does nothing, next start will do it
- not installed                       -> installs it, switched on for every chat (global)
- older version installed             -> updates the code, keeps your settings (valves) and on/off state
"""
import json
import re
import sqlite3
import sys
import time


def version_of(code: str) -> tuple:
    m = re.search(r"^version:\s*([\d.]+)", code or "", re.M)
    return tuple(int(x) for x in m.group(1).split(".")) if m else (0,)


def manifest_of(code: str) -> dict:
    out = {}
    for key in ("title", "author", "version", "description"):
        m = re.search(rf"^{key}:\s*(.+)$", code, re.M)
        if m:
            out[key] = m.group(1).strip()
    return out


def main() -> int:
    db_path, src_path, ctx = sys.argv[1], sys.argv[2], int(sys.argv[3])
    code = open(src_path, encoding="utf-8").read()
    con = sqlite3.connect(db_path, timeout=10)
    try:
        tables = {r[0] for r in con.execute("select name from sqlite_master where type='table'")}
        if "function" not in tables or "user" not in tables:
            print("compactor: chat page not initialised yet")
            return 0
        admin = con.execute("select id from user where role='admin' order by created_at limit 1").fetchone()
        if not admin:
            print("compactor: no account yet - it will be added at the next start")
            return 0
        man = manifest_of(code)
        row = con.execute("select content from function where id='auto_compactor'").fetchone()
        now = int(time.time())
        if row:
            if version_of(row[0]) >= version_of(code):
                print("compactor: up to date")
                return 0
            con.execute("update function set content=?, meta=?, updated_at=? where id='auto_compactor'",
                        (code, json.dumps({"description": man.get("description", ""), "manifest": man}), now))
            con.commit()
            print(f"compactor: updated to {man.get('version')}")
            return 0
        cols = {r[1]: r for r in con.execute("pragma table_info(function)")}   # cid, name, type, notnull, default, pk
        values = {
            "id": "auto_compactor", "user_id": admin[0], "name": "Auto Compactor", "type": "filter",
            "content": code, "meta": json.dumps({"description": man.get("description", ""), "manifest": man}),
            "valves": json.dumps({"context_limit": ctx}), "is_active": 1, "is_global": 1,
            "updated_at": now, "created_at": now,
        }
        # version_id (edit history) stays empty, like functions created before Open WebUI had history
        for name, info in cols.items():          # a newer Open WebUI with a required column we don't know: don't guess
            if name not in values and info[3] and info[4] is None:
                print(f"compactor: unknown required column '{name}' - add it by hand (docs/ADVANCED.md)")
                return 0
        names = [n for n in values if n in cols]
        con.execute(f"insert into function ({', '.join(names)}) values ({', '.join('?' for _ in names)})",
                    [values[n] for n in names])
        con.commit()
        print("compactor: installed and switched on for every chat")
        return 0
    finally:
        con.close()


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as e:  # never block the start because of this
        print(f"compactor: skipped ({type(e).__name__}: {e})")
        sys.exit(0)
