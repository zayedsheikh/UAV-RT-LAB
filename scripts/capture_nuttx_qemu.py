#!/usr/bin/env python3
import argparse
import os
import re
import select
import signal
import subprocess
import sys
import time


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--iterations", type=int, default=2000)
    parser.add_argument("--period-us", type=int, default=2500)
    parser.add_argument("--output", default="results/nuttx_jitter_raw.log")
    parser.add_argument("--nuttx-home", default=os.environ.get("NUTTX_HOME", "/opt/nuttxspace"))
    parser.add_argument("--boot-timeout", type=float, default=30.0)
    parser.add_argument("--run-timeout", type=float, default=0.0)
    args = parser.parse_args()

    os.makedirs(os.path.dirname(args.output), exist_ok=True)

    command = [
        "qemu-system-arm",
        "-M",
        "lm3s6965evb",
        "-cpu",
        "cortex-m3",
        "-nographic",
        "-kernel",
        os.path.join(args.nuttx_home, "nuttx", "nuttx"),
    ]

    proc = subprocess.Popen(
        command,
        stdin=subprocess.PIPE,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        bufsize=0,
    )

    prompt_seen = False
    csv_seen = False
    summary_seen = False
    boot_deadline = time.monotonic() + args.boot_timeout
    run_timeout = args.run_timeout
    if run_timeout <= 0:
        run_timeout = max(120.0, (args.iterations * args.period_us / 1_000_000.0) + 90.0)
    run_deadline = None
    captured_text = ""

    with open(args.output, "wb") as log:
        try:
            while True:
                now = time.monotonic()
                if proc.poll() is not None:
                    break

                if not prompt_seen and now > boot_deadline:
                    raise TimeoutError("NuttX did not reach the nsh prompt before timeout")

                if run_deadline is not None and now > run_deadline:
                    break

                ready, _, _ = select.select([proc.stdout], [], [], 0.25)
                if not ready:
                    continue

                chunk = os.read(proc.stdout.fileno(), 4096)
                if not chunk:
                    continue

                log.write(chunk)
                log.flush()
                sys.stdout.buffer.write(chunk)
                sys.stdout.buffer.flush()

                text = chunk.decode("utf-8", errors="ignore")
                captured_text += text
                captured_text = captured_text[-20000:]

                if not prompt_seen and "nsh>" in captured_text:
                    prompt_seen = True
                    run_deadline = time.monotonic() + run_timeout
                    proc.stdin.write(f"jitter_bench {args.iterations} {args.period_us}\n".encode())
                    proc.stdin.flush()
                    continue

                if "system,iteration,period_us,scheduled_ns,actual_ns,latency_us,deadline_missed" in captured_text:
                    csv_seen = True

                if "SUMMARY,deadline_misses" in captured_text:
                    summary_seen = True
                    break
        finally:
            if proc.poll() is None:
                proc.send_signal(signal.SIGTERM)
                try:
                    proc.wait(timeout=5)
                except subprocess.TimeoutExpired:
                    proc.kill()
                    proc.wait(timeout=5)

    if not prompt_seen:
        raise SystemExit("NuttX prompt was not detected. See raw log for boot output.")

    with open(args.output, "r", encoding="utf-8", errors="ignore") as log:
        content = log.read().replace("\r", "")
        rows_seen = len(re.findall(r"(?m)^nuttx,", content))
        csv_seen = csv_seen or "system,iteration,period_us,scheduled_ns,actual_ns,latency_us,deadline_missed" in content
        summary_seen = summary_seen or "SUMMARY,deadline_misses" in content

    if not csv_seen:
        raise SystemExit("NuttX benchmark command was sent, but the CSV header was not captured.")
    if rows_seen == 0:
        raise SystemExit("NuttX benchmark command was sent, but no CSV rows were captured.")
    if rows_seen < args.iterations:
        raise SystemExit(f"NuttX capture stopped early: captured {rows_seen} of {args.iterations} rows.")
    if not summary_seen:
        raise SystemExit("NuttX rows were captured, but the benchmark summary was not captured.")

    print(f"Captured {rows_seen} NuttX rows in {args.output}")


if __name__ == "__main__":
    main()
