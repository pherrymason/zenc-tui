ZC ?= ../../toolchain/bin/zc
EXAMPLES = keys fruits notebook calendar monitor chat table

.PHONY: test examples clean

test:
	ZC=$(ZC) scripts/run_tests.sh

examples: $(addprefix build/,$(EXAMPLES))

build/%: examples/%.zc src/*.zc src/widgets/*.zc
	@mkdir -p build
	$(ZC) build -w $< -o $@

clean:
	rm -rf build
