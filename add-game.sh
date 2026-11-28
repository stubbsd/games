#!/usr/bin/env bash
# Add a game to games.json, commit, and push.
# Usage: ./add-game.sh "Title" "One-sentence description" "https://stubbsd.github.io/repo/" [audience] [emoji]
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
FILE="$ROOT/games.json"

if [[ $# -lt 3 ]]; then
  echo "Usage: $0 \"Title\" \"One-sentence description\" \"https://stubbsd.github.io/repo/\" [audience] [emoji]" >&2
  exit 2
fi

TITLE="$1"
DESC="$2"
URL="$3"
AUDIENCE="${4:-}"
EMOJI="${5:-}"

if [[ ! "$URL" =~ ^https:// ]]; then
  echo "Error: url must start with https://" >&2
  exit 2
fi

if [[ ! -f "$FILE" ]]; then
  echo "Error: $FILE not found" >&2
  exit 1
fi

ADDED="$(date +%F)"

python3 - "$FILE" "$TITLE" "$DESC" "$URL" "$AUDIENCE" "$EMOJI" "$ADDED" << 'PY'
import json, sys
from pathlib import Path

path = Path(sys.argv[1])
title, desc, url, audience, emoji, added = sys.argv[2:8]

data = json.loads(path.read_text())
if isinstance(data, list):
    games = data
    wrapped = False
elif isinstance(data, dict) and isinstance(data.get("games"), list):
    games = data["games"]
    wrapped = True
else:
    sys.exit("games.json must be a list or an object with a 'games' array")

def norm(u):
    return (u or "").rstrip("/")

if any(norm(g.get("url")) == norm(url) for g in games):
    sys.exit(f"Already listed: {url}")

entry = {
    "title": title,
    "description": desc,
    "url": url if url.endswith("/") else url + "/",
    "added": added,
}
if audience:
    entry["audience"] = audience
if emoji:
    entry["emoji"] = emoji

games.insert(0, entry)
out = {"games": games} if wrapped else games
path.write_text(json.dumps(out, indent=2, ensure_ascii=False) + "\n")
print(f"Added {title} -> {entry['url']}")
PY

# Keep the in-page fallback in sync when index.html contains the standard block.
if [[ -f "$ROOT/index.html" ]]; then
  python3 - "$ROOT/index.html" "$FILE" << 'PY'
import sys, re
from pathlib import Path
html_path, json_path = Path(sys.argv[1]), Path(sys.argv[2])
html = html_path.read_text()
blob = json_path.read_text().strip()
pat = r'(<script type="application/json" id="games-fallback">)(.*?)(</script>)'
if re.search(pat, html, re.S):
    html_path.write_text(re.sub(pat, r'\1' + blob + r'\3', html, count=1, flags=re.S))
    print("Updated fallback in index.html")
else:
    print("Note: could not find games-fallback in index.html; update it by hand if needed.")
PY
fi

cd "$ROOT"
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  git add games.json index.html
  git commit -m "Add ${TITLE} to the gallery"
  git push
  echo "Committed and pushed."
else
  echo "Not a git repository; games.json was updated but not committed."
fi
