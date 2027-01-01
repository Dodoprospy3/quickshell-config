#!/usr/bin/env python3
"""Append stdin to the quickshell clipboard history file."""
import json
import os
import sys
import tempfile

MAX_ENTRIES = 40
MAX_CHARS = 12000


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser(
        "~/.cache/quickshell/clipboard.json"
    )
    text = sys.stdin.buffer.read().decode("utf-8", "replace").replace("\x00", "")
    if not text.strip():
        return
    if len(text) > MAX_CHARS:
        text = text[:MAX_CHARS]

    entries = []
    try:
        with open(path, "r", encoding="utf-8") as f:
            raw = json.load(f)
        if isinstance(raw, list):
            entries = [str(x) for x in raw if isinstance(x, str)]
    except Exception:
        entries = []

    entries = [e for e in entries if e != text]
    entries.insert(0, text)
    entries = entries[:MAX_ENTRIES]

    os.makedirs(os.path.dirname(path), exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(path), prefix=".clip-")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(entries, f)
        os.replace(tmp, path)
    except Exception:
        try:
            os.unlink(tmp)
        except OSError:
            pass


if __name__ == "__main__":
    main()
