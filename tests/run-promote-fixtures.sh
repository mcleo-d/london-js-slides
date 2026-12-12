#!/usr/bin/env bash
# Tests scripts/promote-to-upstream.sh against throwaway local repositories.
# Touches no real remote and needs no network.
#
# Usage: bash tests/run-promote-fixtures.sh

set -euo pipefail

TEST_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$TEST_DIR/.." && pwd)"
PROMOTE="${PROMOTE:-$REPO_ROOT/scripts/promote-to-upstream.sh}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PASS_COUNT=0
FAIL_COUNT=0
ok()   { PASS_COUNT=$((PASS_COUNT + 1)); echo "PASS: $1"; }
fail() { FAIL_COUNT=$((FAIL_COUNT + 1)); echo "FAIL: $1"; }
check() { if eval "$2"; then ok "$1"; else fail "$1"; fi; }

g() { git -c user.name=test -c user.email=test@example.invalid -c init.defaultBranch=main -c push.negotiate=false "$@"; }
sha() { git --git-dir="$1" rev-parse --verify --quiet "$2" 2> /dev/null || true; }

setup() { # fresh canonical, staging and a working clone with both remotes
  rm -rf "$WORK/canonical.git" "$WORK/staging.git" "$WORK/w"
  g init --quiet --bare "$WORK/canonical.git"
  g init --quiet --bare "$WORK/staging.git"
  g init --quiet "$WORK/w"
  cd "$WORK/w"
  g remote add upstream "$WORK/canonical.git"
  g remote add origin "$WORK/staging.git"
  echo one > deck.txt && g add deck.txt && g commit --quiet -m one
  g push --quiet upstream main && g push --quiet origin main
}

commit_on_staging() { # message
  cd "$WORK/w"
  echo "$1" >> deck.txt && g commit --quiet -am "$1" && g push --quiet origin main
}

commit_on_canonical() { # message; a change made on the canonical repository only
  rm -rf "$WORK/c" && g clone --quiet --branch main "$WORK/canonical.git" "$WORK/c"
  cd "$WORK/c" && echo "$1" > community.txt && g add community.txt && g commit --quiet -m "$1" && g push --quiet origin main
  cd "$WORK/w"
}

run() { cd "$WORK/w"; set +e; OUT="$(bash "$PROMOTE" "$@" 2>&1)"; RC=$?; set -e; }

# Case 1: fast-forward with a new annotated tag and a new archive branch
setup
g branch archive/nov-2026 main && g push --quiet origin archive/nov-2026 && g branch --quiet -D archive/nov-2026
commit_on_staging two
g tag -a jan2027-v1 -m "build one" && g push --quiet origin jan2027-v1 && g tag -d jan2027-v1 > /dev/null
run
check "1 exits 0" '[ "$RC" -eq 0 ]'
check "1 main carried across" '[ "$(sha "$WORK/canonical.git" refs/heads/main)" = "$(sha "$WORK/staging.git" refs/heads/main)" ]'
check "1 tag carried across as an annotated tag" '[ "$(git --git-dir="$WORK/canonical.git" cat-file -t refs/tags/jan2027-v1 2> /dev/null)" = "tag" ]'
check "1 archive branch carried across" '[ -n "$(sha "$WORK/canonical.git" refs/heads/archive/nov-2026)" ]'
check "1 no helper refs left behind" '[ -z "$(g for-each-ref refs/promote-staging/)" ]'

# Case 2: already in step
run
check "2 exits 0 with nothing to do" '[ "$RC" -eq 0 ] && echo "$OUT" | grep -q "already in step"'

