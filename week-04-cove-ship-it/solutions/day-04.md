# Week 4, Day 4 solutions: Google Search Console

Your property, your URLs, your data. These are the answers to the parts that have a right answer
regardless of which route you took.

---

## 1. Domain or URL prefix

**Domain, if you can touch DNS.** A Domain property covers `http`, `https`, `www` and every subdomain
in one report. A URL prefix property covers exactly that prefix, so `https://findacove.com/` and
`https://www.findacove.com/` and the `http` versions are **4 separate properties** reporting 4 sets of
numbers that have to be reconciled by hand, forever, for no benefit.

The only reason to choose URL prefix is that you cannot add a DNS record.

**The thing that must never be deleted:** the `TXT` record (Domain) or the HTML verification file (URL
prefix). Verification is **rechecked**, not one-off. Remove it and the property lapses, and the history
goes with it. Put a comment next to the DNS record saying what it is for, because the next person to
tidy up the DNS zone will not know.

---

## 2. Discovered versus indexed

**Discovered** means Google now knows the URL exists. **Indexed** means Google has fetched it, decided
it is worth storing, and stored it.

A sitemap only ever produces the first. "Success, 15 discovered URLs" tells you Google read your
sitemap correctly. It says nothing about whether any of those 15 will be indexed, and the **Pages**
report, not the Sitemaps report, is where that question is answered.

This distinction is worth being precise about in a report, because "15 URLs submitted and discovered"
and "15 URLs indexed" read almost identically to a stakeholder and mean completely different things.

---

## 3. When the 2 canonicals differ

**The gap is the bug, and the bug is not the canonical tag.**

If you declared `https://findacove.com/neighborhood` and Google selected
`https://findacove.com/neighborhood/`, Google has looked at all your signals, found them inconsistent,
and picked the one with the most support. Adding a stronger canonical does not fix that: it adds one
more conflicting signal.

The 4 signals must all name the same URL:

1. The `canonical` tag on the page
2. Every internal link pointing at it
3. The sitemap entry
4. Whatever the server actually serves without a redirect

Check all 4. Usually one internal link has a trailing slash, or the sitemap says one thing and the
navigation says another. Fix the **disagreement**.

---

## 4. Getting evidence rather than an opinion

The method, and it is the most useful thing in Search Console:

1. URL Inspection, paste the neighborhood URL
2. **Test live URL** (not the cached result)
3. **View tested page**
4. The **HTML** tab, and search it for `Kendall`
5. The **Screenshot** tab, to see what Googlebot rendered

**If `Kendall` is in that HTML**, Google rendered your JavaScript and the cards are indexable after
all. **If it is not**, yesterday's suspicion is confirmed, and you now have a screenshot you can put
in a report rather than an opinion you have to defend.

Almost nobody uses the HTML tab, and it is the only tool that answers "does Google see our
client-rendered content" with evidence.

**Note what it does not tell you:** the live test uses a more generous rendering budget than the real
indexing pipeline. So content appearing in the live test is **encouraging, not conclusive**. Content
**missing** from the live test is conclusive the other way: if it is not there with a generous budget,
it will not be there with a tight one.

---

## 6. The expected exclusion reasons

**a. A neighborhood page with 0 homes and no editorial text.**
**Soft 404**, or **Crawled, currently not indexed**. It returns 200 and has nothing on it. This is
exactly why the sitemap excludes Morningside.

**b. `/homes` and `/homes.html` both returning 200 with identical content.**
One of them gets **Duplicate, Google chose different canonical than user**, or **Alternative page with
proper canonical tag** if your canonical is correct and consistent. The fix is a 301 from one to the
other, not a canonical on both: a canonical is a hint and a 301 is an instruction.

**c. A `noindex` you forgot.**
**Excluded by 'noindex' tag.** Unambiguous and precisely named. This is the most expensive single line
in web development, and the reason `noindex` is in the 4 pre-deploy grep terms.

**d. A brand new page with no internal links.**
**Discovered, currently not indexed.** Google knows about it from the sitemap and has not prioritised
it, because nothing on your site considers it worth linking to. The fix is a link from a page that is
already indexed, which is a stronger signal than any sitemap entry.

---

## 7. High impressions, low clicks

That pattern means **you are ranking and nobody is choosing you.** It is a title and description
problem, not a ranking problem, and it is the cheapest win available in SEO: rewrite 2 strings, keep
the same position, get more traffic.

