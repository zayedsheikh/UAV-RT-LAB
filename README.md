# UAV-RT-LAB
Benchmarking Determinism and Scheduling Latency in UAV Operating Systems: A Comparative Study of NuttX and RT-Preempt Linux in Virtualized Environments

UAV-RT-Lab is a small benchmarking lab for comparing scheduling latency between standard Linux and NuttX in a virtual test setup.

The benchmark simulates a fast UAV-style control loop running at 400 Hz. That means one periodic task should wake up every 2500 microseconds. The project measures how late each wakeup is, then reports average latency, maximum jitter, deadline misses, and latency distribution plots.

Docker is not the experiment. Docker is only used to avoid dependency problems. It gives the same build and run environment on Windows, macOS, and Linux.

The actual NuttX target runs in QEMU using the `lm3s6965-ek:qemu-flat` board configuration.

## What This Project Measures

The benchmark records one row per periodic wakeup:

```text
system,iteration,period_us,scheduled_ns,actual_ns,latency_us,deadline_missed
```

The important values are:

| Metric | Meaning |
| --- | --- |
| `average_latency_us` | Average wakeup delay across all samples |
| `max_jitter_us` | Worst observed wakeup delay |
| `deadline_misses` | Number of wakeups later than the 2500 us period |
| `latency_pdf.png` | Distribution of observed wakeup latency |
| `max_jitter_bar.png` | Bar chart comparing worst-case latency |

The default run uses:

```text
period = 2500 us
frequency = 400 Hz
samples = 2000 per system
```

## Project Layout

```text
uav-rt-lab/
├── benchmarks/
│   ├── linux/
│   │   ├── Makefile
│   │   └── jitter_benchmark.c
│   └── nuttx/
│       ├── Kconfig
│       ├── Makefile
│       └── jitter_benchmark.c
├── scripts/
│   ├── analyze_results.py
│   ├── build_nuttx.sh
│   ├── capture_nuttx_qemu.sh
│   ├── extract_nuttx_csv.py
│   ├── fetch_nuttx.sh
│   ├── integrate_nuttx_app.sh
│   ├── run_all.sh
│   └── run_nuttx_qemu.sh
├── results/
├── Dockerfile
├── docker-compose.yml
├── Makefile
├── run_lab.ps1
└── run_lab.sh
```

## What You Need Installed

You only need Docker.

On macOS:

1. Install Docker Desktop from Docker’s website.
2. Open Docker Desktop.
3. Wait until it says Docker is running.
4. Open Terminal.
5. Go to the project folder.

Example:

```bash
cd /path/to/uav-rt-lab
```

On Windows:

1. Install Docker Desktop.
2. Start Docker Desktop.
3. Open PowerShell in the project folder.

On Linux:

1. Install Docker Engine and Docker Compose support.
2. Start Docker.
3. Open a terminal in the project folder.

## Run Everything in One Command

This is the easiest way to run the full lab.

On macOS or Linux:

```bash
./run_lab.sh
```

If macOS says the script is not executable, run:

```bash
chmod +x run_lab.sh scripts/*.sh
./run_lab.sh
```

On Windows PowerShell:

```powershell
.\run_lab.ps1
```

This will:

1. Build the Docker image.
2. Run the Linux benchmark.
3. Build NuttX.
4. Boot NuttX in QEMU.
5. Run the NuttX benchmark.
6. Extract NuttX CSV output.
7. Generate tables and plots.

When it finishes, check the `results/` folder.

Expected files:

```text
results/linux_jitter.csv
results/nuttx_jitter.csv
results/nuttx_jitter_raw.log
results/summary_table.csv
results/summary_table.md
results/max_jitter_bar.png
results/latency_pdf.png
```

## Manual Run for a Live Demo

To run the project step by step, do not use `make all` first. Open the lab shell and run each piece manually.

Start the container:

```bash
docker compose run --rm lab
```

Now you are inside the lab environment.

### 1. Build and Run the Linux Benchmark

```bash
make linux-run
```

This compiles and runs the Linux benchmark. The output goes to:

```text
results/linux_jitter.csv
```

You should see values like average latency, max jitter, and deadline misses printed in the terminal.

### 2. Build NuttX

```bash
make nuttx-build
```

This fetches NuttX if needed, integrates the benchmark app, configures the board, and builds the NuttX image.

Important output to point out during a demo:

```text
Register: jitter_bench
LD: nuttx
CP: nuttx.bin
```

That shows the benchmark was built into NuttX as an NSH command.

### 3. Boot NuttX Manually

```bash
make nuttx-run
```

NuttX should boot into the NuttShell prompt:

