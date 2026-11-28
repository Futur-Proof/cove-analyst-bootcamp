# Week 4, Day 1 solutions: a worked spec

Your spec will differ. What must match is that every open question has a recommendation, every
"Done when" item is checkable, and the grilling found at least 5 real holes.

---

## 1. The scaffold questions

1. **Which 2 values in `config.js` are safe to be public?** `supabaseUrl` and
   `supabasePublishableKey` (`cove/web/config.js:21-22`). The URL is not a secret at all. The
   publishable key is safe **because row-level security decides what it can read**, not because it is
   obscure. `cove/sql/04-roles-and-rls.sql:36-41` grants `anon` `select` on 4 objects and nothing else,
   and the policy restricts even those to Active rows. The `service_role` key would be an incident
   because it **bypasses** RLS entirely.

2. **`minHomesForMedian`** defaults to 8 (`cove/web/config.js:26`). Decided in week 2 day 2: a median
   of 5 values is just the third value, so it moves hundreds of dollars when one listing changes. 8
   keeps 9 of 12 neighborhoods; a floor of 30 would keep none and there would be no feature.

3. **`setState` guarantees exactly one state is visible** (`cove/web/cards.js:30-35`). It matters
   because a page showing a spinner **and** an error at once is a page nobody trusts, and a page
   showing cards **and** "loading" looks broken even when it is finished.

4. **`escapeHtml` exists even though the names are trusted** (`cove/web/cards.js:92-100`) because the
   rule is "never interpolate untrusted data", and you keep it everywhere so you cannot forget where
   the boundary is. The day this page renders a host-submitted room title from the `room_listings`
   table, the habit is already in place and the vulnerability never exists. It is the same reasoning as
   `%s` placeholders instead of f-strings in SQL.

5. **`min-height: 190px` on `.card`** (`cove/web/cove.css:111`) reserves the space before the content
   arrives, so the grid does not jump when 12 cards populate. That is Cumulative Layout Shift, which is
   a measured Core Web Vitals failure and the most irritating thing a page can do to someone reading on
   a phone.

---

## 2 and 3. The data

12 rows. The NULLs that matter:

| Row | NULL columns | What the card must do |
| --- | --- | --- |
| Morningside | `median_price`, `median_per_room`, `median_days_on_market` | Show **0 homes**. Never 0 dollars, which would be a lie |
| Any hood where no home has a bedroom count | `median_per_room` only | Suppress, same as too-few. There is no figure to show |

**Note the asymmetry: `coalesce` the COUNT to 0, never the price.** A count of 0 is a true fact. A
price of 0 is not.

---

## 4. A worked spec

### The problem

Someone looking for a room in Miami has no idea which neighborhoods they can afford. The
`/neighborhood` page shows editorial walkability and quiet scores but no prices, so a visitor cannot
tell that a room in Kendall costs 39% less than one in Coral Gables. They guess, or they leave.

### The outcome

Each neighborhood card shows the number of homes currently listed there and the median price per room,
so a visitor can rank neighborhoods by what they can afford in under 10 seconds.

### Done when

- [ ] 12 cards render, one per mapped neighborhood
- [ ] Kendall shows `$983` and "across 11 homes"
- [ ] Aventura shows "5 homes" and "Too few listings to quote a typical price yet", and **no median**
- [ ] Morningside shows "0" and "No homes listed here yet"
- [ ] At 320px there is no horizontal scroll
- [ ] At 1440px there are 4 or more columns
- [ ] Readable in explicit light, explicit dark, and system-default themes
- [ ] With the API URL broken, the page shows the error state and a **working** Retry button
- [ ] With the API returning `[]`, the page shows the empty state, **not** the error state
- [ ] A provenance line under the cards names the population, the floor, the definition and the date
- [ ] Tab reaches every interactive element and the focus ring is visible
- [ ] `node solutions/test_cards.js` passes 22 of 22 against my `cards.js`

### Out of scope

The map. Filtering or sorting controls. Photos. A per-neighborhood detail page. Any change to the
`neighborhood_stats` view. Any change to the loader. Internationalisation. A theme toggle.

### Open questions, with recommendations

