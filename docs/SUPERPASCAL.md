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
| The compiler | 71 KB | 84 KB, its variables and stack included |
| Names and types | about 330 names of the program, and 16 KB for those of its units | 8 KB |
| A program with its data | | 40 KB |
| The run-time | 7.4, 7.4, 2.0 and 2.2 KB | 7.4, 8, 2 and 2.2 KB |

The compiler is in ten parts, nine of which take turns, so each new thing goes where there is room.

## The steps

Every step ends with something one can use, and with test programs. For Turbo Pascal 3 the real one says what is right. Free Pascal can do that for most of steps 3 to 5; for what only SuperPascal has, we write down by hand what should come out.

### 1. Edit, run, and back at the mistake: done

In Forge's Editor, F5 or CTRL R. See [EDITOR.md](../machines/f256k2/EDITOR.md).

### 2. All of Turbo Pascal 3, and the K2: done

Files, include files, `getmem`, `mem[]`, colours and windows, pictures, sprites, sound, joystick, and finished programs as `.pgz`: [K2.md](../machines/f256k2/K2.md). `inline`, overlays and what calls CP/M stay out.

### 3. The small comforts of SuperPascal: done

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
| `longint`, `cardinal` | whole numbers of four bytes: -2147483648 to 2147483647, and 0 to 4294967295. Also `for`, `inc`, `val`, `str`, `read`. Below |
| `shortint` | -128 to 127, in one byte |
| `Q8.8`, `Q12.12` | numbers with something behind the point, as games want them. Below |
| `smallint`; `longword`, `dword`; `single`, `double`, `extended` | other names for `integer`, `cardinal` and `real` |
| `%1010`, `$12345`, `100000` | binary numbers, and those that need four bytes |
| `inttostr`, `longtostr`, `strtoint`, `uppercase`, `trim` ... | in the unit `StrUtils` |
| `min`, `max`, `sign`, `floor`, `ceil`, `lerp` ... | in the unit `Math.Numbers` |
| `{$DEFINE A}`, `{$UNDEF A}`, `{$IFDEF A}`, `{$IFNDEF A}`, `{$ELSE}`, `{$ENDIF}`, `{$INCLUDE name}` | one text for several machines: `F256` and `F256K2` are defined here. What the program defines holds in its units too |

None of these words is reserved, so an older program may use `result` or `inc` for something of its own. As in Turbo Pascal 3, both sides of `and` and `or` are always worked out. After `{$B-}` it stops as soon as the answer is known, as newer Pascals do, so that `while (i <= n) and (a[i] <> x) do` never asks for `a[n + 1]`: [programs/shortcut.pas](../programs/shortcut.pas). That is shorter and quicker too. (In Turbo Pascal 3 itself `{$B-}` had to do with the keyboard; it is rare.)

**Which number for what.** [programs/numbers.pas](../programs/numbers.pas)

| | Bytes | From, to | Steps of | `+` | `*` | `/` or `div` |
| --- | --- | --- | --- | --- | --- | --- |
| `integer` | 2 | -32768 to 32767 | 1 | 15 | 60 | 180 |
| `longint` | 4 | about 2147 million | 1 | 280 | 400 to 800 | 400 to 4300 |
| `Q8.8` | 2 | -128 to 127.996 | 1/256 | 15 | 60 | 740 |
| `Q12.12` | 4 | -524288 to 524287 | 1/4096 | 280 | 1100 | up to 5900 |
| `real` | 6 | up to 1E38 | 11 digits | 560 | 1090 | 3760 |

The last three columns are cycles, without fetching the numbers; a K2 has 6.29 million in a second.

