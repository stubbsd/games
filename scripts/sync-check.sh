#!/usr/bin/env bash
# List public stubbsd GitHub Pages sites that are not yet in games.json,
# and gallery entries whose live URL does not return HTTP 200.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FILE="$ROOT/games.json"
GALLERY_REPO="games"

if [[ ! -f "$FILE" ]]; then
  echo "Error: $FILE not found" >&2
  exit 1
fi

if ! command -v gh >/dev/null 2>&1; then
  echo "Error: gh CLI is required" >&2
  exit 1
fi

python3 - "$FILE" "$GALLERY_REPO" << 'PY'
import json, subprocess, sys, urllib.request, urllib.error
from pathlib import Path

path = Path(sys.argv[1])
gallery_repo = sys.argv[2]
data = json.loads(path.read_text())
games = data["games"] if isinstance(data, dict) else data

def norm(u):
    return (u or "").rstrip("/").lower()

listed = {norm(g.get("url")) for g in games}

raw = subprocess.check_output(
    ["gh", "repo", "list", "stubbsd", "--limit", "200", "--json", "name,isPrivate,isArchived"],
    text=True,
)
repos = json.loads(raw)

missing = []
for repo in repos:
    name = repo["name"]
    if name == gallery_repo or repo.get("isPrivate") or repo.get("isArchived"):
        continue
    proc = subprocess.run(
        ["gh", "api", f"repos/stubbsd/{name}/pages"],
        capture_output=True, text=True,
    )
    if proc.returncode != 0:
        continue
    try:
        pages = json.loads(proc.stdout)
    except json.JSONDecodeError:
        continue
    html_url = (pages.get("html_url") or f"https://stubbsd.github.io/{name}/").rstrip("/") + "/"
    if norm(html_url) not in listed:
        missing.append((name, html_url, pages.get("status")))

print("Pages sites not in games.json:")
if missing:
    for name, url, status in missing:
        print(f"  - {name}: {url}  (pages status: {status})")
else:
    print("  (none)")

print()
print("Gallery URLs that do not return HTTP 200:")
bad = False
for g in games:
    url = g.get("url") or ""
    title = g.get("title") or url
    try:
        req = urllib.request.Request(url, method="GET", headers={"User-Agent": "stubbsd-games-sync-check"})
        with urllib.request.urlopen(req, timeout=15) as resp:
            code = resp.status
            final = resp.geturl()
    except urllib.error.HTTPError as e:
        code = e.code
        final = url
    except Exception as e:
        print(f"  - {title}: {url}  (error: {e})")
        bad = True
        continue
    if code != 200:
        print(f"  - {title}: {url}  (HTTP {code}, final {final})")
        bad = True
if not bad:
    print("  (none)")
PY
