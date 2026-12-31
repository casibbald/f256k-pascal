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

## Done: it compiles itself

Since 31 December 2026. [self/](../self) has the compiler in its own Pascal: 31 files, 16,000 lines. Compiled by the C one, it gives the same bytes for all 302 programs of the test, the same mistakes in the same places too. And given its own text, it makes exactly itself. So the proof with A, B and C is there at the first step: B is A.

`python tests/test_self.py` does all that in about a minute.

| | |
| --- | --- |
| Its code | 151 KB: 12 KB always there, the rest in 22 blocks. oscar64's, from C, is 74 KB |
| Compiling `programs/scanner.pas`, 322 lines | 89 million cycles, 14 seconds on today's K2. The C one takes 10 million |
| Compiling itself | 9.3 thousand million cycles: 12 minutes on a K2 with the core Core2x, 25 on one of today |

### How it is made

`src/compiler/` is C, but so plain that each line has its like in Pascal. So [tools/c2pas.py](../tools/c2pas.py) writes the Pascal: `make self`. A new thing is written once, in C, and both have it. The result is meant to be read, with the names and remarks of the original. Two files are written by hand: `outside.pas`, what the compiler needs from the machine, and `pascal.pas`, the program.

- Each C file is a unit. Units cannot need each other in a circle, and these do; so 61 calls to a later unit go through a variable in the unit `Kinds`, which that unit fills.
- Code that is done goes to files block by block, for there is no room for 22 blocks of it beside the compiler's own 22.

### What it was good for at once

It found two faults that thousands of test programs had not:

- `p[i]` with a pointer to bytes and `i` a `byte` of a procedure took the byte behind `i` as part of it.
- `mem[a]` with anything but a constant stopped with 90 (index).

And it showed where code was wasted. `if a then exit` is now one jump, a comparison of a byte with 0 needs no instruction of its own, and a byte handed to a procedure takes two bytes less: about 7 KB of the compiler.

### What is still to come

1. **On the K2 itself.** So far it runs in the simulation of the tests. It needs a program that starts it from the card, asks for a name, and makes a `.pgz` of the pieces.
2. **Faster.** 42 % of its time goes into entering and leaving procedures (`enter` and `leave` in `src/run/core.s`). What helps there helps every program.
3. **Smaller.** Now and then a block stays partly empty, and jumps over a few instructions take five bytes where two would do.
4. **The assembler for the run-time**, 150 lines of Python, in Pascal. Only then does nothing come from another computer any more.

## The savings before that

The compiler from C is 74 KB. The first piece in Pascal, `scanner.pas`, was more than twice as long as its like in C.

Savings, of which every program has something (`python tests/speed.py` measures them):

1. Done: a value that is still in the processor, or a pointer that is still in the zero page, is not loaded again.
2. Done: bytes are computed and compared as bytes, and `i := i + 1` is one instruction where it can be.
3. Done: strings are compared where they are, arrays are reached by a shorter way, and `for` between two constants knows beforehand how often.
4. Done: with `{$B-}`, `and` and `or` stop when the answer is known. That takes no room for the left side's answer.
5. Done: `const` parameters that are texts, arrays or records are not copied.

The run-time stays as it is, 17 KB of ready machine code from 7,700 lines of assembly. To make that on the K2 too, the assembler (150 lines of Python now) has to become a Pascal program. That is a step of its own and nothing else waits for it.

The C compiler stays in any case. It is how one gets the first one onto a new machine, and it is what the tests compare with.

## Is it worth it?

As a goal, yes: it is the hardest test a compiler can have, and a child can then read and change the compiler on the machine it runs on. For daily use the one made by oscar64 stays better: smaller and faster. So features come first, written once, in C. The Pascal version follows by itself.
