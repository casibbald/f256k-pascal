# When can this Pascal compile itself?

The language is there. Since units came, with code in blocks of 8 KB, a program can have several files and more than 100 KB of code. Nothing from the later steps of [SUPERPASCAL.md](SUPERPASCAL.md) is needed. What is missing is room for names, and code that is shorter and quicker.

## Tried

[programs/scanner.pas](../programs/scanner.pas) is a piece of our compiler written in its own Pascal: the table of names, with its linked entries of different lengths, and the reading of words. It reads its own 322 lines and finds 2075 words and 133 names.

| | C, by oscar64 | Pascal, by ourselves | |
| --- | --- | --- | --- |
| Names: find, add, follow, forget, and four small functions | 630 bytes | 1,880 bytes | 3.0 times |
| Reading words: `next`, `comment`, text | 1,520 bytes | 2,460 bytes with numbers and names; the C has include files, `{$..}` and `^A` as well | about 2 times |
| Reading 322 lines on a K2 | | 17 million cycles, 2.7 seconds | |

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
| More than about 330 names at once (the compiler has about 600) | **no.** Built-in words no longer take any of that room, but it is still too little: a second block for the names of units that are done |

Not needed: classes, exceptions, generics, long whole numbers, dynamic strings. One place multiplies with 32 bits, to see whether an array is too large; a division does that too.

## What stands in the way is size, not language

The compiler is about 40 KB of machine code made by oscar64. Our own code is two to three times as long, because one pass cannot keep values in registers from one statement to the next. So the compiler would be 80 to 120 KB: 10 to 15 blocks of the K2's 64. That fits into memory, but not beside a large program in the Editor, and it would compile several times slower than now.

Worth doing before, as every program gains from it:

1. `s^.field` in a row: keep the pointer in the zero page while it does not change.
2. Bytes: compute and compare with one byte where both are bytes.
3. Compare two strings where they are, without copying.
4. Constants `const` in procedures' parameters without a copy.

## The steps

1. Units with their code in blocks: done. A second block for names: next.
2. The four savings above, measured with `scanner.pas`: below twice the size of oscar64's is the aim.
3. The compiler in Pascal, file by file, each beside its C original: every test program must give the same bytes from both.
4. The proof. The C compiler compiles the Pascal one: A. A compiles itself: B. B compiles itself: C. B and C must be the same, byte for byte.
5. The same on the K2.

The run-time stays as it is, 17 KB of ready machine code from 7,700 lines of assembly. To make that on the K2 too, the assembler (150 lines of Python now) has to become a Pascal program. That is a step of its own and nothing else waits for it.

The C compiler stays in any case. It is how one gets the first one onto a new machine, and it is what the tests compare with.

## Is it worth it?

As a goal, yes: it is the hardest test a compiler can have, and a child can then read and change the compiler on the machine it runs on. For daily use the one made by oscar64 stays better: smaller and faster. So features come first, written once, in C. The Pascal version begins when units are done and the language stands still.
