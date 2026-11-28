# SEO and Google Search Console

Reference for week 4 days 3 and 4. Read the first 2 sections before you touch any markup.

## What SEO actually is, mechanically

Forget the folklore. Google does 3 separate things, in order, and every technical SEO task maps to
exactly one of them. If you cannot say which of the 3 a change affects, the change is cargo cult.

| Step | What happens | What you control | Where it goes wrong |
| --- | --- | --- | --- |
| **1. Crawl** | A bot fetches your URL | `robots.txt`, your sitemap, internal links, server response | The page is blocked, has no links to it, or returns an error to the bot |
| **2. Index** | Google decides whether to store the page, and what it is about | `<title>`, headings, visible text, `canonical`, structured data, `noindex` | Page is stored under the wrong topic, or deliberately excluded, or treated as a duplicate of another URL |
| **3. Rank** | Google orders indexed pages for a query | Relevance of content, how fast the page is, whether it works on a phone, links from elsewhere | You rank, but for a query nobody searches, or you are beaten by a page that answers the question better |

**A page can be crawled and not indexed. A page can be indexed and never rank.** Most "SEO is
broken" reports are really one of those 2 states, and Search Console tells you which.

## The tags that matter, and what each one does

For Cove's `/neighborhood` page. Every line below is doing one specific job.

```html
<!-- INDEX step. The title is the blue link in results and the strongest single
     on-page signal of what the page is about. 50 to 60 characters, because
     Google truncates past roughly 600 pixels. Put the distinct part first. -->
<title>Miami Neighborhoods for Shared Houses | Cove</title>

<!-- Does NOT affect ranking. It is the grey text under the link, so it affects
     whether a human clicks. 140 to 160 characters. Write it as a promise. -->
<meta name="description" content="Compare 11 Miami neighborhoods on walkability, quiet and value, with live median rent per room from 7,199 listed homes.">

<!-- INDEX step, and the one that silently costs the most traffic. It names the
     single real URL for this page. Without it, /neighborhood,
     /neighborhood/, /neighborhood?ref=ig and findacove.com/neighborhood can be
     treated as 4 pages competing with each other. Absolute URL, always. -->
<link rel="canonical" href="https://findacove.com/neighborhood">

<!-- RANK step. Tells the browser not to zoom out on a phone. Without it, Google
     treats the page as not mobile friendly, and most Cove traffic is mobile. -->
<meta name="viewport" content="width=device-width, initial-scale=1">

<!-- Not Google. These drive the preview card when the link is pasted into
     iMessage, WhatsApp, Instagram or Slack, which for a consumer brand is more
     traffic than search in month one. -->
<meta property="og:title" content="Find a roommate who feels like home">
<meta property="og:description" content="Compare 11 Miami neighborhoods and browse real houses with rooms to share.">
<meta property="og:image" content="https://findacove.com/img/og-neighborhood.png">
<meta property="og:url" content="https://findacove.com/neighborhood">
<meta property="og:type" content="website">
<meta name="twitter:card" content="summary_large_image">

<!-- INDEX step. Structured data tells Google what the page IS, in a format it
     parses rather than guesses at. This is what can earn a rich result. -->
<script type="application/ld+json">
{
  "@context": "https://schema.org",
  "@type": "ItemList",
  "name": "Miami neighborhoods for shared houses",
  "numberOfItems": 11,
  "itemListElement": [
    {
      "@type": "ListItem",
      "position": 1,
      "url": "https://findacove.com/neighborhood#coral-gables",
      "name": "Coral Gables"
    }
  ]
}
</script>
```

## The 2 files at the root of the site

**`robots.txt`** controls crawling. It does **not** control indexing, and believing it does is the
most common serious SEO mistake there is.

```
User-agent: *
Allow: /
Disallow: /api/
Sitemap: https://findacove.com/sitemap.xml
```

**`sitemap.xml`** lists the URLs you want crawled, with when each last changed. It is a hint, not an
instruction, and it matters most for pages with few internal links pointing at them.

