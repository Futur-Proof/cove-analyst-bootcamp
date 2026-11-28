# Week 4, Day 1 exercises: responsive UX and the spec

Write your answers in `my-answers/w4d1.md` and your spec in
`my-answers/spec-neighborhood-cards.md`.

## 1. Read the scaffold

Answer these from the files, with a `path:line` reference for each.

1. Which 2 values in `config.js` are safe to be public, and why?
2. What does `minHomesForMedian` default to, and which lesson decided that number?
3. What does `setState` guarantee, and why does that matter to a visitor?
4. Why is there an `escapeHtml` function when the neighborhood names are editorial and trusted?
5. Why is `min-height: 190px` on `.card`?

## 2. Confirm the data

Run the `neighborhood_stats` query in Supabase. Paste all 12 rows. For every NULL in the result, say
what it means and what the card should do about it.

## 3. Confirm the API

Open the PostgREST URL in your browser and confirm it returns the same 12 rows. Paste the first row of
JSON. If it 404s, say what was wrong and how you found out.

## 4. The spec

`my-answers/spec-neighborhood-cards.md`, 1 page, all 5 parts:

1. The problem, in the user's words
2. The outcome
3. Done when, as a checklist of checkable things
4. Out of scope
5. Open questions, each with your recommended answer

## 5. Have it attacked

Run the `grilling` skill on your spec, or ask for it directly. Record **at least 5** holes it found and
your decision on each. "We are deliberately ignoring this" is an acceptable decision; silence is not.

## 6. Phase it

Split the spec into phases. Each must be independently verifiable and about 2 hours. Justify any phase
longer than that.

## 7. File it

Open an issue on your fork with the spec as the body and the phases as a `- [ ]` task list. Add it to
the board with `Week: 4`, `Skill: UX`. Paste the issue URL.

## 8. The baseline

Run the checklist from `docs/07-responsive-ux.md` against the scaffold as it stands: at 320 pixels, in
light and dark, keyboard only. Record what passes and what does not. You run it again on Friday.

## 9. The hard one

Your spec says the page shows "median price per room". In 1 paragraph, write exactly what that number
is: which homes it covers, which it excludes, what it assumes about bedrooms, and its as-of date.

Then decide where on the page that paragraph goes, and how much of it a visitor actually sees. Justify
the cut.
