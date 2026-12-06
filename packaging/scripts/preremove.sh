#!/bin/sh
set -e
# $1 is "remove" on uninstall, "upgrade" on upgrade: only stop on uninstall.
if [ "$1" = remove ] && [ -d /run/systemd/system ]; then
  systemctl disable --now telegraf >/dev/null 2>&1 || true
fi
