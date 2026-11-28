# Week 4, Day 4 exercises: Google Search Console

Answers in `my-answers/w4d4.md`.

**If you cannot verify a domain**, read the fallbacks in the lesson first. Exercises 1 to 4 need a
verified property; 5 to 10 can be done with reasoning plus the unauthenticated tools. **Say which
route you took.**

## Verify and submit

1. Verify a property. Record the kind (Domain or URL prefix), why you chose it, and what went wrong if
   anything. If you could not verify, say which fallback you used.

2. Submit the sitemap. Record the status and the discovered URL count.
   In a comment: what is the difference between **discovered** and **indexed**?

## Inspect

3. Inspect all 4 URLs. Fill in this table:

   | URL | On Google? | Reason if not | Declared canonical | Google-selected canonical |
   | --- | --- | --- | --- | --- |

   If any row has 2 different canonicals, say what that gap means.

4. **The evidence.** Run "Test live URL" on the neighborhood page, open **View tested page**, then the
   **HTML** tab, and search it for `Kendall`. Paste the result.

   Then answer: **are the cards indexable, and how do you know?** This is yesterday's suspicion,
   settled.

## Read the reports

5. Read the Pages report. For every exclusion reason present, write 1 sentence on what it means and
   what you would do about it.

6. For each of these, say which exclusion reason you would **expect**, and why:
   a. A neighborhood page with 0 homes and no editorial text.
   b. `/homes` and `/homes.html` both returning 200 with identical content.
   c. A page you added `noindex` to for staging and forgot about.
   d. A brand new page with no internal links pointing at it.

7. Open Performance. If it is empty, say so and explain why. If it has data, find a query with
   impressions and almost no clicks, and say what you would change and why that is cheaper than a
   ranking improvement.

## Measure

8. Run Lighthouse on mobile (devtools, Lighthouse tab, Mobile, Analyze). Record LCP, CLS and the
   performance score. Fix the single biggest opportunity it names and record the before and after.

9. Confirm your structured data is detected, in Enhancements or the
   [Rich Results Test](https://search.google.com/test/rich-results). If it has an error, paste it and
   fix it.

## The deliverable

10. Write the Search Console section of your handover, 1 page:

    - how the property is verified, and the exact thing that must never be deleted
    - the indexed status of all 4 pages today
    - whether the client-rendered content is indexed, **with your evidence**
    - the 4 reports and which question each answers
    - what to check weekly, and what to ignore
    - realistic timescales, **with no promises**
