#!/bin/sh
# FakeVeresiye rollback: switch the running container back to an image version
# built earlier by deploy.sh. No rebuild, no git changes -- just a retag + restart.
#
# Usage: deploy/rollback.sh <version>      (list available versions: docker images fakeveresiye)
set -eu

cd "$(dirname "$0")/.."
VERSION="${1:?usage: rollback.sh <version> -- see: docker images fakeveresiye}"

docker image inspect "fakeveresiye:$VERSION" >/dev/null 2>&1 || {
    echo "rollback: no local image fakeveresiye:$VERSION -- see: docker images fakeveresiye" >&2
    exit 1
}

echo "==> Rolling back to $VERSION"
docker tag "fakeveresiye:$VERSION" fakeveresiye:latest
docker compose up -d
echo "==> Rolled back to $VERSION"
