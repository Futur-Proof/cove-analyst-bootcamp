# Week 4, Day 3 solutions: SEO, metadata and structured data

The working scripts are `cove/scripts/update_meta.py` and `cove/scripts/build_sitemap.py`. These are
the answers to the reasoning parts.

---

## 1. The refusal message

```
metadata failed validation:
  neighborhoods.html: description is 134 characters, want 140 to 160
```

**Why failing beats truncating.** A truncated description is still a description: it goes live, it
reads almost right, and nobody ever finds out the last clause was cut. A refusal stops the deploy and
names the page and the number, so the only possible next action is to fix the copy.

The general principle, and it applies to everything you build: **when a program cannot do what it was
asked, it must say so rather than do something approximate.** The approximate version is the one that
survives to production, because nothing complains.

Note the script also does not truncate **and** warn, which is the tempting middle option. A warning in
a terminal that scrolled 40 lines ago is the same as silence.

---

## 4. Each tag, and the step it affects

| Tag | Step | What it does |
| --- | --- | --- |
| `<title>` | **Index** | The strongest single on-page signal of what the page is about. Also the blue link, so it affects clicks too |
| `meta description` | **None of the 3** | Not a ranking signal. It is the grey text under the link, so it decides whether a human clicks |
| `link rel=canonical` | **Index** | Names the one real URL, so 4 variants do not compete. The highest-value tag on the list |
| `meta viewport` | **Rank** | Without it the page is marked not mobile friendly, which is a ranking input |
| `og:title` | **None of the 3** | The preview card in iMessage, WhatsApp, Instagram, Slack |
| `og:description` | **None of the 3** | Same |
| `og:image` | **None of the 3** | Same. Needs to be absolute, 1200x630 or larger, under 1MB |
| `og:url` | **None of the 3** | Which URL the social preview links to. Must match the canonical |
| `twitter:card` | **None of the 3** | Asks for the large image format rather than the small one |

**The thing worth noticing: 6 of the 9 affect none of Google's 3 steps.** They are there because for a
consumer brand in month one, links pasted into messaging apps are more traffic than search. Knowing
which tags do which job is what stops you reporting "we improved SEO" when you improved share cards.

---

## 5. The sitemap, and the missing neighborhood

```
lastmod from the data: 2026-11-28
4 static pages + 11 neighborhoods with at least 1 home = 15 URLs
```

**Morningside is missing**, because it has 0 listings.

**The soft 404 risk, in plain words:** if I submit `/neighborhood#morningside` I am asking Google to
index a destination whose own content says "No homes listed here yet". The URL returns 200, so it is
not a real 404, but there is nothing on it worth storing. Google's name for that is a **soft 404**: it
looks successful and it is empty.

One of those is harmless. The consequence is cumulative: a sitemap where a meaningful share of entries
lead to empty destinations teaches Google that this sitemap is a poor guide to what is worth crawling,
and the pages that **do** have content get crawled less eagerly.

Which is also why `lastmod` has to be true. Ours comes from `max(updated_at)` in `rental_listings`, a
real fact about when the content changed. Setting it to today on every deploy trains Google to ignore
the field, and then you have lost a signal for nothing.

---

## 6. `robots.txt`

```
User-agent: *
Allow: /
Disallow: /api/
Sitemap: https://findacove.com/sitemap.xml
```

**Can `/quiz` still appear in Google if you `Disallow` it? Yes.**

`robots.txt` controls **crawling**, not indexing. The bot obeys you and does not fetch the page. But if
other pages link to `/quiz`, Google knows the URL exists, and it can list it in results **with no
description**, because it never saw any content. Users see a bare URL with no snippet, which looks
broken and is worse than either extreme.

**What actually keeps it out:** `<meta name="robots" content="noindex">` on the page itself.

**Why doing both is self-defeating:** the bot has to **fetch the page to read the `noindex` tag.** If
`robots.txt` forbids fetching it, the tag is never seen, and the URL can stay listed indefinitely.
Blocking and noindexing the same page produces exactly the outcome you were trying to avoid.

Pick one:

- **`noindex`** for "do not list this page". Allow the crawl.
- **`robots.txt`** for "do not waste crawl budget here", on things that are not pages at all, like
  `/api/`.

---

