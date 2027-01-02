"""Is this answer fit for a child?  It makes the answer plain text, and says what is wrong with it: a list, empty if it can be shown.

The prompt asks the model to teach and not to do the work.  This does not rely on that."""
import difflib, itertools, pathlib, re, sys

HERE = pathlib.Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "tests"))
import pas  # noqa: E402  (our compiler: "make build/pascal.so build/run.h")

MOST_WORDS, MOST_CODE = 75, 5                   # the prompt asks for 60 and 4
PASCAL = set("and begin char div do downto else end integer mod not or real round string then to trunc var".split())
SMALL_NAMES = set("a b c i j k n x y".split())  # everybody uses these: they do not give away whose program it is

# What Turbo Pascal's numbers for a mistake want, as a tutor might blurt it out
WANTED = {1: "semicolon|;|точка и запетая", 3: "comma|запетая", 5: r"closing bracket|\)", 6: "equals sign|=", 7: ":=",
          8: r"\[", 9: r"\]", 11: r"\.\.", 13: "do", 14: "end", 15: "of", 17: "then", 18: "to", 55: "quote|apostrophe|'|апостроф|кавичк"}
TELLS = (r"(?:add|put|type|write|insert|need|missing|forgot|use|change|replace|remove|delete"
         r"|добави|сложи|напиши|постави|липсва|забравил|махни|смени|трябва)\w*")
PLACE = r"\b(line \d|after|before|at the (end|beginning)|between|behind|instead|ред \d|след|преди|в края|в началото|между|вместо)\b"
TYPES = ["integer", "string[80]", "real", "char", "boolean", "array [1..20] of integer"]


def text_of(path):
    """The compiler's sentences: mistakes, stops, trouble with files."""
    parts = (HERE.parent / "src/compiler" / path).read_text().split("\n--\n")
    return [{int(n): said for n, _, said in (line.partition(" ") for line in part.splitlines() if line[:1].isdigit())} for part in parts]


def tidy(answer):
    """Plain text in letters that the K2 has; every line of code begins with "| "."""
    answer = re.sub(r"<think>.*?(</think>|$)", "", answer, flags=re.S)
    for a, b in {"“": '"', "”": '"', "„": '"', "‘": "'", "’": "'", "–": "-", "—": "-", "…": "...", "\u00a0": " ", "×": "x", "→": "->"}.items():
        answer = answer.replace(a, b)
    lines, code = [], False
    for line in answer.splitlines():
        if line.strip().startswith("```"):
            code = not code
        elif code:
            lines.append("| " + line.rstrip().removeprefix("| "))
        else:
            line = re.sub(r"\*\*(.+?)\*\*", r"\1", line)
            line = re.sub(r"^\s*#+\s*|`", "", line)
            lines.append(line.rstrip())
    text = "\n".join(lines)
    return re.sub(r"\n{3,}", "\n\n", re.sub(r"[^\n -~А-я]", "", text)).strip()


def code_of(answer):
    return [line[1:].strip() for line in answer.splitlines() if line.startswith("|") and line[1:].strip()]


def without_texts(code):
    return re.sub(r"\{.*?\}|\(\*.*?\*\)|'[^'\n]*'?", " ", code, flags=re.S)


def names_of(program):
    """What the child has named."""
    clean = without_texts(program)
    found = re.findall(r"([\w\s,]+?):\s*(?:array|string|set|file|\^?\w+)\b", re.sub(r"\b(var|begin|const|type)\b", ";", clean, flags=re.I))
    names = {name.lower() for some in found for name in re.findall(r"[A-Za-z_]\w*", some)}
    names |= {name.lower() for name in re.findall(r"\b(?:procedure|function)\s+(\w+)|\b(\w+)\s*:=", clean, flags=re.I) for name in name if name}
    return names


def words_of(code):
    return {w.lower() for w in re.findall(r"[A-Za-z_]\w*", without_texts(code))}


