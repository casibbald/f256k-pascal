# How it is made, and why

Forge's plan for its Pascal decides the main things: the language of Turbo Pascal 3, one pass, written in C, 65C02 machine code straight into memory, stopping at the first mistake. The rest was chosen here.

## Choices

| What | Chosen | Why |
| --- | --- | --- |
| The run-time | assembly, with a small assembler of our own (`tools/asm65.py`) | 9 KB instead of perhaps 20, quick, and no compiler whose faults end up in every program |
| Machine code, or a compact code that is interpreted | machine code | an interpreter would add perhaps 40 to 60 cycles to each step; adding two variables takes 26. Programs for learning are small: the largest in `programs/` is under 2 KB, and there is room for 38 |
| Expressions | the left operand waits on the 65C02's stack. When the right one turns out to be a constant or a variable, that is taken back | one pass, and still `a + 1` is what one would write by hand |
| Variables of procedures | on a stack of our own, so every procedure may call itself | Turbo Pascal for CP/M does that only after `{$A-}` |
| Array bounds | always checked, until the program says `{$R-}` | a wrong index would otherwise overwrite something on the K2, and nobody could tell a child why. Turbo Pascal checks only after `{$R+}`, which here also checks ranges |
| Reals | six bytes, cut off after 40 bits, and written digit for digit as Turbo Pascal does | then listings give the printed results |
| Where a mistake is shown | the end of the last good word, when something is missing or does not fit | Turbo Pascal names the line where it noticed, often the next one. The tests compare that one too |
| Multiplying | the K2's own multiplier | a real multiplication takes 1070 cycles instead of perhaps 2500 |

## Memory on the K2

`$0280` to `$1FFF` always stays. The rest changes between the parts (blocks of 8 KB):

| | Blocks | Size |
| --- | --- | --- |
| The run-time, which also leads from one part to another | 0 | 7 KB |
| Its rest: `far.s` with the larger functions and the card, seen at `$2000` while it is called | 55 | 8 KB |
| and `gfx.s` with pictures and sprites, at `$3000` | 54, upper half | 2 KB |
| and `long.s` with numbers of four bytes and fixed point, at `$3700` | 51, the end | 2 KB |
| and `heap.s` with the large heap and texts of any length, at `$2000` | 58 | 8 KB |
| The large heap: with the core Core2x | all above `$080000` | 1.5 MB |
| and without it | 24 to 31, or 16 to 23 | 64 KB |
| What one sees, in `pascal.pgz`: list, messages, the card | 1 to 5 | |
| The program that runs: `$2000` to `$BFFF` | 11 to 15 | 40 KB |
| More code of its units, if it does not fit there: seen at `$A000` while it runs | 16 to 31, then from 37 down behind the text | 128 KB and more |
| Its picture and its sprites, or its files | 16 to 31, 46 | 136 KB |
| The program's text, and included files behind it; with units, 38 and 39 have the names of those that are done | 32 to 39 | 64 KB |
| The compiler: what is always there, with its variables and stack | 40 to 42 | 24 KB |
| its parts that take turns at `$8000` | 8, 9, 43, 50, 51 (the first three quarters), 52, 53, 54 (lower half, and the end, behind `gfx.s`), 59 (behind the words), 60, 61 | 84 KB |
| The words the compiler knows from the beginning | 59 | 2 KB |
| Its names, about 330 of one's own, and 170 types | 46 | 8 KB |

These places were chosen so that Forge's Editor can stay in memory beside it: [EDITOR.md](../machines/f256k2/EDITOR.md).

A program's code begins at `$2000`, its global variables end at `$BFFF`. Between them the stack grows upwards and the heap downwards.

**Code in further blocks.** `compile_all` in `decl.c` first tries to put everything in one piece. If that fails and there are units, it starts again with `far_mode` set: the variables then end at `$9FFF`, and when only 16 KB are left below them, the procedures of units go into blocks. What is called is a stub of six bytes in the ordinary memory, `jsr farcall`, block, address; `farcall` switches the block in and, afterwards, back. A block that turns out too small for a procedure means starting again and leaving blocks earlier. Constants with a type, inside such a procedure, stay in the ordinary memory, as others may be given their address. The run-time marks these blocks as taken, so neither a file nor a picture can get them. `tests/test_far.py` compiles hundreds of programs both ways.

