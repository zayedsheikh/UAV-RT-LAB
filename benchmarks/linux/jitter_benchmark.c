#include <errno.h>
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#define DEFAULT_PERIOD_US 2500L
#define DEFAULT_ITERATIONS 20000L
#define NS_PER_US 1000LL
#define NS_PER_SEC 1000000000LL

static int64_t timespec_to_ns(const struct timespec *ts)
{
  return ((int64_t)ts->tv_sec * NS_PER_SEC) + ts->tv_nsec;
}

static struct timespec ns_to_timespec(int64_t ns)
{
  struct timespec ts;
  ts.tv_sec = ns / NS_PER_SEC;
  ts.tv_nsec = ns % NS_PER_SEC;
  return ts;
}

static void usage(const char *prog)
{
  fprintf(stderr, "Usage: %s [--iterations N] [--period-us US] [--output FILE]\n", prog);
}

int main(int argc, char **argv)
{
  long iterations = DEFAULT_ITERATIONS;
  long period_us = DEFAULT_PERIOD_US;
  const char *output_path = "results/linux_jitter.csv";

  for (int i = 1; i < argc; i++)
    {
      if (strcmp(argv[i], "--iterations") == 0 && i + 1 < argc)
        {
          iterations = strtol(argv[++i], NULL, 10);
        }
      else if (strcmp(argv[i], "--period-us") == 0 && i + 1 < argc)
        {
          period_us = strtol(argv[++i], NULL, 10);
        }
      else if (strcmp(argv[i], "--output") == 0 && i + 1 < argc)
        {
          output_path = argv[++i];
        }
      else
        {
          usage(argv[0]);
          return EXIT_FAILURE;
        }
    }

  if (iterations <= 0 || period_us <= 0)
    {
      usage(argv[0]);
      return EXIT_FAILURE;
    }

  FILE *out = fopen(output_path, "w");
  if (out == NULL)
    {
      fprintf(stderr, "Failed to open %s: %s\n", output_path, strerror(errno));
      return EXIT_FAILURE;
    }

  const int64_t period_ns = (int64_t)period_us * NS_PER_US;
  struct timespec now;

  if (clock_gettime(CLOCK_MONOTONIC, &now) != 0)
    {
      fprintf(stderr, "clock_gettime failed: %s\n", strerror(errno));
      fclose(out);
      return EXIT_FAILURE;
    }

  int64_t next_release_ns = timespec_to_ns(&now) + period_ns;
  double sum_us = 0.0;
  double sum_sq_us = 0.0;
  int64_t max_latency_ns = INT64_MIN;
  long deadline_misses = 0;

  fprintf(out, "system,iteration,period_us,scheduled_ns,actual_ns,latency_us,deadline_missed\n");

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
          fprintf(stderr, "clock_nanosleep failed: %s\n", strerror(rc));
          fclose(out);
          return EXIT_FAILURE;
        }

      if (clock_gettime(CLOCK_MONOTONIC, &now) != 0)
        {
          fprintf(stderr, "clock_gettime failed: %s\n", strerror(errno));
          fclose(out);
          return EXIT_FAILURE;
        }

      int64_t actual_ns = timespec_to_ns(&now);
      int64_t latency_ns = actual_ns - next_release_ns;
      double latency_us = (double)latency_ns / NS_PER_US;
      int missed = latency_ns > period_ns;

      if (latency_ns > max_latency_ns)
        {
          max_latency_ns = latency_ns;
        }

      deadline_misses += missed;
      sum_us += latency_us;
      sum_sq_us += latency_us * latency_us;

      fprintf(out, "linux,%ld,%ld,%lld,%lld,%.3f,%d\n",
              i,
              period_us,
              (long long)next_release_ns,
              (long long)actual_ns,
              latency_us,
              missed);

      next_release_ns += period_ns;
    }

  fclose(out);

  double avg_us = sum_us / iterations;
  double variance = (sum_sq_us / iterations) - (avg_us * avg_us);
  double stddev_us = sqrt(variance > 0.0 ? variance : 0.0);

  printf("Linux benchmark complete\n");
  printf("Iterations: %ld\n", iterations);
  printf("Period: %ld us\n", period_us);
  printf("Average latency: %.3f us\n", avg_us);
  printf("Max jitter/WCET-style latency: %.3f us\n", (double)max_latency_ns / NS_PER_US);
  printf("Stddev latency: %.3f us\n", stddev_us);
  printf("Deadline misses: %ld\n", deadline_misses);
  printf("CSV: %s\n", output_path);

  return EXIT_SUCCESS;
}
