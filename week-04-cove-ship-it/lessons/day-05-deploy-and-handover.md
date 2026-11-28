# Week 4, Day 5: Deploy, document, and the capstone

**3 hours.** The last day. You ship the feature, write the documents that make it survivable, and read
your own 20 log entries back.

---

## 0:00 to 0:10, Why this matters at Cove

Cove's deploy rule is one line in its own documentation:

> "Deploy" always means run the deploy script. **Never upload files by hand, and never deploy a dirty
> tree.** Connecting a domain or making the repo public needs the owner's approval first.

Today you learn why each clause of that is there, and then you do the part that actually distinguishes
an analyst from someone who produced output: **you write it down so the next person can take it over.**

The 4 documents you finish today are the real deliverable of the 4 weeks:

1. The **data dictionary**, 21 columns (started in week 2 day 5).
2. The **provenance page**: every published number, its query, its population, its date.
3. The **handover note** for the feature.
4. The **capstone artifact**: 4 weeks, what I can now do, carrying its own evidence.

---

## 0:10 to 0:50, Concepts: deploying

### Why "never deploy a dirty tree"

A **dirty tree** means you have uncommitted changes. Deploying from one means **the live site does not
correspond to any commit**. So:

- You cannot tell what is live. "What version is production?" has no answer.
- You cannot roll back, because there is nothing to roll back to.
- You cannot reproduce a bug, because the code that caused it exists only on one laptop.

The rule, in the order it must happen:

```
commit  ->  push  ->  deploy
```

Never deploy, then commit. The gap between them is where an unreproducible production state lives.

**Gotcha 1: "it is a 1 line CSS fix" is exactly when this happens.** The small changes are the ones
that get deployed by hand, and 3 weeks later nobody knows why production differs from `main`.

### Static hosting, and what it means for you

Cove is **static**: plain files, no server code, no build step. What is in the repo is byte for byte
what visitors get.

That buys 3 things worth knowing:

| Property | Consequence |
| --- | --- |
| No build step | No build to break, and no "works locally, fails in CI" |
| Served from a CDN | A visitor in Miami is served from a nearby edge location |
| Deployments are immutable | Every deploy is a frozen snapshot with its own URL |

**Immutable deployments are the feature that matters.** Rolling back is not "undo the change and
redeploy", it is **pointing production at an older snapshot**, which takes seconds and cannot go wrong.

**Gotcha 2: a CDN caches.** You deploy, you reload, you see the old page. Usually the host invalidates
on deploy; sometimes your browser does not. Hard reload (`Cmd/Ctrl+Shift+R`), and check the deployment
URL directly before you believe a deploy failed.

### Preview and production

| Environment | URL | For |
| --- | --- | --- |
| **Preview** | A unique URL per deploy | Reviewing before it is live |
| **Production** | The main address | Visitors |

**Push a branch, get a preview URL. Merge to `main`, get production.** Which is why week 1's branch and
PR habit was not bureaucracy: it is what gives you a URL to look at before anyone else sees it.

### Clean URLs, and the duplicate they create

Cove's `vercel.json` turns on clean URLs, so `neighborhoods.html` is served at `/neighborhood`.

**Gotcha 3: if both `/neighborhood` and `/neighborhood.html` return 200, that is 2 URLs with identical
content**, competing with each other, exactly as yesterday's exclusion reasons described. Check both.
One must 301 to the other.

**Gotcha 4: trailing slashes are different URLs to Google.** `/homes` and `/homes/` are 2 pages. Pick
one, canonical to it, and link to it internally everywhere.

### The pre-deploy checklist

Run this every time. It is 6 checks and it takes 2 minutes.

- [ ] **Clean tree.** Nothing uncommitted. Source Control panel is empty
- [ ] **No `noindex` anywhere.** `Cmd/Ctrl+Shift+F` across the repo for `noindex`
- [ ] **No secrets.** Search for `service_role`, `SUPABASE_DB`, `RENTCAST_API_KEY` in anything a
      browser downloads
- [ ] **Metadata regenerated.** `update_meta.py --check` passes
- [ ] **Sitemap regenerated.** `build_sitemap.py`, and the URL count is what you expect
- [ ] **The page works with JavaScript disabled**, to the extent it is meant to

