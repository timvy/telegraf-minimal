#!/usr/bin/env bash
# Build a minimal Telegraf binary containing only the plugins used in configs/.
# Usage: scripts/build.sh <telegraf-source-dir> <output-dir>
# Honours GOOS / GOARCH for cross-compiling.
set -euo pipefail

SRC="${1:?usage: build.sh <telegraf-source-dir> <output-dir>}"
OUT="${2:?usage: build.sh <telegraf-source-dir> <output-dir>}"

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_DIR="${REPO_ROOT}/configs"
EXTRA_FILE="${REPO_ROOT}/extra-plugins.txt"

mkdir -p "${OUT}"
OUT="$(cd "${OUT}" && pwd)"
SRC="$(cd "${SRC}" && pwd)"

# Collect configs: every *.conf file and every sub-directory under configs/
args=()
shopt -s nullglob
for f in "${CONFIG_DIR}"/*.conf; do args+=(--config "$f"); done
for d in "${CONFIG_DIR}"/*/; do args+=(--config-dir "${d%/}"); done
shopt -u nullglob
if [[ ${#args[@]} -eq 0 ]]; then
  echo "error: no *.conf files or config directories found in ${CONFIG_DIR}" >&2
  exit 1
fi

cd "${SRC}"

# Ask upstream's custom_builder which plugins the configs need (no build).
tags="$(GOOS= GOARCH= go run ./tools/custom_builder --dry-run --tags --quiet "${args[@]}" \
  | sed -n 's/^Build tags: //p')"
if [[ -z "${tags}" ]]; then
  echo "error: custom_builder returned no build tags" >&2
  exit 1
fi

# Append plugins the builder can't detect (see extra-plugins.txt)
if [[ -f "${EXTRA_FILE}" ]]; then
  while IFS= read -r line; do
    line="${line%%#*}"
    line="$(echo "${line}" | tr -d '[:space:]')"
    [[ -z "${line}" ]] && continue
    [[ ",${tags}," == *",${line},"* ]] || tags+=",${line}"
  done < "${EXTRA_FILE}"
fi

version="$(git describe --exact-match --tags 2>/dev/null || cat "${REPO_ROOT}/.telegraf-version")"
version="${version#v}"
commit="$(git rev-parse --short=8 HEAD)"
pkg="github.com/influxdata/telegraf/internal"
ldflags="-w -s -X ${pkg}.Version=${version} -X ${pkg}.Commit=${commit} -X ${pkg}.Branch=minimal"

ext=""
[[ "$(go env GOOS)" == "windows" ]] && ext=".exe"

echo "Telegraf ${version} (${commit}) for $(go env GOOS)/$(go env GOARCH)"
echo "Build tags: ${tags}"

CGO_ENABLED=0 go build -trimpath -tags "${tags}" -ldflags "${ldflags}" \
  -o "${OUT}/telegraf${ext}" ./cmd/telegraf

echo "${tags}" > "${OUT}/build-tags.txt"
ls -l "${OUT}/telegraf${ext}"
