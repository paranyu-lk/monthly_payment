// Simulator-process clock control only. Monotonic animation/timer clocks remain
// real; no host clock, production binary, or application clock provider changes.
#include <stdint.h>
#include <stdlib.h>
#include <sys/time.h>
#include <time.h>

static int64_t acceptance_epoch(void) {
  const char *value = getenv("WORKSHEET_ACCEPTANCE_EPOCH");
  return value ? strtoll(value, NULL, 10) : 0;
}

static int acceptance_gettimeofday(struct timeval *value, void *zone) {
  int result = gettimeofday(value, zone);
  int64_t epoch = acceptance_epoch();
  if (result == 0 && epoch && value) { value->tv_sec = epoch; }
  return result;
}

static int acceptance_clock_gettime(clockid_t clock, struct timespec *value) {
  int result = clock_gettime(clock, value);
  int64_t epoch = acceptance_epoch();
  if (result == 0 && epoch && clock == CLOCK_REALTIME) { value->tv_sec = epoch; }
  return result;
}

#define INTERPOSE(replacement, original) \
  __attribute__((used)) static struct { const void *new_function; const void *old_function; } \
  interpose_##original __attribute__((section("__DATA,__interpose"))) = \
  { (const void *)(uintptr_t)&replacement, (const void *)(uintptr_t)&original };

INTERPOSE(acceptance_gettimeofday, gettimeofday)
INTERPOSE(acceptance_clock_gettime, clock_gettime)