**Gotcha 5: the secrets check is not optional and it is not satisfied by "I did not add one".** You are
checking whether anything **currently** in the browser bundle is a secret, including something someone
else added. 10 seconds, every deploy.

### What needs somebody else's approval

Cove's documentation is explicit, and this is a professional boundary rather than a technical one:

| Action | Approval |
| --- | --- |
| Deploy a preview | No |
| Merge your own PR on your fork | No |
| Connect a domain | **Owner** |
| Make a repo public | **Owner** |
| Rotate a key | **Owner** |
| Change anything about billing or quota | **Owner** |

**Gotcha 6: "I could technically do it" is not authorisation.** Connecting a domain changes DNS,
affects email, and is visible to the world. Ask.

---

## 0:50 to 1:30, Concepts: the documents

### 1. The data dictionary

One row per column: the name, the type, whether it can be NULL, what it means in plain words, its
source field, and **its known gaps**.

The last column is the one with value. Anything else the database already tells you.

| Column | Type | Null | Meaning | Source | Known gaps |
| --- | --- | --- | --- | --- | --- |
| `id` | text | no | RentCast's own listing ID. The primary key, which is why reloading never duplicates | `id` | None |
| `price` | integer | no | Asking rent for the **whole home**, per month, whole dollars | `price` | Asking, not achieved. Can move between pulls without us knowing |
| `bedrooms` | integer | **yes** | Bedroom count | `bedrooms` | NULL on 22 of 250 sampled. No per-room figure for those |
| `hood` | text | **yes** | Cove's editorial neighborhood slug | **none, assigned by Cove** | NULL on 283 of 400. Any neighborhood figure covers 29% of listings |
| `days_on_market` | integer | yes | Days listed, **as computed by RentCast at pull time** | `daysOnMarket` | Goes stale 1 day per day. Compute from `listed_date` instead |

**Gotcha 7: a data dictionary that only restates the schema is worthless.** The value is in
"NULL on 283 of 400" and "goes stale 1 day per day". Measure the gaps and write the numbers in.

### 2. The provenance page

Every number Cove publishes, with its query, its population, what it excludes, and its as-of date.

| Figure | Value | Query | Population | Excludes | As of |
| --- | --- | --- | --- | --- | --- |
| Median rent per room | $1,225 | `percentile_cont(0.5) ... over per_room` | 364 Active listings | 36 Inactive; any home with no bedroom count | today |
| Kendall median per room | $983 | `neighborhood_stats` | 11 Active tagged homes | 283 untagged listings | today |
| Homes with 3+ bedrooms | 78% | `count(*) filter (where beds >= 3)` | 364 Active | Inactive homes | today |

**This page is the thing that makes you trustworthy.** Not the numbers: the fact that every one of them
has an auditable line behind it. When somebody challenges a figure in 3 weeks, you open this.

### 3. The handover note

Under 300 words. For the person who inherits the feature.

> **Neighborhood cards.** `cove/web/neighborhoods.html` plus `cards.js`. Reads
> `public.neighborhood_stats` through Supabase's REST API with the publishable key. 12 cards, one per
> mapped neighborhood, showing the count of Active homes and the median price per room.
>
> **The suppression rule:** a neighborhood needs 8 or more listed homes before a median is shown, set
> in `config.js` as `minHomesForMedian`. Below that the card shows the count and "too few listings to
> quote". A neighborhood with 0 homes shows 0. These are 3 different messages on purpose.
>
> **Figures cover tagged homes only**, currently 117 of 400 sandbox listings and 1,201 of 7,199 in
> production. The provenance line under the cards says so, and it is computed, not typed.
>
> **To change the copy:** edit the `PAGES` dict in `scripts/update_meta.py` and re-run it. It enforces
> the 60 and 140 to 160 character limits and refuses to run if you break them.
>
> **To change the figures:** edit the `neighborhood_stats` view. Do not compute medians in JavaScript.
>
> **What would break it:** renaming a column in `neighborhood_stats`, because PostgREST exposes the
> view's columns directly and the page would 400 with no deploy involved. Removing the `select` grant
> on the view, which gives a 404. Setting `minHomesForMedian` below 8, which puts medians computed from
> 5 homes on a public page.