- Two `integer` give an `integer`, also when the result does not fit: `longint(i) * i` is right where `i * i` is not. As soon as one is a `longint`, the result is one. `/` always gives a `real`, unless one side has a fixed point.
- Two `Q8.8` give a `Q8.8`. A `Q8.8` with a whole number, or with a `Q12.12`, gives a `Q12.12`, so that `100 * x` fits. Only `x + 1`, `x > 0` and the like stay as quick as they look. A number such as `2.5` becomes what stands beside it, so `x * 2.0` is quicker than `x * 2`.
- What does not fit into a variable loses its upper part, as with `integer`; a constant that does not fit is a mistake.
- `round` and `trunc` lead back from a fixed point, and `integer(x)` does the same as `trunc`. Nothing does that by itself.
- `write(x)` shows as many digits as it needs, up to three for `Q8.8` and four for `Q12.12`; `write(x:8:2)` as usual.
- `Q12.12` has four bytes here, not three as in the specification, so it reaches further.
- Not possible: `case` with a `longint`, sets of them, and arrays with such an index.

**Values in a text.** `'{name} has {points:4} points'` puts them in, everywhere a text can stand; [programs/menu.pas](../programs/menu.pas) shows it.

- Between `{` and `}` stands whatever `write` could write, also with a width: `{x:8:2}`, `{a + b}`, `{length(s)}`. `write` and `writeln` write such a text piece by piece, so it may be longer than 255 letters there and takes no more time than the pieces would.
- `{{` is a `{`, and in such a text `}}` is a `}`. A `{` without a `}` behind it in the same text, and `{}`, stay as they are.
- No other text can stand within the value, for its `'` would end this one. So there is no `{if x > 0 then "OK" ...}` as in the specification.
- A constant (`const s = '...'`) cannot have values in it.
- **This changes Turbo Pascal 3.** An old program that writes `'{x}'` and means just these letters gets the mistake 214 or 41, or the value of `x`. It has to write `'{{x}}'`.

### 4. Units: done

`unit`, `interface`, `implementation`, `uses`, and at the end a part that runs before the program (`begin` or `initialization`). [programs/use_units.pas](../programs/use_units.pas) has three small ones of its own, and [units/](../units) are for everybody: `Crt`, `StrUtils`, `Math.Numbers`, `Utf8`, `Folders`, `Streams` and `Sha1`.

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

### 5. Objects: done

**Procedures as values.** `type act = procedure(x: integer);` or `function(a, b: integer): boolean`. A variable of such a type gets a procedure by its name, `a := jump` or `a := @jump`, and `a(5)` calls it. They can be parameters, in arrays and records, and constants: `const menu: array[1..3] of act = (new_game, scores, leave);`.

- The parameters and the result must be of the same types, else it is mistake 216.
- `a := nil` means none, and `if a = nil` asks. Calling it then stops the program with a sentence, as an index that is too large does.
- Only procedures of the program itself or of a unit, not one that lies in another (215), and no methods.
- `f := g` and `f(g)` hand over the function where one is wanted; everywhere else the name of a variable with a function in it calls that. `f()` always calls it. Empty brackets are allowed for all procedures.

**Methods in records.** Their headings stand behind the fields, and the bodies come later: `procedure player.hit(strength: integer);`.

- In the body the fields and the other methods are there by their names, behind its own variables and parameters. `Self` is the whole record, as a `var` parameter.
- `p.hit(2)`, `a[i].hit(2)`, `q^.hit(2)` and `with p do hit(2)` all work, also in units. A call costs as much as with one parameter more.
- The type needs a name. `record` with a variant part (`case`) cannot have methods.

**Classes.** [programs/classes.pas](../programs/classes.pas) shows most of it.

| | |
| --- | --- |
| `type dog = class(animal) ... end` | one ancestor or none. Fields and methods in any order |
| `d := dog.create('Rex')`, `d.free` | a new object, all zeros and empty, and its end. `free` does nothing with `nil`. Without a constructor of one's own, `create` takes no parameters |
| `virtual`, `override`, `abstract` | the object knows which method it has. One that is `abstract` stops the program with a sentence |
| `inherited`, `inherited name(x)` | the ancestor's method. Alone only for a method without parameters |
| `destructor destroy; override;` | what `free` does first |
| `x is dog`, `(x as dog).tricks`, `dog(x).tricks` | `as` looks whether it is right, the other does not |
| `property age: integer read f write g` | `f` and `g` are fields or methods |
| `dog = class;` | the rest follows in the same `type`, for classes that need each other |
| `private`, `public`, `protected` | read, but nobody looks whether it is kept |

