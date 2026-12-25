#!/usr/bin/env bash
# Build the KasmOS Dev image and publish it to Docker Hub.
#
# The image must be built on the Kasm Docker daemon. On the linuxserver Kasm
# install that daemon runs inside the kasm container.
#
# Usage:
#   ./run.sh                  # build and push
#   ./run.sh build            # build only
#   ./run.sh push             # tag and push an existing image
#   SSH_HOST=root@192.168.200.200 ./run.sh
#
# Docker Hub login must already exist on the daemon that pushes:
#   docker login
#   docker exec kasm docker login
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ACTION="${1:-all}"

DOCKERHUB_USER="${DOCKERHUB_USER:-izetmolla}"
IMAGE_NAME="${IMAGE_NAME:-kasmos-dev}"
IMAGE_TAG="${IMAGE_TAG:-1.19.0}"
LOCAL_IMAGE="${LOCAL_IMAGE:-${IMAGE_NAME}:${IMAGE_TAG}}"
REMOTE_IMAGE="${DOCKERHUB_USER}/${IMAGE_NAME}"
KASM_CONTAINER="${KASM_CONTAINER:-kasm}"
SSH_HOST="${SSH_HOST:-}"
REMOTE_BUILD_DIR="${REMOTE_BUILD_DIR:-/opt/portainer/kasm/data/custom/kasmos-dev}"
INNER_BUILD_DIR="${INNER_BUILD_DIR:-/opt/custom/kasmos-dev}"

log() {
  printf '%s\n' "$*"
}

die() {
  printf 'error: %s\n' "$*" >&2
  exit 1
}

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "missing command: $1"
}

run_host() {
  if [[ -n "${SSH_HOST}" ]]; then
    ssh -o BatchMode=yes -o ConnectTimeout=10 "${SSH_HOST}" "$@"
  else
    "$@"
  fi
}

kasm_running() {
  run_host docker inspect -f '{{.State.Running}}' "${KASM_CONTAINER}" 2>/dev/null | grep -qx true
}

inner_docker() {
  run_host docker exec "${KASM_CONTAINER}" docker "$@"
}

sync_build_context() {
  need_cmd rsync
  if [[ -n "${SSH_HOST}" ]]; then
    log "Copying build context to ${SSH_HOST}:${REMOTE_BUILD_DIR}"
    run_host mkdir -p "${REMOTE_BUILD_DIR}"
    rsync -az --delete "${ROOT_DIR}/kasmos-dev/" "${SSH_HOST}:${REMOTE_BUILD_DIR}/"
  else
    log "Copying build context to ${REMOTE_BUILD_DIR}"
    mkdir -p "${REMOTE_BUILD_DIR}"
    rsync -az --delete "${ROOT_DIR}/kasmos-dev/" "${REMOTE_BUILD_DIR}/"
  fi
}

build_image() {
  [[ -f "${ROOT_DIR}/kasmos-dev/Dockerfile" ]] || die "kasmos-dev/Dockerfile not found"

  if kasm_running; then
    need_cmd docker
    sync_build_context
    log "Building ${LOCAL_IMAGE} on the Kasm Docker daemon"
    inner_docker build -t "${LOCAL_IMAGE}" "${INNER_BUILD_DIR}"
    inner_docker tag "${LOCAL_IMAGE}" "${REMOTE_IMAGE}:${IMAGE_TAG}"
    inner_docker tag "${LOCAL_IMAGE}" "${REMOTE_IMAGE}:latest"
    inner_docker images --format '{{.Repository}}:{{.Tag}} {{.Size}}'
    return
  fi

  need_cmd docker
  log "Kasm container not found. Building ${LOCAL_IMAGE} with the local Docker daemon"
  docker build -t "${LOCAL_IMAGE}" "${ROOT_DIR}/kasmos-dev"
  docker tag "${LOCAL_IMAGE}" "${REMOTE_IMAGE}:${IMAGE_TAG}"
  docker tag "${LOCAL_IMAGE}" "${REMOTE_IMAGE}:latest"
}

push_image() {
  if kasm_running; then
    need_cmd docker
    log "Publishing ${REMOTE_IMAGE}:${IMAGE_TAG} and ${REMOTE_IMAGE}:latest from the Kasm Docker daemon"
    inner_docker tag "${LOCAL_IMAGE}" "${REMOTE_IMAGE}:${IMAGE_TAG}"
    inner_docker tag "${LOCAL_IMAGE}" "${REMOTE_IMAGE}:latest"
    if ! inner_docker push "${REMOTE_IMAGE}:${IMAGE_TAG}"; then
      die "Docker Hub push failed. Run: docker exec ${KASM_CONTAINER} docker login"
    fi
    inner_docker push "${REMOTE_IMAGE}:latest"
    return
  fi

  need_cmd docker
  log "Publishing ${REMOTE_IMAGE}:${IMAGE_TAG} and ${REMOTE_IMAGE}:latest from the local Docker daemon"
  docker tag "${LOCAL_IMAGE}" "${REMOTE_IMAGE}:${IMAGE_TAG}"
  docker tag "${LOCAL_IMAGE}" "${REMOTE_IMAGE}:latest"
  docker push "${REMOTE_IMAGE}:${IMAGE_TAG}"
  docker push "${REMOTE_IMAGE}:latest"
}

case "${ACTION}" in
  build)
    build_image
    ;;
  push)
    push_image
    ;;
  all|"")
    build_image
    push_image
    ;;
  *)
    die "unknown action '${ACTION}'. Use build, push, or all"
    ;;
esac

log "Done. Image: ${REMOTE_IMAGE}:${IMAGE_TAG}"