# Case 3: diverged, nothing is pushed
setup
commit_on_canonical community
commit_on_staging three
g tag -a jan2027-v2 -m "build two" && g push --quiet origin jan2027-v2 && g tag -d jan2027-v2 > /dev/null
BEFORE="$(sha "$WORK/canonical.git" refs/heads/main)"
run
check "3 exits 2" '[ "$RC" -eq 2 ]'
check "3 canonical main untouched" '[ "$(sha "$WORK/canonical.git" refs/heads/main)" = "$BEFORE" ]'
check "3 no tag pushed" '[ -z "$(sha "$WORK/canonical.git" refs/tags/jan2027-v2)" ]'

# Case 4: staging behind canonical is not an error and pushes nothing to main
setup
commit_on_canonical community
BEFORE="$(sha "$WORK/canonical.git" refs/heads/main)"
run
check "4 exits 0" '[ "$RC" -eq 0 ] && echo "$OUT" | grep -q "behind"'
check "4 canonical main untouched" '[ "$(sha "$WORK/canonical.git" refs/heads/main)" = "$BEFORE" ]'

# Case 5: a tag that exists on both with different targets is never moved
setup
g tag -a jan2027-live -m "canonical" && g push --quiet upstream jan2027-live && g tag -d jan2027-live > /dev/null
commit_on_staging four
g tag -a jan2027-live -m "staging" && g push --quiet origin jan2027-live && g tag -d jan2027-live > /dev/null
KEEP="$(sha "$WORK/canonical.git" refs/tags/jan2027-live)"
run
check "5 exits 0 and warns" '[ "$RC" -eq 0 ] && echo "$OUT" | grep -q "WARNING - tag jan2027-live"'
check "5 existing tag not moved" '[ "$(sha "$WORK/canonical.git" refs/tags/jan2027-live)" = "$KEEP" ]'

# Case 6: dry run pushes nothing
setup
commit_on_staging five
BEFORE="$(sha "$WORK/canonical.git" refs/heads/main)"
run --dry-run
check "6 exits 0" '[ "$RC" -eq 0 ] && echo "$OUT" | grep -q "would push"'
check "6 canonical main untouched" '[ "$(sha "$WORK/canonical.git" refs/heads/main)" = "$BEFORE" ]'

# Case 8: a tag and an archive branch on unmerged work are not carried across
setup
cd "$WORK/w"
g checkout --quiet -b event/unmerged && echo draft >> deck.txt && g commit --quiet -am draft
g tag -a jan2027-rc1 -m "draft build" && g push --quiet origin event/unmerged jan2027-rc1 && g tag -d jan2027-rc1 > /dev/null
g push --quiet origin event/unmerged:refs/heads/archive/draft-2027
g checkout --quiet main
run
check "8 exits 0 with notices" '[ "$RC" -eq 0 ] && echo "$OUT" | grep -q "NOTICE - tag jan2027-rc1" && echo "$OUT" | grep -q "NOTICE - archive branch archive/draft-2027"'
check "8 unmerged tag not carried across" '[ -z "$(sha "$WORK/canonical.git" refs/tags/jan2027-rc1)" ]'
check "8 unmerged archive branch not carried across" '[ -z "$(sha "$WORK/canonical.git" refs/heads/archive/draft-2027)" ]'

# Case 9: a refused push exits 3 and leaves no helper refs
setup
g tag -a jan2027-v9 -m "build nine" && g push --quiet origin jan2027-v9 && g tag -d jan2027-v9 > /dev/null
printf '#!/bin/sh\nexit 1\n' > "$WORK/canonical.git/hooks/pre-receive" && chmod +x "$WORK/canonical.git/hooks/pre-receive"
run
check "9 exits 3 when a push is refused" '[ "$RC" -eq 3 ]'
check "9 no helper refs left behind" '[ -z "$(g for-each-ref refs/promote-staging/)" ]'

# Case 7: a missing remote is a setup error
setup
g remote remove upstream
run
check "7 exits 1" '[ "$RC" -eq 1 ]'

echo
echo "promote fixtures: $PASS_COUNT passed, $FAIL_COUNT failed"
[ "$FAIL_COUNT" -eq 0 ]
