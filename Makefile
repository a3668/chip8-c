CC      := gcc
CFLAGS  := -std=c11 -Wall -Wextra -g -Iinclude -I/opt/homebrew/include $(shell sdl2-config --cflags)
LDFLAGS := $(shell sdl2-config --libs)

SRCS    := src/main.c src/chip8.c src/display.c src/input.c
OBJS    := $(patsubst src/%.c,build/%.o,$(SRCS))
TARGET  := build/chip8

all: $(TARGET)

$(TARGET): $(OBJS)
	$(CC) $^ -o $@ $(LDFLAGS)

build/%.o: src/%.c | build
	$(CC) $(CFLAGS) -c $< -o $@

build:
	mkdir -p build

clean:
	rm -f $(OBJS) $(TARGET)
