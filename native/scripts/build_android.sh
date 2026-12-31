#!/usr/bin/env bash
set -euo pipefail

: "${ANDROID_NDK_HOME:?Set ANDROID_NDK_HOME to your NDK path}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NATIVE_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
TINYASR_DIR="${NATIVE_DIR}/third_party/tinyasr"
BUILD_ROOT="${NATIVE_DIR}/build/android"
OUT_DIR="${NATIVE_DIR}/build/output/jniLibs"
MIN_SDK="24"

"${SCRIPT_DIR}/fetch_tinyasr.sh"

host_tag() {
  local os
  os="$(uname -s)"
  case "${os}" in
    Darwin) echo "darwin-x86_64" ;;
    Linux) echo "linux-x86_64" ;;
    *) echo "Unsupported host OS: ${os}" >&2; exit 1 ;;
  esac
}

TOOLCHAIN_BIN="${ANDROID_NDK_HOME}/toolchains/llvm/prebuilt/$(host_tag)/bin"
if [ ! -d "${TOOLCHAIN_BIN}" ]; then
  TOOLCHAIN_BIN="${ANDROID_NDK_HOME}/toolchains/llvm/prebuilt/darwin-arm64/bin"
fi

build_abi() {
  local abi="$1" rust_target="$2" clang_prefix="$3" rustflags="${4:-}"
  local linker="${TOOLCHAIN_BIN}/${clang_prefix}${MIN_SDK}-clang"
  local ar="${TOOLCHAIN_BIN}/llvm-ar"
  local env_target cc_target
  env_target="$(echo "${rust_target}" | tr '[:lower:]-' '[:upper:]_')"
  cc_target="$(echo "${rust_target}" | tr '-' '_')"

  echo "=== Building tinyasr for Android ${abi} (${rust_target}) ==="
  rustup target add "${rust_target}" >/dev/null

  (
    cd "${TINYASR_DIR}"
    export "CARGO_TARGET_${env_target}_LINKER=${linker}"
    export "CARGO_TARGET_${env_target}_AR=${ar}"
    export "CC_${cc_target}=${linker}"
    export "AR_${cc_target}=${ar}"
    if [ -n "${rustflags}" ]; then
      export RUSTFLAGS="${rustflags}"
    fi
    cargo build --release --features c-api --target "${rust_target}"
  )

  local static_lib="${TINYASR_DIR}/target/${rust_target}/release/libtinyasr.a"
  local dir="${BUILD_ROOT}/${abi}"
  rm -rf "${dir}"

  cmake -S "${NATIVE_DIR}" -B "${dir}" -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE="${ANDROID_NDK_HOME}/build/cmake/android.toolchain.cmake" \
    -DANDROID_ABI="${abi}" \
    -DANDROID_PLATFORM="android-${MIN_SDK}" \
    -DCMAKE_BUILD_TYPE=Release \
    -DTINYASR_DIR="${TINYASR_DIR}" \
    -DTINYASR_STATIC_LIB="${static_lib}"
  cmake --build "${dir}"

  mkdir -p "${OUT_DIR}/${abi}"
  cp "${dir}/libauddio_tinyasr.so" "${OUT_DIR}/${abi}/libauddio_tinyasr.so"
  # Avoid `grep -q` with `set -o pipefail`: closing the pipe early sends SIGPIPE to llvm-nm.
  local syms
  syms="$("${TOOLCHAIN_BIN}/llvm-nm" -D --defined-only "${OUT_DIR}/${abi}/libauddio_tinyasr.so")"
  grep -w "tinyasr_file_next" <<< "${syms}" >/dev/null
  grep -w "ata_configure_platform_threads" <<< "${syms}" >/dev/null
}

build_abi "arm64-v8a" "aarch64-linux-android" "aarch64-linux-android"
build_abi "armeabi-v7a" "armv7-linux-androideabi" "armv7a-linux-androideabi" "-C target-feature=+neon"
build_abi "x86_64" "x86_64-linux-android" "x86_64-linux-android"

echo "Built Android .so libraries into ${OUT_DIR}"