**Names.** The built-in words have a table of their own in block 59, sorted by a small sum of their letters, and are never copied. Each name in block 46 has the number of its unit. `find` looks at who may see it: `sees[]` has a bit for every unit that is just being read. When a unit is done, `to_store` in `unit.c` copies what is in its interface to blocks 38 and 39, 34 bytes for the lists and then name behind name, and everything of it is cut off in block 46. `find` looks there last, and what it finds comes back in a small buffer, as a built-in word does. So nobody may keep a `struct sym*` while more than one word is read.

**The parts of the compiler.** `scan.c`, `names.c`, `gen.c` and `expr.c` are always there. `decl.c`, `stmt.c` with `begin.c`, `std.c` with `terms.c`, `func.c` with `headings.c` and `logic.c`, `calls.c` with `whole.c`, `wide.c` with `defines.c` and `typed.c`, `asm.c` with `class.c` and `value.c`, `unit.c` with `own.c`, `large.c` with `arrays.c`, `words.c`, and `little.c` with `rare.c` and `tables.c` lie at the same place in different blocks. `compiler.c` has the few calls that lead from one to another. As each of them takes room where everything is always there, `asm.c` and `class.c` have one for all, `object_job`; `tools/check_parts.py` looks after every build whether anybody goes another way. `machines/f256k2/tests/stack.py` measures how deep it all gets.

**Parameters.** A `var` parameter is an address (`S_REF`), and so is a `const` one that is a text, an array or a record (`S_CREF`); other `const` ones are values (`S_CVAL`). `read_only` says of the variable read last whether it may be changed; a `^` ends that. A text that was only just worked out has no address, so `put_aside` in `calls.c` gives it a place among the variables of who calls, six at most, used again and again. An open array is a type with the size 0; behind its address on the stack stands its highest index, which `openix` in the run-time compares with.

**Procedures as values.** Their type is a pointer whose `lo` is 1 (`a_heading`). `index` says how many parameters there are, `hi` what comes back and where in the table of types the parameters stand, four in an entry. So one that a unit has in its interface stays when the unit's names go to the store. `struct heading` goes through parameters wherever they are: behind a name, in the store, or there. `value_for(t)` stands wherever a value of a known type is read, for only there a name can mean the procedure itself. The 65C02 cannot call through a variable, so the call goes to a `jmp ($..)` just behind it.

**Methods** are procedures whose `owner` is the record's type. What they belong to is pushed before the parameters, so these begin at 2 instead of 0. While a body is read, `self_t` and `self_lev` say of which record it is, and `known()` looks there after the procedure's own names and before all others.

**Classes.** The variable is a pointer whose `lo` is 2, to a record of its own that nobody can name. That record has its ancestor in `base` and how many virtual methods there are in `lo`. An object begins with the address of its class's table: the ancestor's table, the size, then the methods, `destroy` the first (`src/run/65c02/objects.s`). The table is written where the class ends, and takes over the ancestor's entries; methods have stubs, so their addresses are known by then. `find_member` looks through the ancestors, so `with`, `Self` and a dot all see what is inherited. A property is a kind of name that leads to two others (`property_` in `calls.c`).

**What a function gives back** when it is large lies in its own variables. `leave` keeps its address in AX, and the bytes are still there above the stack's pointer; the caller copies them before anything else is put on the stack (`given_back_`), or, when the statement ends right there, straight to where they belong. An operator is a procedure whose name is five signs nobody can write, with the numbers of the two types in it (`own.c`).

