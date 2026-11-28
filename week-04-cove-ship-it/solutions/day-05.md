# Week 4, Day 5 solutions: deploy, document, hand over

Worked examples of the 4 documents. Yours will differ in content and must match in structure.

---

## 1. The pre-deploy grep, and how to classify a hit

Searching the whole repo for the 4 terms, every hit falls into one of 3 buckets:

| Bucket | Example | Verdict |
| --- | --- | --- |
| A comment or a doc explaining the risk | `docs/06-seo-and-search-console.md` mentioning `noindex` | **Fine** |
| `.env.example` naming a variable with no value | `RENTCAST_API_KEY=` | **Fine** |
| A real value in anything a browser downloads | a key in `config.js`, `cards.js`, or any HTML | **Incident** |

**The word "incident" is deliberate.** A secret that has reached a browser is leaked, and the response
is **rotation**, not deletion. Removing the line stops future visitors seeing it and does nothing about
the people and crawlers who already have it. Also: if it was ever committed, it is in the git history
forever, so `git rm` is not a fix either.

**And "I did not add one" does not satisfy the check.** You are asking whether anything **currently**
in the browser bundle is a secret, including something added by someone else or copied in from a
snippet. It takes 10 seconds.

---

## 3. Deploying a dirty tree

What is live: **the working copy of one laptop at one moment.**

| Question | Answer |
| --- | --- |
| What commit does production correspond to? | **None.** No commit contains these bytes |
| How would you roll back? | You cannot. There is nothing to roll back **to** |
| How would you reproduce a bug? | Only on that laptop, and only until it is edited again |
| What is in `main`? | Something different from production, and nobody knows by how much |

That is the whole case. 3 consequences, and the third is the one that gets you:

1. **No rollback.** The previous deploy is a snapshot you can point at; the current one has no
   ancestor in version control.
2. **No reproduction.** A bug report is unanswerable, because the code that produced it exists in one
   place and may already be gone.
3. **Silent divergence.** The next person deploys from `main` and **reverts your fix** without knowing
   there was one. This is how the same bug gets fixed 3 times.

The order is `commit -> push -> deploy`, and the gap between deploy and commit is exactly where
unreproducible production states live.

**And it is always a small change.** Nobody hand-deploys a feature. They hand-deploy a 1 line CSS fix
at 6pm, and 3 weeks later production differs from `main` for a reason nobody can name.

---

## 4. Both paths returning 200

If `/neighborhood` and `/neighborhood.html` both return 200 with identical content, that is **2 URLs
with the same content**, competing with each other. Google picks one, splits any accumulated signal
between them, and may well choose the `.html` version, which is not the one you have been linking to.

**The fix is a 301, not a canonical.** A canonical is a hint; a 301 is an instruction, and it also
means a human who finds the old URL lands on the right one.

The check is 2 requests, and it belongs in the pre-deploy list. Same question for trailing slashes:
`/homes` and `/homes/` are different URLs to Google, so pick one, canonical to it, and link to it
internally everywhere.

---

## 5. The data dictionary, worked rows

The format, and the reason the last column is the only one with value:

| Column | Type | Null | Meaning | Source | Known gaps, **measured** |
| --- | --- | --- | --- | --- | --- |
| `id` | text | no | RentCast's own listing ID. The primary key, which is why reloading never duplicates a home | `id` | None. Primary key, so unique by construction |
| `formatted_address` | text | no | Full street address as RentCast formats it | `formattedAddress` | Not normalised. Not safe as a join key |
| `city` | text | no | City as RentCast reports it | `city` | **Not** the same as `hood`. 18 distinct values in the sandbox |
| `zip_code` | text | yes | Postal code | `zipCode` | Arrives padded with spaces on 6 of 250 sampled. Stripped by the loader |
| `latitude`, `longitude` | numeric | yes | Coordinates for the map | `latitude`, `longitude` | Absent on some listings: no map pin. **Never** defaulted to 0,0 |
| `property_type` | text | no | House, Townhome or Villa. **Enforced by a check constraint** | `propertyType` | 10 of 250 sampled arrive as `Condo` and are rejected by the loader, 4% of every pull |
| `bedrooms` | integer | **yes** | Bedroom count | `bedrooms` | **NULL on 22 of 250 sampled.** No per-room figure for those homes |
| `bathrooms` | numeric | yes | Bathroom count, half-steps allowed | `bathrooms` | Frequently absent. A 0 would read as "a home with no bathroom" |
| `square_footage` | integer | yes | Interior area | `squareFootage` | **The key is absent entirely on 14 of 250**, not null. Self-reported and unverified |
| `price` | integer | no | Asking rent for the **whole home**, per month, whole dollars | `price` | **NULL on 8 of 250 sampled**, rejected by the loader. Asking, not achieved. Can move between pulls |
| `days_on_market` | integer | yes | Days listed, **as computed by RentCast at pull time** | `daysOnMarket` | **Goes stale 1 day per day.** Compute from `listed_date` instead, and say so |
| `listed_date` | date | yes | When the listing went up | `listedDate` | **Empty on every record in the sampled payload.** Derived in the sandbox |
| `status` | text | no | Active or Inactive, as of the last pull | `status` | 36 of 400 are Inactive. `homes_for_rent` excludes them |
| `hood` | text | **yes** | Cove's editorial neighborhood slug | **none, assigned by Cove** | **NULL on 283 of 400 (production: 5,998 of 7,199).** Any neighborhood figure covers 29% of listings |
| `listing_office` | text | yes | The listing brokerage | `listingOffice.name` | **The nested object itself is NULL on 8 of 250.** Some listings are by owner |
| `mls_number` | text | yes | MLS reference | `mlsNumber` | Not every rental is on the MLS |
| `raw` | jsonb | yes | The complete RentCast record as received | the whole payload | Keep it. The day a column looks wrong, the answer is in here |
| `created_at` | timestamptz | no | When Cove first saw this listing | database default | **The loader must never write this**, or the first-seen date resets every pull |
| `updated_at` | timestamptz | no | When the loader last touched the row | `now()` in the upsert | Moves on every pull whether or not anything changed |

