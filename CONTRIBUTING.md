# Contributing to london-js-slides

This is the browser-based slide deck for the [London.js](https://www.meetup.com/london-js/) monthly meetup. There is no build step; the deck runs entirely in the browser.

Just want to add an announcement slide for an event? See [Add an announcement slide](README.md#add-an-announcement-slide) in the README.

---

## Branch naming

| Work type | Convention | Example |
|---|---|---|
| New event deck | `event/<event-id>` | `event/2027-03-acme-corp` |
| Story / feature | `st<N>/<short-slug>` | `st383/contributor-docs` |
| Hotfix | `fix/<short-slug>` | `fix/broken-logo-path` |

All branches target `main`.

---

## Commit convention

Story-driven work uses the `[ST-NNN]` prefix as the primary convention:

```
[ST-NNN] type: short imperative description
```

Common types: `feat`, `fix`, `docs`, `chore`, `refactor`. The prefix identifies the Story the commit implements.

The merged history also contains commits using [Conventional Commits](https://www.conventionalcommits.org/) with the Story reference trailing in parentheses, which remains an established alternative:

```
feat(slides): rebuild [Month] [Year] deck for acme corp (ST-400)
docs: add contributing guide (ST-383)
```

Not every merged commit carries a Story reference in either form; some pre-Story work and merge commits carry neither.

---

## Pre-merge checklist

Before opening or merging a PR, run through every item below.

1. **Open in a browser via a local server** -- never from `file://` (Babel fetches `slides.jsx` via XHR).
   ```bash
   python3 -m http.server 8765
   # then open http://localhost:8765/London%20JS%20-%20[Month]%20[Year].html
   ```

1a. **Run the smoke check** -- `make smoke` (or `bash scripts/smoke-check.sh`). It reads `PORT` (default `8766`) and never starts or stops a server on `8765`: if a deck is already answering on the chosen port it reuses it and leaves it running, otherwise it starts its own and stops only that one. CI runs it the same way, with no `PORT` set, so it uses the default `8766`.

2. **Walk every slide** using the keyboard:
   - `Right arrow` / `Space` -- next slide
   - `Left arrow` -- previous slide
   - Confirm every slide renders with no blank or broken content. Check the current slide count in `AGENTS.md` rather than trusting a number in this doc.

3. **Keyboard navigation** -- verify transitions feel correct end-to-end.

4. **Speaker notes** -- `deck-stage.js` has no toggle key; notes are read only from a `<script type="application/json" id="speaker-notes">` block, if the entry HTML carries one. Nothing to check unless you added one.

5. **Print preview** -- use the browser's print (`Cmd`/`Ctrl` + `P`) or `make pdf` (headless render check and PDF export, see `tools/render/README.md`); confirm one slide per page, correct dimensions, nothing clipped.

6. **Check the `?v=N` cache-bust integer** has been incremented (see below).

7. **Run the curly-quote check** (see below) or confirm the pre-commit hook blocked any curly-quote regressions.

---

## Cache-bust convention (`?v=N`)

The Netlify CDN caches JS and JSX files with a one-year immutable TTL. After editing `slides.jsx` (or `reveals.js`), you **must** increment the integer on the corresponding `<script src>` tag inside the event HTML file, otherwise visitors see a stale deck.

Locate the line in `London JS - [Month] [Year].html`:

```html
<script type="text/babel" src="slides.jsx?v=75"></script>
```

Bump the number by one:

```html
<script type="text/babel" src="slides.jsx?v=76"></script>
```

Do the same for `reveals.js?v=N` if you change that file. You do **not** need to bump `deck-stage.js` or `tweaks-panel.jsx` as they carry no version query string; if you modify them, add one.

---

## Curly-quote footgun

Some editors silently replace straight ASCII double quotes (`"`) with Unicode curly quotes (`"` `"`) inside JSX attribute values. Babel standalone rejects curly quotes and the slides go blank with a syntax error -- there is no on-screen error message, just a blank screen.

### Install the pre-commit hook (once per clone)

```bash
bash scripts/install-hooks.sh
```

This installs a Git pre-commit hook that runs `scripts/fix-curly-quotes.py --check` before every commit. If curly quotes are found the commit is blocked with a clear message.

### Fix curly quotes manually

```bash
python3 scripts/fix-curly-quotes.py .
```

Run this if you are working with the hook disabled or if you want to fix an existing file before committing.

---

## Netlify Deploy Preview

Every PR targeting `main` on the canonical repository automatically gets a Netlify Deploy Preview. The URL is:

```
https://deploy-preview-{PR-number}--london-js-slides.netlify.app
```

Use the deploy preview to verify slides render correctly in a live environment before requesting review.

Pull requests on the staging fork are previewed by a separate Netlify preview site, never by the live site. If no preview appears, check the render locally (`make dev` or `make render`).

---

## Merge policy for automated contributors

Automated contributors never merge and never push to main. A maintainer merges every pull request by hand. Release and go-live pull requests use a merge commit (see [docs/RELEASE.md](docs/RELEASE.md)).

---

## What the repo contains

| File / directory | Purpose |
|---|---|
| `slides.jsx` | All slide content -- the only file you normally need to edit |
| `London JS - [Month] [Year].html` | Entry point: loads React, Babel, and the deck |
| `deck-stage.js` | Web component -- keyboard nav, viewport scaling, PDF print |
| `reveals.js` | MutationObserver-based staggered entry animations |
| `tweaks-panel.jsx` | Live logo-size controls on the title slide |
| `tokens.css` | Design tokens (colours, typography, spacing) |
| `assets/` | Host and sponsor logos, organiser photograph |
| `netlify.toml` | Netlify config; root redirect points to the current entry HTML |
| `scripts/install-hooks.sh` | Installs the curly-quote pre-commit hook |
| `scripts/fix-curly-quotes.py` | Detects and fixes curly-quote JSX regressions |
| `tools/render/render-check.mjs` | Headless render check and PDF export (`make render` / `make pdf`), see `tools/render/README.md` |
| `scripts/export-pdf.sh` | Chrome-headless PDF export, now `make pdf-chrome` |
| `scripts/smoke-check.sh` | Smoke test: verifies the entry HTML loads without errors. Reads `PORT` (default `8766`); reuses an already-running deck on that port instead of starting or stopping one |
| `scripts/archive-event.sh` | Cuts and pushes the `archive/<event-id>` branch from the event's `-final` tag |
| `tests/run-archive-fixtures.sh` | Tests `scripts/archive-event.sh` against throwaway repositories |
| `docs/` | Additional technical documentation |

See `README.md` for deployment, navigation shortcuts, and the organiser list.
