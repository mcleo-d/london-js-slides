#!/usr/bin/env bash
# Tests scripts/archive-event.sh against throwaway local repositories.
# Touches no real remote and needs no network.
#
# Usage: bash tests/run-archive-fixtures.sh

set -euo pipefail

TEST_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$TEST_DIR/.." && pwd)"
ARCHIVE="${ARCHIVE:-$REPO_ROOT/scripts/archive-event.sh}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

PASS_COUNT=0
FAIL_COUNT=0
ok()   { PASS_COUNT=$((PASS_COUNT + 1)); echo "PASS: $1"; }
fail() { FAIL_COUNT=$((FAIL_COUNT + 1)); echo "FAIL: $1"; }
check() { if eval "$2"; then ok "$1"; else fail "$1"; fi; }

g() { git -c user.name=test -c user.email=test@example.invalid -c init.defaultBranch=main -c push.negotiate=false "$@"; }
sha() { git --git-dir="$1" rev-parse --verify --quiet "$2" 2> /dev/null || true; }
run() { set +e; OUT="$(cd "$WORK/w" && bash "$ARCHIVE" "$@" 2>&1)"; RC=$?; set -e; }

setup() { # fresh origin and a working clone with two commits on main
  rm -rf "$WORK/origin.git" "$WORK/w"
  g init --quiet --bare "$WORK/origin.git"
  g init --quiet "$WORK/w"
  cd "$WORK/w"
  g remote add origin "$WORK/origin.git"
  echo one > deck.txt && g add deck.txt && g commit --quiet -m one
  echo two >> deck.txt && g commit --quiet -am two
  FINAL="$(g rev-parse HEAD)"
  echo three >> deck.txt && g commit --quiet -am three
  g push --quiet origin main
}

# 1. Happy path: branch cut from the tag, not from main's tip.
setup
g tag -a 2026-11-slack-final -m final "$FINAL" && g push --quiet origin 2026-11-slack-final
BEFORE_HEAD="$(g rev-parse HEAD)"
run 2026-11-slack
check "1 exits 0" '[ "$RC" -eq 0 ]'
check "1 branch is at the tag commit" '[ "$(sha "$WORK/origin.git" refs/heads/archive/2026-11-slack)" = "$FINAL" ]'
check "1 branch is not at main tip" '[ "$(sha "$WORK/origin.git" refs/heads/archive/2026-11-slack)" != "$(sha "$WORK/origin.git" refs/heads/main)" ]'
check "1 working clone still on main at the same commit" '[ "$(cd "$WORK/w" && g rev-parse HEAD)" = "$BEFORE_HEAD" ] && [ "$(cd "$WORK/w" && g symbolic-ref --short HEAD)" = "main" ]'

# 2. Run again: nothing to do.
run 2026-11-slack
check "2 second run exits 0 and says already there" '[ "$RC" -eq 0 ] && echo "$OUT" | grep -q "already on origin"'

# 3. No id.
run
check "3 no id exits 1" '[ "$RC" -eq 1 ]'

# 4. Old-style and malformed ids are refused.
for bad in july-2026 nov2026 2026-13-slack 2026-11-Slack 2026-11- "2026-11-slack;x"; do
  run "$bad"
  check "4 refuses id '$bad'" '[ "$RC" -eq 1 ] && [ -z "$(sha "$WORK/origin.git" "refs/heads/archive/$bad")" ]'
done

# 5. Tag missing on origin.
setup
run 2027-01-google
check "5 missing tag exits 1 and makes no branch" '[ "$RC" -eq 1 ] && [ -z "$(sha "$WORK/origin.git" refs/heads/archive/2027-01-google)" ]'

# 6. Lightweight tag is refused.
setup
g tag 2027-01-google-final "$FINAL" && g push --quiet origin 2027-01-google-final
run 2027-01-google
check "6 lightweight tag exits 1 and makes no branch" '[ "$RC" -eq 1 ] && echo "$OUT" | grep -q "lightweight" && [ -z "$(sha "$WORK/origin.git" refs/heads/archive/2027-01-google)" ]'

# 7. Tag on a commit that is not part of main.
setup
g checkout --quiet -b side && echo side >> deck.txt && g commit --quiet -am side
g tag -a 2027-02-acme-final -m final && g push --quiet origin 2027-02-acme-final
g checkout --quiet main
run 2027-02-acme
check "7 tag off main exits 1 and makes no branch" '[ "$RC" -eq 1 ] && echo "$OUT" | grep -q "not part of origin/main" && [ -z "$(sha "$WORK/origin.git" refs/heads/archive/2027-02-acme)" ]'

# 8. Branch already on origin at another commit: refuse, change nothing.
setup
g tag -a 2027-03-acme-final -m final "$FINAL" && g push --quiet origin 2027-03-acme-final
g push --quiet origin main:refs/heads/archive/2027-03-acme
TIP="$(sha "$WORK/origin.git" refs/heads/main)"
run 2027-03-acme
check "8 different existing branch exits 2 and is left alone" '[ "$RC" -eq 2 ] && [ "$(sha "$WORK/origin.git" refs/heads/archive/2027-03-acme)" = "$TIP" ]'

# 9. A dirty working tree does not matter: nothing is checked out.
setup
g tag -a 2027-04-acme-final -m final "$FINAL" && g push --quiet origin 2027-04-acme-final
echo scratch >> "$WORK/w/deck.txt"
run 2027-04-acme
check "9 dirty tree still exits 0 and keeps the edit" '[ "$RC" -eq 0 ] && grep -q scratch "$WORK/w/deck.txt"'

# 10. A refused push exits 3 and leaves no branch.
setup
g tag -a 2027-05-acme-final -m final "$FINAL" && g push --quiet origin 2027-05-acme-final
printf '#!/bin/sh\necho refused >&2\nexit 1\n' > "$WORK/origin.git/hooks/pre-receive" && chmod +x "$WORK/origin.git/hooks/pre-receive"
run 2027-05-acme
check "10 refused push exits 3 and makes no branch" '[ "$RC" -eq 3 ] && [ -z "$(sha "$WORK/origin.git" refs/heads/archive/2027-05-acme)" ]'

# 11. A stale local tag of the same name is replaced by origin's.
setup
g tag -a 2027-06-acme-final -m final "$FINAL" && g push --quiet origin 2027-06-acme-final
g tag -f -a 2027-06-acme-final -m stale HEAD > /dev/null
run 2027-06-acme
check "11 stale local tag: branch is at origin's tag commit" '[ "$RC" -eq 0 ] && [ "$(sha "$WORK/origin.git" refs/heads/archive/2027-06-acme)" = "$FINAL" ]'

echo
echo "passed: $PASS_COUNT  failed: $FAIL_COUNT"
[ "$FAIL_COUNT" -eq 0 ]
