HLC ?= hlc
OPT ?= -O2
HLLIBS_DIR ?= ../hllibs
INC := -I src -I $(HLLIBS_DIR)

.PHONY: all build cli test fixtures headless clean

all: build cli

build:
	mkdir -p build
	$(HLC) build $(OPT) $(INC) -o build/shunt

cli:
	mkdir -p build
	$(HLC) $(OPT) $(INC) src/cli/entry.hln -o build/shunt-cli

test:
	$(HLC) test $(INC) tests

fixtures: cli
	mkdir -p build/fixtures
	./build/shunt-cli gen-fixtures build/fixtures

headless: build
	mkdir -p build/snapshots
	./build/shunt --headless build/snapshots/waveforms.ppm --tab waveforms
	./build/shunt --headless build/snapshots/battery.ppm --tab battery
	./build/shunt --headless build/snapshots/can.ppm --tab can
	./build/shunt --headless build/snapshots/meta.ppm --tab meta
	./build/shunt --headless build/snapshots/live.ppm --tab live

clean:
	rm -rf build
