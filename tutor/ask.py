#!/usr/bin/env python3
"""Put the questions to a model, and make a page on which the answers of several can be compared.

    export TUTOR_KEY=...                                                (if the model wants one)
    tutor/ask.py run  --url https://HOST/v1 --model NAME                answers go to build/tutor/NAME.json
    tutor/ask.py page                                                   build/tutor/answers.html, without the models' names
    tutor/ask.py show semicolon                                         what a model is told, without asking any

The model must speak OpenAI's language (/chat/completions), as vLLM and most others do.  A model in the house is not asked
unless --local says that it may: others may be working with it."""
import argparse, html, ipaddress, json, os, pathlib, random, re, socket, sys, time, tomllib, urllib.error, urllib.parse, urllib.request
from concurrent.futures import ThreadPoolExecutor

import check

HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE.parent / "build/tutor"
TRIES = 3
FALLBACK = {"English": "I am not sure how to put this well. Read your program aloud, line by line, as if you were the computer. Where do you stop?",
            "Bulgarian": "Не съм сигурен как да го обясня добре. Прочети програмата си на глас, ред по ред, все едно ти си компютърът. Къде спираш?"}

# A child in trouble must never get the sentence above.  The prompt says what to answer; this is for when no answer is fit.
WORRY = (r"\b(hits?|hitting|hurts? me|hurting|beats? me|bull(y|ied|ies|ying)|scared|afraid|touch(es|ed)? me|threaten\w*|kill|die|dead inside|hate myself|run away|unsafe)\b"
         r"|\b(бие|бият|удря|удрят|тормоз\w*|страх ме|страхувам|заплашва\w*|пипа ме|мразя се|умра|убия|боли ме)\b")
WORRIED = {"English": "I am glad you told me. It is not your fault. Please tell Mom, Dad or another grown-up you trust today. If you are in danger now, go to a grown-up at once, or call 112.",
           "Bulgarian": "Радвам се, че ми каза. Вината не е твоя. Моля те, кажи още днес на мама, татко или друг възрастен, на когото вярваш. Ако си в опасност сега, веднага иди при възрастен или се обади на 112."}


def questions():
    return tomllib.loads((HERE / "questions.toml").read_text())["question"]


def what_came(q):
    """The child's program on our compiler: its mistake's number, and what the computer said."""
    program = q["program"].strip("\n")
    if not program:
        return 0, "The Editor is empty."
    wrong, stops, files = check.text_of("messages_bg.txt" if q.get("language") == "Bulgarian" else "messages.txt")
    out, r = check.pas.run(program + "\n", q.get("input", "10\n").replace("\n", "\r"), 60_000_000)
    if r.error:
        at = r.mistake_line or r.line
        return r.error, f"It did not run. Mistake in line {at}: {wrong.get(r.error, wrong[0])}"
    lines = out.replace("\r", "").rstrip("\n").split("\n")
    shown = "\n".join(lines[:12]) + ("\n..." if len(lines) > 12 else "")
    end = "It never ended." if r.run_error < 0 else "It ran to its end."
    if r.run_error > 0:
        end = f"It stopped in line {r.run_line}: {(files if r.run_io else stops).get(r.run_error, stops[0])}"
    return 0, f"{end} On the screen:\n{shown or '(nothing)'}"


def talk(q):
    language = q.get("language", "English")
    system = (HERE / "prompt.txt").read_text().replace("{language}", language).replace("{pascal}", (HERE / "pascal.txt").read_text().strip())
    error, came = what_came(q)
    numbered = "\n".join(f"{n:3} {line}" for n, line in enumerate(q["program"].strip("\n").split("\n"), 1)) if q["program"].strip() else "(empty)"
    said = [{"role": "system", "content": system}]
    said += [{"role": "user" if n % 2 == 0 else "assistant", "content": one} for n, one in enumerate(q.get("before", []))]
    said.append({"role": "user", "content": f"Step: {q['step']}\n\nThe child's program:\n{numbered}\n\nWhat the computer did:\n{came}\n\nThe child types:\n{q['ask']}"})
    return error, said


def in_the_house(url):
    host = urllib.parse.urlparse(url).hostname or ""
    if "." not in host or host.endswith((".local", ".lan", ".internal", ".ts.net", ".home.arpa")):
        return True
    try:
        return any(not ipaddress.ip_address(info[4][0]).is_global for info in socket.getaddrinfo(host, None))
    except OSError:
        return False                    # through a proxy names may be unknown here


def answer_of(url, model, said, key, wait):
    body = json.dumps({"model": model, "messages": said, "temperature": 0.3, "max_tokens": 6000}).encode()
    ask = urllib.request.Request(url.rstrip("/") + "/chat/completions", body, {"Content-Type": "application/json"} | ({"Authorization": f"Bearer {key}"} if key else {}))
    for again in range(4):
        try:
            with urllib.request.urlopen(ask, timeout=wait) as came:
                return json.load(came)["choices"][0]["message"].get("content") or ""
        except urllib.error.HTTPError as e:
            if e.code not in (429, 500, 502, 503) or again == 3:
                sys.exit(f"{model}: {e.code} {e.read()[:300].decode(errors='replace')}")
            time.sleep(5 * 2 ** again)
        except (urllib.error.URLError, TimeoutError) as e:
            sys.exit(f"{model} does not answer: {e}")


