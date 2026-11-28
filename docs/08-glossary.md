# Glossary

Every term the course uses, in one line each, with the lesson that introduces it.

## SQL

| Term | Means | First used |
| --- | --- | --- |
| **Aggregate** | A function that collapses many rows into one value: `count`, `sum`, `avg`, `min`, `max` | W1 D3 |
| **Alias** | A temporary name for a column or table in one query, with `as` | W1 D1 |
| **Anti-join** | A `left join` plus `where <right column> is null`, keeping only the non-matches | W1 D4 |
| **Cardinality** | How many distinct values a column has, or how many rows a join produces per input row | W1 D4 |
| **Cast** | Converting a value's type, written `price::numeric` | W1 D1 |
| **CTE** | Common Table Expression. A named subquery declared with `with`, read top to bottom | W1 D5 |
| **Check constraint** | A rule the database enforces on every row, such as `property_type in ('House',...)` | W2 D5 |
| **Composite index** | An index on 2 or more columns, usable only from its leading column onwards | W2 D4 |
| **Correlated subquery** | A subquery that references the outer query, so it runs conceptually per outer row | W1 D5 |
| **Derived table** | A subquery in `from`, which must have an alias | W1 D5 |
| **`EXPLAIN`** | Shows the plan the database will use. `EXPLAIN ANALYZE` runs it and shows real timings | W2 D4 |
| **Expression index** | An index on a computed value, such as `date_trunc('month', d)` | W2 D4 |
| **`filter`** | A per-aggregate condition: `count(*) filter (where beds >= 3)`. SQL's `COUNTIF` | W1 D3 |
| **Foreign key** | A column whose values must exist in another table. `references neighborhoods(slug)` | W2 D5 |
| **Frame** | Which rows a window function sees: `rows between 3 preceding and current row` | W2 D1 |
| **`group by`** | Buckets rows and computes aggregates per bucket. A PivotTable's Rows field | W1 D3 |
| **`having`** | Filters **groups**, after `group by`. `where` filters rows, before it | W1 D3 |
| **Idempotent** | Running it twice has the same effect as running it once | W3 D5 |
| **Index** | A sorted structure that finds rows without reading every one | W2 D4 |
| **`Index Cond`** | In a plan: the index **found** the matching rows. What you want | W2 D4 |
| **`Filter`** (in a plan) | Rows were fetched and then discarded. Wasted work | W2 D4 |
| **Inner join** | Keeps only rows matching on both sides. **A filter in disguise** | W1 D4 |
| **Interquartile range** | q3 minus q1. The honest measure of spread for skewed data | W2 D2 |
| **`lag` / `lead`** | Window functions giving the previous or next row's value | W2 D1 |
| **Left join** | Keeps every row from the first table, with NULLs where there is no match | W1 D4 |
| **Materialized view** | A view whose result is **stored**, so it is fast and goes stale until refreshed | W2 D5 |
| **Median** | The middle value. `percentile_cont(0.5) within group (order by x)` | W2 D2 |
| **`nullif(x, 0)`** | Returns `x` unless it is 0, in which case NULL. Guards against divide-by-zero | W1 D1 |
| **NULL** | Unknown. Not 0, not empty. Never equal to anything, including NULL | W1 D2 |
| **Ordered-set aggregate** | An aggregate needing its input sorted, hence `within group (order by ...)` | W2 D2 |
| **Partial index** | An index with a `where` clause, so it only contains the rows you query | W2 D4 |
| **`partition by`** | `group by` for a window function. Splits rows without collapsing them | W2 D1 |
| **Primary key** | The column that uniquely identifies a row. What makes upsert possible | W2 D5 |
| **Right skew** | A long tail of high values. Mean > median, always. Rent, income, time on market | W2 D2 |
| **Row-level security (RLS)** | The database decides which **rows** a role may see | W2 D5 |
| **`row_number` / `rank` / `dense_rank`** | Ranking window functions, differing only on ties | W2 D1 |
| **Scalar subquery** | A subquery returning exactly one value, usable anywhere a value is allowed | W1 D5 |
| **Seq scan** | Reading every row. Correct when you need most of them | W2 D4 |
| **Surrogate key** | A generated key (`bigserial`) rather than one from the source | W2 D5 |
| **Survivorship bias** | A trend caused by which rows still exist, not by what happened | W2 D3 |
| **Temp table** | A real table that exists only for your session | W1 D5 |
| **Upsert** | `insert ... on conflict (key) do update`. Insert, or refresh if it exists | W2 D5 |
| **View** | A saved query that behaves like a table. Stores nothing, always current | W2 D5 |
| **Window function** | Computes across rows **without collapsing them**, with `over (...)` | W2 D1 |

