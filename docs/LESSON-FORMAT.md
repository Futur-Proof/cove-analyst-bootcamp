# How every lesson is built

Each of the 20 lessons is **one 3 hour sitting**. It is written to be read and worked alone. You
should never need to ask a person what a sentence meant. If you do, that is a bug in the lesson, and
you should open an issue.

## The clock

| Time | Block | What happens |
| --- | --- | --- |
| 0:00 to 0:10 | **Why this matters at Cove** | The real question someone will ask you, and what a bad answer costs |
| 0:10 to 1:00 | **Concepts** | Every idea explained from zero, with small examples and their output printed |
| 1:00 to 1:45 | **Walk through** | Code you type and run, line by line, with the exact output shown so you can tell if you got it right |
| 1:45 to 2:40 | **Your turn** | 5 to 7 exercises, in increasing difficulty, in `exercises/` |
| 2:40 to 2:55 | **Check yourself** | Open `solutions/`, compare, read the common mistakes table |
| 2:55 to 3:00 | **Done when, and the card** | Tick the checklist, move your Kanban card, write one line in your learning log |

If a block runs long, let the exercises run short rather than skipping the concepts. Understanding
transfers. A finished exercise you did not understand does not.

## The rules that make it self-sufficient

1. **No term is used before it is defined.** The first time a lesson says "cardinality" it says what
   cardinality is, in a sentence, in plain words.
2. **Every example prints its output.** You can always tell whether your result is right without
   asking anyone.
3. **Every exercise has an exact expected answer** against the fixed sandbox seed. "Your number
   should be 117" is checkable. "You should see some rows" is not.
4. **Common mistakes are listed, with the error text.** When you hit an error, search this course for
   the message. It is probably already written down with the fix.
5. **Nothing depends on a future lesson.** If day 3 needs something, day 1 or day 2 taught it.

## Where Claude fits

The lessons do not need a mentor. Claude is there to go **deeper**, not to fill gaps:

- "Explain why that query returned 364 and not 400, as if I had never seen SQL."
- "Quiz me on joins for 10 minutes. One question at a time. Do not give me the answer until I guess."
- "Review my query for correctness, then readability, then speed. Do not rewrite it."

It must not type your exercises. `CLAUDE.md` at the repo root puts it in mentor mode automatically.
See [Claude as a pair mentor](01-claude-as-pair-mentor.md).

## Your learning log

Create `my-answers/log.md` (git-ignored) and add 3 lines at the end of every lesson:

```
## Week 1 Day 2, 2026-12-02
Learned: GROUP BY collapses rows; anything in SELECT must be grouped or aggregated.
Got stuck on: why count(hood) and count(*) differ. count() skips NULLs.
Still fuzzy: when to use HAVING instead of WHERE.
```

Week 4 day 5 asks you to read this log back. It is the fastest proof that 4 weeks happened.