**The large heap** (`src/run/65c02/heap.s`). A variable has two bytes: where the piece begins, divided by 32. So 65,536 of them reach all 2 MB, and 0 is an empty text. Pieces are 32, 64, 128 ... bytes long and begin at a multiple of their size, so the two halves of a larger one find each other again by one bit when both are free. Eight bytes stand before the letters: the size, how many variables have the piece, the length. What is above 512 KB the kernel's table does not lead to. But with bit 3 of `$0000` the 65816 sees all of the SRAM with addresses of 24 bits, and no table is used. So `copy_flat`, 23 bytes in block 0, which looks the same either way, copies 256 bytes at a time with interrupts off. Everything goes through one routine, `xfer`, so another way would change only that. The DMA was used first. On the real machine it waits for the end of the picture, sixty times a second, and `a[i] := x` needs several copies.

**`ansistring`** is a type of its own, `K_ANSI`. `E.tmp` is 1 when the text in AX is in no variable: then whoever uses it lets it go. A left side that waits is counted once more, in case the right side changes the variable. `tables.c` notes which variables of a procedure have such texts in them, also within records and arrays. Only at the end of the procedure is it known whether there are any. Then its first instruction becomes a jump to a piece behind it, which does what the beginning should have done, with a table of the places. So a procedure without such texts stays as it was. The procedures under way are linked by a note of seven bytes among their variables, which is how `try` finds what to let go. `string_address` makes a short string of a long text, so everything that knows only `string` works with it too.

**Arrays that can grow** are pieces of the same heap, with eight more bytes in front: how large one thing is, and where the table of its texts and arrays lies. When the last variable lets go of one, everything in it is let go too. Those may be arrays again, so they wait in a list instead of one calling the other. No address of a program leads to a thing in such an array, so it is an operand of its own, `O_FAR` (`arrays.c`): four bytes among the variables here say which piece, and how far in it. Numbers are read and written at once. Anything longer is copied here to be read. For a `var` parameter, `inc`, `read` and the like it is lent: copied here, and back after the call or the statement. Texts in it are counted once more for that time, so everything is right if `raise` comes in between. For a parameter `a: array of integer` the whole array is copied into the small heap, and back when it is `var`. Before each access the run-time looks whether the piece still has that place, for the right side of `a[i] := f(x)` may have made the array shorter.

**`unicodestring`** is such an array too, of `widechar`, so joining, cutting and letting go are there already. What differs: its places count from 1, and before a letter changes, `H_OWN` makes sure that no other variable has the array. `own_uni` and `owned` in `large.c` turn every kind of text into the one that is wanted.

`large_used` is 0 until the compiler reads the word `ansistring` or `array of`, and then none of this happens. Two doors lead to `large.c`, one for what reads words and one for what does not: with a single one, oscar64 would take everything that uses it for something that calls itself, and make it 900 bytes longer.

**`try`** puts a note on the program's stack: where the last note was, both stacks, the frames, the block at `$A000`, and where to go on. `raise`, and every mistake of the run-time but RUN/STOP, takes them back from there and jumps. `finally` is code that stands once: before it, two hidden variables say whether something was raised, and after it that is raised again. That is why nothing may leave the first part by a jump.

**Values in texts.** `text()` in `scan.c` stops at a `{` that has its `}`, with `mixed` set, and the words that come next are those of the value. `text_on()` goes on behind the `}`. If anybody reads on who does not know about it, `next()` finds `mixed` and says 214.

**Numbers of four bytes.** They are treated like reals: "in hand" (`LH`, in the same place of the zero page) or on the program's stack, never in the processor. `wide.c` finds out what two operands of different kinds become, and `convert` leads from any kind to any other. `Q8.8` is two bytes in AX, so it takes the ways of `integer` for all but `*` and `/`. A real as it stands in the text is code that was just written, so `literal` can take it back and make a constant with a fixed point of it. In the same way `trunc` becomes the one for `longint` when a `longint` is wanted.

**Short code in one pass.** Nothing is moved once it is written, but what was written last can be taken back. `gen.c` remembers four things about the place where it stands:

- whether the last few bytes do nothing but fill X, the high half: `low_only()` takes them back when a byte is wanted (`x_at`)
- which variable's value is in AX, or was just stored from there: it is not loaded again (`had`)
- which pointer variable `P1` in the zero page has, for the next `p^.x` (`in_p1`)
- whether AX is a variable and one more, for `i := i + 1` (`step_at`)

