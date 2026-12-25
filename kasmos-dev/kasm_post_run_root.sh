#!/usr/bin/env bash
echo "Executing kasm_post_run_root.sh"

start_dockerd() {
  if pgrep -x dockerd >/dev/null 2>&1; then
    return 0
  fi
  mkdir -p /var/run /var/log
  nohup dockerd >/var/log/dockerd.log 2>&1 &
  for _ in $(seq 1 30); do
    if docker info >/dev/null 2>&1; then
      chmod 666 /var/run/docker.sock || true
      return 0
    fi
    sleep 1
  done
  echo "dockerd did not become ready" >&2
}

start_dbus() {
  if [ -S /run/dbus/system_bus_socket ]; then
    return 0
  fi
  mkdir -p /run/dbus
  dbus-daemon --system --fork || true
}

start_warp() {
  if pgrep -x warp-svc >/dev/null 2>&1; then
    return 0
  fi
  if [ -e /dev/net/tun ]; then
    nohup warp-svc >/var/log/warp-svc.log 2>&1 &
  else
    echo "Skipping warp-svc: /dev/net/tun is unavailable" >&2
  fi
}

start_dbus
start_dockerd
start_warp
