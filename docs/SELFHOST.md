# This Pascal compiles itself

## Tried

[programs/scanner.pas](../programs/scanner.pas) is a piece of our compiler written in its own Pascal: the table of names, with its linked entries of different lengths, and the reading of words. It reads its own 322 lines and finds 2075 words and 133 names.

| | C, by oscar64 | Pascal, by ourselves | |
| --- | --- | --- | --- |
| Names: find, add, follow, forget, and four small functions | 630 bytes | 1,190 bytes; before the savings below 1,880 | 1.9 times |
| Reading words: `next`, `comment`, text | 1,520 bytes | 2,130 bytes with numbers and names, before 2,460; the C has include files, `{$..}` and `^A` as well | about 1.5 times |
| Reading 322 lines on a K2 | | 12.6 million cycles, 2.0 seconds; before 17 million | |

## What the compiler needs from the language

| Used in the compiler | Here |
| --- | --- |
| Records, arrays, enumerations, `case`, procedures that call each other (`forward`) | yes |
| Pointers to records, `nil`, `s^.link` | yes |
| Pointer arithmetic: entries of different lengths, one behind the other | yes. Even `ptr(ord(p) + n)` of Turbo Pascal 3 was enough; `@`, `p + n`, `inc(p)` and `p[i]` make it readable |
| Numbers from 0 to 65535: addresses | yes, `word` |
| Tables with values from the beginning | yes |
| Bytes in other blocks of memory, the K2's registers | yes, `mem`, `peek`, `poke` |
| Leaving a loop or a procedure in the middle | yes |
| Several source files | yes, units |
| More than 40 KB of code | yes, units in blocks. Programs of 113 KB are among the tests |
| More than about 330 names at once (the compiler has about 600) | yes, about 900 over several units: the names of units that are done have two blocks of their own |

Not needed: classes, exceptions, generics, dynamic strings. One place multiplies with 32 bits, to see whether an array is too large; a division does that too.

## Done: it compiles itself, and runs on the K2

Since 31 December 2026 [self/](../self) has the compiler in its own Pascal: 31 files, 16,000 lines. Compiled by the C one, it gives the same bytes for all 302 programs of the test, the same mistakes in the same places too. And given its own text, it makes exactly itself. So the proof with A, B and C is there at the first step: B is A.

Since 1 January 2027 it is a program for the K2: `pascalc.pgz`, in the folder of Pascal on the card. It asks for a program and writes `stars.pgz` beside `stars.pas`, ready to start, with the run-time and everything else in it. In the emulator, with the K2's own kernel, that works with both cores.

| | |
| --- | --- |
| Its code | 137 KB: 12 KB always there, the rest in 17 blocks. oscar64's, from C, is 74 KB |
| Compiling `programs/scanner.pas`, 322 lines | 61 million cycles, 10 seconds on today's K2, 5 with the core Core2x. The C one takes 10 million |
| Compiling itself, small and quick | 25 thousand million cycles: 33 minutes with Core2x, 66 on a K2 of today. It reads its 15,000 lines at least three times |

`python tests/test_self.py` compares the two compilers, `python tests/test_maker.py` starts `pascalc.pgz`, and then what it made.

### Small and quick

`pascalc` asks whether the program is to be small. Then it compiles it three times or more, and each time it knows more (`src/compiler/gen.c`, "tight code"; `compile_tight` in `decl.c`):

- A jump over a few instructions takes two bytes where the quick way takes five. Whether it is a short one is only known when it is over, so each jump has a number, and a bit that says so the next time.
- A procedure of a unit that nobody uses is left out.
- No jump is made where nobody can come.
- What is in Y already is not loaded again.
- Blocks are filled as far as the sizes from the time before allow.

That makes programs 11 % smaller on average. They do not get quicker by it, or hardly. `tests/test_tight.py` compares 437 programs made both ways. The compiler that is built into the Editor has no room for that and always takes the quick way.

### How it is made

`src/compiler/` is C, but so plain that each line has its like in Pascal. So [tools/c2pas.py](../tools/c2pas.py) writes the Pascal: `make self`. A new thing is written once, in C, and both have it. The result is meant to be read, with the names and remarks of the original. Two files are written by hand: `outside.pas`, what the compiler needs from the machine, and `pascal.pas`, the program. (`compare.pas` is the same for the tests.)

- Each C file is a unit. Units cannot need each other in a circle, and these do; so 63 calls to a later unit go through a variable in the unit `Kinds`, which that unit fills.
- Code that is done goes to files block by block, for there is no room for them beside the compiler's own 17. At the end they are put together.

### What it was good for at once

It found two faults that thousands of test programs had not:

- `p[i]` with a pointer to bytes and `i` a `byte` of a procedure took the byte behind `i` as part of it.
- `mem[a]` with anything but a constant stopped with 90 (index).

And it showed where code was wasted. `if a then exit` is now one jump, a comparison of a byte with 0 needs no instruction of its own, and a byte handed to a procedure takes two bytes less: about 7 KB of the compiler.

### The whole way round, on the K2 alone

Three more programs are needed, and all three can be compiled on the K2:

1. [assembler.pas](../self/assembler.pas) makes the run-time from `src/run/65c02/*.s` and `machines/f256k2/run/*.s`: `run.bin`, and `run.h`, which says where everything is. It gives the same bytes as `tools/asm65.py`. That takes 3.6 thousand million cycles, 5 minutes with Core2x.
2. [places.pas](../self/places.pas) puts the new places into the compiler's units.
3. `pascalc` compiles `pascal.pas`. What comes out runs on the old run-time and makes programs for the new one. Compiled by that once more, the compiler stands on the new run-time itself.

What else belongs to a program stands in a file beside it. For `pascal.pas` that is `pascal.with`:

```
run run.bin
52 words.bin
8 sentences.bin
```

The first line gives it another run-time than the one that is there; the first time it must not stand there, for that compiler still belongs to the old one. The others put a file into a block of 8 KB, and games can use that too: `40 music.bin`.

This was done in the simulation of the tests, with a run-time changed in two places: the third compiler and the fourth are the same, byte for byte.

`make build/selfcard` puts together a folder with all that is needed.

### What is still to come

1. **On a real K2.** So far nobody has tried it on one.
2. **The table of words** (`words.bin`) still comes from a Python script, when the language gets a new word. Behind the words it has the pieces of the run-time for programs without it: after a change in `core.s` or `text.s` it has to be made anew as well.
3. **Quicker.** What takes the time now is spread widely: entering a procedure 21 %, leaving one 9 %.

## The savings before that

The compiler from C is 74 KB. The first piece in Pascal, `scanner.pas`, was more than twice as long as its like in C.

Savings, of which every program has something (`python tests/speed.py` measures them):

1. Done: a value that is still in the processor, or a pointer that is still in the zero page, is not loaded again.
2. Done: bytes are computed and compared as bytes, and `i := i + 1` is one instruction where it can be.
3. Done: strings are compared where they are, arrays are reached by a shorter way, and `for` between two constants knows beforehand how often.
4. Done: with `{$B-}`, `and` and `or` stop when the answer is known. That takes no room for the left side's answer.
5. Done: `const` parameters that are texts, arrays or records are not copied.

The C compiler stays in any case. It is how one gets the first one onto a new machine, and it is what the tests compare with.

## Is it worth it?

As a goal, yes: it is the hardest test a compiler can have, and a child can then read and change the compiler on the machine it runs on. For daily use the one made by oscar64 stays better: smaller and faster. So features come first, written once, in C. The Pascal version follows by itself.
