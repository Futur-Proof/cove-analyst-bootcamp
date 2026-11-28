# Week 4, Day 1: Responsive UX, and writing the spec

**3 hours.** The week you ship. Today you do not write the feature, you make it buildable.

Read [Responsive UX](../../docs/07-responsive-ux.md) alongside this. It is the reference; this is the
practice.

---

## 0:00 to 0:10, Why this matters at Cove

The ask, from Cove's own follow-up list, is one sentence:

> Produce live home counts and median price per room for each of the 11 neighborhoods, ready to power
> the neighborhood cards.

You can already do the SQL part. You did it in week 2 day 2. So why is this a whole week?

Because that sentence hides about 15 decisions, and every one of them is a thing somebody will have an
opinion about **after** you build it:

1. Is a neighborhood with 5 homes shown, hidden, or shown without a median?
2. Does Morningside, with 0 homes, get a card?
3. What does the card say when the API fails?
4. Does it say "tagged homes only" anywhere, or does the page imply it covers all 7,199?
5. Is the figure median rent, or median rent per room?
6. What is the as-of date, and where does it appear?
7. Does it work at 320 pixels?
8. Can Google read it?

**The most expensive mistake with any coding agent is letting it build before you know what you
want.** It will build something plausible and you will discover it is wrong in hour 3. So today:
write the spec, have it attacked, split it into phases, and only then open an editor.

---

## 0:10 to 0:50, Concepts: the responsive part

The full reference is in [docs/07-responsive-ux.md](../../docs/07-responsive-ux.md). The 6 things you
need in your head before you write the spec:

### 1. 360 pixels first

Open the device toolbar (`Cmd/Ctrl+Shift+M` in Chrome), set 360 x 640, and build there. The narrow
layout is the hard one; the wide one is the narrow one with more room.

### 2. The whole responsive layout is 4 lines

```css
.cards {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(260px, 1fr));
    gap: 16px;
}
```

1 column on a phone, 3 on a tablet, 5 on a desktop, no media queries and no numbers to maintain. Read
`cove/web/cove.css` and find it.

### 3. Four states, not one

| State | The page shows |
| --- | --- |
| Loading | "Loading neighborhoods..." |
| Empty | "No neighborhoods to show yet." |
| Error | "We could not load neighborhoods just now." plus a Retry button |
| Loaded | The cards |

**Gotcha 1: empty and error must read differently.** "No homes found" when the API actually returned a
500 sends a visitor away believing Cove has no homes. The scaffold at
`cove/web/neighborhoods.html` already has all 4; your job is to keep them all.

### 4. 44 pixels, 16px, 4.5:1

Minimum tap target 44 x 44. Minimum body text 16px, or iOS Safari zooms the page when an input is
focused. Minimum text contrast 4.5:1, which you check in devtools rather than guess.

### 5. Three theme states, not two

Explicit light, explicit dark, and system default, which is the most common and the one people forget.
Define the full palette on bare `:root` and only **redefine** tokens in the media query and the
`[data-theme]` block.

**Gotcha 2: a colour whose only definition is inside `@media (prefers-color-scheme: dark)` does not
exist in light mode.** You get one theme's text on the other theme's background, and it looks like a
CSS bug rather than a missing declaration.

### 6. The HTML has to carry the content

**Gotcha 3: a page that renders nothing until JavaScript runs may never be indexed.** Google usually
executes JavaScript, eventually, with no guarantees. So the `<h1>`, the lede and a static summary live
in the HTML. The cards enhance it. Day 3 covers the consequences.

---

## 0:50 to 1:30, Concepts: writing a spec that survives contact

### Why a spec at all, on a solo build

Three reasons, and the third is the real one:

1. It makes the 15 hidden decisions visible while they are still cheap.
2. It gives you something to check the finished thing against, so "done" is not a feeling.
3. **It is what you give the agent.** A vague prompt gets a plausible build. A spec gets the thing you
   wanted. This is the single highest-leverage skill in working with a coding agent.

### The 5 parts

**1. The problem, in the user's words.** Not the solution.

> Someone looking for a room in Miami has no idea which neighborhoods they can afford. The
> neighborhood page shows editorial scores but no prices, so they cannot tell that a room in Kendall
> costs 39% less than one in Coral Gables.

**2. The outcome.** What is true when this ships.

> Each neighborhood card shows the number of homes currently listed there and the median price per
> room, so a visitor can rank neighborhoods by what they can afford in under 10 seconds.

**3. Done when.** A checklist of **checkable** things. If an item is a feeling, rewrite it.

