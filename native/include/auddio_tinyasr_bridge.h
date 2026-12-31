#pragma once

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#if defined(_WIN32)
  #define ATA_EXPORT __declspec(dllexport)
#else
  #define ATA_EXPORT __attribute__((visibility("default")))
#endif

// Re-exported tinyasr C API helpers and platform thread-tuning utilities.
//
// On Android, call ata_configure_platform_threads(m, max_threads) on the worker
// thread BEFORE creating any tinyasr_file or tinyasr_session. It pins the
// calling thread (and tinyasr's worker threads) to the fastest big/prime CPU
// cluster via /sys/devices/system/cpu/cpu*/cpu_capacity and sets the thread
// count accordingly.
//
// On iOS / macOS, it elevates calling-thread QoS to user-initiated (when not
// already higher), reads hw.perflevel0.physicalcpu (P-core count), and binds
// tinyasr's parallel_for callback to Grand Central Dispatch (dispatch_apply_f).
//
// Pass max_threads <= 0 to use all detected performance/big cores.
// Returns the configured thread count (>= 1).
ATA_EXPORT uint32_t ata_configure_platform_threads(void *models, int32_t max_threads);

// Pins ONLY the calling thread to Android big/prime cores and returns the
// number of pinned cores (0 on non-Android platforms or when cpu_capacity is
// unavailable).
ATA_EXPORT uint32_t ata_pin_to_big_cores(void);

// Returns the number of performance cores on Apple platforms (or online big
// cores on Android, or 1 as a safe fallback).
ATA_EXPORT uint32_t ata_perf_core_count(void);

#ifdef __cplusplus
}
#endif
