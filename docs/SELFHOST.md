# When can this Pascal compile itself?

The language is there. Since units came, with code in blocks of 8 KB, a program can have several files and more than 100 KB of code. Nothing from the later steps of [SUPERPASCAL.md](SUPERPASCAL.md) is needed. Room for names is there too. Its code is now short enough to begin.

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

Not needed: classes, exceptions, generics, long whole numbers, dynamic strings. One place multiplies with 32 bits, to see whether an array is too large; a division does that too.

## What stands in the way is size, not language

The compiler is about 53 KB of machine code made by oscar64. Our own code is one and a half times to twice as long. So the compiler would be 75 to 100 KB: 10 to 13 blocks of the K2's 64. That fits into memory, but not beside a large program in the Editor, and it would compile a few times slower than now.

Savings, of which every program has something (`python tests/speed.py` measures them):

1. Done: a value that is still in the processor, or a pointer that is still in the zero page, is not loaded again.
2. Done: bytes are computed and compared as bytes, and `i := i + 1` is one instruction where it can be.
3. Done: strings are compared where they are, arrays are reached by a shorter way, and `for` between two constants knows beforehand how often.
4. Done: with `{$B-}`, `and` and `or` stop when the answer is known. That takes no room for the left side's answer.
5. Done: `const` parameters that are texts, arrays or records are not copied.

## The steps

1. Units with their code in blocks: done. Blocks for the names of units: done.
2. The savings above, measured with `scanner.pas`: below twice the size of oscar64's was the aim, and is reached.
3. The compiler in Pascal, file by file, each beside its C original: every test program must give the same bytes from both.
4. The proof. The C compiler compiles the Pascal one: A. A compiles itself: B. B compiles itself: C. B and C must be the same, byte for byte.
5. The same on the K2.

The run-time stays as it is, 17 KB of ready machine code from 7,700 lines of assembly. To make that on the K2 too, the assembler (150 lines of Python now) has to become a Pascal program. That is a step of its own and nothing else waits for it.

The C compiler stays in any case. It is how one gets the first one onto a new machine, and it is what the tests compare with.

## Is it worth it?

As a goal, yes: it is the hardest test a compiler can have, and a child can then read and change the compiler on the machine it runs on. For daily use the one made by oscar64 stays better: smaller and faster. So features come first, written once, in C. The Pascal version begins when units are done and the language stands still.
