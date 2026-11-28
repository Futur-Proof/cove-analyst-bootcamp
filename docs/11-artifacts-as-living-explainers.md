# Artifacts as living explainers

Read at the end of week 1 day 1, then use it every single day.

## The practice

You are going to build **one web page per topic**, ask Claude to publish it as an Artifact, and
**update it every time your understanding changes**. By the end of 4 weeks you will have a small set
of pages that explain SQL, Postgres, APIs, responsive layout and SEO in your own words, with your own
diagrams, using Cove's real data as the examples.

This is not busywork and it is not note-taking. It is the single highest-return habit in this course,
for 3 reasons:

1. **You cannot draw a thing you do not understand.** A diagram forces you to commit to what connects
   to what. Prose lets you hide. The moment you try to draw how a `left join` affects row counts and
   cannot decide where the arrow goes, you have found the exact hole in your understanding, and that
   is worth more than another 10 exercises.
2. **Updating beats rewriting.** When day 4 contradicts what you believed on day 2, you go back and
   change the page. That edit is the learning. A notes file you never reopen is a diary.
3. **It is the artefact you show people.** "I learned SQL" is a claim. A page that explains NULL
   semantics with worked Cove examples, which you can hand to the next analyst, is evidence. The
   Cove Strategy Book that this course is built on is exactly this, written by someone else, for you.

## The 6 pages you will build

One per topic, created on the day listed, updated continuously after that. Each gets its own Kanban
card with `Skill: Agent`.

| Page | Created | What goes on it | Updated on |
| --- | --- | --- | --- |
| **How a query runs** | W1 D1 | The clause execution order as a left-to-right diagram, with what each stage hands the next | W1 D2, D3, D5 |
| **NULL, and what it does to every operator** | W1 D2 | A truth table you built, and the 6 places NULL silently changes an answer | W1 D3, D4 |
| **Cove's data model** | W1 D4 | The 4 tables, 2 views, what links to what, which columns are nullable, row counts | W2 D5, W3 D5 |
| **Where every Cove number comes from** | W2 D2 | Each published figure, its query, its population, and what it excludes | Every week |
| **How a request becomes a row** | W3 D3 | RentCast to script to Postgres to PostgREST to browser, as 4 lanes with arrows | W3 D5, W4 D2 |
| **How Google sees Cove** | W4 D3 | Crawl, index, rank, and which tag on the page affects which step | W4 D4, D5 |

## How to build one

The first version takes 20 minutes. Do it badly and fix it later.

**Step 1. Say what you understand, in your own words, before you ask for anything.** Open the chat
and type your current mental model as plain text. Wrong is fine. This is the input.

**Step 2. Ask for the page, not the explanation.**

> I want an artifact page called "How a query runs". Here is my current understanding of the clause
> execution order: [paste yours]. Build a single HTML page with: a left-to-right diagram of the 7
> stages, and under each stage one sentence on what it receives and what it passes on. Use my wording
> where I am right. Where I am wrong, draw it correctly and add a short note saying what I had
> backwards. Keep it under one screen on a phone.

Notice 3 things about that prompt: you supplied the content, you asked for a specific structure, and
you explicitly asked to be corrected rather than agreed with.

**Step 3. Look at it.** Open the link. Read it as a stranger would. The usual first-draft problems:
too many words, the diagram is a list with boxes around it, and it explains the easy part at length
and the hard part in one line.

**Step 4. Push back once.** The second version is where it gets good.

> The diagram is a list of boxes, not a drawing. The point I care about is why I cannot use a select
> alias in where. Redraw it so that is visible at a glance: show where the alias comes into existence
> and which stages run before that point. Cut the intro paragraph entirely.

**Step 5. Update it, do not replace it.** Tomorrow, when you learn that `having` filters groups and
`where` filters rows, go back to the same page and add it. Same URL, same page, new version. Ask for
the update by naming the page, and say what changed in your head.

> Update the "How a query runs" page. I now understand that HAVING runs after GROUP BY, which is why
> WHERE cannot see an aggregate. Add that to the diagram at the right stage and add one line to the
> notes. Change nothing else.

"Change nothing else" matters. Without it you get a fresh page that has lost the bits you liked.

## What makes a diagram worth drawing

A diagram earns its place when the content has a **shape** that prose destroys:

| Shape | Draw it as |
| --- | --- |
| Stages in a fixed order, each feeding the next | Left-to-right flow with labelled arrows |
| Things that connect to other things (tables, keys) | Boxes and lines, with the line labelled by the key |
| Something that flows through systems and changes hands | Lanes, one per system, arrows crossing between them |
| A funnel with drop-off between stages | Funnel with the count and the loss at each step |
| Items scored on 2 dimensions | A 2x2, because position is the point |
| One number over time | A line chart, never a table of the same numbers |

And when it does not: 3 numbers, a yes or no, or a definition. Those are a sentence. A diagram of a
sentence is decoration, and decoration costs you the trust that makes the real diagrams land.

## The rules

1. **One page per topic, not one page per day.** A day's learning updates an existing page far more
   often than it justifies a new one.
2. **Your words first, always.** If you ask for an explanation and then publish it, you have
   published someone else's understanding and learned nothing. Supply the draft. Let it correct you.
3. **Every claim on the page must be checkable.** Numbers come from a query you ran, and the query
   goes on the page next to the number. This is the same provenance rule as the rest of the course.
4. **If you cannot draw it, you do not understand it yet.** That is a signal to go back to the
   lesson, not to ask for a nicer drawing.
5. **Delete freely.** A page that has grown to 3 screens has stopped being a mental model and become
   a document. Cut it back to what you actually need to see.
6. **Say what changed.** Each update ends with a one-line note: "D4: I had LEFT JOIN row counts
   backwards." Those notes are your real learning log, and they are the thing you will reread.

## Where this fits in the day

The **Done when** block of every lesson has a line like:

> - [ ] Updated the "NULL" artifact with what changed in my head today, or wrote one line saying
>       nothing changed

Both answers are acceptable. "Nothing changed today" after honestly checking is a real result. What
is not acceptable is skipping the check, because then you never find the day you believed 2
contradictory things at once.

## Week 4 deliverable

On week 4 day 5 you publish a 7th page: **"4 weeks, what I can now do"**, linking the other 6. It
has to carry its own evidence. One section per skill, each with the query or the code you wrote, the
number it produced, and one sentence on what you got wrong first. That page is the thing you show
when someone asks what the bootcamp was.
