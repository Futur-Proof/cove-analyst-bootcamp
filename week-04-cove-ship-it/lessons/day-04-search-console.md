# Week 4, Day 4: Google Search Console

**3 hours.** Yesterday you reasoned about what Google can see. Today you go and look.

Everything happens at <https://search.google.com/search-console>. It is free, and it is the only place
Google tells you what it actually thinks of a site. The data appears nowhere else.

---

## 0:00 to 0:10, Why this matters at Cove

Cove's follow-up list has this item:

> Connect findacove.com and update share tags. **Owner approval.**

So today has a dependency you may not control. Read [the fallbacks](#if-you-cannot-verify-a-domain)
before you start, and plan around it: there is a version of this lesson that works with no domain at
all.

Why it matters: Search Console is the difference between "I added the tags" and "Google has indexed 4
of 4 pages, is ranking us for 12 queries, and is not indexing the listings". Only the second is an
answer, and only one of you can get it.

It also closes the loop on yesterday's honest conclusion. You *suspect* the listings are not indexed.
URL Inspection tells you, for a specific URL, today.

---

## 0:10 to 0:55, Concepts

### Verifying a property

A **property** is a site you have proved you control. 2 kinds, and the choice matters:

| Kind | Covers | Needs |
| --- | --- | --- |
| **Domain** | `http`, `https`, `www`, every subdomain, in one report | A DNS `TXT` record |
| **URL prefix** | Exactly that prefix, so `https://findacove.com/` only | An HTML file, a tag, Analytics, or Tag Manager |

**Choose Domain if you can touch DNS.** A URL prefix property splits your site across up to 4 separate
properties that report different numbers, and reconciling them is pure waste.

**The Domain route:**

1. **Add property**, choose **Domain**, enter `findacove.com` (no `https://`, no `www`).
2. Google gives you a `TXT` record. Add it at the registrar's DNS, exactly as given.
3. Click **Verify**.

**Gotcha 1: DNS takes anywhere from 2 minutes to an hour, and failing once is normal.** Wait and retry
rather than changing anything. Most people break a working setup by re-editing it impatiently.

**Gotcha 2: do not delete the TXT record afterwards.** Verification is rechecked. Remove it and the
property lapses, taking your history with it.

**The URL prefix route**, when DNS is not yours: download the HTML verification file, put it at the
site root, deploy, verify. Same rule: **never delete that file.**

### If you cannot verify a domain

Three fallbacks, in order. All of them teach the lesson.

1. **Use a domain you already own**, even a personal one, and deploy the Cove page to it. The page is
   synthetic; the Search Console mechanics are identical.
2. **Deploy to a free host** and verify a URL prefix property. GitHub Pages gives you
   `username.github.io/repo`, which can be verified with the HTML file method.
3. **Use the Rich Results Test and the Mobile Friendly Test**, which need no verification at all. They
   do not give you the 4 reports, but they do tell you what Google can parse from a public URL.

Whichever you do, exercises 1 to 4 need a verified property and exercises 5 to 10 can be done with
reasoning plus the unauthenticated tools. Say in your answers which route you took.

### URL Inspection, the tool you will use most

Paste any URL into the bar at the top. For that exact URL it tells you:

| It says | Means |
| --- | --- |
| **URL is on Google** | Indexed. It can appear in results |
| **URL is not on Google** | Not indexed. The reason is below it, and it is specific |
| **Page changed? Request indexing** | Push this one URL to the front of the queue |
| **Test live URL** | Fetch it **right now**, not from Google's cache |
| **Coverage** | Which sitemap found it, when it was last crawled, and the crawler used |
| **User-declared canonical** | What you said |
| **Google-selected canonical** | What Google decided |
| **Enhancements** | Which structured data it detected |

**Gotcha 3: when the user-declared and Google-selected canonicals differ, that gap IS the bug.** You
said `/neighborhood` and Google chose `/neighborhood/`. It means your signals contradict each other:
usually an internal link, a sitemap entry and a canonical that do not all name the same URL. Fix the
disagreement, not the canonical.

**Gotcha 4: "Test live URL" and the indexed result are different things, and confusing them wastes
days.** The indexed result is what Google stored, possibly weeks ago. The live test is the page as it
is now. After a fix, the live test shows it worked **immediately**; the indexed result catches up in
days.

**Gotcha 5: "Request indexing" has a daily quota and does not make a page rank.** Use it after a real
change, not as a ritual. Requesting the same URL daily achieves nothing except using the quota.

### The screenshot that answers yesterday's question

In "Test live URL", open **View tested page**, then the **Screenshot** tab, and the **HTML** tab.

**That HTML is what Googlebot received after rendering.** So:

- If the 12 cards are in it, your client-side rendering was indexed after all.
- If the container is empty, yesterday's suspicion is confirmed, with evidence.

**This is the single most useful thing in Search Console and almost nobody uses it.** It converts "I
think the listings are not indexed" into a screenshot you can put in a report.

### The 4 reports, and the question each one answers

| Report | Answers | Act when |
| --- | --- | --- |
| **Pages** (Indexing) | Which URLs are indexed, and the exact reason each excluded one was excluded | Any page you care about is not indexed |
| **Performance** | What people actually searched, your impressions, clicks, average position | A query gets impressions and no clicks |
| **Core Web Vitals** | Whether real visitors found the page fast and stable | Mobile says "Poor" |
| **Enhancements** | Whether your structured data parsed | You added JSON-LD and want it confirmed |

**Performance is the one to understand properly**, because it is where a surprising amount of value is.

| Column | Means |
| --- | --- |
| **Impressions** | Your page appeared in results for this query |
| **Clicks** | Somebody clicked |
| **CTR** | Clicks divided by impressions |
| **Position** | Your average rank for that query |

**The pattern to look for: high impressions, low CTR, decent position.** That means you are ranking
and nobody is clicking, which is a **title and description problem, not a ranking problem.** It is the
cheapest win in SEO: rewrite 2 strings, keep the same rank, get more traffic.

The opposite, low impressions at a good position, means you rank for something nobody searches for.
That is a content and keyword problem, and it is slower to fix.

**Gotcha 6: Performance data is delayed 2 to 3 days and sampled.** Do not compare today to yesterday.
Compare 28 days to the previous 28.

**Gotcha 7: a brand new property has no Performance data at all, for weeks.** That is not broken.
There is nothing to show until people search and you appear.

### Submitting the sitemap

**Indexing**, then **Sitemaps**, enter `sitemap.xml`, **Submit**. Come back tomorrow.

| Status | Means |
| --- | --- |
| **Success** with 15 discovered URLs | What you want |
| **Couldn't fetch** | Wrong path, or served with the wrong content type |
| **Has errors** | Malformed XML, or URLs on a different domain |

**Gotcha 8: "discovered" is not "indexed".** A sitemap says "these URLs exist". Google decides
separately whether to store each one. The Pages report, not the Sitemaps report, tells you what
happened.

### Every exclusion reason you will actually meet

This table is the lesson. When a page is not indexed, Search Console gives you a precise reason, and
each one has a different fix.

| Reason | Means | What you do |
| --- | --- | --- |
| **Discovered, currently not indexed** | Google knows the URL and has not got round to it | Usually patience. Also check internal links: an orphan page waits longest |
| **Crawled, currently not indexed** | It read the page and **chose** not to store it. A quality judgement | Thin or duplicate content. Make the page worth storing. This is the hard one |
| **Alternative page with proper canonical tag** | Working as intended. This URL points at another | Nothing, unless the canonical is wrong |
| **Duplicate, Google chose different canonical than user** | You declared one, Google overrode you | Your signals contradict each other. Align links, sitemap and canonical |
| **Excluded by noindex tag** | There is a `noindex` on the page | Remove it. Usually a staging tag that shipped |
| **Soft 404** | Returns 200 but looks empty | Exactly what a 0 home neighborhood page would be |
| **Blocked by robots.txt** | The bot was refused | Fix `robots.txt`. It may still be indexed from links, with no content |
| **Page with redirect** | It redirects elsewhere | Fine, if intended. Remove it from the sitemap |
| **Not found (404)** | Gone | If it should exist, fix it. If it moved, 301 it |

**Gotcha 9: "Crawled, currently not indexed" is a content verdict, not a technical one.** No tag fixes
it. Google read the page and decided it was not worth storing. For Cove that is the likely verdict on
a neighborhood page with no distinct editorial text, and the fix is writing the text, not adding
markup. **That is a genuinely useful thing to be able to tell the owner.**

### Core Web Vitals

| Metric | Measures | Good |
| --- | --- | --- |
| **LCP** | When the biggest element finishes rendering | under 2.5s |
| **INP** | How fast the page responds to a tap | under 200ms |
| **CLS** | How much the layout jumps while loading | under 0.1 |

For Cove, the 3 things that move these:

1. **Google Fonts** adds a DNS lookup, a connection and a round trip before any text renders. That is
   LCP. Self-hosting is item 3 on Cove's own optimisation list, and now you know why.
2. **Images with no `width` and `height`** cause the page to jump as they load. That is CLS, and it is
   the most irritating thing a page can do to someone reading on a phone.
3. **An unpinned CDN library** (`unpkg.com/leaflet` with no version) is both a performance and a
   stability risk.

**Gotcha 10: Core Web Vitals in Search Console comes from real visitors**, so a new site has no data.
Use PageSpeed Insights or Lighthouse in devtools for a lab measurement in the meantime, and know that
a lab score and real-world data can disagree.

### Timescales, so you can set expectations honestly

| Thing | Realistic |
| --- | --- |
| A new URL crawled | Hours to a few days |
| A new URL indexed | Days to a few weeks |
| A fix reflected in the Pages report | Days |
| Performance data appearing | 2 to 3 days delayed, and only once you appear at all |
| Ranking movement | Weeks to months |

**Gotcha 11: anyone who promises a ranking by a date is selling something.** Including an agent. The
honest answer to "when will we rank" is "indexing in days, ranking in months, and it depends on what
the competition is doing".

---

## 0:55 to 1:45, Walk through

1. **Verify the property.** Domain if you can, URL prefix otherwise. Note which route you took and why.
2. **Submit the sitemap.** Indexing, Sitemaps, `sitemap.xml`, Submit. It may say "Couldn't fetch" for a
   few minutes. Wait.
3. **Inspect every URL.** All 4 pages through URL Inspection. For each, record: on Google or not, the
   reason if not, the user-declared canonical, and the Google-selected canonical.
4. **Run "Test live URL" on the neighborhood page**, then **View tested page**, then the **HTML** tab.
   Search that HTML for `Kendall`. Found or not found is yesterday's question, answered.
5. **Open the Screenshot tab.** This is what Googlebot rendered. Compare it to what you see in your own
   browser.
6. **Read the Pages report.** Count indexed and not indexed, and record every exclusion reason with its
   count.
7. **Open Performance.** On a new property it will be empty. Record that, and set a date to come back.
8. **Open Enhancements.** Confirm your `ItemList` was detected, or record the error.
9. **Run the Rich Results Test** on the neighborhood page: <https://search.google.com/test/rich-results>.
   No verification needed, so this one works for everybody.
10. **Run Lighthouse** in devtools (the Lighthouse tab, Mobile, Analyze). Record LCP, CLS and the
    performance score, and the 3 top opportunities it names.

---

## 1:45 to 2:40, Your turn

`week-04-cove-ship-it/exercises/day-04.md`.

1. Verify a property. Record the kind, why you chose it, and what went wrong if anything. If you could
   not, say which fallback you used.
2. Submit the sitemap. Record the status and the discovered URL count. In a comment, explain the
   difference between discovered and indexed.
3. Inspect all 4 URLs. For each: indexed or not, the reason, the declared canonical, the Google-chosen
   canonical. Put it in a table.
4. **The evidence.** Run "Test live URL" on the neighborhood page and search the rendered HTML for
   `Kendall`. Paste the result. Then answer: are the cards indexable, and how do you know?
5. Read the Pages report. For every exclusion reason present, write 1 sentence on what it means and
   what you would do.
6. For each of these, say which exclusion reason you would expect and why:
   a. A neighborhood page with 0 homes and no editorial text.
   b. `/homes` and `/homes.html` both returning 200 with identical content.
   c. A page you added `noindex` to for staging and forgot.
   d. A brand new page with no internal links pointing at it.
7. Open Performance. If it is empty, say so and explain why. If it has data, find a query with
   impressions and almost no clicks and say what you would change.
8. Run Lighthouse on mobile. Record LCP, CLS and the score. Fix the single biggest opportunity it names
   and record the before and after.
9. Confirm your structured data is detected, in Enhancements or the Rich Results Test. If it has an
   error, paste it and fix it.
10. **The deliverable.** Write the Search Console section of your handover, 1 page:
    - how the property is verified, and the exact thing that must never be deleted
    - the indexed status of all 4 pages today
    - whether the client-rendered content is indexed, with your evidence
    - the 4 reports and which question each answers
    - what to check weekly, and what to ignore
    - realistic timescales, with no promises

---

## 2:40 to 2:55, Check yourself

`solutions/day-04.md`, and
[docs/06-seo-and-search-console.md](../../docs/06-seo-and-search-console.md) for the full reference.

### Common mistakes

| What you did | Why it costs you |
| --- | --- |
| Chose URL prefix with DNS available | 4 properties reporting different numbers |
| Re-edited the DNS record after one failed verify | Broke a setup that was about to work. Wait and retry |
| Deleted the TXT record or the HTML file after verifying | The property lapsed, and the history went with it |
| Read "discovered" as "indexed" | Reported pages as live that Google had not stored |
| Trusted the cached result after a fix | Thought the fix failed. Use Test live URL |
| Requested indexing daily | Burned the quota, changed nothing |
| Ignored the Google-selected canonical | Missed the actual bug |
| Treated "Crawled, currently not indexed" as technical | Added tags to a content problem |
| Panicked at empty Performance data on a new site | There is nothing to show yet |
| Compared today's Performance to yesterday's | The data is delayed and sampled. Use 28 day windows |
| Reported a Lighthouse score as real-world Core Web Vitals | One is a lab test, one is real visitors |
| Promised a ranking by a date | Nobody can |

### Gotcha review

1. Domain or URL prefix, and why?
2. What must you never delete after verifying?
3. What is the difference between the indexed result and "Test live URL"?
4. The declared and Google-selected canonicals differ. What is the bug?
5. What does "Crawled, currently not indexed" mean, and what fixes it?
6. What would you expect for a neighborhood page with 0 homes?
7. High impressions and almost no clicks: what do you change?
8. Why is Performance empty on a brand new property?
9. How do you get actual evidence about whether client-rendered cards are indexed?

---

## 2:55 to 3:00, Done when

- [ ] A property is verified, or I used a fallback and said which
- [ ] The sitemap is submitted and I recorded the status and the URL count
- [ ] All 4 URLs inspected, in a table, with both canonicals
- [ ] I have **evidence**, not a guess, about whether the cards are indexed
- [ ] Every exclusion reason in the Pages report is written down with a response
- [ ] Lighthouse run on mobile, 1 opportunity fixed, before and after recorded
- [ ] Structured data confirmed detected
- [ ] The Search Console handover section is written, with no promises in it
- [ ] "How Google sees Cove" artifact updated with what you actually found
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

Deploy, document, and the capstone. The last day.
