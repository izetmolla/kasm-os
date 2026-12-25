#!/usr/bin/env bash
# Build the KasmOS Dev image in a remote amd64 buildbox and publish it to Docker Hub.
#
# This workstation is not the builder. The script copies kasmos-dev/ into a
# docker:cli buildbox on the amd64 build host, then builds and pushes there.
#
# Usage:
#   ./run.sh                  # build and push
#   ./run.sh build            # build only
#   ./run.sh push             # push an image already built in the buildbox
#   BUILD_HOST=root@192.168.200.200 ./run.sh
#
# Docker Hub login can live on this machine:
#   docker login
# The script copies only the Hub auth into the buildbox for the push, then removes it.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ACTION="${1:-all}"

DOCKERHUB_USER="${DOCKERHUB_USER:-izetmolla}"
IMAGE_NAME="${IMAGE_NAME:-kasmos-dev}"
IMAGE_TAG="${IMAGE_TAG:-1.19.0}"
LOCAL_IMAGE="${LOCAL_IMAGE:-${IMAGE_NAME}:${IMAGE_TAG}}"
REMOTE_IMAGE="${DOCKERHUB_USER}/${IMAGE_NAME}"
KASM_CONTAINER="${KASM_CONTAINER:-kasm}"
BUILD_HOST="${BUILD_HOST:-${SSH_HOST:-}}"
BUILDBOX_IMAGE="${BUILDBOX_IMAGE:-docker:cli}"
BUILDBOX_NAME="${BUILDBOX_NAME:-kasmos-buildbox}"
BUILDBOX_DIR="${BUILDBOX_DIR:-/build}"
DOCKER_CONFIG_FILE="${DOCKER_CONFIG:-${HOME}/.docker}/config.json"
HUB_AUTH_COPIED=0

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

choose_build_host() {
  if [[ -n "${BUILD_HOST}" ]]; then
    return
  fi

  # An Apple Silicon workstation must not build this amd64 image locally.
  if [[ "$(uname -m)" != "x86_64" ]]; then
    BUILD_HOST="root@192.168.200.200"
  fi
}

remote() {
  if [[ -n "${BUILD_HOST}" ]]; then
    # Quote every argument so the remote shell does not re-split flags such as rm -rf.
    ssh -o BatchMode=yes -o ConnectTimeout=10 "${BUILD_HOST}" "$(printf '%q ' "$@")"
  else
    "$@"
  fi
}

remote_docker() {
  remote docker "$@"
}

buildbox() {
  remote_docker exec "${BUILDBOX_NAME}" "$@"
}

buildbox_i() {
  remote_docker exec -i "${BUILDBOX_NAME}" "$@"
}

buildbox_docker() {
  remote_docker exec "${BUILDBOX_NAME}" docker "$@"
}

buildbox_docker_i() {
  remote_docker exec -i "${BUILDBOX_NAME}" docker "$@"
}

start_buildbox() {
  if [[ -z "${BUILD_HOST}" ]]; then
    need_cmd docker
  fi
  log "Starting ${BUILDBOX_IMAGE} buildbox on ${BUILD_HOST:-local amd64 Docker}"
  remote_docker rm -f "${BUILDBOX_NAME}" >/dev/null 2>&1 || true
  remote_docker pull "${BUILDBOX_IMAGE}" >/dev/null
  remote_docker run -d \
    --name "${BUILDBOX_NAME}" \
    -v /var/run/docker.sock:/var/run/docker.sock \
    "${BUILDBOX_IMAGE}" sleep infinity >/dev/null

  if ! buildbox_docker info >/dev/null 2>&1; then
    die "buildbox cannot reach the amd64 Docker daemon"
  fi
  local arch
  arch="$(buildbox_docker info --format '{{.Architecture}}')"
  [[ "${arch}" == "x86_64" || "${arch}" == "amd64" ]] || die "buildbox architecture is ${arch}, expected amd64"
}

stop_buildbox() {
  remote_docker rm -f "${BUILDBOX_NAME}" >/dev/null 2>&1 || true
}

cleanup() {
  cleanup_copied_hub_auth
  stop_buildbox
}

sync_build_context() {
  need_cmd tar
  [[ -d "${ROOT_DIR}/kasmos-dev" ]] || die "kasmos-dev directory not found"
  [[ -f "${ROOT_DIR}/kasmos-dev/Dockerfile" ]] || die "kasmos-dev/Dockerfile not found"
  log "Copying build context into ${BUILDBOX_NAME}:${BUILDBOX_DIR}"
  buildbox sh -c "rm -rf '${BUILDBOX_DIR}' && mkdir -p '${BUILDBOX_DIR}'"
  COPYFILE_DISABLE=1 tar -C "${ROOT_DIR}/kasmos-dev" -cf - . \
    | buildbox_i tar -C "${BUILDBOX_DIR}" -xf -
}

local_hub_auth_available() {
  [[ -f "${DOCKER_CONFIG_FILE}" ]] || return 1
  need_cmd python3
  python3 - "${DOCKER_CONFIG_FILE}" <<'PY'
import json, sys
from pathlib import Path
cfg = json.loads(Path(sys.argv[1]).read_text())
auths = cfg.get("auths") or {}
hub = auths.get("https://index.docker.io/v1/") or auths.get("https://index.docker.io/v1") or {}
sys.exit(0 if hub.get("auth") or hub.get("identitytoken") else 1)
PY
}

