FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV NUTTX_VERSION=12.5.1
ENV NUTTX_HOME=/opt/nuttxspace
ENV PROJECT_HOME=/workspace

RUN apt-get update && apt-get install -y --no-install-recommends \
    bash \
    bison \
    build-essential \
    ca-certificates \
    flex \
    gdb-multiarch \
    gcc-arm-none-eabi \
    git \
    kconfig-frontends \
    libnewlib-arm-none-eabi \
    libncurses-dev \
    make \
    ninja-build \
    pkg-config \
    python3 \
    python3-matplotlib \
    python3-numpy \
    python3-pandas \
    python3-serial \
    qemu-system-arm \
    stress-ng \
    wget \
    xxd \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /workspace

COPY benchmarks /workspace/benchmarks
COPY scripts /workspace/scripts
COPY Makefile README.md /workspace/

RUN chmod +x /workspace/scripts/*.sh

CMD ["bash"]