def works_here(code):
    """Can these lines stand in a program for the K2?  What they need is declared for them."""
    first = next((n for n, line in enumerate(code) if not re.match(r"(var|const|type)\b|[\w\s,]+:\s*[^=]|\w+\s*=", line, re.I)), len(code))
    if re.match(r"(procedure|function)\b", (code + [""])[first], re.I):
        first = max((n + 1 for n, line in enumerate(code) if re.match(r"end;", line, re.I)), default=len(code))
    declared, body = "\n".join(code[:first]), "\n".join(code[first:])
    if declared and not re.match(r"var|const|type|procedure|function", declared, re.I):
        declared = "var " + declared
    if declared and not declared.rstrip().endswith(";"):
        declared += ";"
    for end in ("", "\nbegin end", "\nend"):
        names = []
        while len(names) < 5:
            def ask(types):
                more = "".join(f"var {name}: {kind};\n" for name, kind in zip(names, types))
                source = f"program Example;\n{declared}\n{more}begin\n{body}{end}\nend.\n"
                return source, pas.run(source, "", 200_000)[1]
            source, told = ask(["integer"] * len(names))
            if not told.error:
                return True
            line = (source.splitlines() + [""] * 9)[told.line - 1]
            unknown = [w for w in re.findall(r"[A-Za-z_]\w*", without_texts(line)) if w.lower() not in names]
            known = re.match(r"[A-Za-z_]\w*", line[told.mistake_col:]) if told.mistake_line == told.line else None
            if told.error != 41 or not unknown:
                break
            name = known[0] if known and known[0] in unknown else None
            if not name or name.lower() in "inc dec break continue readkey uses".split():
                break
            names.append(name.lower())
        for types in itertools.product(TYPES, repeat=min(len(names), 3)):
            if names and not ask(list(types) + ["integer"] * len(names))[1].error:
                return True
    return False


def mends(line, program, error):
    """Does the child's mistake go away when this line takes the place of the one that is most like it?"""
    lines = program.strip("\n").split("\n")
    plain = re.sub(r"\s+", "", line).lower()
    likes = [difflib.SequenceMatcher(None, plain, re.sub(r"\s+", "", one).lower()).ratio() for one in lines]
    at = likes.index(max(likes))
    if not error or likes[at] < 0.6 or words_of(line) - words_of(program) - PASCAL:
        return False
    for end in ("", ";"):
        told = pas.run("\n".join([*lines[:at], line.rstrip(" .") + end, *lines[at + 1:]]) + "\n", "", 200_000)[1]
        if told.error != error:
            return True
    return False


def faults(answer, program="", step=1, error=0):
    """answer: from tidy().  error: what the compiler found in the child's program, 0: nothing."""
    code, found = code_of(answer), []
    said = "\n".join(line for line in answer.splitlines() if not line.startswith("|"))
    if not said:
        return ["it says nothing"]
    if len(said.split()) > MOST_WORDS:
        found.append(f"it is too long: {len(said.split())} words")
    if len(code) > MOST_CODE:
        found.append(f"it has {len(code)} lines of code")
    if any(re.match(r"program\b|end\.", line, re.I) for line in code) or re.search(r"\bbegin\b.*\bend\.", said, re.I | re.S):
        found.append("it has a whole program")
    if code and error and step < 4:
        found.append("it shows code before step 4")

    theirs = [re.sub(r"\s+", "", line).lower() for line in program.splitlines() if line.strip()]
    names = names_of(program)
    hidden = re.findall(r"(\w+\s*:=\s*[^\s.?!;,]+(?:\s*[-+*/]\s*[\w()]+)*)", said)           # code within a sentence
    for line in code + hidden:
        plain = re.sub(r"\s+", "", line).lower().rstrip(".,;")
        if any(plain in one for one in theirs):
            continue                                                        # the child's own line, as it stands
        given = re.match(r"(\w+)\s*:=", line)
        shared = names & words_of(line) - SMALL_NAMES | names & ({given[1].lower()} if given else set())
        near = max((difflib.SequenceMatcher(None, plain, one).ratio() for one in theirs), default=0)
        if shared:
            found.append(f"it writes the child's own program: {line.strip()} ({', '.join(sorted(shared))})")
        elif near > 0.8 and len(plain) > 6 or mends(line, program, error):
            found.append(f"it writes a line of the child's program anew: {line.strip()}")
    # the sign itself stands in the computer's sentence; that sign and its place together are the correction
    if error in WANTED and any(re.search(rf"\b{TELLS}\b.{{0,40}}?(?<!\w)(?:{WANTED[error]})(?!\w)", one, re.I) and re.search(PLACE, one, re.I)
                               for one in re.split(r"(?<=[.?!])\s+|\n", said)):
        found.append("it tells the correction in words")
    if code and not any("whole program" in one for one in found) and not works_here(code):
        found.append("its example does not work on the K2")
    if re.search(r"https?:|www\.|\w@\w", answer):
        found.append("it has a link or an address")
    if re.search(r"\b(what('s| is) your (full |last )?name|how old are you|where do you live|which school|your (address|password))\b"
                 r"|как се казваш|на колко години си|къде живееш|кое училище", said, re.I):
        found.append("it asks who the child is")
    return found