buildbox_hub_auth_available() {
  buildbox sh -c 'test -s /root/.docker/config.json'
}

copy_hub_auth_into_buildbox() {
  log "Copying Docker Hub credentials into the buildbox"
  buildbox mkdir -p /root/.docker
  python3 - "${DOCKER_CONFIG_FILE}" <<'PY' | buildbox_i sh -c 'cat > /root/.docker/config.json && chmod 600 /root/.docker/config.json'
import json, sys
from pathlib import Path
cfg = json.loads(Path(sys.argv[1]).read_text())
auths = cfg.get("auths") or {}
hub = auths.get("https://index.docker.io/v1/") or auths.get("https://index.docker.io/v1")
if not hub:
    raise SystemExit("Docker Hub credentials not found")
print(json.dumps({"auths": {"https://index.docker.io/v1/": hub}}))
PY
  HUB_AUTH_COPIED=1
}

cleanup_copied_hub_auth() {
  if [[ "${HUB_AUTH_COPIED}" -eq 1 ]]; then
    buildbox rm -f /root/.docker/config.json >/dev/null 2>&1 || true
    HUB_AUTH_COPIED=0
  fi
}

ensure_buildbox_hub_login() {
  if [[ -n "${DOCKERHUB_TOKEN:-}" ]]; then
    log "Logging the buildbox in to Docker Hub"
    printf '%s' "${DOCKERHUB_TOKEN}" | buildbox_docker_i login -u "${DOCKERHUB_USER}" --password-stdin >/dev/null
    HUB_AUTH_COPIED=1
    return
  fi
  if buildbox_hub_auth_available; then
    return
  fi
  if local_hub_auth_available; then
    copy_hub_auth_into_buildbox
    return
  fi
  die "Docker Hub login missing. Run: docker login"
}

kasm_running() {
  remote_docker inspect -f '{{.State.Running}}' "${KASM_CONTAINER}" 2>/dev/null | grep -qx true
}

tag_kasm_image() {
  remote_docker exec "${KASM_CONTAINER}" docker tag "${REMOTE_IMAGE}:${IMAGE_TAG}" "${LOCAL_IMAGE}"
  remote_docker exec "${KASM_CONTAINER}" docker tag "${REMOTE_IMAGE}:${IMAGE_TAG}" "${REMOTE_IMAGE}:latest"
}

import_into_kasm_from_buildbox() {
  if ! kasm_running; then
    log "Kasm container not running. Skipping local workspace image import"
    return
  fi
  log "Copying the buildbox image into the Kasm Docker daemon"
  remote "docker save '${LOCAL_IMAGE}' | docker exec -i '${KASM_CONTAINER}' docker load"
  remote_docker exec "${KASM_CONTAINER}" docker tag "${LOCAL_IMAGE}" "${REMOTE_IMAGE}:${IMAGE_TAG}"
  tag_kasm_image
}

import_into_kasm_from_hub() {
  if ! kasm_running; then
    log "Kasm container not running. Skipping local workspace image import"
    return
  fi
  log "Pulling ${REMOTE_IMAGE}:${IMAGE_TAG} into the Kasm Docker daemon"
  if remote_docker exec "${KASM_CONTAINER}" docker pull "${REMOTE_IMAGE}:${IMAGE_TAG}"; then
    tag_kasm_image
    return
  fi
  import_into_kasm_from_buildbox
}

build_image() {
  start_buildbox
  sync_build_context
  log "Building ${REMOTE_IMAGE}:${IMAGE_TAG} in the amd64 buildbox"
  buildbox_docker build --platform linux/amd64 \
    -t "${LOCAL_IMAGE}" \
    -t "${REMOTE_IMAGE}:${IMAGE_TAG}" \
    -t "${REMOTE_IMAGE}:latest" \
    "${BUILDBOX_DIR}"
  buildbox_docker images --format '{{.Repository}}:{{.Tag}} {{.Size}}'
}

push_image() {
  if ! remote_docker inspect -f '{{.State.Running}}' "${BUILDBOX_NAME}" >/dev/null 2>&1; then
    start_buildbox
  fi
  buildbox_docker image inspect "${REMOTE_IMAGE}:${IMAGE_TAG}" >/dev/null 2>&1 \
    || die "image ${REMOTE_IMAGE}:${IMAGE_TAG} is not in the buildbox. Run: ./run.sh build"

  ensure_buildbox_hub_login
  log "Publishing ${REMOTE_IMAGE}:${IMAGE_TAG} and ${REMOTE_IMAGE}:latest from the buildbox"
  buildbox_docker push "${REMOTE_IMAGE}:${IMAGE_TAG}"
  buildbox_docker push "${REMOTE_IMAGE}:latest"
  cleanup_copied_hub_auth
}

choose_build_host
if [[ -n "${BUILD_HOST}" ]]; then
  need_cmd ssh
fi
trap cleanup EXIT

case "${ACTION}" in
  build)
    build_image
    import_into_kasm_from_buildbox
    ;;
  push)
    push_image
    import_into_kasm_from_hub
    ;;
  all|"")
    build_image
    push_image
    import_into_kasm_from_hub
    ;;
  *)
    die "unknown action '${ACTION}'. Use build, push, or all"
    ;;
esac

log "Done. Image: ${REMOTE_IMAGE}:${IMAGE_TAG}"