## Python

| Term | Means | First used |
| --- | --- | --- |
| **Comprehension** | `[f(x) for x in xs if cond]`. A filter and a map in one line | W3 D2 |
| **`Counter`** | A dict that counts. `most_common()` is a group-by-and-order-by | W3 D2 |
| **Dict** | Keys to values. One row of data with named fields. How JSON arrives | W3 D2 |
| **Docstring** | A string at the top of a function or file, documenting it | W3 D2 |
| **f-string** | `f"{name}: {value:,}"`. String interpolation with formatting | W3 D1 |
| **`.get()`** | Dict lookup returning `None` instead of raising `KeyError` | W3 D2 |
| **Immutable** | Cannot be changed in place. Strings and tuples are | W3 D1 |
| **`None`** | Absent. Python's NULL. `None + 1` is a `TypeError` | W3 D1 |
| **Mutable default** | `def f(rows=[])`. Created once, shared by every call. Always a bug | W3 D2 |
| **Set** | Unique values, with instant membership tests | W3 D2 |
| **Truthiness** | `0`, `""`, `[]` and `None` are falsy. Which is why `if price:` is a bug | W3 D1 |
| **Virtual environment** | A private package folder for one project | Setup |

## pandas

| Term | Means | First used |
| --- | --- | --- |
| **DataFrame** | A table in memory: named, typed columns and indexed rows | W3 D4 |
| **`dropna=False`** | Keeps NULL keys in a `groupby`. **Not the default**, and that is dangerous | W3 D4 |
| **`Int64`** | pandas' nullable integer type. Capital I. Stops nulls promoting to float | W3 D4 |
| **`json_normalize`** | Flattens nested JSON into columns. The best reason to have pandas | W3 D4 |
| **`melt`** | Columns into rows. The operation SQL finds awkward | W3 D4 |
| **NaN** | pandas' missing number. `nan != nan`, like SQL's NULL | W3 D4 |
| **Series** | One column. `df["x"]` is a Series, `df[["x"]]` is a DataFrame | W3 D4 |
| **`SettingWithCopyWarning`** | Your assignment may have done nothing. Use `.loc` | W3 D4 |
| **`validate="many_to_one"`** | Raises if the right side's merge key is not unique | W3 D4 |

## APIs and the web

| Term | Means | First used |
| --- | --- | --- |
| **API** | A menu of requests a service accepts | W3 D3 |
| **Backoff** | Waiting longer after each retry. `2 ** attempt` gives 2, 4, 8 seconds | W3 D3 |
| **Endpoint** | One URL on that menu | W3 D3 |
| **`fetch`** | The browser's HTTP client. **Does not throw on a 404** | W4 D2 |
| **Header** | Extra lines sent with a request. API keys travel here, never in the URL | W3 D3 |
| **JSON-LD** | Structured data in a `<script type="application/ld+json">` block | W4 D3 |
| **Pagination** | Fetching results in pages with `limit` and `offset` | W3 D3 |
| **PostgREST** | Supabase's auto-generated REST API over your tables and views | W4 D2 |
| **Publishable key** | Safe in a browser, because row-level security limits it | W3 D3 |
| **Quota** | How many requests you are allowed. RentCast: about 50 a month | W3 D3 |
| **Rate limit (429)** | Slow down. The only 4xx worth retrying | W3 D3 |
| **`service_role` key** | Bypasses row-level security. **In a browser it is an incident** | W3 D3 |
| **Status code** | 2xx fine, **4xx your fault**, **5xx theirs**, 429 yours but temporary | W3 D3 |

## SEO

| Term | Means | First used |
| --- | --- | --- |
| **Canonical** | The single real URL for a page. Absolute, always | W4 D3 |
| **Core Web Vitals** | LCP, INP and CLS, measured from real visitors | W4 D4 |
| **Crawl** | Step 1. A bot fetches your URL | W4 D3 |
| **Index** | Step 2. Google decides whether to store the page and what it is about | W4 D3 |
| **`noindex`** | Keeps a page out of the index. The bot must be **allowed** to crawl it to see this | W4 D3 |
| **Open Graph** | `og:` tags driving the preview card in iMessage, WhatsApp and Slack | W4 D3 |
| **Rank** | Step 3. Google orders indexed pages for a query | W4 D3 |
| **`robots.txt`** | Controls **crawling**, not indexing. The distinction catches everyone | W4 D3 |
| **Soft 404** | Returns 200 but looks empty, so Google declines to store it | W4 D4 |
| **Structured data** | Machine-readable description of what a page is | W4 D3 |

