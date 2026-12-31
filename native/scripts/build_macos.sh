#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NATIVE_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
TINYASR_DIR="${NATIVE_DIR}/third_party/tinyasr"
BUILD_ROOT="${NATIVE_DIR}/build/macos"
OUT_DIR="${NATIVE_DIR}/build/output"
DEPLOYMENT_TARGET="13.0"

"${SCRIPT_DIR}/fetch_tinyasr.sh"

export MACOSX_DEPLOYMENT_TARGET="${DEPLOYMENT_TARGET}"

for target in aarch64-apple-darwin x86_64-apple-darwin; do
  rustup target add "${target}" >/dev/null
  (
    cd "${TINYASR_DIR}"
    cargo build --release --features c-api --target "${target}"
  )
done

UNI_DIR="${BUILD_ROOT}/universal_static"
mkdir -p "${UNI_DIR}"
lipo -create \
  "${TINYASR_DIR}/target/aarch64-apple-darwin/release/libtinyasr.a" \
  "${TINYASR_DIR}/target/x86_64-apple-darwin/release/libtinyasr.a" \
  -output "${UNI_DIR}/libtinyasr.a"

rm -rf "${BUILD_ROOT}/framework"
cmake -S "${NATIVE_DIR}" -B "${BUILD_ROOT}/framework" -G Xcode \
  -DCMAKE_OSX_ARCHITECTURES="arm64;x86_64" \
  -DCMAKE_OSX_DEPLOYMENT_TARGET="${DEPLOYMENT_TARGET}" \
  -DCMAKE_XCODE_ATTRIBUTE_ONLY_ACTIVE_ARCH=NO \
  -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED=NO \
  -DTINYASR_DIR="${TINYASR_DIR}" \
  -DTINYASR_STATIC_LIB="${UNI_DIR}/libtinyasr.a"
cmake --build "${BUILD_ROOT}/framework" --config Release

rm -rf "${OUT_DIR}/macos/auddio_tinyasr.xcframework"
mkdir -p "${OUT_DIR}/macos"
xcodebuild -create-xcframework \
  -framework "${BUILD_ROOT}/framework/Release/auddio_tinyasr.framework" \
  -output "${OUT_DIR}/macos/auddio_tinyasr.xcframework"

echo "Built ${OUT_DIR}/macos/auddio_tinyasr.xcframework"
