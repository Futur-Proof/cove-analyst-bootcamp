# Week 4, Day 2: Build the neighborhood cards

**3 hours.** Phases 1 to 4 of yesterday's spec: fetch, render, states, and the honesty rule.

---

## 0:00 to 0:10, Why this matters at Cove

Today the 2 weeks of SQL become something a stranger can use.

The thing to notice as you work: **you will not make a single new judgement call.** Every decision was
already made:

| Decision | Made in |
| --- | --- |
| Active homes only | Week 1 day 1 |
| All 12 neighborhoods, including the one with 0 homes | Week 1 day 4 |
| `per_room` computed once, with the cast and the `nullif` | Week 1 day 1 |
| Median, not average | Week 2 day 2 |
| A floor of 8 homes before quoting a median | Week 2 day 2 |
| Order in the database, not in JavaScript | Week 3 day 3 |
| Check the status code before parsing the body | Week 3 day 3 |
| The publishable key is safe, the service key is not | Week 3 day 3 |
| 4 states, 44 pixel targets, 3 theme states | Week 4 day 1 |

That is what a course is for. Today is assembly, and if it feels like assembly, the first 3 weeks
worked.

---

## 0:10 to 0:55, Concepts

### `fetch`, and the 3 lines that matter

```javascript
const response = await fetch(url, {
  headers: {
    apikey: cfg.supabasePublishableKey,
    Authorization: `Bearer ${cfg.supabasePublishableKey}`,
    Accept: "application/json",
  },
});

if (!response.ok) {
  const body = await response.text();
  throw new Error(`HTTP ${response.status}: ${body.slice(0, 200)}`);
}

return response.json();
```

**Gotcha 1: `fetch` does not throw on a 404 or a 500.** It only rejects on a network failure. A 401
comes back as a perfectly successful promise with `response.ok === false`. So **you must check
`response.ok` yourself**, every time. This is the single most common mistake with `fetch` and it is
exactly the week 3 day 3 rule in a different language.

**Gotcha 2: check the status before calling `.json()`.** A failing PostgREST returns a JSON error
object, so `.json()` succeeds and hands you `{code, message, hint}`. Then `rows.map` fails with
`rows.map is not a function`, and you spend 20 minutes debugging a rendering problem that is actually
a 401.

**Gotcha 3: Supabase needs the key in 2 headers.** `apikey` and `Authorization: Bearer`. Sending only
one gives you a 401 that looks like a wrong key.

### PostgREST: your SQL knowledge, as a URL

Supabase turns every table and view into a REST endpoint. The query parameters are SQL.

| SQL | PostgREST |
| --- | --- |
| `select slug, name, homes` | `?select=slug,name,homes` |
| `where hood = 'kendall'` | `&hood=eq.kendall` |
| `where price <= 1300` | `&price=lte.1300` |
| `where beds >= 3` | `&beds=gte.3` |
| `where hood is null` | `&hood=is.null` |
| `where hood in ('a','b')` | `&hood=in.(a,b)` |
| `order by price asc` | `&order=price.asc` |
| `order by x asc nulls last` | `&order=x.asc.nullslast` |
| `limit 24 offset 24` | `&limit=24&offset=24` |

```
/rest/v1/neighborhood_stats?select=slug,name,homes,median_per_room&order=median_per_room.asc.nullslast
```

Three things to get right:

**1. Name the columns.** `select=*` moves data nobody reads and breaks the day somebody adds a column.
Week 1 day 1's rule, unchanged.

**2. Order in the database.** PostgREST passes `order=` straight to SQL, so the index does the work.
Sorting a downloaded array in JavaScript works at 12 rows and not at 7,199.

**3. `nullslast`.** Morningside's median is NULL. Without `nullslast`, a cheapest-first sort opens
with the neighborhood that has no homes at all. Week 1 day 1, gotcha 3, in a URL.

**Gotcha 4: an unknown PostgREST filter is a 400, not silence.** Unlike many APIs, it tells you. The
message names the problem and is worth reading rather than guessing.

**Gotcha 5: a view only has an endpoint if the role has `select` on it.** A 404 on a view you can see
in the SQL editor means a missing `grant`. Week 2 day 5.

