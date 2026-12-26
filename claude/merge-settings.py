#!/usr/bin/env python3
"""Merge claude/settings.json into the live settings.json.

Usage: merge-settings.py <repo.json> <live.json>
Repo wins on scalar keys; arrays are unioned (repo first); live-only keys survive.
"""
import json
import os
import shutil
import sys


def merge(repo, live):
    if isinstance(repo, dict) and isinstance(live, dict):
        out = dict(live)
        for key, value in repo.items():
            out[key] = merge(value, live[key]) if key in live else value
        return out
    if isinstance(repo, list) and isinstance(live, list):
        return repo + [item for item in live if item not in repo]
    return repo


repo_path, live_path = sys.argv[1], sys.argv[2]
with open(repo_path) as fh:
    repo = json.load(fh)
live = {}
if os.path.exists(live_path):
    with open(live_path) as fh:
        live = json.load(fh)
    shutil.copy2(live_path, live_path + ".bak")
os.makedirs(os.path.dirname(os.path.abspath(live_path)), exist_ok=True)
with open(live_path, "w") as fh:
    fh.write(json.dumps(merge(repo, live), indent=2) + "\n")
print("merged " + live_path)