What to change, in order:

1. **The title.** Does it answer the query in its first few words? A searcher scanning 10 results reads
   the first 4 words of each. "Miami Neighborhoods for Shared Houses" beats "Cove: Neighborhoods",
   because the first one contains what they typed.
2. **The description.** It is not a ranking signal, so its only job is the click. Make it a promise
   with a number in it: "live median rent per room across 12 neighborhoods" beats "learn about Miami
   neighborhoods".
3. **Whether you deserve the click at all.** If the query is "cheap rooms Miami" and the page shows
   whole-home medians, the honest fix is content, not copy.

The opposite pattern, low impressions at a good position, means you rank for something nobody searches
for. That is slower and more expensive to fix, because it is a content and keyword problem.

**On a brand new property, Performance is empty, and that is not a fault.** There is nothing to show
until people search and you appear. Record the date and come back in 3 weeks. Data is also delayed 2 to
3 days and sampled, so always compare 28 day windows rather than today to yesterday.

---

## 8. Lighthouse, and the 3 Cove-specific wins

The 3 things most likely to appear as opportunities, and all 3 are on Cove's own optimisation list:

1. **"Eliminate render-blocking resources" / "Ensure text remains visible during webfont load".**
   Google Fonts costs a DNS lookup, a TCP connection and a round trip **before any text renders**.
   That is LCP directly. Self-hosting the 2 fonts, or dropping to system fonts, is the single biggest
   win available and it is a half-day of work.
2. **"Image elements do not have explicit width and height".** That is CLS: the page jumps as images
   load. 2 attributes per image.
3. **An unpinned CDN library.** `unpkg.com/leaflet` with no version is both a performance risk (an
   extra origin to connect to) and a stability risk (a new major version arrives unannounced and
   breaks the map).

**The distinction to be careful about in a report: Lighthouse is a lab test on your machine, and Core
Web Vitals in Search Console comes from real visitors.** They can disagree substantially, because real
visitors are on worse connections and worse devices than your laptop. A good Lighthouse score is
necessary and not sufficient, and quoting one as if it were field data is a mistake somebody will
catch.

---

## 10. The handover section

> **Search Console for findacove.com**
>
> **Verification.** A Domain property, verified by a DNS `TXT` record at the registrar. **Never delete
> that record.** Verification is rechecked, and removing it drops the property and its entire history.
> There is a comment next to it in the DNS zone saying so.
>
> **Indexed status today.** `/` and `/neighborhood` are on Google. `/quiz` is **Discovered, currently
> not indexed**, because nothing links to it from an indexed page; the fix is a link, not a tag.
> `/homes` is on Google for its topic only, see below.
>
> **Client-rendered content is not indexed, and here is the evidence.** The listings on `/homes` and
> the figures on the neighborhood cards are fetched by JavaScript after page load, so the HTML Google
> receives contains an empty container. I confirmed this with URL Inspection, Test live URL, View
> tested page, and the HTML tab: searching the rendered HTML for `Kendall` returns nothing.
> Screenshot in the shared folder. **Consequence:** somebody searching for a 3 bedroom house to share
> in Coral Gables has nothing of ours to find. The fix is in my week 4 day 3 report, and the cheapest
> option is a build-time static summary per neighborhood.
>
> **The 4 reports, and what each answers.** **Pages**: which URLs are indexed, and the exact reason
> each excluded one was excluded. Read the reason string, they are precise. **Performance**: what
> people actually searched, and whether they clicked. **Core Web Vitals**: whether real visitors found
> the page fast and stable. **Enhancements**: whether our structured data parsed.
>
> **Weekly, 10 minutes.** Pages: has the indexed count dropped? A sudden drop means a `noindex` or a
> `robots.txt` change shipped. Performance: any query with impressions and no clicks, which is a free
> title rewrite. Enhancements: any new structured data error.
>
> **Ignore.** Day-to-day Performance movement: the data is delayed 2 to 3 days and sampled, so compare
> 28 day windows. An empty Performance report on a new property. A single page moving between
> "Discovered" and "Crawled".
>
> **Timescales, and these are not promises.** A new URL is typically crawled within days and indexed
> within 1 to 3 weeks. A fix shows in the Pages report within days. Ranking movement takes weeks to
> months and depends on what competitors publish. **Anyone who gives you a date for a ranking is
> selling something.**
