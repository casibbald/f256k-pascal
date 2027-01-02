# A small Pascal.  "make" builds it for the Foenix F256K2 and tests it, "make MACHINE=x16" for another machine: machines/README.md.  "make help" lists the rest.
MACHINE ?= f256k2
export MACHINE
M       := machines/$(MACHINE)
HOSTCC  ?= cc
PYTHON  ?= .venv/bin/python
OSCAR64 ?= third_party/oscar64/bin/oscar64
IN_TIME  = perl -e 'alarm 120; exec @ARGV'
WARN    := -std=gnu99 -Wall -Wextra -Werror
comma   := ,
$(if $(wildcard $(M)/machine.mk),,$(error $(M)/machine.mk is not there yet.  Machines: $(patsubst machines/%/machine.mk,%,$(wildcard machines/*/machine.mk))))

.PHONY: all machine help toolchain test test-turbo test-card self clean
all: test machine

# a part of the run-time: the machine's own, or the one that all with this processor share
part     = $(or $(firstword $(wildcard $(M)/run/$(1).s src/run/$(CPU)/$(1).s)),$(error $(1).s: no such part of the run-time))
RUN      = $(foreach p,$(RUN_PARTS),$(call part,$(p)))
BARE     = $(foreach p,core text bare,$(call part,$(p)))
CORE     = $(addprefix src/compiler/,scan.c names.c gen.c expr.c decl.c stmt.c std.c func.c unit.c rare.c logic.c calls.c value.c wide.c whole.c defines.c typed.c asm.c class.c own.c large.c tables.c words.c arrays.c little.c terms.c begin.c headings.c alone.c)
HEADERS  = $(wildcard src/compiler/*.h) $(M)/machine.h tests/sim65.h build/run.h build/words.h build/bare.h
INCLUDE  = -Isrc/compiler -I$(M) -Ibuild
HOST     = $(firstword $(wildcard $(M)/tests/host.c tests/host.c)) $(firstword $(wildcard $(M)/tests/sim65.c tests/sim65.c)) $(CORE)
# our names must not mix with those of the C library
SHARED  := $(if $(filter Darwin,$(shell uname)),-dynamiclib,-shared -fPIC -Wl$(comma)-Bsymbolic)

# what the machine says: CPU, RUN_PARTS, MACHINE_ALL, MACHINE_NEEDS, MACHINE_TESTS, and how its own programs are made
include $(M)/machine.mk
machine: $(MACHINE_ALL)
.DELETE_ON_ERROR:

# build/ is for one machine at a time
ifneq ($(MAKECMDGOALS),clean)
WAS     := $(shell mkdir -p build; cat build/machine 2>/dev/null || echo $(MACHINE) | tee build/machine)
$(if $(filter-out $(MACHINE),$(WAS)),$(error build/ has the one for $(WAS): make clean first))
endif

help:
	@echo "make              build it and test it"
	@echo "make toolchain    fetch and build oscar64, a C compiler (once)"
	@echo "make test         the run-time; all of programs/; what the machine has of its own"
	@echo "make test-turbo   put many programs to the real Turbo Pascal and to ours (needs it in originals/turbo)"
	@echo "make test-card    the same on the whole machine in an emulator ($(M)/tests)"
	@echo "build/card        what goes onto the machine's SD card"
	@echo "build/pascal programs/hello.pas     compile and run a program on this computer"

toolchain:
	scripts/deps.sh
	$(MAKE) -C third_party/oscar64/make compiler
$(OSCAR64):
	@echo "First: make toolchain" >&2; exit 1

build/run.h: $(RUN) tools/asm65.py | .venv
	@mkdir -p build
	$(PYTHON) tools/asm65.py -o build/run.bin -H $@ $(RUN)

# the pieces of it for programs that do without, and the table that the compiler in Pascal reads: the words, and from 2304 on the pieces
build/bare.h: $(RUN) $(BARE) src/compiler/alone.c tools/make_bare.py tools/asm65.py | .venv
	@mkdir -p build
	$(PYTHON) tools/make_bare.py build/bare.bin $@
build/tables.bin: build/words.bin build/bare.h
	(cat build/words.bin; head -c 2304 /dev/zero) | head -c 2304 > $@; cat build/bare.bin >> $@

build/pascal: $(HOST) $(HEADERS)
	$(HOSTCC) $(WARN) -g -O1 -fsanitize=address,undefined -DMACHINE='"$(MACHINE)"' $(INCLUDE) -o $@ $(HOST) -lm
build/pascal.so: $(HOST) $(HEADERS)
	$(HOSTCC) $(WARN) -O2 $(SHARED) -DLIBRARY -DMACHINE='"$(MACHINE)"' $(INCLUDE) -o $@ $(HOST) -lm

build/words.h: tools/make_words.py src/compiler/names.h src/compiler/pas.h
	@mkdir -p build
	$(PYTHON) tools/make_words.py src/compiler/names.h src/compiler/pas.h $@
build/words.bin: build/pascal
	build/pascal -w $@
programs/catch.bin: programs/catch.txt tools/make_sprites.py
	$(PYTHON) tools/make_sprites.py $< $@

test: build/pascal build/pascal.so build/words.bin $(MACHINE_NEEDS)
	$(PYTHON) tests/test_sim.py
	$(PYTHON) tests/test_real.py
	$(PYTHON) tests/test_long.py
	$(PYTHON) tests/test_heap.py
	$(PYTHON) tests/test_arrays.py
	$(PYTHON) tests/test_programs.py
	$(PYTHON) tests/test_units.py
	$(PYTHON) tests/test_newer.py
	$(PYTHON) tests/test_asm.py
	$(PYTHON) tests/test_bare.py
	$(PYTHON) tests/test_texts.py
	$(PYTHON) tests/test_growing.py
	$(PYTHON) tests/test_unicode.py
	$(PYTHON) tests/test_far.py 60
	@if command -v fpc >/dev/null; then $(PYTHON) tests/free_chance.py 0 300 && $(PYTHON) tests/free_pointers.py 0 300 && $(PYTHON) tests/free_long.py 0 300 && $(PYTHON) tests/free_methods.py 0 200 && $(PYTHON) tests/free_classes.py 0 200 && $(PYTHON) tests/free_own.py 0 200 && $(PYTHON) tests/free_texts.py 0 200 && $(PYTHON) tests/free_texts.py 200 400 unicode && $(PYTHON) tests/free_arrays.py 0 200; else echo 'No Free Pascal (fpc): free_chance.py and free_pointers.py not tried.'; fi
	$(PYTHON) tests/test_tight.py
	$(PYTHON) tests/test_gfx.py 60
	$(foreach t,$(MACHINE_TESTS),$(PYTHON) $(t) &&) true
	build/pascal programs/hello.pas < /dev/null

test-turbo: build/pascal.so
	$(PYTHON) tools/check.py originals/turbo
	$(PYTHON) tests/turbo_mistakes.py 1500 1 0
	$(PYTHON) tests/turbo_chance.py 0 1000

.venv: requirements.txt
	python3 -m venv .venv
	.venv/bin/python -m pip install -q -r requirements.txt
	touch .venv

clean:
	rm -rf build