### Rendering

```javascript
els.cards.innerHTML = rows.map(cardHtml).join("");
```

`rows.map(fn)` is a list comprehension. `.join("")` concatenates. One assignment, one reflow.

**Gotcha 6: never append inside a loop.** `rows.forEach(r => els.cards.innerHTML += cardHtml(r))`
reparses the entire container on every iteration. At 12 rows it is invisible; at 7,199 it locks the
tab. Build the string, assign once.

**Gotcha 7: escape anything from the database before putting it in HTML.**

```javascript
`<h2>${row.name}</h2>`                  // wrong, always
`<h2>${escapeHtml(row.name)}</h2>`      // right, always
```

The neighborhood names here are editorial and trusted. **Do it anyway**, because the day this page
renders a host-submitted room title, the habit is already in place and the vulnerability never
exists. It is the same reasoning as `%s` placeholders instead of f-strings in SQL: the rule is "never
interpolate untrusted data", and you keep it everywhere so you cannot forget where the boundary is.

### Pure functions, so the hard logic can be tested

Notice how the solution is split:

| Function | Takes | Returns | Touches the DOM |
| --- | --- | --- | --- |
| `quotable(row)` | a row | true or false | No |
| `figureHtml(row)` | a row | a string | No |
| `cardHtml(row)` | a row | a string | No |
| `provenanceLine(rows)` | rows | a string | No |
| `fetchStats()` | nothing | rows | No |
| `render()` | nothing | nothing | **Yes** |

**Only `render` touches the document.** Everything else is data in, string out.

That is not tidiness, it is testability. `week-04-cove-ship-it/solutions/test_cards.js` runs **22
assertions against those functions with no browser at all**, including the ones that are hard to
check by eye:

```
  ok   9 homes with a NULL median is not quotable
  ok   NULL median with enough homes is suppressed, not NaN
  ok   zero homes shows 0
  ok   zero homes does not say 'too few'
  ok   a name containing HTML is escaped
  ok   names how many are quoted
```

A `render()` that fetched, decided and wrote to the DOM in one function could not be tested at all,
and the suppression rule, which is the most important logic on the page, would only ever be checked by
looking at it.

**Gotcha 8: the state you cannot easily produce is the state that ships broken.** A neighborhood with
9 homes and no median at all (because none of them have a bedroom count) is a real possibility and
almost impossible to see in the browser. The test proves it renders as "too few listings" rather than
`$NaN`.

### The honesty rule, in exactly one place

```javascript
function quotable(row) {
  return row.homes >= cfg.minHomesForMedian && row.median_per_room != null;
}
```

**Two conditions, not one**, and the second is the one people miss. 9 homes passes the floor, but if
every one of them has an unknown bedroom count, `median_per_room` is NULL and there is no figure to
print. Without that check you render `$NaN`.

Three cases, three distinct messages:

| `homes` | `median_per_room` | The card says |
| --- | --- | --- |
| 0 | NULL | **0**, "No homes listed here yet" |
| 1 to 7 | anything | **5 homes**, "Too few listings to quote a typical price yet" |
| 8+ | NULL | **9 homes**, "Too few listings to quote a typical price yet" |
| 8+ | a number | **$983**, "median per room, across 11 homes" |

**Gotcha 9: collapsing any 2 of those into one message is where a page starts lying.** "0 homes" and
"too few to quote" are different facts: one means Cove has no supply there, the other means Cove has
some and will not generalise from it. A host reading the page reacts differently to each.

**Gotcha 10: `!= null` with 2 equals signs is deliberate here.** In JavaScript, `x != null` is true
for both `null` and `undefined`, which is exactly what you want when a JSON field might be either.
This is the one place the loose operator is correct; everywhere else use `===`.

### The provenance line

