#!/usr/bin/env bash
# Carries a release from the staging fork to the canonical repository.
#
# Pushes three things from the staging remote to the canonical remote:
#   1. main, fast-forward only
#   2. archive/* branches the canonical repository does not have yet
#   3. tags the canonical repository does not have yet
#
# It never forces, never deletes and never moves a branch or tag that already
# exists on the canonical repository. If the two main branches have diverged
# it stops before pushing anything. An archive branch or tag is carried across
# only when its commit is already part of the staging fork's main, so nothing
# unmerged reaches the canonical repository.
#
# Run by a maintainer with push access to the canonical repository, after
# merging on the staging fork. Automated contributors do not run this.
#
# Usage: bash scripts/promote-to-upstream.sh [--dry-run]
#   STAGING_REMOTE   remote name of the staging fork       (default: origin)
#   CANONICAL_REMOTE remote name of the canonical repo     (default: upstream)
#
# Exit codes: 0 done or nothing to do, 1 usage or setup error,
#             2 main branches have diverged, 3 a push did not land.

set -euo pipefail

STAGING_REMOTE="${STAGING_REMOTE:-origin}"
CANONICAL_REMOTE="${CANONICAL_REMOTE:-upstream}"
DRY_RUN=0

case "${1:-}" in
  "") ;;
  --dry-run) DRY_RUN=1 ;;
  *) echo "Usage: $0 [--dry-run]" >&2; exit 1 ;;
esac

for remote in "$STAGING_REMOTE" "$CANONICAL_REMOTE"; do
  if ! git remote get-url "$remote" > /dev/null 2>&1; then
    echo "promote: ERROR - no remote named '$remote'. See docs/RELEASE.md, Promotion." >&2
    exit 1
  fi
done

say() { echo "promote: $*"; }

push() {
  if [ "$DRY_RUN" -eq 1 ]; then
    say "dry run, would push: $*"
  else
    if ! git push --quiet "$CANONICAL_REMOTE" "$@"; then
      echo "promote: ERROR - push did not land: $*" >&2
      exit 3
    fi
  fi
}

remote_sha() { # remote, full ref name -> sha or empty
  git ls-remote "$1" "$2" | awk '{print $1}' | head -n 1
}

trap 'git for-each-ref --format="%(refname)" refs/promote-staging/ | while read -r r; do git update-ref -d "$r"; done' EXIT

say "fetching '$STAGING_REMOTE' and '$CANONICAL_REMOTE'"
git fetch --quiet --prune "$STAGING_REMOTE" '+refs/heads/*:refs/remotes/'"$STAGING_REMOTE"'/*'
git fetch --quiet "$CANONICAL_REMOTE" '+refs/heads/*:refs/remotes/'"$CANONICAL_REMOTE"'/*'

STAGING_MAIN="$(git rev-parse --verify --quiet "refs/remotes/$STAGING_REMOTE/main" || true)"
CANONICAL_MAIN="$(git rev-parse --verify --quiet "refs/remotes/$CANONICAL_REMOTE/main" || true)"
if [ -z "$STAGING_MAIN" ] || [ -z "$CANONICAL_MAIN" ]; then
  echo "promote: ERROR - could not read main on both remotes." >&2
  exit 1
fi

# 1. main, fast-forward only
if [ "$STAGING_MAIN" = "$CANONICAL_MAIN" ]; then
  say "main is already in step (${STAGING_MAIN:0:7})"
elif git merge-base --is-ancestor "$CANONICAL_MAIN" "$STAGING_MAIN"; then
  say "main: ${CANONICAL_MAIN:0:7} -> ${STAGING_MAIN:0:7}, commits to carry across:"
  git log --oneline "$CANONICAL_MAIN..$STAGING_MAIN" | sed 's/^/promote:   /'
  push "$STAGING_MAIN:refs/heads/main"
elif git merge-base --is-ancestor "$STAGING_MAIN" "$CANONICAL_MAIN"; then
  say "the staging fork is behind the canonical repository; nothing to promote on main."
  say "Sync the fork before the next piece of work starts."
else
  echo "promote: STOP - main has diverged between '$STAGING_REMOTE' and '$CANONICAL_REMOTE'." >&2
  echo "promote: Nothing was pushed. Sync the staging fork with the canonical repository, then run this again." >&2
  exit 2
fi

# 2. archive branches the canonical repository does not have
git for-each-ref --format='%(refname:strip=3) %(objectname)' "refs/remotes/$STAGING_REMOTE/archive/" |
while read -r name sha; do
  have="$(remote_sha "$CANONICAL_REMOTE" "refs/heads/$name")"
  if [ -z "$have" ]; then
    if git merge-base --is-ancestor "$sha" "$STAGING_MAIN"; then
      say "archive branch to carry across: $name (${sha:0:7})"
      push "$sha:refs/heads/$name"
    else
      say "NOTICE - archive branch $name has commits that are not on main; not carried across."
    fi
  elif [ "$have" != "$sha" ]; then
    say "WARNING - $name differs between the two repositories; left as it is."
  fi
done

# 3. tags the canonical repository does not have
STAGING_TAGS="$(git ls-remote --tags --refs "$STAGING_REMOTE" | awk '{print $2 " " $1}')"
CANONICAL_TAGS="$(git ls-remote --tags --refs "$CANONICAL_REMOTE" | awk '{print $2 " " $1}')"
echo "$STAGING_TAGS" | while read -r ref sha; do
  [ -n "$ref" ] || continue
  have="$(echo "$CANONICAL_TAGS" | awk -v r="$ref" '$1 == r {print $2}')"
  if [ -z "$have" ]; then
    tmp="refs/promote-staging/${ref#refs/tags/}"
    git fetch --quiet "$STAGING_REMOTE" "+$ref:$tmp"
    if git merge-base --is-ancestor "$(git rev-parse "$tmp^{commit}")" "$STAGING_MAIN"; then
      say "tag to carry across: ${ref#refs/tags/}"
      push "$tmp:$ref"
    else
      say "NOTICE - tag ${ref#refs/tags/} points at a commit that is not on main; not carried across."
    fi
    git update-ref -d "$tmp"
  elif [ "$have" != "$sha" ]; then
    say "WARNING - tag ${ref#refs/tags/} differs between the two repositories; left as it is."
  fi
done

# 4. confirm
if [ "$DRY_RUN" -eq 1 ]; then
  say "dry run finished; nothing was pushed."
  exit 0
fi
NOW="$(remote_sha "$CANONICAL_REMOTE" refs/heads/main)"
if git merge-base --is-ancestor "$STAGING_MAIN" "$NOW" 2> /dev/null || [ "$NOW" = "$STAGING_MAIN" ]; then
  say "done. canonical main is at ${NOW:0:7}."
else
  echo "promote: ERROR - canonical main is at ${NOW:0:7}, expected ${STAGING_MAIN:0:7}." >&2
  exit 3
fi
