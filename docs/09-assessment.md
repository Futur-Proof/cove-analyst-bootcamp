# Exit rubric

What you must be able to do **unaided**, per week. Unaided means the Claude panel closed, the lessons
closed, and nothing open but the SQL editor or the editor.

Run each week's check on the Friday. If you cannot pass one, the fix is to redo that week's exercises
with everything closed, not to move on.

## How to use this

Each check is a task with an exact expected answer. Give yourself the stated time, from a cold start,
with no reference material. Score yourself honestly: the only person a generous score fools is you in
an interview.

| Score | Means |
| --- | --- |
| **Solid** | Done inside the time, correct, and you could explain every line |
| **OK** | Done, but you had to look something up or it took longer |
| **Shaky** | Could not do it, or got a wrong answer and did not notice |

Any `Shaky` is next week's warm-up. Set the matching board card's `Confidence` field to match.

---

## Week 1: SQL foundations

**Time: 30 minutes. No reference material.**

1. **(5 min)** Write a query returning the 5 most expensive Active homes with their city and bedroom
   count. **Top row: `RC-00168`, Coral Gables, 6 beds, 7,375.**
2. **(3 min)** `select count(*) from rental_listings where hood <> 'kendall'` returns 104, not 387.
   Explain why, and write the version that returns 387.
3. **(5 min)** For each `property_type`, return the count, the average price, and the count of homes
   with 3 or more bedrooms, in one row per type. **House: 289 / 4,032 / its own 3+ count.**
4. **(7 min)** One row per neighborhood, including the one with 0 listings, with the count of Active
   homes. **12 rows, Morningside 0.**
5. **(3 min)** Explain, in 2 sentences, why putting `l.status = 'Active'` in `where` instead of `on`
   loses a neighborhood.
6. **(7 min)** A 3 stage CTE: filter to Active, compute `per_room`, then return the cheapest room in
   each neighborhood. **11 rows.**

**Pass:** 5 of 6, including 2 and 5. Those 2 are the week.

---

## Week 2: SQL that earns its keep

**Time: 40 minutes.**

1. **(6 min)** The 3 cheapest rooms in each neighborhood. **33 rows.**
2. **(4 min)** Explain why you cannot filter on a window function in `where`, in terms of the execution
   order.
3. **(6 min)** Median `per_room` by neighborhood, with a count, for neighborhoods with 8 or more homes,
   cheapest first. **9 rows, Kendall first at 983.**
4. **(4 min)** Explain in 3 sentences why Cove publishes a median rather than a mean, and name the
   neighborhood where the choice matters most. **Brickell, a 209 dollar gap.**
5. **(8 min)** Weekly listing counts on a gap-filled spine with a 4 week moving average. **26 rows.**
6. **(5 min)** Explain survivorship bias in `homes_for_rent` as you would to the owner, and name what
   the business would have to start recording to fix it.
7. **(7 min)** Given a query showing `Rows Removed by Filter: 48247` and a `Filter` on `bedrooms`, say
   what index you would create, in which column order, and why.

**Pass:** 5 of 7, including 4 and 6. Those are the judgement questions, and judgement is the week.

---

## Week 3: Python and APIs

**Time: 45 minutes.**

1. **(5 min)** Load all 3 fixture pages and count records with no price, no bedroom count, and a
   `Condo` property type. **250 / 8 / 22 / 10.**
2. **(3 min)** Write the nested-None idiom from memory and say what it prevents.
3. **(4 min)** Write `price_per_room(price, beds)` returning `None` for an unknown, and explain why not
   0.
4. **(8 min)** Write `fetch_all` with a `max_requests` guard, stopping on a short page, returning the
   request count. **250 records in 3 requests at page size 100.**
5. **(4 min)** Which status codes do you retry, which never, and why? Name the one exception in the
   4xx family.
6. **(6 min)** Write an upsert that is safe to run twice, and name the 3 numbers you would check to
   prove it.
7. **(5 min)** Name the 3 columns the Cove loader must not own, and what breaks for each if it does.
8. **(10 min)** `clean_all` returning `(rows, Counter, duplicates)` with a reconciliation assert.
   **232 / 18 / 0.**

**Pass:** 6 of 8, including 5 and 7. A loader you cannot reason about is a loader nobody should run.

---

## Week 4: Ship it

**Time: 45 minutes, plus a working page.**

1. **(5 min)** Write the PostgREST URL for the neighborhood stats: named columns, ordered cheapest
   first, nulls last.
2. **(3 min)** Why does `fetch` not throw on a 404, and what must you do about it?
3. **(5 min)** Write `quotable(row)` and explain why it has 2 conditions.
4. **(4 min)** Name the 3 cases a card must render differently and the message for each.
5. **(5 min)** Name the 3 steps Google performs and say which one `canonical` affects, which `robots.txt`
   affects, and which `viewport` affects.
6. **(4 min)** Does `Disallow` in `robots.txt` keep a page out of the index? What does? Why is doing
   both self-defeating?
7. **(5 min)** You suspect the cards are not indexed. Describe exactly how you would get **evidence**,
   not an opinion.
8. **(4 min)** Why must you never deploy a dirty tree? 3 consequences.
9. **(10 min)** Write the provenance sentence for "median price per room by neighborhood" from memory.
   It must name the population, the floor, the definition, the exclusions and the date.

**Pass:** 7 of 9, including 7 and 9. Question 9 is the whole course in one paragraph.

---

## The one that matters

**Time: 10 minutes. Nothing open.**

> Someone asks: **"What is the median rent on Cove?"**

Write your answer as you would send it. Then score it against these, each worth 1 point:

- [ ] You gave a number
- [ ] You said it is a **median**, not an average, and why that matters here
- [ ] You named the **population**: 364 Active listings, not all 400
- [ ] You said whether it is **whole-home or per-room**, because those are different products
- [ ] You named what it **excludes**: Inactive listings, and homes with no bedroom count for a per-room
      figure
- [ ] You gave an **as-of date** and said what it depends on
- [ ] You offered the **other cut** they might have meant
- [ ] You could produce the **query** on request

**8 of 8 is the job.** Not the SQL: the SQL is 4 lines. The 7 sentences around the number are what
make an analyst trusted, and they are the only part that cannot be delegated to a tool.

A worked example, for comparison:

> Median asking rent is **$4,075 a month for a whole home**, or **$1,225 per bedroom**, across the
> **364 Active listings** as of today. Median rather than mean because rent is right-skewed and the
> mean comes out $60 higher here (and several hundred higher in production), so it overstates what a
> real person pays.
>
> That covers listed homes only, so it excludes the 36 Inactive ones. The per-room figure additionally
> excludes homes with no bedroom count, since there is nothing to divide by.
>
> It is asking rent, not achieved rent, and it moves whenever a RentCast pull lands, which is about
> twice a month. If you wanted the figure for a specific neighborhood it is a different and much
> smaller number of homes, and I would quote it with the count attached. Query available.

---

## Scoring the whole course

| Weeks passed | Means |
| --- | --- |
| 4, plus 8 of 8 on the last one | You can do this job. Pick a specialism from the week 4 day 5 list |
| 4, but under 8 on the last one | The technique is there and the communication is not. That is the faster of the 2 to fix, and it is worth more |
| 3 of 4 | Redo the failed week with everything closed. Do not move forward |
| Weeks 1 and 2 only | You are a competent SQL analyst, which is most of the value. Weeks 3 and 4 can wait |
| Week 1 only | Redo week 1 from day 1 with the chat closed. It is the foundation and nothing above it holds without it |
