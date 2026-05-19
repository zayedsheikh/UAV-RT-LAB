.PHONY: help docker-build shell linux-build linux-run nuttx-fetch nuttx-integrate nuttx-build nuttx-run nuttx-capture analyze clean-results all

help:
	@echo "UAV RTOS Scheduling Benchmark Docker Lab"
	@echo "  make docker-build     Build Docker image"
	@echo "  make shell            Open lab shell inside Docker"
	@echo "  make linux-run        Run Linux 400 Hz benchmark"
	@echo "  make nuttx-build      Fetch, configure, integrate, and build NuttX for QEMU ARM Cortex-M"
	@echo "  make nuttx-run        Run NuttX in QEMU; type 'jitter_bench' at nsh>"
	@echo "  make nuttx-capture    Run NuttX benchmark in QEMU and extract CSV"
	@echo "  make analyze          Generate tables and plots from results/*.csv"
	@echo "  make all              Run Linux benchmark, build NuttX, analyze available results"

docker-build:
	docker compose build

shell:
	docker compose run --rm lab

linux-build:
	$(MAKE) -C benchmarks/linux

linux-run: linux-build
	mkdir -p results
	./benchmarks/linux/jitter_benchmark --iterations 2000 --period-us 2500 --output results/linux_jitter.csv

nuttx-fetch:
	bash scripts/fetch_nuttx.sh

nuttx-integrate: nuttx-fetch
	bash scripts/integrate_nuttx_app.sh

nuttx-build: nuttx-integrate
	bash scripts/build_nuttx.sh

nuttx-run: nuttx-build
	bash scripts/run_nuttx_qemu.sh

nuttx-capture: nuttx-build
	mkdir -p results
	bash scripts/capture_nuttx_qemu.sh 2000 2500
	python3 scripts/extract_nuttx_csv.py --input results/nuttx_jitter_raw.log --output results/nuttx_jitter.csv

analyze:
	mkdir -p results
	python3 scripts/analyze_results.py --input results --output results

clean-results:
	rm -f results/*.csv results/*.png results/*.md

all: linux-run nuttx-capture analyze
