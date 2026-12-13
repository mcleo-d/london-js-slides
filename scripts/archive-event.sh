#!/usr/bin/env bash
# Cuts the archive branch for a finished event from its -final tag and pushes
# it to origin.
#
# Usage: bash scripts/archive-event.sh <event-id>
#   e.g. bash scripts/archive-event.sh 2026-11-slack
#
# The event id is year, month and host: YYYY-MM-host. The branch
# archive/<event-id> is cut from the annotated tag <event-id>-final, which
# must already be on origin and part of origin/main's history. Nothing is
# checked out and the working tree is not touched.
#
# Exit codes: 0 done or already there, 1 usage or setup error,
# 2 the branch exists on origin at a different commit, 3 the push did not land.

set -euo pipefail

ID="${1:-}"

if [ -z "$ID" ]; then
  echo "ERROR: event id is required." >&2
  echo "Usage: $0 <event-id>   e.g. $0 2026-11-slack" >&2
  exit 1
fi

if ! echo "$ID" | grep -qE '^[0-9]{4}-(0[1-9]|1[0-2])-[a-z0-9]+(-[a-z0-9]+)*$'; then
  echo "ERROR: event id must be YYYY-MM-host in lower case, for example 2026-11-slack." >&2
  exit 1
fi

TAG="${ID}-final"
BRANCH="archive/${ID}"

git fetch --quiet origin '+refs/heads/main:refs/remotes/origin/main' "+refs/tags/${TAG}:refs/tags/${TAG}" 2> /dev/null || {
  echo "ERROR: could not fetch tag '${TAG}' from origin. Either origin cannot be reached, or the tag is not there yet: tag the close-out commit first (see docs/RELEASE.md)." >&2
  exit 1
}

if [ "$(git rev-parse --is-shallow-repository)" = "true" ]; then
  echo "ERROR: this is a shallow clone. Run 'git fetch --unshallow origin' first." >&2
  exit 1
fi

if [ "$(git cat-file -t "refs/tags/${TAG}")" != "tag" ]; then
  echo "ERROR: tag '${TAG}' is a lightweight tag. Event tags must be annotated." >&2
  exit 1
fi

COMMIT="$(git rev-parse "refs/tags/${TAG}^{commit}")"

if ! git merge-base --is-ancestor "$COMMIT" refs/remotes/origin/main; then
  echo "ERROR: tag '${TAG}' points at ${COMMIT}, which is not part of origin/main." >&2
  exit 1
fi

EXISTING="$(git ls-remote origin "refs/heads/${BRANCH}" | cut -f1)"
if [ -n "$EXISTING" ]; then
  if [ "$EXISTING" = "$COMMIT" ]; then
    echo "INFO: branch '${BRANCH}' is already on origin at ${COMMIT}. Nothing to do."
    exit 0
  fi
  echo "ERROR: branch '${BRANCH}' is on origin at ${EXISTING}, not at the tag's commit ${COMMIT}. Nothing was changed." >&2
  exit 2
fi

echo "Cutting '${BRANCH}' from tag '${TAG}' (${COMMIT}) ..."
git push --quiet origin "${COMMIT}:refs/heads/${BRANCH}" || {
  echo "ERROR: the push of '${BRANCH}' was refused." >&2
  exit 3
}

LANDED="$(git ls-remote origin "refs/heads/${BRANCH}" | cut -f1)"
if [ "$LANDED" != "$COMMIT" ]; then
  echo "ERROR: the push did not land: origin shows '${LANDED}' for '${BRANCH}'." >&2
  exit 3
fi

echo "Done. '${BRANCH}' is on origin at ${COMMIT}."
echo "It reaches the canonical repository at the next promotion."
