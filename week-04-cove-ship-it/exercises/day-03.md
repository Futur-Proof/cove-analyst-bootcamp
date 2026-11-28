# Week 4, Day 3 exercises: SEO, metadata and structured data

Answers in `my-answers/w4d3.md`. Work in `cove/web/` and `cove/scripts/`.

## Metadata

1. Run `python cove/scripts/update_meta.py --check`. Then deliberately set a description to 100
   characters and run it again. Paste the exact refusal message.
   In a comment: why is failing better than truncating?

2. Write the title and description for all 4 pages **yourself**. Put the distinct part of each title
   first, because a reader scanning 10 results sees the first few words.
   **Required: 4 titles under 60 characters, 4 descriptions between 140 and 160.**

3. Apply it. Then prove idempotency: run it twice and show there is exactly 1 block.
   ```
   grep -c "cove:meta start" cove/web/neighborhoods.html
   ```

4. For each of the 8 tags the script writes, say which of **crawl, index or rank** it affects, or "none
   of the 3" and what it does instead. One line each.

## Crawling

5. Generate the sitemap with `--print`. **15 URLs.** Name the neighborhood that is missing and explain
   the soft 404 risk in your own words.

6. Write `robots.txt`. Then answer in a comment: if you `Disallow: /quiz`, can `/quiz` still appear in
   Google results? Why? What would actually keep it out? Why is doing both self-defeating?

## Structured data

7. Add the JSON-LD to `cards.js`, built from the rendered rows, excluding neighborhoods with 0 homes.
   Validate it at <https://validator.schema.org> and paste the result.

8. **Make it robust.** Write a script that generates the JSON-LD **at build time** from the database
   and writes it into the HTML, so it does not depend on JavaScript running.
   In a comment: what does that buy you over the client-side version?

## The honest finding

9. Disable JavaScript (devtools, `Cmd/Ctrl+Shift+P`, "Disable JavaScript") and reload. List exactly
   what a crawler sees on its first pass and what it does not.

10. **The deliverable.** Write the 3 paragraph report you would send the owner:

    a. What is now indexable, and what you did.
    b. What is **not** indexable, specifically the 7,199 listings on `/homes`, and why.
    c. What it would take to fix (b): 3 options, cheapest first, with your recommendation.

    Do not promise rankings. Give a realistic timescale for indexing.
