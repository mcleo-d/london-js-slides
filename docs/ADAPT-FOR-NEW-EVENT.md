# Adapting the deck for a new event

This runbook walks you through every change needed to repurpose the slide deck for the next London.js event, from duplicating the entry HTML through archiving the outgoing event. Follow the steps in order.

Cross-reference `README.md` for the overall project layout, key files, and navigation shortcuts. Do not edit `README.md` as part of this process.

---

## Before you start

Gather the following from the event organisers before touching any files:

- **Event date** and venue / host company name
- **Host company**: logo files (SVG preferred) in light and dark variants, one-line description, stats for the "By numbers" slide
- **Sponsor company** (if separate from host): same as above
- **Three talks**: for each -- speaker name, job title and company, talk title, abstract (2-4 sentences), speaker biography (2-4 sentences), speaker headshot (optional)
- **Wi-Fi credentials**: network name and password
- **Organiser photograph** (if updated)

---

## Step 1 -- Archive the outgoing event

The archive is made **before** any change to `main` for the new event. It needs the outgoing event's two tags first (see [docs/RELEASE.md](RELEASE.md), Event ids and tags):

1. `<event-id>-live` on the commit the room saw, if it is not there yet.
2. `<event-id>-final` on the close-out commit, normally the tip of `main` before the new event's work starts.

Push both tags to the staging fork and confirm each with `git ls-remote --tags origin <tag>`. Then cut the archive branch from the `-final` tag:

```bash
bash scripts/archive-event.sh 2026-11-slack
```

The branch is named `archive/<event-id>`. The script checks nothing out, so the working tree does not matter, and running it twice is safe: if the branch is already there at the tag's commit it says so and exits cleanly.

After running it, verify the branch appears on the staging fork at `github.com/mcleo-d/london-js-slides/branches`; it reaches `github.com/londonjs/london-js-slides/branches` at the next promotion.

The outgoing entry HTML is then deleted from `main` in the go-live PR (the one that flips `netlify.toml`). Add the event to the Event index in `docs/RELEASE.md`. Then tag `<new-event-id>-base` on `main` before the first change for the new event.

---

## Step 2 -- Create a working branch

```bash
git checkout -b event/2027-03-acme-corp
```

Use the format `event/<event-id>` as described in `CONTRIBUTING.md`.

---

## Step 3 -- Duplicate the entry HTML

Identify the current entry HTML by checking which file `netlify.toml` is currently redirecting to (the filename will be out of date by the time you read this doc, so check the live file rather than trusting an example here):

```bash
grep -A2 '\[\[redirects\]\]' netlify.toml
```

Copy it to a new file named for the incoming event:

```bash
cp "London JS - <Outgoing Month> <Outgoing Year>.html" "London JS - <Month> <Year>.html"
```

---

## Step 4 -- Update the new entry HTML

Open the new `London JS - <Month> <Year>.html` in a text editor and make the following changes.

### 4a -- Update the page title

```html
<title>London.js - <Month> <Year></title>
```

### 4b -- Bump the `?v=N` cache-bust integer

Locate the `slides.jsx` script tag:

```html
<script type="text/babel" src="slides.jsx?v=75"></script>
```

Increment the integer by one:

```html
<script type="text/babel" src="slides.jsx?v=76"></script>
```

Do the same for `reveals.js?v=N` if the outgoing value was recently bumped (check the file and use the current value plus one). See `CONTRIBUTING.md` for a full explanation of the cache-bust convention.

### 4c -- Update `TWEAK_DEFAULTS` for the new sponsor

The `TWEAK_DEFAULTS` block controls live-adjustable parameters on the title slide, typically logo sizes. Update the keys and values to reflect the new host/sponsor logo dimensions:

```js
const TWEAK_DEFAULTS = /*EDITMODE-BEGIN*/{
  "acmeSize": 40
}/*EDITMODE-END*/;
```

Also update the `<TweaksPanel>` section below to reference the new parameter names:

```jsx
<TweakSection label="Title slide - Acme Corp logo" />
<TweakSlider label="Logo size" value={t.acmeSize}
  min={24} max={80} unit="px"
  onChange={(v) => setTweak('acmeSize', v)} />
```

And pass the prop to `S.S01_Title`:

```jsx
<S.S01_Title
  acmeSize={t.acmeSize}
/>
```

---

## Step 5 -- Replace assets

Replace the files in `assets/` with the new host/sponsor brand materials. Do not rename the directory.

Typical files to replace:

| Current file (example) | Replace with |
|---|---|
| `wordmark-colour-dark.svg` | New sponsor wordmark (dark background variant) |
| `wordmark-colour-light.svg` | New sponsor wordmark (light background variant) |
| `icon-dark.svg` | New sponsor icon/logomark (dark variant) |
| `icon-light.svg` | New sponsor icon/logomark (light variant) |
| `london-js-organisers.jpeg` | Updated organiser photo (if provided) |

