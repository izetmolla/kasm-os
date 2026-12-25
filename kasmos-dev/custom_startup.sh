#!/usr/bin/env bash
# Keep Docker and the Cloudflare Zero Trust daemon running for the session.
while true; do
  if ! pgrep -x dockerd >/dev/null 2>&1; then
    sudo -n /dockerstartup/kasm_post_run_root.sh >/tmp/kasmos-dev-startup.log 2>&1 || true
  elif ! pgrep -x warp-svc >/dev/null 2>&1; then
    sudo -n /dockerstartup/kasm_post_run_root.sh >/tmp/kasmos-dev-startup.log 2>&1 || true
  fi
  sleep 5
done