- A variable of a class is an address, two bytes. `a := b` means the same object, not a copy. An object takes two bytes more than its fields, and a call of a `virtual` method about 130 cycles more than one of another.
- Nobody counts who still needs an object: `free` is the program's business, as `dispose` is.
- Classes have names and stand outside of procedures. They can be in units.
- Not there: methods of the class itself (`class function`), `interface` as a type, properties with an index.

**Functions that give back a record, an array or a set.** `function thrown(at, speed: vec): path;`. In the body `Result` is that variable: `Result.x := 3`, `Result[i] := at`. What comes back can be used at once: `thrown(a, b)[3].x`. Only files cannot be given back.

**Operators for one's own types.** [programs/vectors.pas](../programs/vectors.pas)

- `operator + (a, b: vec): vec;`. Possible are `+ - * / div mod and or xor shl shr = <> < > <= >=`, and `-` with one parameter. One side at least is a record or an array; the other one can be a number as well.
- `a += b` uses `+`. Without a `<>` of its own, `<>` is the opposite of `=`.
- The parameters are as with `const`: they are not copied and cannot be changed.
- They can be in units. When a unit has several for the same sign, the bodies come in the same order as the headings.
- Each place in the program where such a value comes back in the middle of something keeps room for it: a vector of four bytes takes four bytes there. `v := f(x);` needs none.

Not there: several procedures with one name that differ in their parameters.

### 6. Mistakes that are caught: done

[programs/caught.pas](../programs/caught.pas)

- `try ... except ... end` catches what goes wrong, also what the run-time says: a division by zero, an index that is too large, a file that is not there. `exitcode` is then its number. RUN/STOP cannot be caught.
- `raise x` takes an object of any class. `on e: toomuch do` catches those of that class and what descends from it; `else` catches the rest. The object goes away at the end of the `on`. `raise` alone throws it again.
- `try ... finally ... end` does the last part in any case. `exit`, `break` and `continue` cannot lead out of its first part (219); out of a `try ... except` they can.
- `except` and `finally` in one `try` are not there: put one `try` into another.
- A `try` where nothing goes wrong takes about 520 cycles, and one that catches about 1000 more. What nobody catches stops the program at its line, as ever.

### 6b. Down to the machine: done

For a kernel and for quick loops. [programs/assembler.pas](../programs/assembler.pas)

| | |
| --- | --- |
| `asm ... end` | the instructions of the 65C02, and some of the 65816's. One a line, or with `;` between. `@name:` is a place to jump to, `db` and `dw` are bytes and words |
| Names in it | global variables and procedures are addresses, also `sum + 1`, `<sum`, `>sum`. Constants are numbers. For a parameter or a variable of the procedure the name is its distance from `bp`: `ldy #n`, `lda (bp),y` |
| What it may change | A, X and Y. The run-time has the rest of the zero page |
| `procedure tick; interrupt;` | saves everything and ends with `rti`. It is not called but put into a vector: `pokew($FFFE, word(@tick))`, which needs a machine without the kernel. No `*`, `/`, `mod`, reals or files in it, and no code that lies in other blocks |
| `takeover(p)` | from now on the kernel is out of the way for good, and `p` is called when the program ends or fails. For programs that are the system themselves |
| `exitcode`, `erroraddr` | the number of the last mistake, and where it was |
| `assert(condition)` | if it does not hold, the program stops there: run-time error 227 |
| `{$BARE}` `{$CODE $2000,$9FFF}` `{$DATA ...}` `{$STACK ...}` | a program without the run-time, for a kernel: [pascalos/COMPILER.md](../pascalos/COMPILER.md). Only with `pascalc` or `machines/f256k2/tools/pack_self.py` |

