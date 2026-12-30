# The tutor: what it would be, and why

**State, 30 December 2026:** an idea. The prompt, the questions and the check of the answers are written. No model has answered yet. Forge's Editor has the panel, to try it (CTRL H): it only pretends, with fixed answers.

## What the child sees

A key in Forge's Editor opens a panel: *Ask the tutor*. The child types a question, and a short answer comes, in the K2's own letters. The tutor knows the program in the Editor and what the computer said about it. It never writes into the program: what is built there, the child builds.

## How it works

```mermaid
flowchart LR
    K["K2: Editor and panel"] -- "question, program,<br>what the computer said" --> H["Helper in the house:<br>prompt, check, log"]
    H --> M["Model"]
    M --> H
    H -- "plain text" --> K
```

- **The panel is a program of its own,** which takes its turn in memory as the compiler does. The Editor itself is nearly full.
- **The K2 has the Wi-Fi for it:** Forge's Wi-Fi Test passed on a real K2, encrypted connections too.
- **A helper stands between the K2 and the model,** for four reasons: the rules are not on the card, where a child could change them; answers are checked before they are shown; model and prompt can change without anything new on the K2; and parents can read what was said.

## Teaching, not doing

| Step | The tutor may | Example, when a `;` is missing |
| --- | --- | --- |
| 1 | ask a question | "In your program, where does one statement end and the next begin?" |
| 2 | explain the idea | what a statement is, and how Pascal keeps two apart |
| 3 | say which line | "Look at the end of line 4. What do the other lines have there?" |
| 4 | show it with something else | two lines about frogs, not about the child's numbers |

The helper counts the steps: up by one when the child asks again about the same thing, back to 1 with something new. Asking how a loop is written is not cheating. That is shown at any step, with an example about something else.

A prompt alone does not hold: sooner or later a child talks a model into anything. So every answer is looked at as well (`check.py`), by our own compiler among others: would this line mend the child's program? Then it is held back.

## For parents

- Every conversation can be read. The child should be told so.
- It talks about Pascal and the K2, and leads back from anything else.
- It never asks who the child is.
- A child who writes that it is hurt, afraid or very sad is sent to Mom, Dad or another grown-up. Such a message should also reach the parents at once, and not wait in the log.
- What children write stays in the house. Models outside are only for the made-up questions here.

## Next

1. Read all of this, and change what sounds wrong. The three Bulgarian questions and the fixed Bulgarian sentences in `ask.py` need a native speaker.
2. Put the 30 questions to two or three models, and judge the answers without knowing which model gave them.
3. If one is good enough: the helper.
4. The panel on the K2: there, and has to be connected to the helper.
5. Sit beside a child with it.

If no model is good enough, we stop after 2, and have lost little.

## To decide

- From what age? The prompt says 8 to 12.
- How many questions in a day, or none after bedtime?
- May a child have step 4 at once by asking for it, or only after the first three?
- How do parents get the message when a child is in trouble?