### 4. The capstone artifact

A page titled **"4 weeks, what I can now do"**, linking the other 6 explainer pages.

**It has to carry its own evidence.** One section per skill, each with the query or the code you wrote,
the number it produced, and **one sentence on what you got wrong first.**

That last part is what makes it credible. "I learned about NULL" is a claim. "I reported 104 homes as
not-Kendall when the answer was 387, because `<>` drops NULLs" is evidence that you met the problem.

---

## 1:30 to 2:10, Walk through

### Part 1: the pre-deploy checklist

```
Cmd/Ctrl+Shift+F across the repo, search for each of:
    noindex
    service_role
    SUPABASE_DB
    RENTCAST_API_KEY
```

Every hit must be in a comment, a doc, or `.env.example`. **A hit in anything a browser downloads is
an incident, not a note.**

Then:

```bash
python cove/scripts/update_meta.py --check
python cove/scripts/build_sitemap.py
```

Then the Source Control panel: empty. Commit anything that is not.

### Part 2: deploy

**On your fork, GitHub Pages is the simplest route and needs no account anywhere else.**

1. Your fork, **Settings**, **Pages**.
2. Source: **Deploy from a branch**, branch `main`, folder `/docs` or `/` as you prefer.
3. Save. Wait 2 minutes. The URL appears on that page.

**Gotcha 8: Pages serves from a subpath** (`username.github.io/cove-analyst-bootcamp/`), so your
absolute canonical URLs will be wrong for it. That is fine for the exercise, and it is also a real
lesson: `BASE` has to match where the site actually lives, which is why it is a constant in one place.

Then verify, in the browser:

- [ ] The page loads
- [ ] 12 cards render
- [ ] No horizontal scroll at 320px
- [ ] The theme follows the system setting
- [ ] `/sitemap.xml` and `/robots.txt` both load
- [ ] View source: the metadata block is there, with no `TODO` left

### Part 3: the documents

Write all 4. The dictionary skeleton comes from the query in week 2 day 5. The gap measurements come
from this:

```sql
select
    count(*)                            as rows,
    count(*) - count(zip_code)          as missing_zip,
    count(*) - count(latitude)          as missing_coords,
    count(*) - count(bedrooms)          as missing_beds,
    count(*) - count(bathrooms)         as missing_baths,
    count(*) - count(square_footage)    as missing_sqft,
    count(*) - count(days_on_market)    as missing_dom,
    count(*) - count(hood)              as missing_hood,
    count(*) - count(listing_office)    as missing_office,
    count(*) - count(mls_number)        as missing_mls
from rental_listings;
```

**That one row is the most useful thing in the dictionary**, because it turns "this column can be
NULL" into "this column IS NULL 283 times out of 400".

### Part 4: read your log back

Open `my-answers/log.md`. 20 entries, 60 lines, written by you on 20 different days.

Read all of it, then answer in writing:

1. Which "still fuzzy" lines from week 1 are now obvious?
2. Which are **still** fuzzy? Those are your next 2 weeks.
3. What is the single most expensive mistake you made, and what stops you repeating it?
4. Name one thing you can do today that you could not on day 1, and name the specific query or script
   that proves it.

**This is not reflection for its own sake.** Question 2 is your study plan and question 4 is what you
say in an interview.

---

## 2:10 to 2:40, Your turn

`week-04-cove-ship-it/exercises/day-05.md`.

1. Run the full pre-deploy checklist. Record every hit on the 4 search terms and classify each as fine
   or an incident.
2. Deploy. Record the URL and run the 6 point verification list.
3. Deliberately deploy a dirty tree (change a file, do not commit, deploy). Then answer: what is live,
   what commit does it correspond to, and how would you roll back? In a comment, say why the rule
   exists.
4. Check both `/neighborhood` and `/neighborhood.html`. If both return 200, say what the SEO
   consequence is and what the fix would be.
5. Finish `docs/data-dictionary.md`: 21 columns, with the gaps **measured**, not described.
6. Write `docs/provenance.md`: every number on the neighborhood cards, with its query, population,
   exclusions and as-of date. **At least 6 figures.**