- `Result<T, E>` with `case`: to come, as a record with a variant part

### 7. Far out

- Generic types and procedures, by reading their text again for each type
- Tuples, and several results of a function
- Slices, `a[2:5]`, as a copy
- Several things at a time: `parallel` and simple channels, taking turns at fixed places. Nothing truly runs at the same time on a K2

## Texts of any length

`ansistring` is a text of up to 65,527 letters ([programs/texts.pas](../programs/texts.pas)). It lies in the large heap: 1.5 MB on a K2 with the core Core2x, 64 KB on the K2 of today. The same program runs on both.

| | |
| --- | --- |
| `+`, `+=`, `=` `<` and so on, `:=` | also with `string`, `char` and texts in quotes on the other side. A `string` that gets a longer one takes what fits |
| `s[i]`, `s[i] := 'x'` | from 1. A place that is not there is run-time error 90 (index), as with an array |
| `length` `copy` `pos` `delete` `insert` `concat` `str` `val` `upcase(s[1])` | as with `string` |
| `setlength(s, n)` | makes it shorter or longer. New letters are whatever was there. Also for `string` |
| `write` `writeln` `read` `readln` | also from and to files. With a width (`s:20`) and in `'{s}'` only the first 255 letters count |
| `bigavail` | how many bytes of the large heap are free, a `longint` |
| Parameters, results of functions, fields of records and classes, arrays | a record or an array with such a text in it cannot be what a function gives back; give it a `var` parameter |

One thing is not as the specification has it: nobody has to give the memory back. A procedure does that at its end for its own texts, an object when it goes, `dispose` for what a pointer leads to, and also when `raise` ends a procedure early. Two variables with the same text share one piece, until one of them changes it; so assigning a long text costs no more than a short one.

Not possible: in the part of a record behind `case`, in a file of records, as a constant with a type, and in an `interrupt` procedure. Whoever uses `fillchar` or `move` on a record with such texts, or `freemem` instead of `dispose`, loses their memory until the program ends. When no room is left, the program stops with 98 (in decimal 152, which `try` can catch).

`s := s + 'x'` copies the text each time. `s += 'x'` does too, for now.

On the K2 of today the heap takes blocks 16 to 23 or 24 to 31, when the program first needs it. A program with a picture, sprites and an open file may leave neither free, and then it stops with 98.

### `unicodestring`

The same with two bytes a letter, so there is room for all alphabets ([programs/unicode.pas](../programs/unicode.pas)). Up to 32,755 letters.

| | |
| --- | --- |
| `+`, `=` `<` and so on, `:=` | with `ansistring`, `string`, `char` and texts in quotes too. The result of `+` is a `unicodestring` when one side is |
| `u[i]`, `u[i] := 'x'` | from 1, a `widechar` |
| `widechar(8364)`, `ord(w)`, `w := 'a'` | the number of a letter in Unicode |
| `length` `copy` `pos` `delete` `insert` `concat` `str` `val` `setlength`, `for w in u` | as with `ansistring`. New letters of `setlength` have the number 0 |
| `write`, `s := u` | in Forge's letters: ASCII and the Bulgarian alphabet. Any other becomes `?` |
| `utf8encode(u)`, `utf8decode(a)` | in the unit `Utf8`: to and from what a Mac, Windows or Linux writes into a text file |

`read` and `readln` do not take one: read an `ansistring`. A letter above 65,535, an emoji for example, takes two places, as in Free Pascal and Delphi. `<` goes by the numbers, up to 32,767 for a single `widechar`.

## Arrays that can grow

`array of integer` without a size, in the large heap too. [programs/growing.pas](../programs/growing.pas)

