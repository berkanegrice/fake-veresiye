#!/bin/sh
# FakeVeresiye deploy: pull code, build a versioned image, restart, health-check.
#
# Usage (run from the project root on the server):
#   deploy/deploy.sh              deploy the latest commit on the current branch
#   deploy/deploy.sh v0.4.0       check out and deploy a specific tag/branch/commit
#
# Each build is tagged with its version (from `git describe`, e.g. a tag like v0.4.0,
# or a commit hash if no tags exist yet) in addition to :latest, so a bad deploy can be
# undone with rollback.sh -- no rebuild needed.
set -eu

cd "$(dirname "$0")/.."
REF="${1:-}"

echo "==> Fetching..."
git fetch --all --tags --prune

if [ -n "$REF" ]; then
    echo "==> Checking out $REF"
    git checkout "$REF"
else
    BRANCH=$(git rev-parse --abbrev-ref HEAD)
    echo "==> Pulling latest on $BRANCH"
    git pull --ff-only origin "$BRANCH"
fi

VERSION=$(git describe --tags --always --dirty)
echo "==> Deploying $VERSION"

echo "==> Building..."
docker compose build

docker tag fakeveresiye:latest "fakeveresiye:$VERSION"

echo "==> Restarting..."
docker compose up -d

echo "==> Waiting for health check..."
for i in $(seq 1 15); do
    if curl -fsS -o /dev/null "http://127.0.0.1:8080/"; then
        echo "==> Up and responding: $VERSION"
        docker image prune -f >/dev/null
        exit 0
    fi
    sleep 2
done

echo "deploy: app did not respond after restart -- check: docker compose logs" >&2
echo "deploy: roll back with: deploy/rollback.sh <previous-version>  (see: docker images fakeveresiye)" >&2
exit 1
