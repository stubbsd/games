# Games

A single landing page that lists every game published on [GitHub Pages](https://stubbsd.github.io/games/) under the [stubbsd](https://github.com/stubbsd) account.

**Live gallery:** https://stubbsd.github.io/games/

## How to add a new game

Whenever a new game is published on `https://stubbsd.github.io/<repo>/`, add it to this gallery.

`games.json` is the single source of truth. The landing page reads that file (and falls back to a copy baked into `index.html` if the fetch fails).

Each entry looks like this:

```json
{
  "title": "Game Name",
  "description": "One sentence about what you do in the game.",
  "url": "https://stubbsd.github.io/the-repo/",
  "audience": "for Molly",
  "added": "2026-11-28",
  "emoji": "🎮"
}
```

- `title`, `description` and `url` are required.
- `audience` is optional (`for Molly`, `grown-up`, or omit).
- `added` is optional (ISO date, `YYYY-MM-DD`).
- `emoji` and `thumbnail` are optional.

Newest games should be listed first.

### Quick way: `add-game.sh`

From a clone of this repository:

```bash
./add-game.sh "Game Name" "One sentence about the game." "https://stubbsd.github.io/the-repo/"
```

Optional fourth and fifth arguments are `audience` and `emoji`:

```bash
./add-game.sh "VOIDLANCE" "A neon arcade shooter: defend the rift." "https://stubbsd.github.io/voidlance/" "grown-up" "👾"
```

The script appends the game at the top of `games.json`, then commits and pushes. After pushing, copy the updated `games.json` into the fallback block in `index.html` (or re-run a local edit of that file) so the page still works if `games.json` cannot be fetched, then commit that too if you changed it.

If you edit `games.json` by hand, commit and push to `main`. GitHub Pages serves the site from the root of `main`.

### Check for missing games: `scripts/sync-check.sh`

```bash
./scripts/sync-check.sh
```

This lists public stubbsd repositories that have GitHub Pages enabled but are not yet in `games.json`. It also notes gallery entries whose Pages URL does not return HTTP 200. The gallery repo itself is ignored. Review the list before adding anything — not every Pages site is a game.

## Local preview

```bash
python3 -m http.server 8765 --bind 127.0.0.1
# then open http://127.0.0.1:8765/
```

No build step, no dependencies, no trackers.
