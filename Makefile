# Pascal for the Foenix F256K2.  "make" builds it and tests it; "make help" lists the rest.
HOSTCC  ?= cc
PYTHON  ?= .venv/bin/python
OSCAR64 ?= third_party/oscar64/bin/oscar64
F256LIB ?= third_party/f256lib-oscar64/f256lib
IN_TIME  = perl -e 'alarm 120; exec @ARGV'
K2C      = $(IN_TIME) $(OSCAR64) -tm=f256k -n -Os -i=src/k2 -i=build
CARD    := build/card/Applications/Programming/Pascal
WARN    := -std=gnu99 -Wall -Wextra -Werror
CORE    := $(addprefix src/compiler/,scan.c names.c gen.c expr.c decl.c stmt.c std.c func.c unit.c rare.c logic.c calls.c value.c wide.c whole.c defines.c typed.c asm.c class.c own.c large.c tables.c words.c arrays.c little.c terms.c begin.c headings.c alone.c)
HEADERS := $(wildcard src/compiler/*.h) tests/sim65.h build/run.h build/words.h build/bare.h
RUN     := $(addprefix src/run/,core.s k2.s files.s text.s objects.s real.s far.s farfiles.s consts.s gfx.s long.s heap.s)
CARDED  := $(wildcard programs/*.pas programs/*.inc programs/*.bin programs/*/*.pas units/*.pas units/*/*.pas)
HOST    := tests/host.c tests/sim65.c $(CORE)
comma   := ,
# our names must not mix with those of the C library
SHARED  := $(if $(filter Darwin,$(shell uname)),-dynamiclib,-shared -fPIC -Wl$(comma)-Bsymbolic)

.DELETE_ON_ERROR:
.PHONY: all help toolchain test test-turbo test-card clean
all: test build/card.done

help:
	@echo "make              build it and test it"
	@echo "make toolchain    fetch and build the compiler for the K2 (once)"
	@echo "make test         the run-time's reals; all of programs/; pictures and files; the K2's own compiler beside this computer's"
	@echo "make test-turbo   put many programs to the real Turbo Pascal and to ours (needs it in originals/turbo)"
	@echo "make test-card    all of programs/ on a whole K2 in an emulator (tests/k2.sh says what it needs)"
	@echo "build/card        what goes onto the K2's SD card"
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
build/bare.h: $(RUN) src/run/bare.s src/compiler/alone.c tools/make_bare.py tools/asm65.py | .venv
	@mkdir -p build
	$(PYTHON) tools/make_bare.py build/bare.bin $@
build/tables.bin: build/words.bin build/bare.h
	(cat build/words.bin; head -c 2304 /dev/zero) | head -c 2304 > $@; cat build/bare.bin >> $@

build/pascal: $(HOST) $(HEADERS)
	$(HOSTCC) $(WARN) -g -O1 -fsanitize=address,undefined -Isrc/compiler -Ibuild -o $@ $(HOST)
build/pascal.so: $(HOST) $(HEADERS)
	$(HOSTCC) $(WARN) -O2 $(SHARED) -DLIBRARY -Isrc/compiler -Ibuild -o $@ $(HOST)

