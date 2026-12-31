#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NATIVE_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
TINYASR_DIR="${NATIVE_DIR}/third_party/tinyasr"
BUILD_ROOT="${NATIVE_DIR}/build/ios"
OUT_DIR="${NATIVE_DIR}/build/output"
DEPLOYMENT_TARGET="16.4"

"${SCRIPT_DIR}/fetch_tinyasr.sh"

export IPHONEOS_DEPLOYMENT_TARGET="${DEPLOYMENT_TARGET}"

echo "=== Building tinyasr Rust staticlibs for iOS ==="
for target in aarch64-apple-ios aarch64-apple-ios-sim x86_64-apple-ios; do
  rustup target add "${target}" >/dev/null
  (
    cd "${TINYASR_DIR}"
    cargo build --release --features c-api --target "${target}"
  )
done

# Create universal simulator staticlib (arm64 + x86_64).
SIM_STATIC_DIR="${BUILD_ROOT}/sim_static"
mkdir -p "${SIM_STATIC_DIR}"
lipo -create \
  "${TINYASR_DIR}/target/aarch64-apple-ios-sim/release/libtinyasr.a" \
  "${TINYASR_DIR}/target/x86_64-apple-ios/release/libtinyasr.a" \
  -output "${SIM_STATIC_DIR}/libtinyasr.a"

build_slice() {
  local name="$1" sysroot="$2" archs="$3" static_lib="$4"
  local dir="${BUILD_ROOT}/${name}"
  rm -rf "${dir}"
  cmake -S "${NATIVE_DIR}" -B "${dir}" -G Xcode \
    -DCMAKE_SYSTEM_NAME=iOS \
    -DCMAKE_OSX_SYSROOT="${sysroot}" \
    -DCMAKE_OSX_ARCHITECTURES="${archs}" \
    -DCMAKE_OSX_DEPLOYMENT_TARGET="${DEPLOYMENT_TARGET}" \
    -DCMAKE_XCODE_ATTRIBUTE_ONLY_ACTIVE_ARCH=NO \
    -DCMAKE_XCODE_ATTRIBUTE_CODE_SIGNING_ALLOWED=NO \
    -DTINYASR_DIR="${TINYASR_DIR}" \
    -DTINYASR_STATIC_LIB="${static_lib}"
  cmake --build "${dir}" --config Release
}

build_slice "device" "iphoneos" "arm64" \
  "${TINYASR_DIR}/target/aarch64-apple-ios/release/libtinyasr.a"
build_slice "simulator" "iphonesimulator" "arm64;x86_64" \
  "${SIM_STATIC_DIR}/libtinyasr.a"

# Avoid `grep -q` with `set -o pipefail`: closing the pipe early sends SIGPIPE to nm.
IOS_SYMS="$(nm -gU "${BUILD_ROOT}/device/Release-iphoneos/auddio_tinyasr.framework/auddio_tinyasr")"
grep -w "_tinyasr_file_next" <<< "${IOS_SYMS}" >/dev/null
grep -w "_ata_configure_platform_threads" <<< "${IOS_SYMS}" >/dev/null

rm -rf "${OUT_DIR}/ios/auddio_tinyasr.xcframework"
mkdir -p "${OUT_DIR}/ios"
xcodebuild -create-xcframework \
  -framework "${BUILD_ROOT}/device/Release-iphoneos/auddio_tinyasr.framework" \
  -framework "${BUILD_ROOT}/simulator/Release-iphonesimulator/auddio_tinyasr.framework" \
  -output "${OUT_DIR}/ios/auddio_tinyasr.xcframework"

echo "Built ${OUT_DIR}/ios/auddio_tinyasr.xcframework"