```xml
<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
  <url><loc>https://findacove.com/</loc><lastmod>2026-11-27</lastmod></url>
  <url><loc>https://findacove.com/neighborhood</loc><lastmod>2026-11-27</lastmod></url>
  <url><loc>https://findacove.com/homes</loc><lastmod>2026-11-27</lastmod></url>
  <url><loc>https://findacove.com/quiz</loc><lastmod>2026-11-27</lastmod></url>
</urlset>
```

Your week 4 script generates this from the database so it can never drift from reality.

## Google Search Console, start to finish

<https://search.google.com/search-console>. Free. It is the only place Google tells you what it
actually thinks of your site, and the data appears nowhere else.

### Add the property

1. Click **Add property**.
2. Choose **Domain** (not URL prefix) if you control DNS. A Domain property covers `http`, `https`,
   `www` and every subdomain in one place, which saves you from reading 4 separate, disagreeing
   reports.
3. It gives you a `TXT` record. Add it at your registrar's DNS, exactly as given.
4. Click Verify. DNS can take anywhere from 2 minutes to an hour. Failing once is normal, wait and
   retry rather than changing anything.
5. If you cannot touch DNS, use **URL prefix** and the HTML file method: download the file, put it at
   the site root, deploy, verify. Do not delete that file afterwards or verification lapses.

### Submit the sitemap

**Indexing**, then **Sitemaps**, enter `sitemap.xml`, Submit. Come back the next day. "Success" with
4 discovered URLs is what you want. "Couldn't fetch" is almost always a wrong path or a sitemap
served with the wrong content type.

### URL Inspection, the tool you will use most

Paste any URL into the bar at the top. It tells you, for that exact URL:

- Whether it is on Google, and if not, which of the 3 steps it failed at
- The canonical Google picked, which is frequently not the one you declared, and that gap is the bug
- Whether it is mobile usable
- Which structured data it detected
- **Test live URL**, which fetches the page right now rather than from Google's cache. This is how you
  tell whether your fix worked before waiting a week
- **Request indexing**, which pushes one URL to the front of the queue. Use it after a real change,
  not as a daily ritual. There is a quota and it does not make a page rank

### The 4 reports to read, and the question each answers

| Report | Answers | Act when |
| --- | --- | --- |
| **Pages** (Indexing) | Which URLs are indexed, and the reason each excluded one was excluded | Any page you care about is not indexed. Read the exact reason string, they are precise |
| **Performance** | What people actually searched, your impressions, clicks, average position | A query gets impressions but almost no clicks. Your title and description are the problem, not your ranking |
| **Core Web Vitals** | Whether real visitors found the page fast and stable | "Poor" on mobile. This is a ranking input and a conversion input |
| **Enhancements** | Whether your structured data parsed | You added JSON-LD and want to confirm Google read it rather than ignored it |

### The exclusion reasons you will actually see

| Reason | Means | Fix |
| --- | --- | --- |
| **Discovered, currently not indexed** | Google knows the URL and has not got round to it | Usually patience. Also check internal links, an orphan page waits longest |
| **Crawled, currently not indexed** | It read the page and chose not to store it. This is a quality judgement | Thin or duplicate content. Make the page actually worth storing |
| **Alternative page with proper canonical tag** | Working as intended. This URL points at another | Nothing, unless the canonical is wrong |
| **Duplicate, Google chose different canonical than user** | You declared one canonical, Google overrode it | Your signals contradict each other. Check internal links, sitemap and the canonical all name the same URL |
| **Excluded by 'noindex' tag** | There is a `noindex` on the page | Remove it. This is usually a staging tag that shipped |
| **Soft 404** | Returns 200 but looks empty | A page rendering an empty list, which is exactly what a neighborhood page with 0 homes does |
| **Blocked by robots.txt** | The bot was refused | Fix `robots.txt`. Note it still may be indexed from links, without content |

## How to ask Claude for metadata, properly

The user-facing ask is "set up params to update metadata and page discoverability". Here is how to
make that a real request rather than a vague one.

**Bad prompt:** "Add SEO to the Cove site."

