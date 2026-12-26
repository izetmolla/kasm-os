#!/usr/bin/env bash
# Build the KasmOS Dev image with this machine's Docker and publish it to Docker Hub.
#
# Usage:
#   docker login              # once, before the first push
#   ./run.sh                  # build and push
#   ./run.sh build            # build only
#   ./run.sh push             # push the image that was already built
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ACTION="${1:-all}"
IMAGE="${DOCKERHUB_USER:-izetmolla}/${IMAGE_NAME:-kasmos-dev}"
IMAGE_TAG="${IMAGE_TAG:-1.19.0}"

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

# Checked before the build so a missing login does not waste a long build.
check_login() {
  grep -qs 'index.docker.io' "${DOCKER_CONFIG:-${HOME}/.docker}/config.json" \
    || die "not logged in to Docker Hub. Run: docker login"
}

build_image() {
  echo "Building ${IMAGE}:${IMAGE_TAG}"
  # The default builder stores the image in local Docker, where push can find it.
  docker buildx build --builder default --load --platform linux/amd64 \
    -t "${IMAGE}:${IMAGE_TAG}" \
    -t "${IMAGE}:latest" \
    "${ROOT_DIR}/kasmos-dev"
}

push_image() {
  docker image inspect "${IMAGE}:${IMAGE_TAG}" >/dev/null 2>&1 \
    || die "${IMAGE}:${IMAGE_TAG} is not built yet. Run: ./run.sh build"
  echo "Publishing ${IMAGE}:${IMAGE_TAG} and ${IMAGE}:latest"
  docker push "${IMAGE}:${IMAGE_TAG}"
  docker push "${IMAGE}:latest"
}

docker info >/dev/null 2>&1 || die "cannot reach Docker on this machine"

case "${ACTION}" in
  build) build_image ;;
  push)  check_login; push_image ;;
  all)   check_login; build_image; push_image ;;
  *)     die "unknown action '${ACTION}'. Use build, push, or all" ;;
esac

echo "Done: ${IMAGE}:${IMAGE_TAG}"
