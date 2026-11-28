# Week 4, Day 3: SEO, metadata and structured data

**3 hours.** The page works for people. Today it starts working for machines.

Full reference: [SEO and Search Console](../../docs/06-seo-and-search-console.md). Read its first 2
sections before this lesson.

---

## 0:00 to 0:10, Why this matters at Cove

Cove is a consumer brand with no ad budget in year one. Which means the plan is content: neighborhood
guides, roommate agreement templates, "how to split rent fairly" posts. The strategy book says so
explicitly, and it says your analysis is what powers them.

None of that works if the pages cannot be found.

And there is a specific problem waiting for you. The `/homes` page fetches 7,199 listings from
PostgREST **in the browser**. The HTML that Google receives contains no listings at all. So the
question "can Google see Cove's inventory" has a real answer, and it is probably no.

Today you learn the 3 steps Google performs, you make every tag on the page point at the step it
actually affects, and you stop guessing.

---

## 0:10 to 1:00, Concepts

### The 3 steps, and why the distinction is the whole lesson

| Step | What happens | You control | Fails when |
| --- | --- | --- | --- |
| **1. Crawl** | A bot fetches your URL | `robots.txt`, the sitemap, internal links, the HTTP response | Blocked, orphaned, or erroring |
| **2. Index** | Google decides whether to store the page and what it is about | `<title>`, headings, visible text, `canonical`, structured data, `noindex` | Stored under the wrong topic, treated as a duplicate, or excluded |
| **3. Rank** | Google orders indexed pages for a query | Content quality, speed, mobile usability, links from elsewhere | You rank for a query nobody searches |

**A page can be crawled and not indexed. A page can be indexed and never rank.** Nearly every "our SEO
is broken" report is one of those 2 states, and the only way to tell which is Search Console, which is
tomorrow.

**If you cannot say which of the 3 steps a change affects, the change is cargo cult.** That is the test
to apply to every suggestion you will ever get about SEO, including from an agent.

### The tags, each doing exactly one job

```html
<!-- INDEX. The blue link in results, and the strongest single on-page signal
     of what this page is about. 50 to 60 characters, because Google truncates
     at about 600 pixels. Put the DISTINCT part first: a reader scanning 10
     results sees the first few words. -->
<title>Miami Neighborhoods for Shared Houses | Cove</title>

<!-- NOT a ranking signal. It is the grey text under the link, so it decides
     whether a human clicks. 140 to 160 characters. Write it as a promise. -->
<meta name="description" content="Compare 12 Miami neighborhoods on walkability, quiet and value, with live median rent per room from the real houses and townhomes Cove lists.">

<!-- INDEX, and the one that silently costs the most traffic. Names the single
     real URL for this page. Without it, /neighborhood, /neighborhood/,
     /neighborhood?ref=ig and findacove.com/neighborhood can be treated as 4
     pages competing with each other. ABSOLUTE, always. -->
<link rel="canonical" href="https://findacove.com/neighborhood">

<!-- RANK. Without it a phone pretends to be 980px and zooms out, and Google
     marks the page not mobile friendly. Most Cove traffic is mobile. -->
<meta name="viewport" content="width=device-width, initial-scale=1">

<!-- Not Google at all. These drive the preview card when the link is pasted
     into iMessage, WhatsApp, Instagram or Slack, which for a consumer brand in
     month one is more traffic than search. -->
<meta property="og:title" content="Find a roommate who feels like home">
<meta property="og:description" content="Compare Miami neighborhoods and browse real houses with rooms to share.">
<meta property="og:image" content="https://findacove.com/img/og-neighborhood.png">
<meta property="og:url" content="https://findacove.com/neighborhood">
<meta property="og:type" content="website">
<meta name="twitter:card" content="summary_large_image">
```

**Gotcha 1: there is no `keywords` tag on that list.** Google stopped using it in 2009. Anything that
suggests one is working from very old material, and that includes an agent that was trained on 2011
blog posts.

**Gotcha 2: a relative canonical is a bug with a delay.**
`<link rel="canonical" href="/homes">` resolves differently depending on the host serving it, so your
staging domain can canonicalise to itself. Always absolute, always built from one `BASE`.

**Gotcha 3: an `og:image` that is relative, behind auth, or under 1200x630 produces no preview card.**
Social scrapers do not run JavaScript and follow redirects badly. Absolute URL, at least 1200x630,
under 1MB.

### Generate the metadata, do not type it

4 pages x 8 tags is 32 strings, with 2 length limits and 2 URLs that must agree. Doing that by hand
means it is wrong somewhere within a month.

`cove/scripts/update_meta.py` holds the copy in one dict and:

