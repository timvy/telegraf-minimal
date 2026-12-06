#!/usr/bin/env bash
# Verify a built binary can load every config in configs/.
# Fails if a config references a plugin that was not compiled in.
set -euo pipefail

BIN="${1:?usage: check.sh <path-to-telegraf-binary>}"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_DIR="${REPO_ROOT}/configs"

"${BIN}" --version

status=0
shopt -s nullglob
for f in "${CONFIG_DIR}"/*.conf; do
  echo "--- checking ${f#"${REPO_ROOT}/"}"
  "${BIN}" config check --config "$f" || status=1
done
for d in "${CONFIG_DIR}"/*/; do
  d="${d%/}"
  echo "--- checking ${d#"${REPO_ROOT}/"}/"
  "${BIN}" config check --config-directory "$d" || status=1
done

echo "--- compiled-in plugins"
"${BIN}" plugins

exit "${status}"