`label()` forgets it all. Whoever writes a place to which a jump may lead, or changes a variable without `store()`, has to call it. Variables from `$C000` on are chips and are always read anew. `tests/free_pointers.py` makes programs by chance that would notice if something were remembered too long.

After `{$B-}`, `and` and `or` make lists of jumps: an operand of the kind `O_LIST` in `pas.h`.

The 65C02's stack has only 256 bytes. When it gets full in deep recursion, `enter` puts it aside. The address below what is then left leads to `broken`, which brings it back. So leaving a procedure need not ask.

**Calling a procedure.** Its parameters are on the program's stack, but the last one, if it is plain, comes in A or AX, and the procedure puts it there itself. `enter2`, `enterb` and `enterw` are for the usual procedures, of level 2 and with less than 250 bytes of variables; `enter` is for all others. A procedure without parameters and variables has no place on the stack at all. An empty one takes 55 cycles to call (280 before), one with a number 176 (328), a function with a number 235 (375).

**Within a block of 8 KB**, units' procedures call each other directly, and not by what stands for them in the 40 KB.

A run-time error only knows an address. To find the line, the program is compiled once more, up to there.

## What differs from Turbo Pascal 3.00A

On purpose:

- `mod` below zero. There `-5 mod 7` is 5 and `7 mod -2` is -1, which fits no rule. Here `a mod b` is always `a - (a div b) * b`: -5 and 1.
- Arrays are checked, as above. All global variables begin as 0 or empty; there they are what lay in memory.
- Zero is zero, also when a minus stands before it.
- Files that are still open at the end are closed. Erasing a file that is not there is error 1, and `seek` in a closed one error 4; there both pass.
- `{name}` in a text is a value, as in SuperPascal: [SUPERPASCAL.md](SUPERPASCAL.md), step 3. `{{` is the sign itself.
- A mistake in an included file is told with the line in that file, not counted on from the program's.

Three things are answered in our own way: `break` outside a loop (203), `exit(value)` outside a function (204), and a text between `"` (205), where Turbo Pascal says that it does not know the word.

Because it is not there: `inline`, `external`, overlays, `chain`, `execute` and what calls CP/M. The compiler then says so (numbers 200 to 202 are our own).

Smaller limits: things can stand in one another less deeply, for instance 22 brackets or 22 `if ... begin`. Lines may have 255 letters instead of 127.

Left over:

- `sin`, `cos`, `arctan`, `ln` and `exp` are worked out in our own way and are at most about four units of the last bit off. With all eleven digits, a quarter of the sines and cosines, a fifth of the values of `exp` and a few of the others end in another digit than there. With four digits behind the point, none of 2300 differed. `sqrt` is always the same.
- Of 6000 programs made by chance, 5978 gave the same, 18 had no answer in the time allowed, and 4 differed. Three of those have to do with zero below zero: Turbo Pascal finds `-(0.0) = 0` false. One is not explained.
- A string function used inside a longer string expression, and `pos` with an empty string, sometimes give Turbo Pascal something that was only left in memory. The programs made by chance avoid both.
- A spoilt program in a hundred gets another number than there, though nearly always in the same line.

## Speed on the K2, at 6.29 MHz

| | Cycles | |
| --- | --- | --- |
| Compiling | 28,200 a line | 220 lines a second |
| `bubble.pas`: 8 numbers | 15,200 | 2.4 ms |
| `primes.pas`: up to 200 | 91,300 | 15 ms |
| `fibonacci.pas`, which calls itself 1200 times | 685,000 | 0.11 s |
| Reals: `+`, `*`, `/` | 560, 1070, 3700 | |
| `sqrt`, `sin`, `ln` | 12,400, 15,400, 23,600 | |

These are counts of the simulated processor, without drawing the letters.

A small array (up to 128 whole numbers, or 256 letters) is reached by the 65C02's own index, everything else by a routine.

## Tests

