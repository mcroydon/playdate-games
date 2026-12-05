SDK_PATH ?= $(or $(PLAYDATE_SDK_PATH),$(HOME)/Developer/PlaydateSDK)
PDC := $(SDK_PATH)/bin/pdc
SIMULATOR := $(SDK_PATH)/bin/Playdate Simulator.app
OUT := DeadReckoning.pdx
VERSION := 1.0.2
DIST_ZIP := dist/DeadReckoning-v$(VERSION).pdx.zip

.PHONY: all fonts build run dist test clean

all: build

fonts:
	@if [ ! -d "$(SDK_PATH)/Resources/Fonts" ]; then \
		echo "Error: Playdate SDK not found at $(SDK_PATH). Install from https://play.date/dev/ or set PLAYDATE_SDK_PATH."; \
		exit 1; \
	fi
	@mkdir -p Source/fonts
	@cp "$(SDK_PATH)/Resources/Fonts/Roobert/Roobert-9-Mono-Condensed.fnt" \
	    "$(SDK_PATH)/Resources/Fonts/Roobert/Roobert-9-Mono-Condensed-table-8-14.png" \
	    "$(SDK_PATH)/Resources/Fonts/Roobert/Roobert-11-Medium.fnt" \
	    "$(SDK_PATH)/Resources/Fonts/Roobert/Roobert-11-Medium-table-22-22.png" \
	    "$(SDK_PATH)/Resources/Fonts/Roobert/Roobert-11-Bold.fnt" \
	    "$(SDK_PATH)/Resources/Fonts/Roobert/Roobert-11-Bold-table-22-22.png" \
	    "$(SDK_PATH)/Resources/Fonts/Roobert/Roobert-20-Medium.fnt" \
	    "$(SDK_PATH)/Resources/Fonts/Roobert/Roobert-20-Medium-table-32-32.png" \
	    "$(SDK_PATH)/Resources/Fonts/Rains/font-rains-1x.fnt" \
	    "$(SDK_PATH)/Resources/Fonts/Rains/font-rains-1x-table-7-7.png" \
	    Source/fonts/

build: fonts
	"$(PDC)" Source $(OUT)
	@echo "Built $(OUT) successfully."

run: build
	open -a "$(SIMULATOR)" "$(OUT)"

dist: fonts
	rm -rf $(OUT) $(DIST_ZIP)
	mkdir -p dist
	"$(PDC)" --strip Source $(OUT)
	zip -r -X $(DIST_ZIP) $(OUT) -x "*.DS_Store" "__MACOSX/*"
	@echo "Packaged release archive: $(DIST_ZIP)"

test:
	lua tests/run_tests.lua

clean:
	rm -rf $(OUT) dist Source/fonts