## UX

| Term | Means | First used |
| --- | --- | --- |
| **Breakpoint** | A width where the layout changes. Always `min-width`, chosen from content | W4 D1 |
| **`clamp()`** | `clamp(min, preferred, max)`. Type that scales and stops at both ends | W4 D1 |
| **CLS** | Cumulative Layout Shift. How much the page jumps while loading | W4 D4 |
| **Contrast ratio** | 4.5:1 minimum for body text | W4 D1 |
| **`gap`** | Space between grid or flex children. Always better than margins | W4 D1 |
| **LCP** | Largest Contentful Paint. When the biggest element finishes rendering | W4 D4 |
| **`minmax(260px, 1fr)`** | At least 260px, otherwise share the space. The whole responsive grid | W4 D1 |
| **Mobile first** | Design at 360px, then add complexity at wider sizes | W4 D1 |
| **Touch target** | Anything tappable. 44 x 44 pixels minimum, with gaps between | W4 D1 |
| **Viewport meta** | Without it a phone pretends to be 980px wide and zooms out | W4 D1 |

## Git, GitHub and tooling

| Term | Means | First used |
| --- | --- | --- |
| **Branch** | A parallel line of commits. One per lesson here | W1 D2 |
| **`Closes #7`** | In a PR description, closes issue 7 and moves the card on merge | W1 D4 |
| **Commit** | A saved snapshot with a message saying why. **Not the same as saving** | W1 D1 |
| **Diff** | The lines that changed. Red removed, green added | W1 D3 |
| **Dirty tree** | Uncommitted changes. **Never deploy from one** | W4 D5 |
| **Fork** | Your own copy of someone else's repo | W1 D1 |
| **`.gitignore`** | Files git must never save. Only protects what is not already committed | W1 D1 |
| **Immutable deployment** | A frozen snapshot with its own URL, so rollback is instant | W4 D5 |
| **Issue** | One unit of work, with a comment thread. Your Kanban cards are issues | W1 D5 |
| **`origin`** | The nickname for the remote you cloned from | W1 D3 |
| **Pull request** | "Please merge my branch", with a reviewable diff | W1 D4 |
| **Push** | Send your commits to GitHub. **Not the same as committing** | W1 D3 |

## Working with an agent

| Term | Means | First used |
| --- | --- | --- |
| **Artifact** | A published web page you build and keep updating as a mental model | W1 D1 |
| **`CLAUDE.md`** | Instructions for the agent in a repo. Steering with a file, not repetition | Setup |
| **Context window** | Everything the agent currently knows. It cannot see anything else | Fundamentals |
| **Grilling** | Having your plan attacked before reality attacks it | W4 D1 |
| **Handoff** | 5 lines written when you stop, so tomorrow costs 5 minutes not 45 | Fundamentals |
| **Mentor mode** | The agent explains, reviews and quizzes. It does not write your exercises | Setup |
| **Phased build** | One verifiable phase at a time, committed before the next starts | W4 D1 |
| **Spec** | Problem, outcome, done-when, out-of-scope, open questions. Written **before** building | W4 D1 |

## Cove

| Term | Means |
| --- | --- |
| **Cove** | A Miami housemate marketplace. Houses, townhomes and villas only, never apartments or condos |
| **`homes_for_rent`** | The public view: Active listings, public columns, `per_room` derived |
| **`hood`** | Cove's editorial neighborhood slug. NULL for 283 of 400 sandbox listings, 5,998 of 7,199 in production |
| **`neighborhood_stats`** | Counts and medians per mapped neighborhood. **Tagged homes only** |
| **`per_room`** | The whole home's rent divided by its bedroom count. The number Cove is actually about |
| **PostgREST** | How the browser reads Postgres with no custom server |
| **Provenance sentence** | The source, freshness and exclusions that must accompany every published figure |
| **RentCast** | The listing source. Secret key, local scripts only, about 50 requests a month |
| **`rentcast_pulls`** | The pull log. Reads as empty through the public key, by design |
| **Suppression rule** | A neighborhood needs 8+ listed homes before a median is quoted |
| **Untagged homes** | Listings outside the mapped neighborhoods. The most important number in the database |
