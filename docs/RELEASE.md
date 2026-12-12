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

## Tag convention

One annotated tag per cache-bust build, plus a small set of named milestones:

| Tag | Meaning |
|---|---|
| `<event>-vNNN` | One per cache-bust build, where `NNN` matches the `?v=` integer bumped in the entry HTML |
| `<event>-rcN` | Release candidate, incrementing from `rc1` |
| `<event>-live` | The build that went live at the event |
| `<event>-final` | The build state at the end of the event, before archiving |
| `<event>-base` | The starting point before any changes for that event |

`<event>` is the same slug used for the archive branch, for example `nov2026`
or `july2026`.

Create an annotated tag (not a lightweight one) so it carries a message:

```bash
git tag -a nov2026-v126 -m "Cache-bust v=126: fix lineup slide spacing"
```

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
      on its `archive/<month>-<year>` branch).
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
  git checkout nov2026-live
  make dev
  ```

---

## Archive

After an event ends, create the archive branch from its `-final` tag:

```bash
git branch archive/<month>-<year> <event>-final
git push origin archive/<month>-<year>
```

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
