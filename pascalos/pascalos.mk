# PascalOS, step by step.  CA65: the folder where ca65 and ld65 are, if they are there: then the FAT32 library is compared with what they make of it
CA65 ?=
pascalos/devices/fat32.s: $(wildcard pascalos/third_party/fat32/*) pascalos/devices/fat32_ours.s tools/from_ca65.py
	$(PYTHON) tools/from_ca65.py $@ $(CA65)
.PHONY: os same-fat32
same-fat32:
	$(PYTHON) tools/from_ca65.py build/fat32.s $(CA65) && cmp build/fat32.s pascalos/devices/fat32.s
os: build/os/step0.pgz build/os/step1.pgz build/os/step2.pgz build/os/talk.pgz build/os/typing.pgz build/os/step3.pgz build/os/step4.pgz build/os/step5.pgz build/os/pascalos.pgz build/os/card/bin/sh build/os/hello build/os/big
OS      := pascalos/programs
KERNEL  := $(wildcard pascalos/kernel/*.pas) pascalos/devices/fat32.s $(OS)/os.pas $(OS)/idle.pas $(OS)/init.pas build/pascal.so tools/make_os.py
build/os/%.pgz: pascalos/steps/%.pas build/pascal.so $(M)/tools/pack_self.py
	@mkdir -p build/os
	$(PYTHON) $(M)/tools/pack_self.py $@ $<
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