7. Write the handover note, under 300 words, including the 3 things that would break the feature.
8. Re-run the responsive checklist from day 1 on the deployed page. Compare it to Monday's baseline.
9. Read your 20 log entries and answer the 4 questions in writing.
10. **The capstone.** Publish the artifact: "4 weeks, what I can now do", linking the other 6 pages.
    One section per skill, each carrying the query or code you wrote, the number it produced, and what
    you got wrong first. Then the honest section: name 3 things you still cannot do.

---

## 2:40 to 2:55, Check yourself

`solutions/day-05.md` has a worked data dictionary, a worked provenance page, and a worked handover
note.

### Common mistakes

| What you did | Why it costs you |
| --- | --- |
| Deployed a dirty tree | Nothing in git matches production. No rollback, no reproduction |
| Deployed then committed | The same problem, with a smaller window |
| Did not grep for `noindex` | The whole site gone from Google for weeks |
| Did not grep for secrets | A key in a browser bundle. Rotation, not deletion |
| Shipped with `TODO` in the title | A title that says TODO in search results |
| A data dictionary that restates the schema | No value. The database already said that |
| Described the gaps instead of measuring them | "Can be NULL" is not "is NULL 283 times" |
| A provenance page with no as-of dates | Unauditable in 3 weeks |
| Connected a domain without asking | Changed DNS, possibly broke email, visible to everyone |
| A handover note with no "what would break it" | The next person finds out by breaking it |
| A capstone with claims and no evidence | Indistinguishable from someone who read a blog post |
| Skipped reading the log | Lost the only record of what was hard, which is the study plan |

### Gotcha review

1. Why must you never deploy a dirty tree? Name 3 consequences.
2. What does an immutable deployment buy you?
3. Both `/homes` and `/homes.html` return 200. What is the problem?
4. What makes a data dictionary worth keeping?
5. What are the 4 things you grep for before every deploy?
6. Which actions need the owner's approval, and why is "I could technically do it" not enough?
7. What makes a capstone credible rather than a claim?

---

## 2:55 to 3:00, Done when

- [ ] All 10 exercises done
- [ ] The page is deployed and the 6 point verification passes
- [ ] The pre-deploy checklist run, with every search term hit classified
- [ ] `docs/data-dictionary.md`: 21 columns, gaps measured
- [ ] `docs/provenance.md`: at least 6 figures, each with a query and a date
- [ ] The handover note written, under 300 words, with 3 breakage risks
- [ ] 20 log entries read, 4 questions answered in writing
- [ ] The capstone artifact published, with evidence and an honest limits section

---

## The 4 weeks, assessed

Close everything. The test is whether you can do each of these **unaided**. Full rubric in
[docs/09-assessment.md](../../docs/09-assessment.md).

| Week | Unaided, you can |
| --- | --- |
| 1 | Write a filtered, grouped, joined query with a CTE and predict its row count before running it. Explain why a filter and its opposite do not sum to the table |
| 2 | Read an `EXPLAIN` plan and name the index it used. Explain why a median is not an average, and when a group is too small to quote |
| 3 | Call a paged REST API, upsert into Postgres, handle a 429, and prove running it twice changed nothing |
| 4 | Ship a responsive feature, give it correct metadata, and produce evidence about what Google can and cannot see |
| All | Answer any question about Cove's homes from the database, and say in the same breath what the number excludes and how fresh it is |

**That last row is the job.** The SQL was the easy part.

### Where to go next

Pick one, not three:

1. **SQL depth.** Window frames, recursive CTEs, `lateral` joins, query plans on real production data.
2. **The data engineering direction.** Scheduling, incremental loads, dbt, testing data rather than code.
3. **The product analytics direction.** The quiz dataset once Sheets is connected, funnel analysis,
   cohorts, and the honest version of attribution.
4. **The thing Cove actually needs next.** Source the market sizing with real Census and ACS figures,
   replacing the editorial estimates in the strategy book. The business asked for it in week 3 and
   nobody has done it.

Option 4 is the one that gets you noticed, and you are now the only person equipped to do it.
