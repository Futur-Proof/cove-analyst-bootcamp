# Week 4, Day 2 exercises: build the neighborhood cards

Work in `cove/web/cards.js`. Record answers and screenshots in `my-answers/w4d2.md`.

Verify each phase before starting the next.

## Phase 1: the data

1. Implement `fetchStats`. Requirements:
   - name the columns, no `select=*`
   - order in the database, cheapest median first, with `nullslast`
   - both the `apikey` and `Authorization: Bearer` headers
   - check `response.ok` **before** calling `.json()`

   **Expected: 12 rows, Morningside last.**

2. Break it on purpose. Record exactly what the console shows for each:
   - a view name that does not exist (404)
   - a wrong publishable key (401)
   - a malformed `select` (400)

   **3 different messages. Paste all 3.**

## Phase 2: render

3. Implement `quotable`. In a comment: why 2 conditions, and what renders if you drop the second?

4. Implement `figureHtml` with all 3 distinct cases. In a comment: why must "0 homes" and "too few to
   quote" not share a message?

5. Implement `cardHtml`:
   - the walk score chip always
   - the Brightline chip only when true
   - the days-on-market chip only on a quotable card

   **Expected: Kendall `$983` across 11 homes. Aventura 5 homes, suppressed. Morningside 0.**

## Phase 3: states

6. Implement `provenanceLine`, computed from the data. It must name the quoted count, the floor, the
   definition of price per room, the population, and the as-of date.

7. Make all 3 non-loaded states happen on purpose. Screenshot each. Confirm Retry actually retries.

## Phase 4: verify

8. Run the checklist in `docs/07-responsive-ux.md`:
   - 320px: no horizontal scroll
   - 1440px: multiple columns
   - all 3 theme states
   - keyboard only: Tab reaches everything, focus ring visible
   - 200% zoom: nothing cut off

   Record every failure and fix it.

9. Point `week-04-cove-ship-it/solutions/test_cards.js` at your `cards.js` (change the `path.join`
   line) and make all 22 assertions pass.

   ```
   node week-04-cove-ship-it/solutions/test_cards.js
   ```

10. **The one the tests exist for.** A neighborhood with 9 homes and a NULL `median_per_room` must
    render as "too few listings", not `$NaN`. You cannot easily produce that row in the database, so
    prove it with a test.

    In a comment: how can this state arise in production, and what would have rendered without the
    second condition in `quotable`?

## Commit

Branch `w4d2-cards`, commit as you go, PR with `Closes #n`, merge, delete the branch.