| Question | My recommendation |
| --- | --- |
| Minimum homes before quoting a median | **8.** Below that a median moves hundreds of dollars when one listing changes. 8 keeps 9 of 12 neighborhoods; 30 would keep none |
| Show a card for a neighborhood with 0 homes | **Yes.** It is mapped, it exists, and the empty card is a reason for a host to list. A blank or missing card looks broken |
| Median rent, or median rent **per room** | **Per room.** Cove sells rooms. Whole-home rent is a number nobody in the target market pays |
| Sort order | **Cheapest median per room first**, nulls last. It is the thing a budget-constrained visitor is scanning for |
| Does the page say "tagged homes only" | **Yes, in the provenance line.** Implying it covers all 7,199 listings would be the single most misleading thing on the page |
| As-of date | **Page load date**, since the view is live. Say so rather than implying a data freshness we do not have |

---

## 5. The grilling, and the decisions

**Hole 1: "A neighborhood could have 9 homes and still no median, if none of them have a bedroom
count. What renders?"**

Real, and it was the hole I would have shipped. Decision: `quotable()` gets **2** conditions, the
count floor and `median_per_room != null`. Without the second it renders `$NaN`. Proved with a test,
because the state cannot easily be produced in the database.

**Hole 2: "The page says 'median price per room'. Per listed room, or per bedroom?"**

Per **bedroom**, because that is the column we have. It assumes every bedroom is rentable and ignores
room size, so a 6 bedroom house with 2 box rooms shows the same per-room price as one with 6 good
ones. Decision: say "divided by its bedroom count" in the provenance line rather than the vaguer
"per room".

**Hole 3: "The figures cover tagged homes only. Where does the page say so, and would a visitor
understand what that excludes?"**

They would not, and I cannot fix that in a card. Decision: the provenance line says "homes tagged to a
Cove neighborhood, which is a minority of all listed homes". A visitor skims it; the person who
challenges the number reads it. Both outcomes are acceptable. Fabricating completeness is not.

**Hole 4: "If `neighborhood_stats` gains a column, does this page break?"**

No, because `fetchStats` names its columns. But if a column is **renamed**, PostgREST exposes the new
name immediately with no deploy, and the page 400s. Decision: note it in the handover as the single
most likely cause of a sudden break. Not fixable from the front end.

**Hole 5: "You said 'as of today'. As of the page load, or as of the last pull?"**

Different facts. The view is live, so counts are current to the second. But the **underlying listing
data** is only as fresh as the last RentCast pull, which is about twice a month. Decision: the date is
the page load date, and the handover records that listing freshness is a separate question answerable
from `rentcast_pulls`.

**Hole 6: "What if the view returns 12 rows but all of them have 0 homes?"**

Then every card is empty and the page is technically correct and useless. Decision: not handled in
this build, and recorded as out of scope. It would mean the loader had failed, and the right place to
catch that is the loader's own monitoring, not a card.

---

## 6. The phases

| Phase | Done when | Hours |
| --- | --- | --- |
| 1. Data | The PostgREST URL returns 12 rows with the right columns, confirmed in the browser address bar | 1 |
| 2. Render | 12 cards appear with real figures, correct at 320px and 1440px | 2 |
| 3. States | Loading, empty and error all reachable, all distinct, Retry works | 1 |
| 4. Honesty | The suppression rule works for all 3 cases, the provenance line is on the page, 22 tests pass | 2 |
| 5. Metadata | Title, description, canonical, Open Graph, JSON-LD, sitemap, robots | 2 |
| 6. Proof | Verified in Search Console, all 4 URLs inspected, evidence recorded | 2 |

Phase 4 is 2 hours because it includes writing the tests, and the tests are what make phases 2 and 3
verifiable at all. Every phase could be stopped after and demoed, which is the test.

---

## 9. What "median price per room" actually is

> The median asking rent for a whole home divided by its bedroom count, taken across the homes Cove
> currently lists in that neighborhood and nowhere else. It covers **Active** listings only, so it
> excludes homes no longer on the market. It covers homes **tagged** to one of Cove's 12 mapped
> neighborhoods, which is a minority of all listings, so it describes Cove's editorial coverage rather
> than the Miami market. Within that, it excludes any home with no recorded bedroom count, because
> there is nothing to divide by. It assumes every bedroom is rentable and ignores room size, so a 6
> bedroom house with 2 box rooms counts the same as one with 6 good rooms. It is **asking** rent, not
> achieved rent, and the underlying listings are only as fresh as the last RentCast pull, which is
> roughly twice a month. The figure itself is computed at page load.

**Where it goes:** a `.src` paragraph directly under the cards, in 13px muted text.

**What a visitor sees:** realistically, the first clause. That is fine, and the cut is deliberate: the
sentence exists for the person who challenges the number, not the person browsing. What must **not** be
cut is the population and the date, because those are the 2 things that make the figure
misinterpretable. Shortening it to "median rent per room across our listings" would read better and
would imply completeness we do not have.
