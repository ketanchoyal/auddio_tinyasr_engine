#!/usr/bin/env bash
set -euo pipefail

TINYASR_COMMIT="c2e03f26442ab2e4b9e14c3919a85eede2f86d84"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NATIVE_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
TARGET_DIR="${NATIVE_DIR}/third_party/tinyasr"

if [ -d "${TARGET_DIR}/.git" ]; then
  CURRENT="$(git -C "${TARGET_DIR}" rev-parse HEAD)"
  if [ "${CURRENT}" = "${TINYASR_COMMIT}" ]; then
    echo "tinyasr already at pinned commit ${TINYASR_COMMIT}"
    exit 0
  fi
fi

mkdir -p "$(dirname "${TARGET_DIR}")"
if [ ! -d "${TARGET_DIR}/.git" ]; then
  git clone --no-checkout https://github.com/dkaraush/tinyasr.git "${TARGET_DIR}"
fi

git -C "${TARGET_DIR}" fetch --depth 1 origin "${TINYASR_COMMIT}"
git -C "${TARGET_DIR}" checkout --detach "${TINYASR_COMMIT}"
echo "Checked out tinyasr at ${TINYASR_COMMIT}"