```text
NuttShell (NSH) NuttX-12.5.1
nsh>
```

For a quick live demo, type:

```text
jitter_bench 20 2500
```

Use `20` samples during a live explanation so the output finishes quickly.

For the actual benchmark data, use:

```text
jitter_bench 2000 2500
```

To exit QEMU, press:

```text
Ctrl+A, then X
```

### 4. Capture NuttX Results Automatically

For the final results, use the capture script instead of manually copying terminal output:

```bash
make nuttx-capture
```

This boots NuttX, runs:

```text
jitter_bench 2000 2500
```

Then writes:

```text
results/nuttx_jitter_raw.log
results/nuttx_jitter.csv
```

### 5. Generate Tables and Plots

```bash
make analyze
```

This creates:

```text
results/summary_table.md
results/summary_table.csv
results/max_jitter_bar.png
results/latency_pdf.png
```

## Full Command List

Inside the Docker lab shell:

```bash
make help
make linux-run
make nuttx-build
make nuttx-run
make nuttx-capture
make analyze
make all
```

Use `make all` when you want the full run without stopping between steps.

## Docker Correctly

Do not say Docker makes the timing real-time. It does not.

Say this instead:

```text
Docker is used only to package the tools and dependencies. It makes the project easier to run on macOS, Windows, and Linux. The benchmark still has to be interpreted as a virtualized experiment because NuttX runs in QEMU and the Linux benchmark runs inside the container environment.
```

That is the honest explanation.

What this really means is simple: Docker helps people run the project. It is not proof of bare-metal timing.

## the NuttX Result

The NuttX benchmark uses `clock_gettime(CLOCK_MONOTONIC, ...)` and `clock_nanosleep(...)` inside NuttX.

The selected QEMU board uses a periodic system tick. This project sets:

```text
CONFIG_USEC_PER_TICK=100
```

That means NuttX wakeups are measured in 100 microsecond steps. So the NuttX PDF may show visible spikes instead of a smooth curve.

That is not a plotting bug. It is a limitation of the selected QEMU board configuration.

## the Linux Result

The Linux benchmark also uses an absolute periodic schedule with `CLOCK_MONOTONIC`.

Depending on host load, Linux may show occasional long latency spikes. That is normal for a general-purpose system, especially when running through Docker Desktop or a host VM.

If Linux has a few deadline misses in one run and none in another run, that is not automatically a mistake. It means the host system was under different load.

For the report, focus on:

1. Average latency.
2. Worst-case latency.
3. Deadline misses.
4. Whether the result has long-tail behavior.
5. The fact that the experiment is virtualized.

## Summary

the project is:

```text
This project compares scheduling latency for a 400 Hz periodic task on Linux and NuttX. NuttX is built for an emulated ARM board and run through QEMU. Docker is used only to package the toolchain and scripts so the lab can be repeated on different machines. The results are valid for this virtualized lab setup, not as direct measurements of physical UAV hardware.
```

why Docker was used:

```text
The main reason was portability. Installing the ARM toolchain, QEMU, NuttX dependencies, and Python plotting packages manually is error-prone, especially across macOS, Windows, and Linux. Docker keeps that setup consistent.
```

whether the results would change outside Docker:

```text
Yes, the absolute timing numbers could change. Docker and QEMU add scheduling layers. The benchmark should be read as a reproducible virtual lab, not as a bare-metal timing claim.
```

## Current Limitations

1. NuttX is running in QEMU, not on a physical flight controller.
2. Docker improves portability but does not provide real-time guarantees.
3. Linux results depend on host load.
4. NuttX latency is quantized by the configured scheduler tick.
5. The benchmark is useful for comparing behavior in this lab setup, not for certifying UAV hardware.

## Clean Run From Scratch

```bash
make clean-results
make linux-run
make nuttx-capture
make analyze
```

Or use:

```bash
make all
```

## Troubleshooting

### Docker is not running

Start Docker Desktop, wait for it to finish loading, then try again.

### Permission denied on macOS or Linux

Run:

```bash
chmod +x run_lab.sh scripts/*.sh
```

Then run:

```bash
./run_lab.sh
```

### NuttX opens but no benchmark output appears

Wait for the `nsh>` prompt, then run:

```text
jitter_bench 20 2500
```

If using automated capture, run:

```bash
make nuttx-capture
```

### The Linux result changes between runs

That is expected. The host machine load affects scheduling latency. Close heavy programs and rerun if you want a cleaner comparison.

### The NuttX plot has spikes

That is expected with the current QEMU board. NuttX timing is quantized by `CONFIG_USEC_PER_TICK=100`.