- `tests/sim65.c` is a 65C02 with the K2's multiplier and blocks of memory. After every instruction it spoils the bytes below the stack's pointer, as an interrupt could: a program that ended at the wrong moment once lost the way back to the shell. `test_sim.py` compares it with py65.
- `test_real.py` puts the run-time's reals beside `model.py`, which was found by giving Turbo Pascal many thousands of sums.
- `test_programs.py`: all of `programs/`.
- `test_heap.py` calls the large heap's routines by chance, beside Python, and looks each time whether every piece is there once. `test_texts.py` has programs with `ansistring`, on both kinds of K2.
- `test_self.py` compiles with the compiler in its own language (`self/`) and compares with the one in C, byte for byte.
- `test_unicode.py` has the heap's part of `unicodestring`, programs with it and the unit `Utf8`; `free_texts.py ... unicode` runs the programs for `ansistring` with it.
- `test_arrays.py` does with growing arrays what `test_heap.py` does with texts; `test_growing.py` and `free_arrays.py` have programs with them.
- `test_k2.py` runs the K2's own compiler and compares every byte it makes with what the same C makes here.
- `test_card.py`: the whole K2 in an emulator, with its real kernel: chooses each program from the list, types into it, and reads the screen.
- `test_units.py`: units and what can go wrong with them, here and in the K2's compiler. `test_session.py`: Pascal called as the Editor does it.
- `turbo_mistakes.py`, `turbo_chance.py`: programs by chance, beside the real Turbo Pascal.
- `free_pointers.py`: the same for programs that do little but move values between variables, records behind pointers, arrays and parameters.
- `test_newer.py`: small pieces, right and wrong ones, of what Turbo Pascal 3 does not know.
- `test_long.py`: the run-time's routines for four bytes and fixed point, against Python.
- `free_long.py`: programs by chance with them, beside Free Pascal and Python.
- `free_classes.py`: programs by chance with classes, properties and exceptions, beside Free Pascal.
- `free_texts.py`: the same with `ansistring`, half of them on a K2 with 2 MB; and no piece of the large heap may be lost.
- `free_own.py`: the same with operators and with functions that give back records, arrays and sets.
- `test_asm.py`: every instruction of `asm ... end` against the run-time's assembler.
- `test_tight.py`: programs compiled several times, to be small, beside the same compiled once.
- `test_self.py`, `test_maker.py`: the compiler in its own language, beside the one in C, and as a program for the K2.
- `test_git.py`: Git in Pascal and the real one in turn on one folder. `test_shell.py`: scripts, beside this computer's `sh`.
- `test_assembler.py`: the assembler in Pascal, beside `tools/asm65.py`.
- `speed.py`: how long the code of some programs is, and how many cycles they take.
- `free_chance.py`: programs by chance with what Turbo Pascal 3 has not, beside Free Pascal, if `fpc` is there.

## Faults of oscar64 that came up here

Besides those that Prince of Persia and Gods for the K2 list:

- `for (i = from; i != at; i++) { n++; to[n] = line[i]; }` read its first letter from anywhere. Written as `do ... while` it is right.
- Comparisons of two signed 16-bit values in a chain of `? :` were sometimes wrong. Compare without a sign, after turning the highest bit.
- `(u16) list[i].x` is misread when `list` is a macro with a cast in it. Put brackets round what is cast.
- `continue` in a `do ... while` goes back to the `do` and never asks whether to go on. In `for` and `while` it is right.
- To find functions that call themselves, and again to give the arguments their places, it followed every way through the program. For this compiler that never ended. `scripts/deps.sh` puts in searches that visit each function once: 10 seconds, and the same bytes where the old way does end.
- `inc` in `__asm` without a place becomes a wrong instruction. `lda #n` does it.
- A pointer worked out from a number that stands in the program (`names_at(2)`) becomes 0. From a variable it is right.
- It writes no `.pgz` with parts that take turns: `scripts/deps.sh` adds that.
- `if (a) { x = b ? f() : 0; }` with a pointer is refused; `(i16) list[i].x` is misread there too.
- With a `startup` region of one's own, the loop that clears the memory jumps to the wrong place and clears everything up to `$FFFF`, the chips too: `-dNOBSSCLEAR`.

And one of our own: an index that goes round beyond `$FFFF` is harmless on a 65C02, but some K2s have a 65816, where it comes out in the next 64 KB.
