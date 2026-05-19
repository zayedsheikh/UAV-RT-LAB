CC ?= gcc
CFLAGS ?= -O2 -Wall -Wextra -std=c11 -D_POSIX_C_SOURCE=200809L
TARGET = jitter_benchmark

all: $(TARGET)

$(TARGET): jitter_benchmark.c
	$(CC) $(CFLAGS) -o $(TARGET) jitter_benchmark.c -lm

clean:
	rm -f $(TARGET)
