# Release process

This covers how a London.js event build moves from a working branch to the
live site, and how to roll it back or archive it afterwards. For adapting the
deck's content for a new event, see
[docs/ADAPT-FOR-NEW-EVENT.md](ADAPT-FOR-NEW-EVENT.md). For the general PR
workflow and pre-merge checklist, see [CONTRIBUTING.md](../CONTRIBUTING.md).

---

## Two repositories

- The canonical repository is `londonjs/london-js-slides`. The live deck (the Netlify site `london-js-slides`) builds from its `main`.
- The staging fork is `mcleo-d/london-js-slides`. Automated contributors reach the fork only: they push branches and tags there and open pull requests there, against `main`.
- A maintainer merges pull requests on the fork, with a merge commit, then carries the release across to the canonical repository with `make promote` (see Promotion below).
- Nothing automatic changes the live deck. It changes only when the canonical `main` changes.
- Community members still fork the canonical repository and open announcement pull requests there. After merging one, press "Sync fork" on the staging fork before the next promotion. If GitHub offers both "Update branch" and "Discard commits", choose "Update branch"; "Discard commits" throws away work on the fork that has not been promoted yet.

---

## Event ids and tags

Every event has one id: year, month and host, in lower case, written `YYYY-MM-host` (for example `2026-11-slack`). The same id names the event's tags, its archive branch, its working branch and, when it has one, its folder under `docs/events/`.

Each event has three annotated tags. Once pushed, a tag is never moved or deleted.

| Tag | Points at | When it is made |
|---|---|---|
| `<event-id>-base` | `main` before the first change for the event | When work on the event starts |
| `<event-id>-live` | The commit the room saw on the night | The day after the event |
| `<event-id>-final` | The close-out commit, after any tidy-up that follows the event | At close-out; the archive branch is cut from it |

A release candidate tag, `<event-id>-rcN`, is optional. Make one only when a maintainer signs off a candidate. Do not tag every cache-bust build: the build number is the `?v=` integer in the entry file at every commit.

Create an annotated tag (not a lightweight one) so it carries a message:

```bash
git tag -a 2026-11-slack-live -m "London.js at Slack, 23 Nov 2026: deck as presented (build v=126)" <commit>
```

To see or present an event exactly as it was shown:

```bash
git checkout 2026-11-slack-live
make dev
```

### Event index

Add a row when an event's `-live` tag is made.

| Event id | Event | Build shown | Older names for the same event |
|---|---|---|---|
| `2026-04-motorway` | London.js at Motorway, 30 April 2026 | v=65 | Branch `archive/april-2026` |
| `2026-07-incident-io` | London.js at incident.io, 30 July 2026 | v=75 | Branch `archive/july-2026`; tag `july-2026`, which is a docs commit from 8 August and neither the deck as presented nor the close-out |
| `2026-10-veed` | London.js at VEED.IO, 28 October 2026 | v=82 | Branch `archive/october-2026` |
| `2026-11-slack` | London.js at Slack, 23 November 2026 | v=126 | Tags `nov2026-base`, `nov2026-vNNN`, `nov2026-rcN`, `nov2026-live`, `nov2026-live2`, `nov2026-final` |

Tags and branches made before December 2026 use the older names in the last column. They stay as they are. Two things to know about them: `nov2026-live` is build 124 from 20 November, three days before the event, so use `2026-11-slack-live` for the deck as presented; and the three older archive branches were cut from `main` some time after each event, so use the `-live` tag for the deck as presented and the branch for the close-out state.

The `-live` tags for the four 2026 events were added in December 2026. Each is the last commit on `main` before the event that changed the deck.

---

## Merge method

Release and go-live PRs for an event (the PRs covered by
[docs/ADAPT-FOR-NEW-EVENT.md](ADAPT-FOR-NEW-EVENT.md)) merge with a **merge
commit only** -- no squash, no rebase. Squashing or rebasing rewrites the
commits a build tag points at, so a tag can end up referencing a commit that
no longer exists on `main`. Merge commits keep every tagged commit reachable
from `main`'s history.