| Bad | Good |
| --- | --- |
| "The cards look good" | "At 320px there is no horizontal scroll" |
| "It handles errors" | "With the API URL broken, the page shows the error state and a working Retry button" |
| "Shows the median" | "Kendall shows 983 and 11 homes; Aventura shows 5 homes and no median" |
| "It is accessible" | "Tab reaches every card link and the focus ring is visible" |

**4. Out of scope.** The part everyone skips and the part that prevents an afternoon of surprise work.

> Not in this build: the map, filtering, photos, sorting controls, a neighborhood detail page, any
> change to `neighborhood_stats`, any change to the loader.

**5. Open questions.** The things you cannot decide alone, each with your recommended answer so the
decision takes 30 seconds rather than a meeting.

> Minimum homes for a median: **I recommend 8.** Below that a median moves hundreds of dollars when a
> single listing changes. At 8 we can quote 9 of 12 neighborhoods. A floor of 30 would quote none.

**Gotcha 4: an open question with no recommendation is work you handed back.** Always bring your
answer.

### The thing that makes a spec good: attack it

A spec you wrote and like is a spec that has not been tested. Before you build, run the
[`grilling`](../../docs/10-ai-coding-fundamentals.md) skill on it, or ask directly:

> Here is my spec. Attack it. Ask me the questions a stakeholder would ask on demo day, and the
> questions the next analyst would ask in 6 months. Find the decisions I have not made. Do not be
> polite and do not suggest a solution.

Expect it to find 5 to 10 holes. Typical ones for this feature, every one of which is cheaper to
answer now:

- What happens when a neighborhood has homes but none with a bedroom count, so there is no per-room
  figure at all?
- The page says "median price per room". Per **listed** room, or per bedroom? Those differ, and
  bedrooms is what you actually have.
- If the figures cover only tagged homes, where does the page say so, and does a visitor understand
  what that excludes?
- What is the as-of date, and does it update when the loader runs or when the page loads?
- If `neighborhood_stats` gains a column, does this page break?

**Gotcha 5: write down the answer to every hole it finds, even "we are deliberately ignoring this".**
An acknowledged gap is a decision. An unacknowledged one is a bug waiting to be found by someone else.

### Phasing

Split the spec into phases where each one is **independently verifiable** and about 2 hours.

| Phase | Done when |
| --- | --- |
| 1. Data | The REST endpoint returns 12 rows with the right columns, confirmed in the browser |
| 2. Render | 12 cards appear with real figures, correct at 320px and 1440px |
| 3. States | Loading, empty and error all reachable and all distinct |
| 4. Honesty | The suppression rule works, and the provenance line is on the page |
| 5. Metadata | Title, description, canonical, Open Graph, JSON-LD, sitemap |
| 6. Proof | Verified in Search Console, all pages inspected |

**Gotcha 6: a phase you cannot verify on its own is 2 phases.** The test is whether you could stop
after it and have something demonstrable.

**Gotcha 7: do not let the agent run 4 phases ahead.** When phase 2 is wrong, phases 3 and 4 are
wrong in ways that are much harder to see. One phase, verify, commit, next.

Each phase becomes a GitHub issue, and this week's 5 cards are the 5 lessons, with the phases as task
list items inside them.

---

## 1:30 to 2:10, Walk through

### Part 1: read the scaffold

Open these 4 files and read every comment before writing anything. This is the
**codebase exploration** skill from
[AI coding fundamentals](../../docs/10-ai-coding-fundamentals.md), on a small enough codebase that you
can do it properly.

| File | What to look for |
| --- | --- |
| `cove/web/neighborhoods.html` | The 4 states, the static `<h1>` and lede, the 3 TODO metadata lines |
| `cove/web/cove.css` | The 4 line grid, the 3 theme states, `min-height: 44px`, `tabular-nums` |
| `cove/web/cards.js` | 3 functions marked not implemented. That is your week |
| `cove/web/config.js` | What is safe in a browser and what is an incident |

Then answer these from the files, without guessing:

1. Which 2 values in `config.js` are safe to be public, and why?
2. What does `minHomesForMedian` default to, and which lesson decided that?
3. What does `setState` guarantee, and why does it matter?
4. Why is there an `escapeHtml` function when the neighborhood names are editorial and trusted?
5. Why is `min-height: 190px` on `.card`?

### Part 2: confirm the data exists

Before specifying a feature, confirm you can actually get the data. In Supabase:

```sql
select
    slug, name, walk_score, brightline,
    homes,
    round(median_price)         as median_price,
    round(median_per_room)      as median_per_room,
    round(median_days_on_market) as median_days
from neighborhood_stats
order by median_per_room nulls last;
```

12 rows. Morningside with 0 homes and NULL medians. Aventura with 5. That result is your feature's
input, and now you know its exact shape, including the NULLs.