1. **Enforces the limits.** It refuses to run and names the page and the length. When I first wrote the
   neighborhood description it was 134 characters and the script stopped with
   `description is 134 characters, want 140 to 160`. That is the behaviour you want: it did not
   truncate, it did not warn, it stopped.
2. **Builds every URL from one `BASE`**, so `canonical` and `og:url` cannot disagree.
3. **Is idempotent.** It replaces the block between 2 marker comments rather than appending, so
   running it 5 times leaves 1 block. Run it twice and `grep -c "cove:meta start"` is still 1.

**Gotcha 4: a metadata script that appends rather than replaces gives you 2 `<title>` tags**, and
Google picks one, usually not the one you wanted. Markers plus a regex replace, every time.

### `robots.txt` and the distinction that catches everyone

```
User-agent: *
Allow: /
Disallow: /api/
Sitemap: https://findacove.com/sitemap.xml
```

**`robots.txt` controls crawling. It does NOT control indexing.**

**Gotcha 5, the most consequential misunderstanding in technical SEO:** a URL you `Disallow` can still
appear in search results, with no description, if other pages link to it. The bot obeyed you and did
not fetch it, so it never saw any content, but it knows the URL exists.

To keep a page **out of the index** you need `<meta name="robots" content="noindex">`, which means the
bot has to be **allowed to crawl it** in order to see the tag. So:

> Blocking a page in `robots.txt` **and** adding `noindex` is self-defeating. The bot cannot read the
> `noindex` it was forbidden to fetch.

Pick one. `noindex` for "do not list this page". `robots.txt` for "do not waste crawl budget here".

**Gotcha 6: a `noindex` that ships to production removes the whole site from Google**, and recovery
takes weeks. Grep for it before every deploy. It is 1 line, usually added for a staging environment,
and it is the most expensive single line in web development.

### `sitemap.xml`, generated from the database

```xml
<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
  <url>
    <loc>https://findacove.com/neighborhood</loc>
    <lastmod>2026-11-28</lastmod>
  </url>
  ...
</urlset>
```

A sitemap is a **hint**, not an instruction. It matters most for pages with few internal links
pointing at them.

`cove/scripts/build_sitemap.py` generates it, and the reason it is a script rather than a file is in
its output:

```
lastmod from the data: 2026-11-28
4 static pages + 11 neighborhoods with at least 1 home = 15 URLs
```

**11, not 12.** Morningside has 0 listings, so it gets no URL.

That exclusion is the point. Submitting a URL for a neighborhood whose own content says "no homes
listed here yet" asks Google to index a page with nothing on it, which earns a **soft 404**: it
returns 200, it looks empty, and Google declines to store it. Do that across 12 neighborhoods and you
teach Google your sitemap is unreliable.

**Gotcha 7: a sitemap listing URLs that 404 or redirect is worse than no sitemap.** Generate it from
the data, so it cannot drift.

**Gotcha 8: `lastmod` must be true.** Setting it to today's date on every file, every deploy, trains
Google to ignore it. Ours comes from `max(updated_at)` in `rental_listings`, which is a real fact
about when the content changed.

### Structured data (JSON-LD)

Structured data tells Google **what the page is**, in a format it parses rather than infers.

```html
<script type="application/ld+json">
{
  "@context": "https://schema.org",
  "@type": "ItemList",
  "name": "Miami neighborhoods for shared houses",
  "numberOfItems": 12,
  "itemListElement": [
    {
      "@type": "ListItem",
      "position": 1,
      "url": "https://findacove.com/neighborhood#kendall",
      "name": "Kendall"
    }
  ]
}
</script>
```

| Field | Means |
| --- | --- |
| `@context` | Always `https://schema.org`. It is the vocabulary |
| `@type` | What this thing is. `ItemList`, `Organization`, `FAQPage`, `Product` |
| The rest | Properties of that type |

**Gotcha 9: structured data must describe what is actually visible on the page.** Marking up prices
that do not appear, or reviews that do not exist, is a manual-action-level violation. If the card says
"too few listings to quote", the structured data must not carry a price for that neighborhood either.

**Gotcha 10: it is a ranking input only indirectly.** It can earn a rich result (extra detail in the
listing), which raises clicks. It does not move your position by itself. Anyone promising otherwise is
selling something.

**Gotcha 11: a trailing comma makes the whole block invalid and silently ignored.** JSON is strict.
Generate it with `json.dumps`, never by hand-assembling a string.

### And the real problem: content that only exists after JavaScript

This is the honest part of today, and it is Cove's actual situation.

```html
<!-- What Google receives -->
<section id="cards" class="cards"></section>
```

Empty. The 12 cards are built by `cards.js` after a `fetch`. Google usually renders JavaScript, in a
second pass, with no guarantee about when or whether.

