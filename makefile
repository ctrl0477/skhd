FRAMEWORKS     = -framework Cocoa -framework Carbon -framework CoreServices
BUILD_PATH     = ./bin
ARCH_FLAGS     = -arch arm64 -mmacosx-version-min=15.0
BUILD_FLAGS    = -std=c99 -Wall -g -O0
SKHD_SRC       = ./src/skhd.c
BINS           = $(BUILD_PATH)/skhd

.PHONY: all clean install archive

all: clean $(BINS)

install: BUILD_FLAGS=-std=c99 -Wall -O2
install: clean $(BINS)

archive: install
	rm -rf ./archive
	mkdir -p ./archive/bin
	cp $(BUILD_PATH)/skhd ./archive/bin/
	cp -r ./examples LICENSE.txt README.md ./archive/
	tar -czf "$(BUILD_PATH)/$$($(BUILD_PATH)/skhd --version).tar.gz" ./archive
	rm -rf ./archive

clean:
	rm -rf $(BUILD_PATH)

$(BUILD_PATH)/skhd: $(SKHD_SRC)
	mkdir -p $(BUILD_PATH)
	clang $^ $(ARCH_FLAGS) $(BUILD_FLAGS) $(FRAMEWORKS) -o $@