| | |
| --- | --- |
| `var a: array of integer;` | empty at first. The first one is `a[0]` |
| `setlength(a, n)` | makes it longer or shorter. New ones are 0, or empty. `setlength(a, 0)` gives the memory back |
| `length(a)`, `high(a)`, `low(a)` | |
| `b := a` | both are the same array, as in Free Pascal: `b[0] := 1` changes `a[0]` too. `setlength` makes the two separate |
| `copy(a)`, `copy(a, from, count)` | an array of its own |
| `for x in a`, `for var x in a` | also over what a function gives back, and over the letters of an `ansistring` |
| `push(a, x)` | one more at the end |
| `x := pop(a)` | takes the last one out. Mistake 90 when there is none |
| `insert(x, a, n)` | `x` becomes `a[n]`, and what was there moves up. `x` may also be an array of the same type: then all of it goes in |
| `delete(a, n, count)` | takes some out |
| `a + b`, `a += b`, `concat(a, b, c)` | one behind the other, a new array |
| `array of array of integer`, `g[i, j]` | each row has its own length |
| What may be in one | anything but files: records, texts, sets, classes, further arrays. A record may also have an array of its own kind in it |
| As a parameter or a result | with a name for the type: `type numbers = array of integer`. `a: array of integer` in a heading takes both kinds: one that can grow is copied into the program's 40 KB for the call, and with `var` back after it. So it has to fit there. With texts in it, `var` needs a name for the type |

An array has at most 32,767 things and 65,519 bytes. A place that is not there stops the program with 90 (index), always, whatever `{$R-}` says.

It is much slower than an array with a size, because every access goes through the large heap. In cycles, with the core Core2x and with today's (Core2x also has twice as many in a second):

| | Array that can grow | With a size |
| --- | --- | --- |
| `j := a[3]` | 1,040, 1,530 | 16 |
| `a[3] := j` | 2,060, 2,780 | 16 |
| `inc(a[3])` | 3,350, 4,570 | 8 |
| `push(a, i)`, `i := pop(a)`, with 50 in it | 5,900 and 5,000, 8,000 and 6,900 | |
| `insert(i, a, 0)`, `delete(a, 0, 1)`, with 50 in it | 45,000 and 13,000, 62,000 and 18,000 | |

So what a game asks for in every picture belongs in an array with a size.

Not possible with a thing in such an array (mistake 230): `@a[i]`, `fillchar`, `move`, and calling a method of a record that lies in it. Put it in a variable first. Classes are pointers, so `a[i].method` works for them.

A `for ... in` keeps the array or text that it went through until the procedure ends.

## In another form

- **Values in `{ }`.** `{10, 20}` is a remark in Pascal, and `{X: 10}` too. A compiler that has to guess will sometimes swallow code. Turbo Pascal has a form for it: `(10, 20)` and `(X: 10; Y: 20)`. We take that one. For the same reason `struct { integer X; }` stays `record X: integer end`.
- **Tile maps** as `ROW('####....')`: that is an array of strings with a constant value. It needs no language of its own.
- **`OSPointer`** and the two modes belong to PascalOS. Until that exists, checked arrays do the same for a child's program.

## Later, with 2 MB

What does not fit in 512 KB needs the core Core2x, with which a program can reach all of the K2's 2 MB. In the emulator that works, also with today's kernel, so it is made there first. `ansistring`, `unicodestring` and arrays that can grow are done. Then interfaces that count who uses them, lists with values of different types, channels that keep messages, regular expressions in the language, and optimising over the whole program. [TODO.md](TODO.md) has the list, with the reasons and the limits that can go up then.

## Compiling itself

Done: the compiler is there in its own Pascal, in [self/](../self), and makes exactly itself from its own text. How, and what is still to come: [SELFHOST.md](SELFHOST.md).

## And the Rust compiler

It has about 30,000 lines of Rust, and none of it can run on a K2, so nothing here uses it. What is worth keeping is the rest of that repository: the specification, the book, and the libraries in Pascal.
