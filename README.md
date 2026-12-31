# auddio_tinyasr_engine

On-device [TinyASR](https://github.com/dkaraush/tinyasr) (INT4 Zipformer,
Apache-2.0) FFI engine for Auddio chapter transcription on Android and iOS
(with macOS support). Ships as a prebuilt native library wrapping `libtinyasr.a`
plus a thin C shim for platform thread tuning:

- **Android:** pins the worker thread to big/prime CPU cores via `cpu_capacity`
  and `sched_setaffinity`, letting `tinyasr` dispatch `i8mm` / `dotprod` / `NEON`.
- **iOS / macOS:** elevates calling-thread QoS to `QOS_CLASS_USER_INITIATED`
  and binds `tinyasr_set_parallel_for` to GCD `dispatch_apply_f` using
  `hw.perflevel0.physicalcpu`.

Audio decoding is reused from `auddio_whisper_engine`'s
`AuddioWhisperEngine.decodeAudioWindow`.

## Building locally

Requires Rust 1.85+ (edition 2024), CMake 3.22+, Ninja, Android NDK (Android),
and Xcode (iOS/macOS).

```bash
# Android (arm64-v8a, armeabi-v7a, x86_64)
export ANDROID_NDK_HOME=/path/to/ndk
./native/scripts/build_android.sh
cp -r native/build/output/jniLibs/* android/src/main/jniLibs/

# iOS (device arm64 + simulator arm64/x86_64)
./native/scripts/build_ios.sh
mkdir -p ios/Frameworks
cp -r native/build/output/ios/auddio_tinyasr.xcframework ios/Frameworks/

# macOS (universal arm64/x86_64)
./native/scripts/build_macos.sh
mkdir -p macos/Frameworks
cp -r native/build/output/macos/auddio_tinyasr.xcframework macos/Frameworks/
```

## Publishing a release

Update `release.properties` with the real SHA-256 checksums after running
`build_android.sh`, `build_ios.sh`, and `build_macos.sh`, then upload:
- `libauddio_tinyasr-arm64-v8a.so`
- `libauddio_tinyasr-armeabi-v7a.so`
- `libauddio_tinyasr-x86_64.so`
- `libauddio_tinyasr_ios.xcframework.zip`
- `libauddio_tinyasr_macos.xcframework.zip`
