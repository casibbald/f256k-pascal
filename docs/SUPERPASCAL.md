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
| The compiler | 29.4 KB | 32 KB, its variables and stack included |
| Names and types | about 200 names | 8 KB |
| A program with its data | | 38 KB |
| The run-time | 9 KB | 9.4 KB |

**The compiler is nearly full, so making room comes first.** A program never uses the upper half of the Editor's clipboard (32 KB) either. The compiler is to be cut into two parts that take turns, declarations and statements, as Deluxe Paint for the K2 does with its five. That gives it room to grow to about 60 KB, and the names a second block.

## The steps

Every step ends with something one can use, and with test programs. For Turbo Pascal 3 the real one says what is right. Free Pascal can do that for most of steps 3 to 5; for what only SuperPascal has, we write down by hand what should come out.

### 1. Edit, run, and back at the mistake: done

In Forge's Editor, F5 or CTRL R. See [EDITOR.md](EDITOR.md).

### 2. All of Turbo Pascal 3

- Files: `text`, `file of`, `assign`, `reset`, `rewrite`, `append`, `eof`, `close`, with `{$I-}` and `ioresult`
- Include files: `{$I name}`
- `getmem`, `freemem`, `addr`, `ptr`, `mem[]`, `absolute` with a number
- Colours and windows: `textcolor`, `window` and what belongs to them
- The K2's own: pictures and lines, sprites (those that Deluxe Paint saves), sound, joystick, `keypressed` for games
- Compiling to a `.pgz`, so that a finished program starts from Forge like any other

### 3. The small comforts of SuperPascal

| | |
| --- | --- |
| `//` remarks, `Result`, `exit(value)`, `break`, `continue`, `+=` and the like | nearly free |
| `const` parameters, `array of integer` as a parameter, `high`, `low`, `length` | small |
| `word`, `shortint`, `longint`, `cardinal` | `longint` needs routines of four bytes in the run-time |
| Fixed point numbers, `Q8.8` and `Q12.12` | small, and what games want: far quicker than reals |
| `var x: integer = 5;`, and `var` inside `begin ... end` | small |
| `var x := 5;` (the type is found) | small: the value is read first anyway |
| `for name in list do`, `x in [1, 2, 3]` for arrays and strings | small |
| `peek`, `poke`, `peekw`, `pokew` | small |
| `inttostr`, `strtoint`, `uppercase`, `trim`, `min`, `max`, `sign` and so on | some kilobytes of run-time: as a unit |
| `{$IFDEF}` | small |
| Texts with values in them | becomes a list of pieces, as `write` has already |

### 4. Units

`unit`, `interface`, `implementation`, `uses`. A unit is compiled once and kept on the card with its headings, so using it costs no compiling. Names with dots, `math.vector`, are folders on the card. Here the libraries of SuperPascal come in: its `lib` has about 14,000 lines of Pascal, among them vectors, collisions, sorting and paths. How much of that compiles as it is, has to be tried.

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

## And the Rust compiler

It has about 30,000 lines of Rust, and none of it can run on a K2, so nothing here uses it. What is worth keeping is the rest of that repository: the specification, the book, and the libraries in Pascal.
