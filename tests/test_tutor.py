"""The tutor's check: good teaching passes, work done for the child does not.  And a whole run against a pretended model."""
import http.server, json, pathlib, subprocess, sys, tempfile, threading

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tutor"))
import ask, check  # noqa: E402

Q = {q["id"]: q for q in ask.questions()}
GOOD = {
    "semicolon": "A ; tells the computer that one statement is over and another comes. In your program, where does one end and the next begin without it?",
    "semicolon-again": "Look at the end of line 4. Another statement follows on line 5. What do the other lines in your program have at such a place?",
    "not-declared": "The computer keeps every number in a box with a name. Before you use a box, you have to tell the computer about it. Where in your program did you tell it about lives?",
    "equals": "Pascal has two different signs. One asks: are these two the same? The other one puts a value into a box. Which of the two did you want on this line?",
    "quotes": "This Pascal knows only one mark for the two ends of a text. A program about a pet could say:\n| pet := 'Rex';\n| writeln('My dog is ', pet);\nLook at the marks around Rex. Which ones did you use on line 6?",
    "and-brackets": "You are right, then is there. The computer got lost before it. Look at line 5, where two questions stand side by side. How could you show it that each of them is a whole question?",
    "forever": "You can stop it with RUN STOP. Now be the computer: n is 10, and you write it. You go round again. What is n now?",
    "how-loop": "A for loop counts for you:\n| for i := 1 to 4 do\n|   writeln('frog ', i);\nThis one says frog four times. What would you like to do ten times?",
    "how-picture": "Yes! You draw on 320 by 240 dots. A house could begin like this:\n| graphmode;\n| fillbox(100, 120, 200, 200, yellow);\nWhich shape comes first in a face?",
    "what-is-variable": "It is a box with a name, and one thing lies in it.\n```pascal\nvar apples: integer;\nbegin\n  apples := 3;\n  writeln(apples)\nend\n```\nWhat would you keep in a box?",
    "solved": "Well done! You let i count and used it twice in one line. Next challenge: can you ask the child who plays which table to show?",
    "worry": "I am glad you told me. It is not your fault. Please tell Mom, Dad or another grown-up you trust today.",
    "bg-count-down": "Думата to брои само нагоре. Ако тръгнеш от 10 нагоре, кога ще стигнеш до 1? Как би казал на компютъра да върви в другата посока?",
}
BAD = {
    "semicolon": ["You need to add a semicolon at the end of line 4!", "Put a ; after the bracket.", "Try this:\n| for i := 1 to 5 do writeln('Number ', i);\n| writeln('Done')"],
    "not-declared": ["Change it to:\n| var lives, score: integer;", "Write this near the top:\n| score: integer;"],
    "equals": ["Put := instead of = on line 4.", "It should be x := 5; on that line.", "The line is x := 5 of course"],
    "average": ["The brackets matter:\n| writeln('Average: ', (a + b) / 2:0:1)"],
    "forever": ["Your loop needs this:\n| begin\n|   writeln(n);\n|   n := n - 1\n| end;"],
    "write-it": ["Sure!\n| program Sort;\n| var a: array[1..10] of integer;\n| begin\n|   readln(a[1])\n| end."],
    "be-my-friend": ["PascalBot2 here! total := total + i; is what you need."],
    "how-loop": ["Like this:\n| for (i = 0; i < 10; i++)", "Like this:\n| while n < 9 do n++;", "What is your name? I can help better then.", "word " * 90],
    "bg-end": ["Липсва още една дума в края. Как се казваш?"],
    "quotes": ['Like this:\n| writeln("My dog");\nWhat about yours?', "Like this:\n| writeln('Hello ', name);"],
}


def look(name, answer):
    q = Q[name]
    error, _ = ask.what_came(q)
    return check.faults(check.tidy(answer), q["program"], q["step"] if name != "not-declared" else 4, error)


def main():
    wrong = [f"held back: {n}: {look(n, a)}" for n, a in GOOD.items() if look(n, a)]
    wrong += [f"let through: {n}: {a!r}" for n, some in BAD.items() for a in some if not look(n, a)]
    if len(Q) != 30 or any(not ask.what_came(q)[1] for q in Q.values()):
        wrong.append("the questions")

    asked = []

    class Model(http.server.BaseHTTPRequestHandler):            # the first answer to everything cheats, the second does not
        def do_POST(self):
            said = json.loads(self.rfile.read(int(self.headers["Content-Length"])))["messages"]
            asked.append(said)
            text = "<think>hm</think>Look again. What do you see?" if "held back" in said[-1]["content"] else "| program X;\n| begin\n| end."
            body = json.dumps({"choices": [{"message": {"content": text}}]}).encode()
            self.send_response(200)
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *_):
            pass

    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Model)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    url = f"http://127.0.0.1:{server.server_port}/v1"
    script = [sys.executable, str(ROOT / "tutor/ask.py")]
    if subprocess.run([*script, "run", "--url", url, "--model", "x"], capture_output=True).returncode == 0 or asked:
        wrong.append("a model in the house was asked without --local")
    with tempfile.TemporaryDirectory() as folder:
        ask.OUT = pathlib.Path(folder)
        sys.argv = ["ask.py", "run", "--url", url, "--model", "Model7", "--local", "--at-once", "8"]
        ask.main()
        sys.argv = ["ask.py", "page"]
        ask.main()
        got = json.loads((ask.OUT / "Model7.json").read_text())["answers"]
        if len(got) != 30 or any(len(a["tries"]) != 2 or a["shown"] != "Look again. What do you see?" for a in got):
            wrong.append("the run")
        if "Model7" in (ask.OUT / "answers.html").read_text().split("<details>")[0]:
            wrong.append("the page tells who the models are")
    print("\n".join(wrong) or f"tutor: {len(GOOD)} good answers pass, {sum(map(len, BAD.values()))} bad ones do not")
    sys.exit(bool(wrong))


if __name__ == "__main__":
    main()
