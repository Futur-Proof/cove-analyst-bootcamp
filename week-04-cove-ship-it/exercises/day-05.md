# Week 4, Day 5 exercises: deploy, document, and the capstone

Answers in `my-answers/w4d5.md`. The 4 documents go where stated.

## Deploy

1. Run the full pre-deploy checklist. Search the whole repo for `noindex`, `service_role`,
   `SUPABASE_DB` and `RENTCAST_API_KEY`. Record **every** hit and classify each as fine (a comment, a
   doc, `.env.example`) or an incident (anything a browser downloads).

2. Deploy. Record the URL, then run the 6 point verification:
   - [ ] the page loads
   - [ ] 12 cards render
   - [ ] no horizontal scroll at 320px
   - [ ] the theme follows the system setting
   - [ ] `/sitemap.xml` and `/robots.txt` both load
   - [ ] view source: the metadata block is present, no `TODO` remaining

3. **Deliberately deploy a dirty tree.** Change a file, do not commit, deploy. Then answer: what is
   live, which commit does it correspond to, and how would you roll back? In a comment, explain why
   the rule exists.

4. Request both `/neighborhood` and `/neighborhood.html`. Record the status codes. If both are 200,
   say what the SEO consequence is and what the fix would be.

## Document

5. Finish `docs/data-dictionary.md`. 21 columns. For every nullable column, **measure** the gap with
   the counting query from the lesson and put the number in. "Can be NULL" is not an answer.

6. Write `docs/provenance.md`. At least 6 figures from the neighborhood cards, each with: the value,
   the query, the population it covers, what it excludes, and its as-of date.

7. Write the handover note, under 300 words. It must include what the feature does, how to change the
   copy, how to change the figures, and the 3 things that would break it.

8. Re-run the responsive checklist from day 1 against the deployed page. Compare it to Monday's
   baseline and list what changed.

## Reflect

9. Read all 20 entries in `my-answers/log.md`. Answer in writing:
   1. Which "still fuzzy" lines from week 1 are now obvious?
   2. Which are still fuzzy? Those are your next 2 weeks.
   3. What was the single most expensive mistake you made, and what stops you repeating it?
   4. Name one thing you can do today that you could not on day 1, and name the query or script that
      proves it.

## The capstone

10. Publish the artifact: **"4 weeks, what I can now do"**, linking your other 6 explainer pages.

    One section per skill. Each must carry:
    - the query or code **you** wrote
    - the number it produced
    - one sentence on what you got wrong first

    Then an honest section: 3 things you still cannot do.

    The "got wrong first" lines are what make it credible. Without them it is indistinguishable from
    someone who read a blog post.