Then confirm the REST API serves it. In the browser address bar:

```
https://YOUR-PROJECT.supabase.co/rest/v1/neighborhood_stats?select=slug,name,homes,median_per_room&apikey=YOUR-ANON-KEY
```

**Gotcha 8: if that 404s on a view that definitely exists, the role is missing a `grant`.**
`cove/sql/04-roles-and-rls.sql` grants `select` on `neighborhood_stats` to `anon`. Week 2 day 5.

### Part 3: write the spec

In `my-answers/spec-neighborhood-cards.md`, write all 5 parts. 1 page. Then run the grilling, and add
an "Answers to the grilling" section with every hole and your decision.

### Part 4: file it

Open an issue on your fork titled `Neighborhood cards show live counts and medians`, paste the spec in
as the body, and add the 6 phases as a `- [ ]` task list. Add it to the board with `Week: 4`,
`Skill: UX`.

**The task list is the point:** every `- [ ]` line in a GitHub issue body is a real checkbox you tick
from the issue page, and hovering one gives you a **Convert to issue** button if a phase turns out to
be bigger than it looked.

### Part 5: measure the starting point

Open `cove/web/neighborhoods.html` in a browser. It will show "Loading neighborhoods..." forever,
because `fetchStats` throws. That is correct for today.

Now run the checklist from [docs/07-responsive-ux.md](../../docs/07-responsive-ux.md) against it as it
stands, at 320 pixels, in light and dark, with the keyboard only. Write down what already passes. You
will run the same checklist on Friday, and the difference is your week.

---

## 2:10 to 2:40, Your turn

`week-04-cove-ship-it/exercises/day-01.md`.

1. Answer the 5 scaffold questions from Part 1, from the files, with a `path:line` reference for each.
2. Run the `neighborhood_stats` query. Paste the 12 rows. Note every NULL and what it means.
3. Confirm the REST endpoint returns the same 12 rows in the browser. Paste the first row of JSON. If
   it 404s, say what was wrong and how you found out.
4. Write the spec: all 5 parts, 1 page, in `my-answers/spec-neighborhood-cards.md`.
5. Have it attacked. Record every hole found and your decision on each. **At least 5.**
6. Split it into phases, each independently verifiable and about 2 hours. Justify any phase longer
   than that.
7. File the issue with the spec as the body and the phases as a task list. Add it to the board.
8. Run the responsive checklist against the scaffold as it stands, at 320 pixels, in both themes, with
   the keyboard only. Record what passes and what does not.
9. **The hard one.** Your spec says the page shows "median price per room". In 1 paragraph, write
   exactly what that number is, including: which homes it covers, which it excludes, what it assumes
   about bedrooms, and its as-of date. Then decide where on the page that paragraph goes, and how much
   of it a visitor actually sees.

---

## 2:40 to 2:55, Check yourself

`solutions/day-01.md` has a worked spec, a worked grilling, and the phase split.

### Common mistakes

| What you did | Why it costs you |
| --- | --- |
| Started coding before writing the spec | You will discover the suppression rule in hour 3 and rebuild the card |
| "Done when: the cards look right" | Not checkable. You can never be finished |
| No "out of scope" section | An afternoon spent on a map nobody asked for this week |
| An open question with no recommendation | You handed the work back and now you are blocked |
| Did not confirm the data exists first | Specified a figure the view does not produce |
| Skipped the grilling | Shipped a page that implies it covers all 7,199 listings |
| Designed at 1440 | A week of patching the narrow layout |
| One phase called "build it" | Nothing to verify until the end, so nothing gets verified |
| Let the agent build 4 phases at once | Phase 2 was wrong and you found out in phase 4 |

### Gotcha review

1. Why must the empty state and the error state read differently?
2. Why does the `<h1>` live in the HTML rather than being rendered by JavaScript?
3. What are the 3 theme states, and what breaks if a colour is only defined in the media query?
4. What makes a "Done when" item checkable?
5. Why does every open question need a recommended answer?
6. What is the test for whether something is 1 phase or 2?
7. Your view returns a NULL median for Morningside. Name 3 ways a card could render that, and pick one.

---

## 2:55 to 3:00, Done when

- [ ] All 9 exercises done
- [ ] `my-answers/spec-neighborhood-cards.md` exists, 5 parts, 1 page
- [ ] At least 5 holes found by the grilling, each with a written decision
- [ ] The issue is filed with the spec as the body and 6 phases as a task list
- [ ] I confirmed the data exists in both SQL and the REST API before specifying anything
- [ ] The baseline responsive checklist is recorded
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

You build it. Phases 1 to 4: fetch, render, states, and the honesty rule.