```javascript
function provenanceLine(rows) {
  const quoted = rows.filter(quotable).length;
  const suppressed = rows.length - quoted;
  const asOf = new Date().toISOString().slice(0, 10);
  return `Median price per room for the ${quoted} of ${rows.length} mapped ` +
         `neighborhoods with ${cfg.minHomesForMedian} or more listed homes. ` +
         `${suppressed} have too few listings to quote. Price per room is the ` +
         `whole home's asking rent divided by its bedroom count. Figures cover ` +
         `homes tagged to a Cove neighborhood, which is a minority of all listed ` +
         `homes. As of ${asOf}.`;
}
```

This is the week 2 day 2 paragraph, shortened for a web page. **Nothing load-bearing was dropped:**
the population, the floor, the definition and the date all survive.

It is also **computed from the data**, not typed. If the floor changes, or a neighborhood crosses it,
the sentence updates itself. A hardcoded "9 of 12 neighborhoods" would be wrong the first time supply
moved, and nobody would notice.

**Gotcha 11: `textContent`, not `innerHTML`, for the provenance line.** It is plain text, and
`textContent` cannot inject markup. Use `innerHTML` only where you are deliberately building HTML.

### Error handling that is useful to both audiences

```javascript
} catch (err) {
  console.error("[cove] neighborhood cards failed:", err);
  setState("error");
}
```

**The real error to the console, a sentence to the visitor.** Putting a raw error on the page is noise
to them and occasionally tells a stranger about your stack. Swallowing it entirely means you cannot
debug a report of "the page is broken".

The `[cove]` prefix is so you can filter the console on a page with other scripts running. Week 3's
logging habit, in the browser.

---

## 0:55 to 1:45, Walk through

Work through the phases. **Verify each one before starting the next.** That is yesterday's phasing
rule, and today is where it pays.

### Phase 1: the data reaches the browser

Put your real values in `cove/web/config.js`, then open `cove/web/neighborhoods.html` in a browser.
It shows "Loading neighborhoods..." forever, because `fetchStats` throws. Open devtools (`F12`) and
confirm the error in the console says `not implemented`.

Now implement `fetchStats`. Then, in the console:

```javascript
await window.__coveCards === undefined   // true for now
```

Easier: add a temporary `console.log(rows)` in `render()` and reload. You want 12 objects, with
`median_per_room` ascending and `null` last.

**Verify phase 1:** 12 rows in the console, Morningside last, and the Network tab shows a 200.

**If it is a 401:** both headers? **404:** the `grant`, or a typo in the view name. **400:** read the
message, it names the problem. **CORS error:** the URL is wrong, often a missing `/rest/v1`.

### Phase 2: cards appear

Implement `escapeHtml` (it is given), `quotable`, `figureHtml` and `cardHtml`. Reload.

**Verify phase 2:**

| Check | Expected |
| --- | --- |
| Card count | 12 |
| Kendall | `$983`, "median per room, across 11 homes" |
| Aventura | "5 homes", "Too few listings to quote a typical price yet" |
| Morningside | "0", "No homes listed here yet" |
| At 360px | 1 column, no horizontal scroll |
| At 1440px | 4 or 5 columns |
| Dark mode | Readable, in all 3 theme states |

### Phase 3: the states

Make each one happen on purpose:

```javascript
// Error: break the URL in fetchStats
const url = `${cfg.supabaseUrl}/rest/v1/does_not_exist?select=*`;
// Reload. Error state, Retry button, real error in the console.

// Empty: return nothing
return [];
// Reload. Empty state. NOT the error state.