That gets you 20 meta tags, half of them deprecated, none of them specific to Cove, and a `keywords`
tag, which has not been used by Google since 2009.

**Good prompt, because it names the pages, the inputs and the constraints:**

> The Cove site is static HTML at `cove/web/`, with 4 pages: `/`, `/quiz`, `/neighborhood`, `/homes`.
> The production domain will be `findacove.com`. Write a Python script `scripts/update_meta.py` that
> takes a `BASE` constant and, for each page, writes or replaces exactly these tags in the `<head>`:
> title, meta description, canonical, og:title, og:description, og:image, og:url, twitter:card.
> Pull the per-page values from a dict at the top of the script so I can edit copy without touching
> logic. Keep titles under 60 characters and descriptions between 140 and 160, and fail loudly with
> the page name and the length if any value is outside those bounds rather than silently truncating.
> Do not add a keywords tag. Do not touch anything outside the `<head>`. Show me the dict first and
> wait for my copy before you write the file.

Then, separately:

> Generate `sitemap.xml` from the live page list plus one anchor per neighborhood slug read from the
> `neighborhoods` table, with `lastmod` set from the most recent `updated_at` in `rental_listings`.
> Print the XML to stdout first so I can read it before it is written to disk.

The pattern in both: **name the files, name the fields, state the limits, say what not to touch, and
ask to see it before it is written.** That pattern is the whole skill, and it is not specific to SEO.

## Gotchas that cost real traffic

1. **`robots.txt` disallow does not prevent indexing.** A disallowed URL with links pointing at it
   can appear in results with no description. To keep a page out of the index you need `noindex`,
   which means the bot has to be *allowed* to crawl it to see the tag. Blocking and noindexing the
   same page is self-defeating.
2. **A `noindex` that ships to production.** Grep for it before every deploy. One line, whole site
   gone, and it takes weeks to recover.
3. **A relative canonical.** `<link rel="canonical" href="/homes">` behaves differently across hosts.
   Always absolute.
4. **Clean URLs that also answer at the `.html` path.** `/homes` and `/homes.html` both returning 200
   is 2 URLs with the same content. Pick one and 301 the other. Cove's `vercel.json` already does
   clean URLs, so confirm the `.html` form redirects rather than serving.
5. **Trailing slash inconsistency.** `/homes` and `/homes/` are different URLs to Google. Pick one,
   canonical to it, link to it internally everywhere.
6. **Content that only exists after JavaScript runs.** Google usually renders JS, eventually, with no
   guarantees. The 7,199 homes on `/homes` are fetched client-side, which means the *listing content*
   may not be indexed. The fix is not a framework. It is to make sure the page's own HTML carries the
   title, description, headings and a static summary, and to give each neighborhood a real URL with
   real server-sent text.
7. **An `og:image` that is relative, or behind auth, or under 200px.** Social scrapers do not follow
   redirects well and do not run JavaScript. Absolute URL, at least 1200x630, under 1MB.
8. **Changing a URL without a 301.** Every link and every bit of accumulated ranking points at the
   old one. A 301 passes it on. A 404 discards it.
9. **Submitting a sitemap listing URLs that redirect or 404.** It teaches Google your sitemap is
   unreliable. Generate it from the database, never by hand.
10. **Expecting results in a week.** Indexing a new page takes days. Ranking movement takes weeks to
    months. Anyone promising otherwise is selling something.

## Done when (week 4 day 4)

- [ ] The property is verified in Search Console, by DNS if possible
- [ ] `sitemap.xml` is generated from the database and submitted, and reads "Success"
- [ ] All 4 pages return "URL is on Google" in URL Inspection, or you can name which of the 3 steps
      each failed at and why
- [ ] The canonical Google chose matches the canonical you declared, on every page
- [ ] Structured data for the neighborhood list parses with no errors in Enhancements
- [ ] Core Web Vitals on mobile is not "Poor"
- [ ] Your "How Google sees Cove" artifact shows crawl, index and rank with every tag attached to
      the step it affects
