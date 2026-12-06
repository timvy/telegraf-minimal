#!/bin/sh
set -e

if ! getent group telegraf >/dev/null; then
  groupadd -r telegraf
fi
if ! id telegraf >/dev/null 2>&1; then
  useradd -r -M -g telegraf -d /etc/telegraf -s /bin/false telegraf
fi

if [ -d /run/systemd/system ]; then
  systemctl daemon-reload
  # Enabled, not started: /etc/default/telegraf needs its values filled in
  # first. On upgrade, restart if it was already running.
  systemctl enable telegraf >/dev/null
  if systemctl is-active --quiet telegraf; then
    systemctl restart telegraf
  fi
fi
