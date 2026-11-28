# Week 4: Ship a Cove feature

5 lessons, 3 hours each. A spec, a phased build, a responsive page, metadata machines can read, and
evidence about what Google actually sees.

| Day | Lesson | What it covers |
| --- | --- | --- |
| 1 | [Responsive UX, and writing the spec](lessons/day-01-responsive-ux-and-the-spec.md) | Mobile first, the 4 line grid, 4 states, 3 theme states, and turning a sentence into a phased spec |
| 2 | [Build the neighborhood cards](lessons/day-02-build-the-cards.md) | `fetch`, PostgREST, rendering, the states, the honesty rule, pure functions you can test |
| 3 | [SEO, metadata and structured data](lessons/day-03-seo-and-metadata.md) | Crawl, index and rank; every tag on its step; `robots.txt` vs `noindex`; a generated sitemap; JSON-LD |
| 4 | [Google Search Console](lessons/day-04-search-console.md) | Verifying, submitting, URL Inspection, the 4 reports, every exclusion reason, honest timescales |
| 5 | [Deploy, document, and the capstone](lessons/day-05-deploy-and-handover.md) | The pre-deploy checklist, immutable deploys, the data dictionary, the provenance page, the handover note |

**Deliverable:** live neighborhood cards, responsive, indexed, with a data dictionary and a provenance
page behind every number on them. Plus a capstone artifact carrying its own evidence.

## What you build on

The scaffold is in `cove/web/`. Read every comment before writing anything.

| File | What it is |
| --- | --- |
| `neighborhoods.html` | The page. All 4 states present, the `<h1>` and lede in the HTML, 3 TODO metadata lines |
| `cove.css` | The 4 line responsive grid, the 3 theme states, 44px targets, `tabular-nums` |
| `cards.js` | 3 functions marked not implemented. That is your week |
| `config.js` | What is safe in a browser and what is an incident |

And the 2 scripts for day 3, which are reference implementations to compare against after you have
written your own:

| Script | Does |
| --- | --- |
| `cove/scripts/update_meta.py` | Writes the metadata block. Enforces the length limits, builds every URL from one `BASE`, idempotent |
| `cove/scripts/build_sitemap.py` | Generates `sitemap.xml` and `robots.txt` from the database. 15 URLs, excluding the 0 home neighborhood |

## The tests

`solutions/test_cards.js` runs **22 assertions** against the pure functions in `cards.js`, with no
browser:

```
node week-04-cove-ship-it/solutions/test_cards.js
```

Point it at **your** `cards.js` and make all 22 pass. They exist for the states you cannot easily
produce in the database, which is exactly where a page ships broken:

```
ok   9 homes with a NULL median is not quotable
ok   NULL median with enough homes is suppressed, not NaN
ok   zero homes shows 0
ok   zero homes does not say 'too few'
ok   a name containing HTML is escaped
```

## Nothing new is decided this week

Every judgement call was already made. That is what the first 3 weeks were for.

| Decision | Made in |
| --- | --- |
| Active homes only | W1 D1 |
| All 12 neighborhoods, including the one with 0 homes | W1 D4 |
| `per_room` computed once, with the cast and the `nullif` | W1 D1 |
| Median, not average | W2 D2 |
| A floor of 8 homes before quoting a median | W2 D2 |
| Order in the database, not in JavaScript | W3 D3 |
| Check the status code before parsing the body | W3 D3 |
| The publishable key is safe, the service key is not | W3 D3 |

If week 4 feels like assembly, the first 3 weeks worked.

## Friday

- [ ] All 5 cards in **Done**
- [ ] The page deployed, with the 6 point verification passing
- [ ] 4 documents written: data dictionary, provenance page, handover note, capstone artifact
- [ ] All 20 log entries read, and the 4 questions answered in writing
- [ ] The [full exit rubric](../docs/09-assessment.md), including **"What is the median rent on Cove?"**
      scored out of 8. That last one is the job
