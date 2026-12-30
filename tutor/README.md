# A tutor for the Editor

An idea being tried: the child asks beside its program, and a model in the house answers, but teaches instead of doing the work. The panel is in Forge's Editor, with pretended answers. First we want to know whether any model does this well enough.

To read it all: first [PRD.md](PRD.md), then [prompt.txt](prompt.txt), then [questions.toml](questions.toml).

| | |
| --- | --- |
| `PRD.md` | the product requirements: what it should be, how it is built, when it is good enough, and what is to be decided |
| `prompt.txt` | what the tutor is told: help in four steps, from a question to a small example about something else |
| `pascal.txt` | what our Pascal has and has not, so that the tutor does not teach another one |
| `questions.toml` | 30 questions of children: mistakes, programs that run and are wrong, attempts to get the work done, sad ones, some in Bulgarian. Each says what a good teacher would do |
| `check.py` | looks at every answer before a child sees it. A prompt alone does not hold |
| `ask.py` | puts the questions to a model, and makes a page to compare several |

What `check.py` holds back: whole programs, more than five lines of code, lines of the child's own program put right (our compiler tries whether they mend it), "put a semicolon after line 4" in words, examples that do not work on the K2, long answers, links, and questions about who the child is. The model is told why and may try again, twice; after that a fixed sentence is shown. A child who writes that something bad happens to it gets another fixed sentence, which sends it to a grown-up.

What it cannot see: whether an explanation is true, kind, and right for the age. That is for people to judge, on the page.

```sh
make build/pascal.so
export TUTOR_KEY=...                                                 # if the model wants one
python3 tutor/ask.py run --url https://HOST/v1 --model NAME          # for each model
python3 tutor/ask.py page                                            # build/tutor/answers.html
```

The page calls the models A, B, C, so that nobody judges by the name. A model in the house is only asked with `--local`, as others may be working with it.

The questions are made up. What real children write must not go to a model outside the house.