# (the module clears no memory of its own, as oscar64 gets that wrong here: a jump in its beginning goes nowhere)
build/compiler.pgz: src/k2/compiler.c $(wildcard src/k2/*.h) $(CORE) $(HEADERS) tools/check_parts.py | $(OSCAR64)
	rm -f $@
	$(K2C) -dNOBSSCLEAR -i=src/compiler -o=$@ $< | grep -v uninitialized; test -s $@
	$(PYTHON) tools/check_parts.py build/compiler.map build/compiler.asm
build/messages.h: src/k2/messages.txt tools/make_messages.py | .venv
	@mkdir -p build
	$(PYTHON) tools/make_messages.py $< $@
build/shell.pgz: src/k2/shell.c src/k2/share.h build/messages.h build/run.h | $(OSCAR64)
	$(K2C) -i=$(F256LIB) -o=$@ $<
build/words.h: tools/make_words.py src/compiler/names.h src/compiler/pas.h
	@mkdir -p build
	$(PYTHON) tools/make_words.py src/compiler/names.h src/compiler/pas.h $@
build/words.bin: build/pascal
	build/pascal -w $@
build/pascal.pgz: build/shell.pgz build/compiler.pgz build/run.h build/words.bin tools/pack.py
	$(PYTHON) tools/pack.py build/shell.pgz build/run.bin build/run.h build/compiler.pgz build/words.bin $@
build/pascal.k2: build/compiler.pgz build/run.h build/words.bin src/k2/session.s src/k2/messages.txt src/k2/messages_bg.txt tools/pack_session.py tools/pack.py
	$(PYTHON) tools/pack_session.py build/run.bin build/run.h build/compiler.pgz build/words.bin src/k2/session.s src/k2/messages.txt src/k2/messages_bg.txt $@
programs/catch.bin: programs/catch.txt tools/make_sprites.py
	$(PYTHON) tools/make_sprites.py $< $@
# the compiler in its own language, as a program for the K2
build/pascalc.pgz: build/pascal.so build/tables.bin $(wildcard self/*.pas) src/k2/messages.txt tools/pack_self.py tools/pack.py
	$(PYTHON) tools/pack_self.py $@
# the shell, with Git
build/psh.pgz: build/pascal.so $(wildcard shell/*.pas) $(wildcard units/*.pas) tools/pack_self.py
	$(PYTHON) tools/pack_self.py $@ shell/psh.pas
# all that the K2 needs to make that itself: docs/SELFHOST.md
SELFCARD := build/selfcard/Projects/Pascal
build/selfcard: build/pascalc.pgz
	rm -rf $@; mkdir -p $(SELFCARD)
	cp self/*.pas $(RUN) $(SELFCARD)/
	cp build/tables.bin $(SELFCARD)/words.bin
	printf '%s.s\n' $(basename $(notdir $(RUN))) > $(SELFCARD)/run.lst
	ls self | grep -v 'assembler\|places\|compare' > $(SELFCARD)/units.lst
	printf 'run run.bin\n52 words.bin\n8 sentences.bin\n' > $(SELFCARD)/pascal.with
	$(PYTHON) tools/pack_self.py --sentences $(SELFCARD)/sentences.bin
build/card.done: build/pascal.pgz build/pascal.k2 build/pascalc.pgz build/psh.pgz $(CARDED)
	@mkdir -p $(CARD)/Examples $(CARD)/Units
	cp build/pascal.pgz build/pascal.k2 build/pascalc.pgz build/psh.pgz $(CARD)/
	cp programs/*.pas programs/*.inc programs/*.bin $(CARD)/Examples/
	cp -R programs/shapes $(CARD)/Examples/
	cp -R units/. $(CARD)/Units/
	touch $@
build/start.pgz: tests/start.c | $(OSCAR64)
	$(K2C) -i=$(F256LIB) -o=$@ $<
# which keyboard is there, and what comes from it?  Started with tools/on_k2.py
build/finder.pgz: pascalos/steps/finder.pas
	$(PYTHON) tools/pack_self.py $@ $<

# PascalOS, step by step.  CA65: the folder where ca65 and ld65 are, if they are there: then the FAT32 library is compared with what they make of it
CA65 ?=
pascalos/devices/fat32.s: $(wildcard pascalos/third_party/fat32/*) pascalos/devices/fat32_ours.s tools/from_ca65.py
	$(PYTHON) tools/from_ca65.py $@ $(CA65)
.PHONY: os
os: build/os/step0.pgz build/os/step1.pgz build/os/step2.pgz build/os/talk.pgz build/os/typing.pgz build/os/step3.pgz build/os/step4.pgz build/os/step5.pgz build/os/pascalos.pgz build/os/card/bin/sh build/os/hello build/os/big
OS      := pascalos/programs
KERNEL  := $(wildcard pascalos/kernel/*.pas) pascalos/devices/fat32.s $(OS)/os.pas $(OS)/idle.pas $(OS)/init.pas build/pascal.so tools/make_os.py
build/os/%.pgz: pascalos/steps/%.pas build/pascal.so tools/pack_self.py
	@mkdir -p build/os
	$(PYTHON) tools/pack_self.py $@ $<
build/os/step1.pgz: $(OS)/watch.pas $(OS)/polite.pas $(OS)/greedy.pas $(OS)/sums.pas $(KERNEL)
	@mkdir -p build/os
	$(PYTHON) tools/make_os.py $@ $(OS)/watch.pas $(OS)/polite.pas $(OS)/greedy.pas $(OS)/sums.pas $(OS)/sums.pas
build/os/step2.pgz: $(OS)/births.pas $(OS)/brief.pas $(KERNEL)
	@mkdir -p build/os
	$(PYTHON) tools/make_os.py $@ $(OS)/births.pas : $(OS)/brief.pas
build/os/talk.pgz: $(OS)/talk.pas $(KERNEL)
	@mkdir -p build/os
	$(PYTHON) tools/make_os.py $@ $(OS)/talk.pas
build/os/step4.pgz: $(OS)/desk.pas $(KERNEL)
	@mkdir -p build/os
	$(PYTHON) tools/make_os.py $@ $(OS)/desk.pas
build/os/step3.pgz: $(OS)/step3.pas $(KERNEL)
	@mkdir -p build/os
	$(PYTHON) tools/make_os.py $@ $(OS)/step3.pas
build/os/step5.pgz: $(OS)/step5.pas $(KERNEL)
	@mkdir -p build/os
	$(PYTHON) tools/make_os.py $@ $(OS)/step5.pas
build/os/pascalos.pgz: $(OS)/login.pas $(KERNEL)
	@mkdir -p build/os
	$(PYTHON) tools/make_os.py $@ $(OS)/login.pas
# what belongs on the card for it: /bin, /etc
build/os/card/bin/sh: $(wildcard pascalos/bin/*.pas) $(wildcard pascalos/card/*/*) $(wildcard pascalos/card/*/*/*) $(OS)/os.pas build/pascal.so tools/make_program.py tools/make_os.py
	mkdir -p build/os; rm -rf build/os/card; cp -R pascalos/card build/os/card
	for p in $(filter-out tool language,$(basename $(notdir $(wildcard pascalos/bin/*.pas)))); do $(PYTHON) tools/make_program.py build/os/card/bin/$$p pascalos/bin/$$p.pas || exit 1; done; touch $@
build/os/hello: $(OS)/hello.pas $(OS)/os.pas tools/make_program.py
	@mkdir -p build/os
	$(PYTHON) tools/make_program.py $@ $(OS)/hello.pas
build/os/big: tools/make_program.py
	@mkdir -p build/os
	$(PYTHON) -c "open('$@','wb').write(bytes((i%4096+(i%4096>>8)*7+(i>>12)*13)&255 for i in range(204800)))"
build/os/typing.pgz: $(OS)/typing.pas $(KERNEL)
	@mkdir -p build/os
	$(PYTHON) tools/make_os.py $@ $(OS)/typing.pas
# for the tests: without the clock, alone and beside one that never lets go;  one that does not put everything back;  and how long it takes
build/os/tested: $(wildcard $(OS)/*.pas) $(KERNEL)
	@mkdir -p build/os
	$(PYTHON) tools/make_os.py -d AGREED build/os/agreed.pgz $(OS)/watch.pas $(OS)/polite.pas $(OS)/polite.pas
	$(PYTHON) tools/make_os.py -d AGREED build/os/stuck.pgz $(OS)/watch.pas $(OS)/polite.pas $(OS)/greedy.pas
	$(PYTHON) tools/make_os.py -d SPOIL build/os/spoil.pgz $(OS)/watch.pas $(OS)/sums.pas $(OS)/greedy.pas $(OS)/sums.pas
	$(PYTHON) tools/make_os.py build/os/turns.pgz $(OS)/turns.pas $(OS)/turns.pas
	$(PYTHON) tools/make_os.py build/os/calls.pgz $(OS)/calls.pas
	$(PYTHON) tools/make_os.py -d GRID_ONLY build/os/grid.pgz $(OS)/typing.pas
	touch $@
build/card.img: build/os/step0.pgz build/os/taken.pgz build/os/step1.pgz build/os/step2.pgz build/os/talk.pgz build/os/typing.pgz build/os/tested build/pascal.pgz build/pascalc.pgz build/psh.pgz build/start.pgz tests/card.py $(CARDED)
	$(PYTHON) tests/card.py build/pascal.pgz $@

test: build/pascal build/pascal.so build/pascal.k2 build/compiler.pgz build/words.bin build/pascalc.pgz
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
	$(PYTHON) tools/check_notice.py
	$(PYTHON) tools/from_ca65.py build/fat32.s $(CA65) && cmp build/fat32.s pascalos/devices/fat32.s
	$(PYTHON) tests/test_texts.py
	$(PYTHON) tests/test_growing.py
	$(PYTHON) tests/test_unicode.py
	$(PYTHON) tests/test_far.py 60
	@if command -v fpc >/dev/null; then $(PYTHON) tests/free_chance.py 0 300 && $(PYTHON) tests/free_pointers.py 0 300 && $(PYTHON) tests/free_long.py 0 300 && $(PYTHON) tests/free_methods.py 0 200 && $(PYTHON) tests/free_classes.py 0 200 && $(PYTHON) tests/free_own.py 0 200 && $(PYTHON) tests/free_texts.py 0 200 && $(PYTHON) tests/free_texts.py 200 400 unicode && $(PYTHON) tests/free_arrays.py 0 200; else echo 'No Free Pascal (fpc): free_chance.py and free_pointers.py not tried.'; fi
	$(PYTHON) tests/test_session.py
	$(PYTHON) tests/test_tight.py
	$(PYTHON) tests/test_self.py
	$(PYTHON) tests/test_maker.py
	$(PYTHON) tests/test_assembler.py
	$(PYTHON) tests/test_git.py
	$(PYTHON) tests/test_shell.py
	$(PYTHON) tests/test_gfx.py 60
	$(PYTHON) tests/test_k2.py
	$(PYTHON) tests/stack.py
	$(PYTHON) tests/test_tutor.py > /dev/null
	build/pascal programs/hello.pas < /dev/null

# the compiler in its own language, from the C sources
.PHONY: self
self: build/run.h
	$(PYTHON) tools/c2pas.py self

test-card: build/card.img
	@mkdir -p build/shots
	$(PYTHON) tests/test_os.py
	$(PYTHON) tests/test_files.py
	$(PYTHON) tests/test_writing.py
	$(PYTHON) tests/test_older.py
	$(PYTHON) tests/test_shell_os.py
	$(PYTHON) tests/test_examples.py
	$(PYTHON) tests/test_card.py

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
