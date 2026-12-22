#!/usr/bin/env python3
"""Sync the MCP servers in ../mcp.json into Claude Code and Cursor.

mcp.json is client-neutral. Settings only one client understands go under
"clients": {"claude": {...}, "cursor": {...}} on the server they belong to.
Servers added by hand in a client are left alone, and so is a server you
delete from mcp.json: remove that one in each client yourself.

Usage: sync-mcp [--dry-run]
"""
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

SOURCE = Path(__file__).resolve().parent.parent / "mcp.json"
CURSOR = Path.home() / ".cursor" / "mcp.json"
CLAUDE = Path.home() / ".claude.json"
DRY_RUN = "--dry-run" in sys.argv[1:]


def render(servers, client):
    rendered = {}
    for name, server in servers.items():
        config = {k: v for k, v in server.items() if k != "clients"}
        config.update(server.get("clients", {}).get(client, {}))
        rendered[name] = config
    return rendered


def expand(value):
    """Resolve ${VAR} and ${VAR:-default}, which Cursor doesn't understand."""
    if isinstance(value, dict):
        return {k: expand(v) for k, v in value.items()}
    if isinstance(value, list):
        return [expand(v) for v in value]
    if isinstance(value, str):
        return re.sub(
            r"\$\{(\w+)(?::-([^}]*))?\}",
            lambda m: os.environ.get(m[1]) or (m[2] if m[2] is not None else m[0]),
            value,
        )
    return value


def sync_cursor(servers):
    # An old symlink (to mcp.json) is replaced by a generated file.
    linked = CURSOR.is_symlink()
    current = {}
    if CURSOR.exists() and not linked:
        current = json.loads(CURSOR.read_text())
    merged = {**current.get("mcpServers", {}), **expand(render(servers, "cursor"))}
    if not linked and merged == current.get("mcpServers"):
        return print("cursor: up to date")
    print(f"cursor: writing {CURSOR}")
    if DRY_RUN:
        return
    CURSOR.parent.mkdir(exist_ok=True)
    tmp = CURSOR.with_name("mcp.json.tmp")
    tmp.write_text(json.dumps({**current, "mcpServers": merged}, indent=2) + "\n")
    tmp.replace(CURSOR)


def normalise(config):
    config = {k: v for k, v in config.items() if v not in ({}, [])}
    config.setdefault("type", "http" if "url" in config else "stdio")
    return config


def sync_claude(servers):
    if not shutil.which("claude"):
        return print("claude: not installed, skipping")
    current = {}
    if CLAUDE.exists():
        current = json.loads(CLAUDE.read_text()).get("mcpServers", {})
    changed = 0
    for name, config in render(servers, "claude").items():
        wanted = normalise(config)
        if name in current and normalise(current[name]) == wanted:
            continue
        changed += 1
        print(f"claude: {'updating' if name in current else 'adding'} {name}")
        if DRY_RUN:
            continue
        # Only changed servers are re-added, so the others keep their sign-in.
        if name in current:
            subprocess.run(["claude", "mcp", "remove", "--scope", "user", name], check=True)
        subprocess.run(
            ["claude", "mcp", "add-json", "--scope", "user", name, json.dumps(wanted)],
            check=True,
        )
    if not changed:
        print("claude: up to date")


if __name__ == "__main__":
    servers = json.loads(SOURCE.read_text())["mcpServers"]
    sync_cursor(servers)
    sync_claude(servers)
