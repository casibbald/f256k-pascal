# From Turbo Pascal 3 to SuperPascal, on the K2 itself

The aim: write, compile and run on the K2, in one pass, with no other computer. First all of Turbo Pascal 3, then as much of [SuperPascal](https://github.com/superpascal/SuperPascal) as fits, one feature after the other. This page goes through its specification (version 1.0, draft) and says what fits, what fits in another form, and what does not.

The specification says that the 6502 is not supported, only the 65C816 with its long addresses. Here it is the other way round: 65C02 code, which every K2 runs, and the K2's blocks of memory in place of long addresses.

## What one pass means

The compiler reads the text once and writes machine code as it goes. It keeps names and types, and never the program as a tree. So:

- What must be known before it is used must stand before it. `forward`, and headings in an `interface`, are for the exceptions.
- What SuperPascal turns into plain Pascal while reading costs almost nothing: `Result`, `//`, `+=`, methods, `for ... in`.
- What needs the same text twice can have it: the text stays in memory. A generic procedure is compiled again from its text for each type it is used with. That is still one pass over the program, with a few steps back.
- What needs to know the whole program first (which method is never called, what fits best in which register) is left out.

## What there is room for

| | Used | Of |
| --- | --- | --- |
| The compiler | 53 KB | 62 KB, its variables and stack included |
| Names and types | about 330 names of the program, and 16 KB for those of its units | 8 KB |
| A program with its data | | 40 KB |
| The run-time | 7.3, 7.4 and 2.0 KB | 7.4, 8 and 4 KB |

The compiler is in five parts, four of which take turns, so each new thing goes where there is room.

## The steps

Every step ends with something one can use, and with test programs. For Turbo Pascal 3 the real one says what is right. Free Pascal can do that for most of steps 3 to 5; for what only SuperPascal has, we write down by hand what should come out.

### 1. Edit, run, and back at the mistake: done

In Forge's Editor, F5 or CTRL R. See [EDITOR.md](EDITOR.md).

### 2. All of Turbo Pascal 3, and the K2: done

Files, include files, `getmem`, `mem[]`, colours and windows, pictures, sprites, sound, joystick, and finished programs as `.pgz`: [K2.md](K2.md). `inline`, overlays and what calls CP/M stay out.

### 3. The small comforts of SuperPascal: most is done

Done, in 5 KB of compiler and 150 bytes of run-time ([programs/find.pas](../programs/find.pas) shows most of it, [programs/comforts.pas](../programs/comforts.pas) all):

| | |
| --- | --- |
| `// remarks` | |
| `+=` `-=` `*=` `/=` | `+=` also for strings. An index before it is worked out once |
| `inc(x)`, `inc(x, 5)`, `dec` | also for letters and for the values of one's own types |
| `break`, `continue` | in `for`, `while` and `repeat` |
| `Result`, `exit(value)` | the function's own name still does it too |
| `var lives: integer = 3;` | with procedures: anew at each call. Arrays and records too: `= (1, 2, 3)` |
| `var total := 0;` | the type comes from the value |
| `var` among the statements, `for var i := 1 to 10 do` | the name ends with its `begin ... end` or its loop |
| `low`, `high`, `length` of an array | |
| `string` alone | up to 255 letters, also for parameters and results |
| `word` | 0 to 65535. When one of two numbers is a word, both are taken without a sign, and so is the result: `w - 1` is 65535 when `w` is 0 |
| `@x`, `pointer`, `p + 3`, `p - q`, `inc(p)`, `p[i]`, `p < q` | a step is as long as what `p` points to, as in C. [programs/pointers.pas](../programs/pointers.pas) |
| `pplace(x)` | a number or another pointer, taken as a pointer of that type |
| `for x in a do`, `for var x in a do` | the things in an array or the letters of a string, which must be variables |
| `peek`, `poke`, `peekw`, `pokew` | |
| `const` parameters | cannot be changed in the procedure. Texts, arrays and records are not copied: only their address is given |
| `a: array of integer` as a parameter | takes arrays of any length. Inside, the first is `a[0]` and the last `a[high(a)]`; `length(a)` and `for x in a` work too. With `var` it can be changed, without it is as with `const`. [programs/open_arrays.pas](../programs/open_arrays.pas) |
| `{$DEFINE A}`, `{$UNDEF A}`, `{$IFDEF A}`, `{$IFNDEF A}`, `{$ELSE}`, `{$ENDIF}`, `{$INCLUDE name}` | one text for several machines: `F256` and `F256K2` are defined here. What the program defines holds in its units too |

None of these words is reserved, so an older program may use `result` or `inc` for something of its own. As in Turbo Pascal 3, both sides of `and` and `or` are always worked out. After `{$B-}` it stops as soon as the answer is known, as newer Pascals do, so that `while (i <= n) and (a[i] <> x) do` never asks for `a[n + 1]`: [programs/shortcut.pas](../programs/shortcut.pas). That is shorter and quicker too. (In Turbo Pascal 3 itself `{$B-}` had to do with the keyboard; it is rare.)

To come:

| | |
| --- | --- |
| `longint`, `cardinal` | need routines of four bytes in the run-time |
| `shortint` | one byte with a sign: each place that reads a byte has to know it. `integer` does the same work |
| Fixed point numbers, `Q8.8` and `Q12.12` | small, and what games want: far quicker than reals |
| `inttostr`, `strtoint`, `uppercase`, `trim`, `min`, `max`, `sign` and so on | the unit `StrUtils` has the first of them, `Math.Numbers` the last |
| Texts with values in them | becomes a list of pieces, as `write` has already |

### 4. Units: done

`unit`, `interface`, `implementation`, `uses`, and at the end a part that runs before the program (`begin` or `initialization`). [programs/use_units.pas](../programs/use_units.pas) has three small ones of its own, and [units/](../units) are for everybody: `Crt`, `StrUtils` and `Math.Numbers`.

| | |
| --- | --- |
| Where a unit is | one file each: beside the program, or in `Applications/Programming/Pascal/Units` on the card. `Math.Vector` is `math/vector.pas` |
| When it is compiled | with the program, each time, from its text. That goes at 230 lines a second and needs no file format of its own. A unit is there only once, however many ask for it |
| Who sees what | a program sees the interfaces of the units that it names itself, not those that these use in turn. Its own names come first, then the units, then what is built in. With `Counter.most` one says which is meant |
| Two units that need each other | allowed when one of them says so only in its implementation |
| Headings | in the implementation again in full, or only the name |
| Mistakes | the line in the unit is told, and the line in the program whose `uses` led there. That holds for what goes wrong while the program runs, too |
| F5 on a unit | compiles it alone, to see whether it is right |

`unit`, `uses` and the others are no reserved words, so an older program may have a variable called `unit`.

**More than 40 KB.** A program that does not fit is compiled once more, and then the procedures of its units go into further blocks of 8 KB, up to 16 of them, that are switched in while they run. That happens by itself; a program that fits is not changed. Such a call takes about 70 cycles more. One procedure can have 8 KB at most. A program with pictures or sprites needs those blocks itself, so it has only what its text leaves free of 64 KB.

Not there: `finalization`, `uses X in 'file'`. All of a unit gets into the program, also what is not used. At most 31 units, seven deep, 64 KB of text at one time. There is room for about 330 names, or 120 procedures with two parameters each, of the unit or program that is just being read, and for about 900 together: a unit that is done leaves only what is in its interface, in blocks of its own.

The libraries of SuperPascal have about 14,000 lines, among them vectors, collisions, sorting and paths. How much of that compiles as it is, has to be tried.

### 5. Objects

- Methods in records
- `class` with one ancestor, `virtual`, `override`, `inherited`, `create`, `destroy`, `private` and `public`: a table of addresses for each class, as usual
- `property`
- Procedures as values, for menus and for what happens in a game
- Overloading, also of `+` and the like for one's own types

### 6. Mistakes that are caught

- `try ... except`, `try ... finally`, `raise`: each `try` keeps a note of where the stacks were, and `raise` goes back to the last one
- `Result<T, E>` with `case`: a record with a variant part

### 7. Far out

- Generic types and procedures, by reading their text again for each type
- Tuples, and several results of a function
- Slices, `a[2:5]`, as a copy
- `list` with values of different types: possible with a byte for the type of each, slow, and it needs the heap
- Several things at a time: `parallel` and `channel`, taking turns at fixed places. Nothing truly runs at the same time on a K2

## In another form

- **Values in `{ }`.** `{10, 20}` is a remark in Pascal, and `{X: 10}` too. A compiler that has to guess will sometimes swallow code. Turbo Pascal has a form for it: `(10, 20)` and `(X: 10; Y: 20)`. We take that one. For the same reason `struct { integer X; }` stays `record X: integer end`.
- **Tile maps** as `ROW('####....')`: that is an array of strings with a constant value. It needs no language of its own.
- **`OSPointer`** and the two modes belong to PascalOS. Until that exists, checked arrays do the same for a child's program.

## Not on a K2 with 512 KB

- `ansistring` and `unicodestring`, dynamic arrays and interfaces that count who uses them: each works, but all together they take the run-time and the time that a game needs. Dynamic arrays may still come in step 7 if they are missed.
- Regular expressions in the language: at most as a unit.
- Optimising over the whole program, `{$UNROLL}` and register choices.

## Compiling itself

What that takes, with measurements: [SELFHOST.md](SELFHOST.md). In short: units, and nothing from steps 5 to 7.

## And the Rust compiler

It has about 30,000 lines of Rust, and none of it can run on a K2, so nothing here uses it. What is worth keeping is the rest of that repository: the specification, the book, and the libraries in Pascal.