```bash
gh pr merge <PR-number> --merge --repo mcleo-d/london-js-slides
```

Every pull request is merged by a maintainer; automated contributors never merge.

---

## Production-wiring checklist

Run through this before merging a go-live PR to `main`:

- [ ] `netlify.toml` root redirect points at the new entry file.
- [ ] `README.md` and `AGENTS.md` describe the current event (date, venue,
      host, sponsor, talks).
- [ ] `CHANGELOG.md` has an entry for the current event.
- [ ] The previous entry HTML file is removed from `main` (it stays available
      on its `archive/<event-id>` branch).
- [ ] Brand-asset licence notes in `README.md` are current for the assets
      actually in `assets/`.
- [ ] No PII or secrets in any changed file.

---

## Promotion

After merging on the staging fork, the maintainer carries the release across
to the canonical repository. Run it from a clone where `origin` is the staging
fork and `upstream` is the canonical repository. Look first with
`bash scripts/promote-to-upstream.sh --dry-run`, then run `make promote` (or
`bash scripts/promote-to-upstream.sh`).

It carries across:

- `main`, fast-forward only.
- `archive/*` branches the canonical repository does not have yet.
- Tags the canonical repository does not have yet.

It never forces, deletes or moves anything. An archive branch or tag is carried
across only when its commit is already on the staging fork's `main`. One with
commits that are not on `main` is reported and left for a maintainer to push by
hand.

Exit codes: 0 done or nothing to do, 1 usage or setup error, 2 the two `main`
branches have diverged, 3 a push did not land.

If it stops because `main` has diverged, nothing was pushed. Press "Sync fork" on the staging fork and choose "Update branch", never "Discard commits", then run it again.

Automated contributors never run it.

---

## After deploy

Once the release has been promoted and Netlify has deployed the canonical main:

1. Open the production root URL and confirm it lands on the new entry HTML
   (check the browser address bar after the redirect, not just the link you
   clicked).
2. View source and confirm the `slides.jsx?v=N` query string matches the
   cache-bust integer you expect for this build.

---

## Rollback

Three options, in order of how much state they touch:

- **Netlify deploy history**: in the Netlify dashboard, roll back to the
  previous production deploy. Fastest option, no git changes.
- **Revert on `main`**: `git revert` the go-live merge commit and push. Use
  this when the Netlify rollback alone would not be enough (for example, the
  problem needs a code fix, not just an older deploy).
- **Present locally from a tag**: for an in-progress event, check out a known
  good tag and serve it locally as a fallback while the live site is fixed:

  ```bash
  git checkout 2026-11-slack-live
  make dev
  ```

---

## Archive

After an event's `-final` tag is on the staging fork, cut the archive branch from it:

```bash
bash scripts/archive-event.sh <event-id>
```

The script makes `archive/<event-id>` at the tag's commit. It refuses an id that is not `YYYY-MM-host`, a tag that is missing, lightweight or not part of `main`, and a branch that already exists at another commit.

For an automated contributor, `origin` is the staging fork. The push goes
there and is verified there with `git ls-remote origin`; the branch reaches the
canonical repository at the next promotion.

See [docs/ADAPT-FOR-NEW-EVENT.md](ADAPT-FOR-NEW-EVENT.md) for the full
archive procedure, including the `scripts/archive-event.sh` helper used
before the next event's changes land.

---

## Executor prompts: push and tag are separate steps

Every executor prompt that pushes a build and tags it must list the push and
the tag as separate numbered steps, each verified before moving to the next:

1. Push the branch or merge commit.
2. Confirm it landed:
   ```bash
   git ls-remote origin <branch-or-main>
   ```
   Compare the returned SHA against the local commit before proceeding.
3. Create the annotated tag and push it.
4. Confirm the tag landed:
   ```bash
   git ls-remote --tags origin <tag>
   ```

For an automated contributor, `origin` is the staging fork. Pushes and tags go
there and are verified there with `git ls-remote origin`; they reach the
canonical repository at the next promotion.

Do not combine push and tag into one step and assume both succeeded because
the command exited zero -- `git push` can succeed for the branch while a
separate tag push fails, or vice versa.
