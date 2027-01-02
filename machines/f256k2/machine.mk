# machine.mk: the Foenix F256K2.  Included by the Makefile; tools/machine.py reads the first two lines too
CPU         := 65c02
RUN_PARTS   := core k2 files text objects real far farfiles consts gfx long heap
# made by "make", needed by and run with "make test"
MACHINE_ALL   := build/card.done
MACHINE_NEEDS := build/pascal.k2 build/compiler.pgz build/pascalc.pgz same-fat32
MACHINE_TESTS := tools/check_notice.py $(M)/tests/test_session.py tests/test_self.py tests/test_maker.py tests/test_assembler.py tests/test_git.py tests/test_shell.py $(M)/tests/test_k2.py $(M)/tests/stack.py tests/test_tutor.py

F256LIB ?= third_party/f256lib-oscar64/f256lib
K2C      = $(IN_TIME) $(OSCAR64) -tm=f256k -n -Os -i=$(M) -i=build
CARD    := build/card/Applications/Programming/Pascal
CARDED   = $(wildcard programs/*.pas programs/*.inc programs/*.bin programs/*/*.pas units/*.pas units/*/*.pas $(M)/units/*.pas)
PACK    := $(M)/tools/pack.py

# (the module clears no memory of its own, as oscar64 gets that wrong here: a jump in its beginning goes nowhere)
build/compiler.pgz: $(M)/program/compiler.c $(wildcard $(M)/program/*.h) $(CORE) $(HEADERS) tools/check_parts.py | $(OSCAR64)
	rm -f $@
	$(K2C) -dNOBSSCLEAR -i=src/compiler -o=$@ $< | grep -v uninitialized; test -s $@
	$(PYTHON) tools/check_parts.py build/compiler.map build/compiler.asm
build/messages.h: src/compiler/messages.txt tools/make_messages.py | .venv
	@mkdir -p build
	$(PYTHON) tools/make_messages.py $< $@
build/shell.pgz: $(M)/program/shell.c $(M)/program/share.h build/messages.h build/run.h | $(OSCAR64)
	$(K2C) -i=$(F256LIB) -o=$@ $<
build/pascal.pgz: build/shell.pgz build/compiler.pgz build/run.h build/words.bin $(PACK)
	$(PYTHON) $(PACK) build/shell.pgz build/run.bin build/run.h build/compiler.pgz build/words.bin $@
build/pascal.k2: build/compiler.pgz build/run.h build/words.bin $(M)/program/session.s src/compiler/messages.txt src/compiler/messages_bg.txt $(M)/tools/pack_session.py $(PACK)
	$(PYTHON) $(M)/tools/pack_session.py build/run.bin build/run.h build/compiler.pgz build/words.bin $(M)/program/session.s src/compiler/messages.txt src/compiler/messages_bg.txt $@
# the compiler in its own language, as a program for the K2
build/pascalc.pgz: build/pascal.so build/tables.bin $(wildcard self/*.pas) src/compiler/messages.txt $(M)/tools/pack_self.py $(PACK)
	$(PYTHON) $(M)/tools/pack_self.py $@
# the shell, with Git
build/psh.pgz: build/pascal.so $(wildcard shell/*.pas) $(wildcard units/*.pas) $(M)/tools/pack_self.py
	$(PYTHON) $(M)/tools/pack_self.py $@ shell/psh.pas
# all that the K2 needs to make that itself: docs/SELFHOST.md
SELFCARD := build/selfcard/Projects/Pascal
build/selfcard: build/pascalc.pgz
	rm -rf $@; mkdir -p $(SELFCARD)
	cp self/*.pas $(RUN) $(SELFCARD)/
	cp build/tables.bin $(SELFCARD)/words.bin
	printf '%s.s\n' $(basename $(notdir $(RUN))) > $(SELFCARD)/run.lst
	ls self | grep -v 'assembler\|places\|compare' > $(SELFCARD)/units.lst
	printf 'run run.bin\n52 words.bin\n8 sentences.bin\n' > $(SELFCARD)/pascal.with
	$(PYTHON) $(M)/tools/pack_self.py --sentences $(SELFCARD)/sentences.bin
build/card.done: build/pascal.pgz build/pascal.k2 build/pascalc.pgz build/psh.pgz $(CARDED)
	@mkdir -p $(CARD)/Examples $(CARD)/Units
	cp build/pascal.pgz build/pascal.k2 build/pascalc.pgz build/psh.pgz $(CARD)/
	cp programs/*.pas programs/*.inc programs/*.bin $(CARD)/Examples/
	cp -R programs/shapes $(CARD)/Examples/
	cp -R units/. $(M)/units/. $(CARD)/Units/
	touch $@
build/start.pgz: $(M)/tests/start.c | $(OSCAR64)
	$(K2C) -i=$(F256LIB) -o=$@ $<
# which keyboard is there, and what comes from it?  Started with machines/f256k2/tools/on_k2.py
build/finder.pgz: pascalos/steps/finder.pas
	$(PYTHON) $(M)/tools/pack_self.py $@ $<


# the compiler in its own language, from the C sources
self: build/run.h
	$(PYTHON) tools/c2pas.py self

build/card.img: build/os/step0.pgz build/os/taken.pgz build/os/step1.pgz build/os/step2.pgz build/os/talk.pgz build/os/typing.pgz build/os/tested build/pascal.pgz build/pascalc.pgz build/psh.pgz build/start.pgz $(M)/tests/card.py $(CARDED)
	$(PYTHON) $(M)/tests/card.py build/pascal.pgz $@

test-card: build/card.img
	@mkdir -p build/shots
	$(PYTHON) tests/test_os.py
	$(PYTHON) tests/test_files.py
	$(PYTHON) tests/test_writing.py
	$(PYTHON) tests/test_older.py
	$(PYTHON) tests/test_shell_os.py
	$(PYTHON) tests/test_examples.py
	$(PYTHON) $(M)/tests/test_card.py


include pascalos/pascalos.mk