// Loading: throttle the network
// Devtools, Network tab, set throttling to "Slow 3G", reload.
```

**Verify phase 3:** all 3 reachable, all 3 reading differently, and Retry actually retries.

**Gotcha 12: Retry must work.** A Retry button that does nothing is worse than no button. The scaffold
wires it to `render`, which resets the state and refetches.

### Phase 4: honesty

Implement `provenanceLine`. Then run the tests:

```bash
node week-04-cove-ship-it/solutions/test_cards.js
```

(Yes, that is a terminal command, and it is the one exception in the course, because there is no
button for running a test file. If you would rather not, open the file and read the 22 assertions:
each one is a sentence describing a case, and checking them by hand against your browser is a slower
version of the same thing.)

Point the test at **your** file by changing the `path.join` line, and make all 22 pass.

**Verify phase 4:** 22 passing, and the provenance line visible under the cards naming the population,
the floor and the date.

---

## 1:45 to 2:40, Your turn

`week-04-cove-ship-it/exercises/day-02.md`. Work in `cove/web/cards.js`.

1. Implement `fetchStats`. Name the columns, order in the database, `nullslast`, both headers, and
   check `response.ok` before parsing. **12 rows.**
2. Break the URL on purpose and record what the console shows for a 404, a 401 (wrong key) and a
   malformed `select`. **3 different messages.**
3. Implement `quotable`. In a comment, explain why it has 2 conditions and what renders if you drop
   the second.
4. Implement `figureHtml` with all 3 distinct cases. In a comment, explain why "0 homes" and "too few
   to quote" must not share a message.
5. Implement `cardHtml` with the walk score chip always, the Brightline chip only when true, and the
   days-on-market chip only on a quotable card.
6. Implement `provenanceLine`, computed from the data, naming the count, the floor, the definition, the
   population and the date.
7. Make all 3 non-loaded states happen on purpose and screenshot each. Confirm Retry works.
8. Run the responsive checklist: 320px, 1440px, all 3 theme states, keyboard only, 200% zoom. Record
   every failure and fix it.
9. Point `test_cards.js` at your `cards.js` and make all 22 assertions pass.
10. **The one the tests exist for.** Make a neighborhood that has 9 homes and a NULL median render
    correctly. You cannot easily produce this in the database, so prove it with a test. In a comment,
    say how this state can arise in production and what it would have rendered without the second
    condition in `quotable`.

---

## 2:40 to 2:55, Check yourself

`solutions/cards.js` and `solutions/test_cards.js`.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| Did not check `response.ok` | `rows.map is not a function` | `fetch` does not throw on 4xx. The error object parsed fine as JSON |
| Called `.json()` before checking the status | A confusing render bug that was a 401 | Status first, body second |
| Sent only the `apikey` header | 401 | Supabase needs `apikey` **and** `Authorization: Bearer` |
| `select=*` | More data than needed, and a break when a column is added | Name the columns |
| Sorted in JavaScript | Fine at 12 rows, wrong habit at 7,199 | `order=` in the URL |
| Left out `nullslast` | Morningside first in a cheapest-first list | NULL sorts first on `asc` in some paths. Be explicit |
| `innerHTML +=` in a loop | A locked tab on a big list | Build the string, assign once |
| Interpolated `row.name` unescaped | Worked, and left the hole open for host content | Escape everything, every time |
| `quotable` with only the homes check | `$NaN` on a card | A NULL median passes a count check |
| One message for 0 homes and for too-few | A page that implies Cove has no supply there | Different facts, different words |
| Hardcoded "9 of 12" in the provenance | Wrong the first time supply moved | Compute it from the data |
| `innerHTML` for the provenance line | An injection path for no reason | `textContent` for plain text |
| Put the error message on the page | Noise to the visitor, detail to a stranger | Console for you, a sentence for them |
| Retry button with no handler | Worse than no button | Wire it to `render` |

### Gotcha review

1. Why does `fetch` not throw on a 404, and what must you do about it?
2. Why check the status code before `.json()`?
3. Which 2 headers does Supabase need, and what does one alone give you?
4. What does `nullslast` fix, and which earlier lesson is it?
5. Why does `quotable` have 2 conditions?
6. Why must "0 homes" and "too few to quote" be different messages?
7. Why is only `render()` allowed to touch the DOM?
8. Why escape a neighborhood name you control?
9. Why is the provenance line computed rather than written?

---

## 2:55 to 3:00, Done when

- [ ] All 10 exercises done
- [ ] 12 cards render with the correct figures for Kendall, Aventura and Morningside
- [ ] All 3 non-loaded states reachable, distinct, and Retry works
- [ ] All 22 assertions pass against **my** `cards.js`
- [ ] The responsive checklist passes at 320px and 1440px, in all 3 theme states, keyboard only
- [ ] The provenance line is on the page and computed from the data
- [ ] Committed on a branch, PR opened with `Closes #n`
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

Metadata and structured data. The page works for people; tomorrow it starts working for machines.