## 8. Build-time JSON-LD, and what it buys you

Client-side JSON-LD has the same visibility problem as the cards: it exists only after JavaScript runs.
Google usually renders JavaScript, in a second pass, with no guarantees about when or whether.

Generating it at build time, into the HTML, buys 3 things:

1. **It is in the first response.** No second pass, no rendering budget, no uncertainty.
2. **Social scrapers see it.** They do not run JavaScript at all, ever.
3. **It is in your repo**, so it is reviewable in a diff and testable without a browser.

What it costs: the values are as fresh as the last build. For neighborhood counts that change twice a
month when a pull lands, that is correct behaviour rather than a compromise, and the build can be
triggered by the loader.

The shape: a small script that queries `neighborhood_stats`, builds the dict, `json.dumps` it, and
writes it into the HTML between marker comments, exactly like `update_meta.py` does. **Never assemble
JSON as a string:** one trailing comma makes the whole block invalid and Google silently ignores it,
with no error anywhere.

---

## 9. What a crawler sees on its first pass

With JavaScript disabled:

| Visible | Not visible |
| --- | --- |
| `<title>` and the whole metadata block | All 12 cards |
| `<h1>Miami neighborhoods for shared houses</h1>` | Every median and every count |
| The lede paragraph | The provenance line |
| The Cove logo and header | The JSON-LD, if it is client-side |
| The string "Loading neighborhoods..." | |

So the page is indexable **for its topic** and not **for its content**. Google can learn that Cove has
a page about Miami neighborhoods for shared houses. It cannot learn that Kendall's median room is
$983, which is the thing somebody would actually search for.

**And the string "Loading neighborhoods..." is in the indexable text**, which is a small, real problem:
it is one of the few content phrases a crawler sees on the first pass.

---

## 10. The report

**What is now indexable, and what I did.** All 4 pages have a unique title under 60 characters, a
description in the 140 to 160 range, an absolute canonical, and Open Graph tags for the share preview.
These are generated by `scripts/update_meta.py` from a single dict, which enforces the length limits
and refuses to run rather than truncating. `sitemap.xml` and `robots.txt` are generated from the
database by `scripts/build_sitemap.py`: 15 URLs, being the 4 pages plus the 11 neighborhoods that
actually have listings. Morningside is deliberately excluded because a URL leading to "no homes listed
here yet" is a soft 404 and submitting several of them makes Google trust the whole sitemap less.
`lastmod` comes from `max(updated_at)` in `rental_listings`, so it is a real date. There is structured
data describing the neighborhood list. None of this is a ranking change; it is the work that makes
ranking possible at all.

**What is not indexable, and why.** The listings themselves. `/homes` fetches all 7,199 records from
PostgREST **in the browser**, so the HTML Google receives contains an empty container. The neighborhood
cards have the same shape: the page's topic is indexable, its figures are not. I confirmed this by
disabling JavaScript and reading what remains, and tomorrow I will confirm it with Google's own
rendered HTML in Search Console. Google does usually execute JavaScript on a second pass, but it is
not guaranteed, it is not prompt, and we are relying on it for the only content a visitor would search
for. Practically: somebody searching "3 bedroom house to share Coral Gables" has nothing of ours to
find, because the page that could answer them does not contain the answer in its HTML.

**What it would take to fix it.** Three options, cheapest first. **One**, put a static summary in the
HTML for each neighborhood: a sentence of editorial copy and the headline figure, generated at build
time by the loader. About a day of work, and it makes the figures indexable immediately. **Two**, give
each neighborhood its own real URL rather than an anchor, with its own title, description and a
paragraph of distinct editorial text. An anchor is not a separate page to Google. This is 12 real
pages, so it is as much a writing job as an engineering one, and it is the option that would actually
earn traffic for "shared house in Coral Gables". **Three**, server-render or pre-render `/homes`, which
is the largest change: it means giving up the no-build-step static site that currently makes deploys
trivially safe. **My recommendation is option 1 this month and option 2 next**, and option 3 only if
listing-level search traffic turns out to matter, which we cannot know until options 1 and 2 have been
measured. On timescales: new pages are typically crawled within days and indexed within a week or two,
and any ranking effect is a matter of months and depends on what competitors publish. I am not going
to put a date on a ranking.
