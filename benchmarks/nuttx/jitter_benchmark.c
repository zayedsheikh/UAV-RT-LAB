#include <errno.h>
#include <nuttx/config.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>
#include <unistd.h>

#define DEFAULT_PERIOD_US 2500L
#define DEFAULT_ITERATIONS 10000L
#define NS_PER_US 1000LL
#define NS_PER_SEC 1000000000LL

static long long timespec_to_ns(const struct timespec *ts)
{
  return ((long long)ts->tv_sec * NS_PER_SEC) + ts->tv_nsec;
}

static struct timespec ns_to_timespec(long long ns)
{
  struct timespec ts;
  ts.tv_sec = ns / NS_PER_SEC;
  ts.tv_nsec = ns % NS_PER_SEC;
  return ts;
}

int main(int argc, char *argv[])
{
  long iterations = DEFAULT_ITERATIONS;
  long period_us = DEFAULT_PERIOD_US;

  if (argc > 1)
    {
      iterations = strtol(argv[1], NULL, 10);
    }

  if (argc > 2)
    {
      period_us = strtol(argv[2], NULL, 10);
    }

  if (iterations <= 0 || period_us <= 0)
    {
      printf("Usage: jitter_bench [iterations] [period_us]\n");
      return EXIT_FAILURE;
    }

  const long long period_ns = (long long)period_us * NS_PER_US;
  struct timespec now;

  if (clock_gettime(CLOCK_MONOTONIC, &now) < 0)
    {
      printf("clock_gettime failed: %d\n", errno);
      return EXIT_FAILURE;
    }

  long long next_release_ns = timespec_to_ns(&now) + period_ns;
  long long first_release_ns = next_release_ns;
  long long max_latency_ns = -9223372036854775807LL;
  long deadline_misses = 0;
  double sum_us = 0.0;
  int32_t *latency_us_samples = malloc(sizeof(int32_t) * iterations);
  uint8_t *missed_samples = malloc(sizeof(uint8_t) * iterations);

  if (latency_us_samples == NULL || missed_samples == NULL)
    {
      printf("sample allocation failed\n");
      free(latency_us_samples);
      free(missed_samples);
      return EXIT_FAILURE;
    }

  for (long i = 0; i < iterations; i++)
    {
      struct timespec target = ns_to_timespec(next_release_ns);
      int rc;

      do
        {
          rc = clock_nanosleep(CLOCK_MONOTONIC, TIMER_ABSTIME, &target, NULL);
        }
      while (rc == EINTR);

      if (rc != 0)
        {
          printf("clock_nanosleep failed: %d\n", rc);
          return EXIT_FAILURE;
        }

      if (clock_gettime(CLOCK_MONOTONIC, &now) < 0)
        {
          printf("clock_gettime failed: %d\n", errno);
          return EXIT_FAILURE;
        }

      long long actual_ns = timespec_to_ns(&now);
      long long latency_ns = actual_ns - next_release_ns;
      double latency_us = (double)latency_ns / NS_PER_US;
      int missed = latency_ns > period_ns;

      if (latency_ns > max_latency_ns)
        {
          max_latency_ns = latency_ns;
        }

      deadline_misses += missed;
      sum_us += latency_us;
      latency_us_samples[i] = (int32_t)(latency_ns / NS_PER_US);
      missed_samples[i] = missed;

      next_release_ns += period_ns;
    }

  printf("system,iteration,period_us,scheduled_ns,actual_ns,latency_us,deadline_missed\n");

  for (long i = 0; i < iterations; i++)
    {
      long long scheduled_ns = first_release_ns + ((long long)i * period_ns);
      long long actual_ns = scheduled_ns + ((long long)latency_us_samples[i] * NS_PER_US);

      printf("nuttx,%ld,%ld,%lld,%lld,%.3f,%d\n",
             i,
             period_us,
             scheduled_ns,
             actual_ns,
             (double)latency_us_samples[i],
             missed_samples[i]);
    }

  printf("SUMMARY,iterations,%ld\n", iterations);
  printf("SUMMARY,period_us,%ld\n", period_us);
  printf("SUMMARY,average_latency_us,%.3f\n", sum_us / iterations);
  printf("SUMMARY,max_jitter_us,%.3f\n", (double)max_latency_ns / NS_PER_US);
  printf("SUMMARY,deadline_misses,%ld\n", deadline_misses);

  free(latency_us_samples);
  free(missed_samples);

  return EXIT_SUCCESS;
}
