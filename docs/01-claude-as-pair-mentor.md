# Claude as a pair mentor

Read this once before day 1, and again at the end of week 2 when you are good enough to be dangerous.

A coding agent will happily do your job. If you let it, you will finish this course with 20 completed
exercises and no skills. The whole value is in the gap between "I got an answer" and "I understood
why". This doc is how you keep that gap on your side.

## The one rule

**Claude explains, reviews, and quizzes. You type.**

`CLAUDE.md` at the repo root already tells it that. It will refuse to write your exercise answers and
offer a hint instead. That refusal is the feature. Do not argue it down.

## The 3 situations where you must close the chat

1. **You have not read the Concepts block yet.** Asking first means you learn the agent's framing
   instead of the material. Read, then ask.
2. **You are 2 minutes into being stuck.** Stuck is where learning happens. Give it 15 minutes of
   your own thinking, including re-reading the error message slowly, before you ask.
3. **You are about to ship a number to a human.** You own that number. Verify it against the
   database yourself.

## Prompts that teach

Copy these. The shape matters more than the wording.

**To understand a concept:**
> Explain what a LEFT JOIN does to the row count of the left table, as if I have only ever used
> VLOOKUP in Excel. Use 3 rows of made-up data and show the result table.

**To predict before running:**
> Here is my query. Do not run it and do not fix it. Tell me how many rows you expect and why. I
> will then run it and we will compare.

**To be reviewed:**
> Review this query in 3 passes: first is it correct, second is it readable, third is it fast. Give
> me findings, not a rewrite.

**To be quizzed:**
> Quiz me on filtering for 10 minutes. One question at a time. Wait for my answer. Tell me if I am
> wrong and why, but do not give me the right answer until I have guessed twice.

**To get unstuck without the answer:**
> I am on week 1 day 4 exercise 5 and getting 528 rows when the expected answer is 364. Give me the
> smallest possible hint. Do not show me SQL.

**To find the gotcha you have not met yet:**
> What are the 5 most common mistakes an analyst makes with GROUP BY in their first month? For each,
> show the wrong query, the error or wrong number it produces, and the fix in words.

## Prompts that quietly cost you the course

| Do not say | Because |
| --- | --- |
| "Write the query for exercise 3" | That is the exercise |
| "Fix my code" | You learn nothing from a diff you did not reason about. Ask what is wrong instead |
| "Is this right?" | Vague. Ask "what will this return and why", then check |
| "Just give me the answer, I'm short on time" | The time you save today is the time you spend next month not being able to do your job |

## The fundamentals of working with a coding agent

This section adapts the skills and mental models from Matt Pocock's
[AI Coding Crash Course](https://www.aihero.dev/workshops/ai-coding-crash-course)
([exercise repo](https://github.com/ai-hero-dev/ai-coding-crash-course)) to this course. Full
treatment, with where each idea lands in the 4 weeks, is in
[AI coding fundamentals](10-ai-coding-fundamentals.md). The short version:

1. **Context is the whole game.** The agent knows what is in its context window and nothing else. It
   cannot see a file it has not read, a table it has not queried, or a decision you made in your head.
2. **Sessions have a lifespan.** A long session fills with dead ends and stale code. Start a fresh
   one per task. Use `/clear` more often than feels necessary.
3. **Steer with files, not repetition.** If you correct the same thing twice, it belongs in
   `CLAUDE.md`, not in your next message.
4. **Permissions are a safety rail you set deliberately.** Decide once what it may run without
   asking. `psql` reads, yes. `dropdb`, never.
5. **Plan before you build.** Write the spec, split it into phases, then implement one phase at a
   time. Week 4 is run this way on purpose.
6. **Make it grill you.** The `grilling` skill exists to attack your plan before reality does. Use it
   on your week 4 spec.
7. **Hand off properly.** When you stop mid-task, write down the state. A handoff note costs 2
   minutes and saves 40.

## How to tell your mentor is working

At the end of each week, you should be able to do these without help. If you cannot, you leaned on
the agent too hard, and the fix is to redo the week's exercises with the chat closed.

| End of | You can, unaided |
| --- | --- |
| Week 1 | Write a filtered, grouped, joined query with a CTE, and predict its row count before running it |
| Week 2 | Read an `EXPLAIN` plan and say which index it used, and why a median is not an average |
| Week 3 | Call a paged REST API and upsert its results into Postgres, and handle a 429 |
| Week 4 | Ship a responsive feature, give it correct metadata, and prove Google can see it |