**The counting query that produced the gap numbers** is in the week 2 day 5 solution. **That one row is
the most useful thing in the dictionary**, because "this column can be NULL" is a schema fact the
database already tells you, and "this column IS NULL 283 times out of 400" is a warning.

---

## 6. The provenance page, worked

| Figure | Value | Query | Population | Excludes | As of |
| --- | --- | --- | --- | --- | --- |
| Median whole-home rent | $4,075 | `percentile_cont(0.5) within group (order by price)` on `homes_for_rent` | 364 Active listings | 36 Inactive. Asking, not achieved | page load; listings as fresh as the last pull |
| Median rent per room | $1,225 | same, on `per_room` | 364 Active | Homes with no bedroom count. Assumes every bedroom is rentable | same |
| Kendall median per room | $983 | `neighborhood_stats` | 11 Active **tagged** homes | 283 untagged listings | same |
| Neighborhoods with a quotable median | 9 of 12 | `homes >= 8 and median_per_room is not null` | 12 mapped neighborhoods | Aventura (5), Coconut Grove (6), Morningside (0) | same |
| Homes with 3 or more bedrooms | 78% | `count(*) filter (where beds >= 3)` | 364 Active | Inactive homes | same |
| Median days on market | 42 | `percentile_cont(0.5)` on `current_date - listed_date` | 364 Active | Computed from `listed_date`, **not** RentCast's stored value, which goes stale | computed at query time |
| Cheapest room | $905 | `min(per_room)` on `homes_for_rent` | 364 Active | A 6 bedroom house at $5,400, not a cheap house | same |

**Why this page is the thing that makes you trustworthy.** Not the numbers: the fact that every one of
them has an auditable line behind it. When somebody challenges a figure in 3 weeks, you open this
instead of re-deriving it and hoping you get the same answer.

Note the 2 rows where the "Excludes" column is doing the real work: the per-room median quietly
excludes homes with no bedroom count, and the Kendall figure quietly excludes 71% of the database.
Those are the 2 figures somebody will misquote.

---

## 7. The handover note, 280 words

> **Neighborhood cards.** `cove/web/neighborhoods.html` plus `cards.js`. Reads the
> `public.neighborhood_stats` view through Supabase's REST API using the publishable key. 12 cards, one
> per mapped neighborhood, each showing the count of Active homes and the median price per room.
>
> **The suppression rule.** A neighborhood needs 8 or more listed homes **and** a non-null median
> before a figure is shown. The threshold is `minHomesForMedian` in `config.js`. Below it, the card
> shows the count and "too few listings to quote a typical price yet". A neighborhood with 0 homes
> shows 0 and "no homes listed here yet". **These are 3 different messages on purpose**: "no supply" and
> "some supply we will not generalise from" are different facts, and a host reading the page reacts
> differently to each.
>
> **Figures cover tagged homes only**, currently 117 of 400 sandbox listings and 1,201 of 7,199 in
> production. The provenance line under the cards says so, and it is **computed from the data**, not
> typed, so it updates itself when supply moves.
>
> **To change the copy:** edit the `PAGES` dict in `scripts/update_meta.py` and re-run it. It enforces
> the 60 character title and 140 to 160 character description limits and refuses to run if you break
> them. It is idempotent.
>
> **To change the figures:** edit the `neighborhood_stats` view. **Do not compute medians in
> JavaScript**, or there will be 2 definitions within a month.
>
> **The 3 things that would break it.** One, renaming a column in `neighborhood_stats`: PostgREST
> exposes the view's columns directly, so the page 400s with no deploy involved and no warning. Two,
> removing the `select` grant on the view, which gives a 404 on a view that visibly exists. Three,
> setting `minHomesForMedian` below 8, which puts medians computed from 5 homes on a public page.
>
> **Tests:** `node week-04-cove-ship-it/solutions/test_cards.js`, 22 assertions, no browser needed.

---

## 10. What makes the capstone credible

The structure that works:

```
## Week 1: I can interrogate a database honestly

The query I wrote:
    [the 3 stage CTE from day 5, pasted]

What it returned: 11 rows, Kendall cheapest at $983 per room.

What I got wrong first: I reported 104 homes as "not Kendall" when the answer
was 387, because <> drops NULLs and I did not notice that 13 + 104 was 117
rather than 400.
```

**The "got wrong first" line is the whole thing.** Without it the page is indistinguishable from
someone who read a blog post. With it, a reader can tell you met the problem, because nobody invents
that specific mistake.

And the honest limits section at the end, naming 3 things you still cannot do. Three reasons it
belongs there:

1. It is true, and the alternative is a page that overstates and gets found out in an interview.
2. Naming a gap precisely is itself evidence of competence. "I have never tuned a query on a table
   larger than 200,000 rows" is a sentence only someone who understands the problem can write.
3. It is your study plan, already written.
