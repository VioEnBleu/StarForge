"""Repoint files the chat page stored with an old folder location (after Starforge was moved or renamed).

usage: python fix_paths.py <webui.db> <current data dir>
Open WebUI saves uploads (profile pictures, chat files) with their full path. When the folder moves,
those paths point nowhere. This rewrites "<old place>\\uploads\\" to "<current place>\\uploads\\" everywhere.
Run while the chat page is stopped. Prints what it did; never fails the start.
"""
import re
import sqlite3
import sys
from pathlib import Path


def main() -> int:
    db_path, data_dir = sys.argv[1], sys.argv[2]
    new_up = data_dir.rstrip("\\") + "\\uploads\\"
    if not Path(data_dir, "uploads").is_dir():
        print("paths: nothing to do")
        return 0
    con = sqlite3.connect(db_path, timeout=10)
    try:
        cols = []
        for (t,) in con.execute("select name from sqlite_master where type='table'"):
            for c in con.execute(f'pragma table_info("{t}")'):
                if (c[2] or "").upper() in ("", "TEXT", "VARCHAR", "JSON") or "CHAR" in (c[2] or "").upper():
                    cols.append((t, c[1]))
        # find old "<X>\uploads\" prefixes (plain, or JSON-escaped with doubled backslashes)
        pat = re.compile(r"([A-Za-z]:(?:\\\\|\\)[^\"'<>|\r\n]*?)(?:\\\\|\\)uploads(?:\\\\|\\)")
        olds = set()
        for t, c in cols:
            for (v,) in con.execute(f'select "{c}" from "{t}" where "{c}" like ?', ("%uploads%",)):
                if isinstance(v, str):
                    for m in pat.finditer(v):
                        p = m.group(1).replace("\\\\", "\\")
                        if p.lower().rstrip("\\") != data_dir.lower().rstrip("\\"):
                            olds.add(p)
        if not olds:
            print("paths: up to date")
            return 0
        n = 0
        for old in olds:
            pairs = [(old + "\\uploads\\", new_up),
                     ((old + "\\uploads\\").replace("\\", "\\\\"), new_up.replace("\\", "\\\\"))]
            for t, c in cols:
                for a, b in pairs:
                    cur = con.execute(f'update "{t}" set "{c}" = replace("{c}", ?, ?) where "{c}" like ?', (a, b, "%" + a + "%"))
                    n += cur.rowcount
        con.commit()
        print(f"paths: updated {n} stored file paths to the new folder")
        return 0
    finally:
        con.close()


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as e:  # never block the start because of this
        print(f"paths: skipped ({type(e).__name__}: {e})")
        sys.exit(0)