So:

| What the page has | Indexable |
| --- | --- |
| `<h1>Miami neighborhoods for shared houses</h1>` | **Yes.** It is in the HTML |
| The lede paragraph | **Yes** |
| The 12 cards with their medians | **Maybe.** Rendered client-side |
| The 7,199 listings on `/homes` | **Probably not** |

**Gotcha 12: this is not a problem you fix with a framework.** The fixes, cheapest first:

1. **Put the irreducible content in the HTML.** The title, the headings, the lede, and a static summary
   sentence. The scaffold already does this, and that is why.
2. **Give the structured data real values server-side**, or generate the JSON-LD at build time from the
   database rather than in the browser.
3. **Give each neighborhood a real URL with real server-sent text.** An anchor (`#kendall`) is not a
   separate page to Google. A separate page with a paragraph of editorial copy and its own figures is.
   That is the actual SEO work for Cove, and it is a content job as much as a technical one.

**The honest conclusion to report:** the neighborhood page is indexable for its topic and the cards may
not be. `/homes` is almost certainly not indexable for its inventory. Fixing that is a build decision
nobody has made yet, and saying so is worth more than adding 20 meta tags.

### How to ask an agent for metadata, properly

**Bad:** "Add SEO to the Cove site."

You get 20 tags, half of them deprecated, a `keywords` tag, and nothing specific to Cove.

**Good**, because it names the files, the fields, the limits and what not to touch:

> The Cove site is static HTML in `cove/web/`, 4 pages: `/`, `/quiz`, `/neighborhood`, `/homes`.
> Production will be `findacove.com`. Write `scripts/update_meta.py` that takes a `BASE` constant and,
> for each page, writes or replaces exactly these tags in the `<head>`: title, meta description,
> canonical, og:title, og:description, og:image, og:url, twitter:card. Pull the per-page values from a
> dict at the top so I can edit copy without touching logic. Keep titles under 60 characters and
> descriptions between 140 and 160, and **fail loudly with the page name and the length** if any value
> is outside those bounds, rather than truncating. Do not add a keywords tag. Do not touch anything
> outside the `<head>`. Make it idempotent by replacing a marked block. Show me the dict first and wait
> for my copy before writing the file.

**The pattern, and it is not specific to SEO: name the files, name the fields, state the limits, say
what not to touch, and ask to see it before it is written.**

---

## 1:00 to 1:45, Walk through

```bash
# 1. Validate without writing anything. ALWAYS first.
python cove/scripts/update_meta.py --check
```

Change a description to 100 characters and run it again. It refuses, names the page and the length,
and writes nothing. **That is the behaviour to copy into everything you build**: fail loudly rather
than silently degrade.

```bash
# 2. Apply it
python cove/scripts/update_meta.py
```

Open `cove/web/neighborhoods.html` and read the block it wrote. Every line has a comment saying which
of the 3 steps it affects.

```bash
# 3. Prove it is idempotent
python cove/scripts/update_meta.py
grep -c "cove:meta start" cove/web/neighborhoods.html      # 1, not 2
```

```bash
# 4. Generate the sitemap, printing first
python cove/scripts/build_sitemap.py --print
```

Read the output. **15 URLs: 4 static plus 11 neighborhoods.** Find the missing one and say why it is
missing before reading on. (Morningside, 0 homes, soft 404 risk.)

```bash
# 5. Write them
python cove/scripts/build_sitemap.py
cat cove/web/robots.txt
```

### 6. Add the structured data

In `cove/web/cards.js`, after the cards render, inject JSON-LD built from the same rows:

```javascript
function injectStructuredData(rows) {
  // Only neighborhoods with a card worth visiting. The same rule as the
  // sitemap, for the same reason.
  const items = rows
    .filter((r) => r.homes > 0)
    .map((r, i) => ({
      "@type": "ListItem",
      position: i + 1,
      url: `https://findacove.com/neighborhood#${r.slug}`,
      name: r.name,
    }));

  const data = {
    "@context": "https://schema.org",
    "@type": "ItemList",
    name: "Miami neighborhoods for shared houses",
    numberOfItems: items.length,
    itemListElement: items,
  };

  const tag = document.createElement("script");
  tag.type = "application/ld+json";
  // JSON.stringify, never string assembly. One trailing comma and the whole
  // block is invalid and silently ignored.
  tag.textContent = JSON.stringify(data, null, 2);
  document.head.appendChild(tag);
}
```

Then validate it. Paste the page source into
<https://validator.schema.org> or Google's Rich Results Test.

**Gotcha 13: client-side JSON-LD has the same visibility problem as the cards.** It works when Google
renders the JavaScript and not otherwise. The robust version generates it at build time, into the
HTML, which is exercise 8.

### 7. Check what Google actually receives

Disable JavaScript (devtools, `Cmd/Ctrl+Shift+P`, "Disable JavaScript") and reload. Now you are
looking at roughly what a crawler gets on its first pass.

What survives: the `<h1>`, the lede, the loading message. What does not: all 12 cards, the provenance
line, the JSON-LD.

**Write down what you see.** That observation, not a tag, is the finding to report.

---

## 1:45 to 2:40, Your turn

`week-04-cove-ship-it/exercises/day-03.md`.

1. Run `update_meta.py --check`. Then deliberately set a description to 100 characters and record the
   exact refusal message. In a comment, say why failing is better than truncating.
2. Write the title and description for all 4 pages yourself, within the limits. Put the distinct part
   of each title first. **4 titles under 60, 4 descriptions between 140 and 160.**
3. Apply it, then prove idempotency: run it twice and show there is exactly 1 block.
4. For each of the 8 tags the script writes, say which of crawl, index or rank it affects, or "none of
   the 3" with what it does instead.
5. Generate the sitemap with `--print`. **15 URLs.** Name the neighborhood that is missing and explain
   the soft 404 risk in your own words.
6. Write `robots.txt`. Then answer in a comment: if you `Disallow: /quiz`, can `/quiz` still appear in
   Google results? Why? And what would actually keep it out?
7. Add the JSON-LD to `cards.js`, built from the rendered rows, excluding neighborhoods with 0 homes.
   Validate it and paste the result.
8. **Make the structured data robust.** Write a script that generates the JSON-LD **at build time** from
   the database and writes it into the HTML, so it does not depend on JavaScript running. In a comment,
   say what that buys you over the client-side version.
9. Disable JavaScript and reload. List exactly what a crawler sees on its first pass and what it does
   not.
10. **The deliverable.** Write the 3 paragraph report you would send the owner:
    a. What is now indexable, and what you did.
    b. What is **not** indexable, specifically the listings on `/homes`, and why.
    c. What it would take to fix (b), the 3 options cheapest first, and your recommendation.
    Do not promise rankings, and give a realistic timescale for indexing.

---

## 2:40 to 2:55, Check yourself

`solutions/day-03.md`, plus `cove/scripts/update_meta.py` and `cove/scripts/build_sitemap.py`.

### Common mistakes

| What you did | Why it costs you |
| --- | --- |
| Added a `keywords` tag | Unused since 2009. A tell that the source is very old |
| A relative canonical | Resolves differently per host. Staging can canonicalise to itself |
| No canonical | 4 URLs competing for the same content |
| Metadata script that appends | 2 `<title>` tags, and Google picks the wrong one |
| Truncated a long description silently | Nobody found out the copy was cut |
| Hand-wrote the sitemap | It drifted the first time a slug changed |
| `lastmod` set to today on every deploy | Google learns to ignore it |
| Listed a 0 home neighborhood in the sitemap | A soft 404, and a sitemap Google trusts less |
| `Disallow` plus `noindex` on the same page | Self-defeating. The bot cannot read the tag |
| Expected `Disallow` to keep a page out of the index | It can still be listed, with no description |
| Shipped a `noindex` | The whole site gone from Google for weeks |
| Marked up prices not visible on the page | A policy violation, not a clever trick |
| Hand-assembled JSON-LD | One trailing comma and the block is silently invalid |
| Assumed client-rendered content is indexed | The listings probably are not |
| Promised a ranking improvement by a date | Nobody can promise that |

### Gotcha review

1. What are the 3 steps, and which one does `canonical` affect?
2. Does `robots.txt` stop a page being indexed? What does?
3. Why is `Disallow` plus `noindex` on the same page self-defeating?
4. Why does Morningside get no sitemap entry?
5. Why must a metadata script replace rather than append?
6. Why must `lastmod` be true rather than today's date?
7. What is visible to a crawler on its first pass of the neighborhood page?
8. Why would marking up a median for a suppressed neighborhood be a violation?

---

## 2:55 to 3:00, Done when

- [ ] All 10 exercises done
- [ ] 4 titles under 60 characters and 4 descriptions between 140 and 160, written by me
- [ ] `update_meta.py` runs twice and leaves exactly 1 block
- [ ] `sitemap.xml` and `robots.txt` generated from the database, 15 URLs
- [ ] JSON-LD validates, and excludes neighborhoods with 0 homes
- [ ] I can say which of the 3 steps each of the 8 tags affects
- [ ] The 3 paragraph report is written, and paragraph (b) is honest
- [ ] "How Google sees Cove" artifact created: crawl, index, rank, with every tag on its step
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

Search Console. You stop reasoning about what Google can see and go and look.
