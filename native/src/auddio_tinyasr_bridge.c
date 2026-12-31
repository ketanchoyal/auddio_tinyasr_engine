#if defined(__ANDROID__) || defined(__linux__)
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <sched.h>
#include <stdio.h>
#include <stdlib.h>
#endif

#if defined(__APPLE__)
#include <dispatch/dispatch.h>
#include <pthread/qos.h>
#include <sys/sysctl.h>
#endif

#include "auddio_tinyasr_bridge.h"
#include "tinyasr.h"

#if defined(__ANDROID__) || defined(__linux__)
static uint32_t ata_detect_big_cores(cpu_set_t *out_set) {
  int cap[CPU_SETSIZE];
  int n = 0;
  int max_cap = 0;
  for (; n < CPU_SETSIZE; n++) {
    char path[96];
    snprintf(path, sizeof(path),
             "/sys/devices/system/cpu/cpu%d/cpu_capacity", n);
    FILE *f = fopen(path, "r");
    if (f == NULL) {
      break;
    }
    if (fscanf(f, "%d", &cap[n]) != 1) {
      cap[n] = 0;
    }
    fclose(f);
    if (cap[n] > max_cap) {
      max_cap = cap[n];
    }
  }

  uint32_t big = 0;
  if (out_set != NULL) {
    CPU_ZERO(out_set);
  }
  for (int i = 0; i < n; i++) {
    if (max_cap > 0 && cap[i] * 10 >= max_cap * 9) {
      if (out_set != NULL) {
        CPU_SET(i, out_set);
      }
      big++;
    }
  }
  return big;
}
#endif

#if defined(__APPLE__)
static void ata_gcd_parallel_for(void *user, size_t count, tinyasr_task task,
                                 void *ctx) {
  (void)user;
  if (count == 0 || task == NULL) {
    return;
  }
  dispatch_apply_f(count, DISPATCH_APPLY_AUTO, ctx, task);
}

static uint32_t ata_apple_perf_cores(void) {
  int perf_cores = 0;
  size_t len = sizeof(perf_cores);
  if (sysctlbyname("hw.perflevel0.physicalcpu", &perf_cores, &len, NULL, 0) == 0 &&
      perf_cores > 0) {
    return (uint32_t)perf_cores;
  }
  int ncpu = 0;
  len = sizeof(ncpu);
  if (sysctlbyname("hw.physicalcpu", &ncpu, &len, NULL, 0) == 0 && ncpu > 0) {
    return (uint32_t)ncpu;
  }
  return 1;
}
#endif

ATA_EXPORT uint32_t ata_pin_to_big_cores(void) {
#if defined(__ANDROID__) || defined(__linux__)
  cpu_set_t set;
  uint32_t big = ata_detect_big_cores(&set);
  if (big > 0) {
    sched_setaffinity(0, sizeof(set), &set);
  }
  return big;
#else
  return 0;
#endif
}

ATA_EXPORT uint32_t ata_perf_core_count(void) {
#if defined(__APPLE__)
  return ata_apple_perf_cores();
#elif defined(__ANDROID__) || defined(__linux__)
  uint32_t big = ata_detect_big_cores(NULL);
  return big > 0 ? big : 1;
#else
  return 1;
#endif
}

ATA_EXPORT uint32_t ata_configure_platform_threads(void *models,
                                                   int32_t max_threads) {
  tinyasr_models *m = (tinyasr_models *)models;
  uint32_t detected = 1;

#if defined(__ANDROID__) || defined(__linux__)
  uint32_t big = ata_pin_to_big_cores();
  detected = big > 0 ? big : 1;
#elif defined(__APPLE__)
  // Ensure worker isolate runs with user-initiated QoS so it stays on P-cores.
  pthread_set_qos_class_self_np(QOS_CLASS_USER_INITIATED, 0);
  detected = ata_apple_perf_cores();
#endif

  uint32_t threads = detected;
  if (max_threads > 0 && (uint32_t)max_threads < threads) {
    threads = (uint32_t)max_threads;
  }
  if (threads < 1) {
    threads = 1;
  }

  if (m != NULL) {
#if defined(__APPLE__)
    if (threads > 1) {
      tinyasr_set_parallel_for(m, ata_gcd_parallel_for, NULL, threads);
    } else {
      tinyasr_set_parallel_for(m, NULL, NULL, 1);
    }
#else
    tinyasr_set_threads(m, threads);
#endif
  }

  return threads;
}
