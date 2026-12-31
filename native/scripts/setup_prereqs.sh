#!/usr/bin/env bash
# MUST be sourced, not executed: it exports ANDROID_NDK_HOME into the caller's shell.

ata_setup_prereqs() {
  if ! command -v xcodebuild >/dev/null 2>&1; then
    echo "ERROR: xcodebuild not found. Install Xcode from the App Store, then" >&2
    echo "       run: sudo xcode-select -s /Applications/Xcode.app" >&2
    return 1
  fi

  for tool in cmake ninja gh zip cargo rustup; do
    if ! command -v "${tool}" >/dev/null 2>&1; then
      if [ "${tool}" = "cargo" ] || [ "${tool}" = "rustup" ]; then
        echo "ERROR: ${tool} missing. Install Rust 1.85+ via https://rustup.rs" >&2
        return 1
      fi
      if ! command -v brew >/dev/null 2>&1; then
        echo "ERROR: ${tool} missing and Homebrew not installed." >&2
        return 1
      fi
      echo ">> Installing ${tool} via Homebrew..."
      brew install "${tool}" || return 1
    fi
  done

  if [ -n "${ANDROID_NDK_HOME:-}" ] && [ -d "${ANDROID_NDK_HOME}" ]; then
    echo ">> ANDROID_NDK_HOME already set: ${ANDROID_NDK_HOME}"
    return 0
  fi

  local ndk_root="${HOME}/Library/Android/sdk/ndk"
  if [ ! -d "${ndk_root}" ]; then
    echo "ERROR: no NDK dir at ${ndk_root}. Install via:" >&2
    echo "       sdkmanager --install 'ndk;28.2.13676358'" >&2
    return 1
  fi

  local preferred="28.2.13676358"
  local chosen=""
  if [ -d "${ndk_root}/${preferred}" ]; then
    chosen="${preferred}"
  else
    chosen="$(ls -1 "${ndk_root}" | sort -V | tail -1)"
  fi

  if [ -z "${chosen}" ] || [ ! -d "${ndk_root}/${chosen}" ]; then
    echo "ERROR: no valid NDK version found in ${ndk_root}." >&2
    return 1
  fi

  export ANDROID_NDK_HOME="${ndk_root}/${chosen}"
  echo ">> Using ANDROID_NDK_HOME=${ANDROID_NDK_HOME}"
}

ata_setup_prereqs
