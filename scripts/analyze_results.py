#!/usr/bin/env python3
import argparse
from pathlib import Path

import matplotlib.pyplot as plt
import pandas as pd


def load_results(input_dir: Path) -> pd.DataFrame:
    frames = []
    for path in sorted(input_dir.glob("*_jitter.csv")):
        frame = pd.read_csv(path)
        frame["source_file"] = path.name
        frames.append(frame)
    if not frames:
        raise SystemExit(f"No *_jitter.csv files found in {input_dir}")
    data = pd.concat(frames, ignore_index=True)
    data = data[data["system"].isin(["linux", "nuttx"])]
    data["latency_us"] = pd.to_numeric(data["latency_us"], errors="coerce")
    data["deadline_missed"] = pd.to_numeric(data["deadline_missed"], errors="coerce").fillna(0).astype(int)
    return data.dropna(subset=["latency_us"])


def write_summary(data: pd.DataFrame, output_dir: Path) -> pd.DataFrame:
    summary = data.groupby("system").agg(
        samples=("latency_us", "count"),
        average_latency_us=("latency_us", "mean"),
        max_jitter_us=("latency_us", "max"),
        min_latency_us=("latency_us", "min"),
        stddev_latency_us=("latency_us", "std"),
        deadline_misses=("deadline_missed", "sum"),
    ).reset_index()
    summary.to_csv(output_dir / "summary_table.csv", index=False)
    with open(output_dir / "summary_table.md", "w", encoding="utf-8") as handle:
        columns = list(summary.columns)
        handle.write("| " + " | ".join(columns) + " |\n")
        handle.write("| " + " | ".join(["---"] * len(columns)) + " |\n")
        for _, row in summary.iterrows():
            values = []
            for column in columns:
                value = row[column]
                if isinstance(value, float):
                    values.append(f"{value:.3f}")
                else:
                    values.append(str(value))
            handle.write("| " + " | ".join(values) + " |\n")
    return summary


def plot_max_jitter(summary: pd.DataFrame, output_dir: Path) -> None:
    plt.figure(figsize=(7, 5))
    plt.bar(summary["system"], summary["max_jitter_us"])
    plt.ylabel("Max jitter / worst-case latency (us)")
    plt.xlabel("System")
    plt.title("Max Jitter Comparison: Linux vs NuttX")
    plt.grid(axis="y", alpha=0.3)
    plt.tight_layout()
    plt.savefig(output_dir / "max_jitter_bar.png", dpi=160)
    plt.close()


def plot_pdf(data: pd.DataFrame, output_dir: Path) -> None:
    plt.figure(figsize=(8, 5))
    for system, group in data.groupby("system"):
        plt.hist(group["latency_us"], bins=80, density=True, alpha=0.55, label=system)
    plt.xlabel("Scheduling latency / jitter (us)")
    plt.ylabel("Probability density")
    plt.title("Scheduling Latency PDF at 400 Hz")
    plt.legend()
    plt.grid(alpha=0.3)
    plt.tight_layout()
    plt.savefig(output_dir / "latency_pdf.png", dpi=160)
    plt.close()


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True, type=Path)
    parser.add_argument("--output", required=True, type=Path)
    args = parser.parse_args()

    args.output.mkdir(parents=True, exist_ok=True)
    data = load_results(args.input)
    summary = write_summary(data, args.output)
    plot_max_jitter(summary, args.output)
    plot_pdf(data, args.output)
    print(summary.to_string(index=False))
    print(f"Wrote plots and tables to {args.output}")


if __name__ == "__main__":
    main()
