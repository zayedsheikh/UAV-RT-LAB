#!/usr/bin/env python3
import argparse
import csv

HEADER = "system,iteration,period_us,scheduled_ns,actual_ns,latency_us,deadline_missed"


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--output", required=True)
    args = parser.parse_args()

    rows = [HEADER.split(",")]
    with open(args.input, "r", encoding="utf-8", errors="ignore") as src:
        for line in src:
            line = line.strip().replace("\r", "")
            if line.startswith("nuttx,"):
                rows.append(line.split(","))

    if len(rows) == 1:
        raise SystemExit("No NuttX CSV rows found. Run jitter_bench from the NuttX nsh prompt first.")

    with open(args.output, "w", newline="", encoding="utf-8") as dst:
        writer = csv.writer(dst)
        for row in rows:
            writer.writerow(row)

    print(f"Wrote {args.output}")


if __name__ == "__main__":
    main()