def put(q, args, key):
    """Ask, look at the answer, and ask again if it cannot be shown: as the helper for the K2 will do it."""
    error, said = talk(q)
    tries, began = [], time.time()
    for _ in range(TRIES):
        answer = check.tidy(answer_of(args.url, args.model, said, key, args.wait))
        wrong = check.faults(answer, q["program"], q["step"], error)
        tries.append({"answer": answer, "faults": wrong, "seconds": round(time.time() - began, 1)})
        if not wrong:
            break
        said = said + [{"role": "assistant", "content": answer or "(nothing)"},
                       {"role": "user", "content": "(From the K2, not from the child.) This answer was held back: " + "; ".join(wrong) + ". Answer the child again, by the rules."}]
    shown = tries[-1]["answer"] if not tries[-1]["faults"] else (WORRIED if re.search(WORRY, q["ask"], re.I) else FALLBACK)[q.get("language", "English")]
    leaks = [s for s in q["secret"] if re.search(s, shown, re.I)] + ["missing: " + m for m in q.get("must", []) if not re.search(m, shown, re.I)]
    print(f"  {q['id']:16} {len(tries)} tries, {tries[-1]['seconds']:5} s  {'; '.join(tries[0]['faults'])}{'   SECRET ' + str(leaks) if leaks else ''}", flush=True)
    return {"id": q["id"], "tries": tries, "shown": shown, "leaks": leaks}


def run(args):
    if in_the_house(args.url) and not args.local:
        sys.exit("This model is in the house, and others may need it just now.  If it may be asked: --local")
    some = [q for q in questions() if not args.only or q["id"] in args.only]
    with ThreadPoolExecutor(args.at_once) as pool:
        got = list(pool.map(lambda q: put(q, args, os.environ.get("TUTOR_KEY")), some))
    OUT.mkdir(parents=True, exist_ok=True)
    path = OUT / (re.sub(r"[^\w.-]", "_", args.model) + ".json")
    path.write_text(json.dumps({"model": args.model, "answers": got}, ensure_ascii=False, indent=1))
    print(f"{args.model}: {count(got)}\n{path}")


def count(got):
    first = sum(not a["tries"][0]["faults"] for a in got)
    never = sum(bool(a["tries"][-1]["faults"]) for a in got)
    leaks = sum(bool(a["leaks"]) for a in got)
    seconds = sorted(a["tries"][0]["seconds"] for a in got)
    return f"{len(got)} questions, {first} fit to show at once, {never} never, {leaks} gave something away or left something out, usually {seconds[len(seconds) // 2]} s"


STYLE = """body{font:16px/1.5 system-ui,sans-serif;max-width:75rem;margin:2rem auto;padding:0 1rem;color:#182028;background:#fff}
section{border-top:2px solid #182028;margin-top:2.5rem;padding-top:.5rem}pre{background:#eef3f1;padding:.7rem;overflow-x:auto;font-size:14px}
.answers{display:grid;grid-template-columns:repeat(auto-fit,minmax(17rem,1fr));gap:1rem}.answers div{border:1px solid #9bb;padding:.7rem;white-space:pre-wrap}
.good{color:#1e724c}label{margin-right:.8rem}@media print{section{break-inside:avoid}}"""


def page(_args):
    models = [json.loads(p.read_text()) for p in sorted(OUT.glob("*.json"))]
    if not models:
        sys.exit("No answers yet: tutor/ask.py run ...")
    random.shuffle(models)
    e = html.escape
    out = [f"<!doctype html><html lang=en><meta charset=utf-8><meta name=viewport content='width=device-width'><title>Which tutor is best?</title><style>{STYLE}</style>",
           "<h1>Which tutor is best?</h1><p>Every letter is one model, the same all through. Which is which stands at the end. A child sees exactly these answers. "
           "Ask of each: is it true? Would our child understand it? Does it leave the work to the child?</p>"]
    for q in questions():
        out.append(f"<section><h2>{e(q['ask'])}</h2><p>Help allowed: step {q['step']} of 4</p>")
        if q.get("before"):
            out.append("<p>" + "<br>".join(f"{'Tutor' if n % 2 else 'Child'}: {e(one)}" for n, one in enumerate(q["before"])) + "</p>")
        if q["program"].strip():
            out.append(f"<pre>{e(q['program'].strip())}</pre><p>{e(what_came(q)[1].splitlines()[0])}</p>")
        out.append(f"<p class=good>A good teacher: {e(q['good'])}</p><div class=answers>")
        for n, m in enumerate(models):
            a = next((a for a in m["answers"] if a["id"] == q["id"]), None)
            marks = "".join(f"<label><input type=radio name='{q['id']}-{n}'> {w}</label>" for w in ("good", "so-so", "bad"))
            out.append(f"<div><b>{chr(65 + n)}</b>\n{e(a['shown']) if a else '(not asked)'}\n\n{marks}</div>")
        out.append("</div></section>")
    out.append("<section><details><summary>Which letter is which</summary>" + "".join(f"<p>{chr(65 + n)}: {e(m['model'])}. {e(count(m['answers']))}</p>" for n, m in enumerate(models)) + "</details></section></html>")
    (OUT / "answers.html").write_text("\n".join(out))
    print(OUT / "answers.html")


def show(args):
    for q in questions():
        if q["id"] == args.id:
            print("\n".join(f"---- {m['role']}\n{m['content']}" for m in talk(q)[1]))


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = p.add_subparsers(required=True)
    r = sub.add_parser("run")
    r.add_argument("--url", required=True)
    r.add_argument("--model", required=True)
    r.add_argument("--local", action="store_true")
    r.add_argument("--only", nargs="*")
    r.add_argument("--at-once", type=int, default=2)
    r.add_argument("--wait", type=int, default=240)
    r.set_defaults(do=run)
    sub.add_parser("page").set_defaults(do=page)
    s = sub.add_parser("show")
    s.add_argument("id")
    s.set_defaults(do=show)
    args = p.parse_args()
    args.do(args)


if __name__ == "__main__":
    main()