Brand assets must be provided by or with written permission from the brand owner. Note any licence restrictions in `LICENSE` if they differ from the repo's MIT licence.

---

## Step 6 -- Update slide content in `slides.jsx`

`slides.jsx` is the single source of truth for all slide copy. Edit it to replace the outgoing event's content:

- **S01_Title**: update event name, date, host/sponsor logo references (swap import paths and component prop names to match the new assets and `TWEAK_DEFAULTS`)
- **S02_Agenda**: update the run-of-show and timings
- **S03_Housekeeping**: venue-specific details (fire exits, facilities, code of conduct link if changed)
- **S04_Talk1, S05_Talk2, S06_Talk3**: replace speaker name, job title, company, talk title, abstract, and biography for each speaker
- **S07_Wifi**: update network name and password
- **S08_Host**: update host company name, description, and stats
- **S09_Sponsor**: update sponsor company name, description, and stats (omit if host and sponsor are the same entity)
- **S10_Thanks**: update organiser details if changed
- **S11_ByNumbers**: update the highlights and stats
- **S12_Announcements**: this slide is event-neutral; update only if the organisers request a specific announcement

After editing `slides.jsx`, confirm you bumped `?v=N` in the entry HTML (Step 4b) to force browsers to fetch the updated file.

**Curly-quote warning**: if your editor replaces straight ASCII double quotes with Unicode curly quotes inside JSX attributes, Babel will reject the file and the slides will go blank. Run the pre-commit hook (`bash scripts/install-hooks.sh` once after cloning) or check manually with:

```bash
python3 scripts/fix-curly-quotes.py --check .
```

---

## Step 7 -- Update `netlify.toml`

The root redirect must point to the new entry HTML. Open `netlify.toml` and update the `to` value in the `[[redirects]]` block:

```toml
[[redirects]]
  from = "/"
  to = "/London%20JS%20-%20<Month>%20<Year>.html"
  status = 302
  force = true
```

Note the URL-encoded space (`%20`) between words.

---

## Step 8 -- Verify with `git diff --name-only`

Confirm you have only changed the files you intended:

```bash
git diff --name-only main
```

For a new event the expected changed files are typically:

```
London JS - <Month> <Year>.html (new file)
assets/<new-logo-files>         (replaced)
netlify.toml
slides.jsx
```

`CONTRIBUTING.md`, `README.md`, `CHANGELOG.md`, `Makefile`, `scripts/*`, and `.github/*` must not appear in this diff.

In the separate go-live PR, expect two deletions alongside `netlify.toml`: the outgoing entry HTML (the file identified in Step 3) and any older entry HTML still on `main`, both already preserved on their `archive/*` branches.

---

## Step 9 -- Run the pre-merge checklist

Follow every item in the **Pre-merge checklist** section of `CONTRIBUTING.md` before opening the PR.

Key points:
- Serve locally via `python3 -m http.server 8765` and open the new entry HTML (not the old one).
- Walk every slide (check the current slide count in `AGENTS.md` rather than trusting a number in this doc); check keyboard nav and the browser print preview (`Cmd`/`Ctrl` + `P`). There is no speaker-notes toggle key.
- Confirm the Netlify Deploy Preview works after opening the PR.

---

## Step 10 -- Open the PR

Push your branch and open the PR on the staging fork, targeting `main`:

```bash
git add .
git commit -m "feat(slides): rebuild [Month] [Year] deck for [host] (ST-XXX)"
git push -u origin event/2027-03-acme-corp
gh pr create --repo mcleo-d/london-js-slides --base main \
  --title "[ST-XXX] feat(slides): rebuild [Month] [Year] deck for [Host]" \
  --body "Adapts the deck for London.js [Month] [Year]..."
```

The live Netlify site builds from the canonical repository only. A pull request on the staging fork is previewed by a separate Netlify preview site, and its preview address appears on the pull request. If no preview appears, check the render locally with `make dev` or `make render` before asking for a merge.

---

## Quick reference

| Thing to change | Where |
|---|---|
| Slide copy (talks, bios, stats) | `slides.jsx` |
| Logo files | `assets/` |
| Entry point HTML | New `London JS - [Month] [Year].html` (copied from previous) |
| Cache-bust integers | `<script src="slides.jsx?v=N">` inside the new HTML |
| Root redirect | `netlify.toml` |
| Archive of outgoing event | Tags `<event-id>-live` and `<event-id>-final`, then git branch `archive/<event-id>` cut from the `-final` tag, pushed to origin (the staging fork), carried to the canonical repository at promotion |
