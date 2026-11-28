# Responsive UX

Reference for week 4. Read the first 2 sections before you write any CSS.

## The one rule

**Design for a 360 pixel phone first, then let the layout grow.**

Not because phones are fashionable, because of the data: a consumer housing site in Miami gets most of
its traffic from people on phones, often outdoors, often on cellular. If the page works at 360 pixels
it will work everywhere. If you design at 1440 and shrink, you will spend a week patching.

The practical version: open your browser's device toolbar (`Cmd/Ctrl+Shift+M` in Chrome), set it to
360 x 640, and build there. Only widen it once the narrow version is finished.

## The 3 things that make a page responsive, and nothing else

Most of what people call responsive design is these 3 lines plus restraint.

**1. The viewport meta tag.** Without it, a phone pretends to be 980 pixels wide and zooms out, so
your text is unreadable and Google marks the page as not mobile friendly.

```html
<meta name="viewport" content="width=device-width, initial-scale=1">
```

**2. Nothing has a fixed width.** Percentages, `max-width`, `minmax()`, `fr` units. A single
`width: 400px` on a container creates a horizontal scrollbar at 360 pixels, and horizontal scroll is
the clearest signal a page was never opened on a phone.

```css
.card { width: 100%; max-width: 420px; }
img { max-width: 100%; height: auto; }
```

**3. The layout reflows rather than shrinking.** 3 columns become 1. A sidebar moves above the
content. This is what grid and flex are for.

## Grid, in the 4 lines you actually need

```css
.cards {
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(260px, 1fr));
    gap: 16px;
}
```

**Read that third line, because it is the whole trick.** "As many columns as fit, each at least 260
pixels wide, sharing the leftover space equally." At 360 pixels that is 1 column. At 800 it is 3. At
1400 it is 5. **No breakpoints, no media queries, no numbers to maintain.**

| Piece | Means |
| --- | --- |
| `auto-fit` | Fit as many as will go, and collapse empty tracks |
| `minmax(260px, 1fr)` | Never narrower than 260px, otherwise share the space |
| `gap: 16px` | Space between, with no margin arithmetic |

`auto-fill` is the same except it keeps empty tracks, which leaves a gap when you have 2 cards and
room for 5. **Use `auto-fit`** unless you specifically want the grid to hold its shape.

**Gotcha 1: `minmax(260px, 1fr)` overflows below 260 pixels plus padding.** On a 360 pixel phone with
20 pixels of body padding each side you have 320, so 260 is safe. 300 is not. Test at 320, which is
the narrowest phone still in use.

## Flex, for the other case

Grid is for 2 dimensional layout. Flex is for a row or column of things, especially when they should
wrap.

```css
.chips {
    display: flex;
    flex-wrap: wrap;
    gap: 8px;
}

.card-header {
    display: flex;
    justify-content: space-between;   /* ends apart */
    align-items: baseline;            /* text baselines aligned */
    gap: 12px;
}
```

**Gotcha 2: `flex-wrap: nowrap` is the default**, so a row of 5 chips will squash or overflow rather
than wrapping. Add `flex-wrap: wrap` to anything that holds a variable number of items.

**Gotcha 3: use `gap`, not margins.** Margins on children collapse unpredictably, double up between
items, and leave an unwanted one on the last item. `gap` is a single property on the parent and it is
always right.

## Media queries, when you actually need one

```css
/* Mobile first: the default rules ARE the phone layout. */
.wrap { display: grid; grid-template-columns: 1fr; gap: 24px; }

/* Then ADD complexity at wider sizes. */
@media (min-width: 900px) {
    .wrap { grid-template-columns: 220px 1fr; gap: 48px; }
}
```

**Always `min-width`, never `max-width`.** `min-width` means "the base styles are the phone, and
wider screens get more", which is additive and easy to reason about. `max-width` means "the base is
desktop and phones get overrides", which is subtractive and ends in a pile of exceptions.

**Gotcha 4: pick breakpoints from your content, not from device names.** There is no iPhone width
worth coding to, and there never was. Widen the window until the layout looks wrong, and put a
breakpoint there. 2 or 3 breakpoints is normal for a page like this. 7 means the layout is fighting
you.

## Type that scales without breakpoints

```css
h1 { font-size: clamp(32px, 6vw, 56px); }
body { font-size: 16px; line-height: 1.6; }
p { max-width: 68ch; }
```

`clamp(min, preferred, max)` scales with the viewport and stops at both ends. One line replaces 3
media queries.

| Rule | Why |
| --- | --- |
| Body text **never below 16px** | Below that, iOS Safari zooms the page when an input is focused |
| `line-height: 1.6` for body | 1.2 is for headings only. Tight body text is unreadable on a phone |
| `max-width: 68ch` on paragraphs | 45 to 75 characters per line. `ch` units mean it tracks the font |
| `text-wrap: balance` on headings | Stops a 4 word heading breaking 3 and 1 |

**Gotcha 5: `vw` units alone never stop growing.** `font-size: 6vw` is 86px on a 1440 screen. Always
`clamp()` it, or you get billboard text on a desktop.

## Touch targets

```css
.btn, a.card-link, select, input {
    min-height: 44px;
    padding: 12px 16px;
}
```

**44 x 44 pixels is the minimum for anything tappable.** It is Apple's guideline and it is also just
the size of a fingertip. A 24 pixel icon button is a source of constant mis-taps, and the people who
notice are the ones with larger hands, poorer eyesight, or a bus.

Also: **space between targets**. Two 44 pixel buttons touching is still hard to use. Give them 8
pixels of gap.

## Colour and contrast

```css
:root {
    --ink: #1F2A40;
    --muted: #4A5772;
    --bg: #F7F8FA;
    --line: #DCE2EC;
}
```

| Requirement | Ratio |
| --- | --- |
| Body text against its background | **4.5:1 minimum** |
| Large text (24px+, or 19px+ bold) | 3:1 |
| Interactive borders and icons | 3:1 |

Check with your browser's devtools: inspect the text, and the colour swatch shows the contrast ratio
and whether it passes.

**Gotcha 6: a light grey on white that looks elegant on your laptop is unreadable outdoors.** Cove's
users are standing on a street in Miami looking at neighborhoods. `#999` on `#fff` is 2.8:1 and it
fails. Cove's `--muted` at `#4A5772` on `#F7F8FA` passes comfortably.

**Gotcha 7: never use colour as the only signal.** "Red means unavailable" is invisible to about 8%
of men. Add a word, an icon or a border.

## Dark mode, and the 3 states nobody plans for

A visitor has 3 possible states, not 2: explicit light, explicit dark, and "whatever the system says",
which is the default and the most common.

```css
/* The complete light palette on bare :root. */
:root {
    --bg: #F7F8FA;
    --surface: #FFFFFF;
    --text: #1F2A40;
    --line: #DCE2EC;
}

/* Only the tokens change for a dark system preference. */
@media (prefers-color-scheme: dark) {
    :root:not([data-theme="light"]) {
        --bg: #111726;
        --surface: #18203A;
        --text: #E9EFFC;
        --line: #2B3655;
    }
}

/* And again for an explicit choice, so a toggle wins either way. */
:root[data-theme="dark"] {
    --bg: #111726;
    --surface: #18203A;
    --text: #E9EFFC;
    --line: #2B3655;
}
```

**Gotcha 8: never give a colour its only definition inside a media query.** A token defined only under
`prefers-color-scheme: dark` does not exist in light mode, and you get one theme's text on the other
theme's background. Define the full palette on bare `:root`, and only **redefine** tokens in the
blocks.

**Gotcha 9: `body` needs an explicit background from a token.** A transparent body shows whatever is
behind it, which in an embedded context is the host's colour, not yours.

## Loading, empty and error states

Every list on a page has 4 states. Most pages ship 1.

| State | What the user sees |
| --- | --- |
| **Loading** | A skeleton or "Loading neighborhoods...". Not a blank screen |
| **Empty, correctly** | "No homes match these filters. Try widening your budget." |
| **Error** | "We could not load homes just now. Retry." plus a button |
| **Loaded** | The content |

**Gotcha 10: an empty state and an error state must look different.** "No homes found" when the API
actually returned a 500 sends the user away believing there are no homes. They are different facts and
they need different words.

**Gotcha 11: a page that renders nothing until the data arrives is invisible to search engines.** The
HTML must carry the title, the headings and a static summary. The dynamic part enhances it. Week 4
day 3 covers why.

## Images

```html
<img src="/img/coral-gables.jpg"
     alt="A shared kitchen in a Coral Gables house"
     width="800" height="600"
     loading="lazy">
```

| Attribute | Why |
| --- | --- |
| `alt` | Screen readers, and what shows when the image fails. Describe it, do not caption it |
| `width` and `height` | Lets the browser reserve the space, which stops the page jumping as images load |
| `loading="lazy"` | Do not download images below the fold until they are needed |

**Gotcha 12: a missing `width` and `height` causes layout shift**, which is a measured Core Web
Vitals failure and the single most irritating thing a page can do to someone reading it on a phone.

## Accessibility, the 6 things that cover most of it

1. **Semantic HTML.** `<button>` for a button, `<a>` for a link, `<h1>` to `<h3>` in order. A
   `<div onclick>` is not keyboard reachable and is invisible to a screen reader.
2. **A visible focus ring.** `:focus-visible { outline: 3px solid var(--accent); outline-offset: 3px; }`
   Never `outline: none` without a replacement.
3. **One `<h1>` per page**, and do not skip levels for visual size. Use CSS for size.
4. **Labels on inputs.** `<label for="budget">` tied to `<select id="budget">`. A placeholder is not
   a label: it disappears when you type.
5. **`alt` on every image.** Empty `alt=""` for purely decorative ones, which tells a screen reader
   to skip it.
6. **Respect reduced motion.**
   ```css
   @media (prefers-reduced-motion: reduce) {
       * { animation: none !important; transition: none !important; }
   }
   ```

## Performance, the 5 that matter for Cove

1. **Self-host fonts, or use system fonts.** Google Fonts costs a DNS lookup, a connection and a
   round trip before any text renders. This is item 3 on Cove's own optimisation list.
2. **Pin your library versions.** `unpkg.com/leaflet` with no version will one day serve a new major
   version and break the map. `unpkg.com/leaflet@1.9.4` will not.
3. **`loading="lazy"` on below-the-fold images.**
4. **Query the database for what the page shows, not for everything.** Filtering, sorting and paging
   belong in SQL. `/homes` does this, and it is why it works with 7,199 listings.
5. **Reserve space for anything that loads late**, with `width`/`height` on images and a fixed
   min-height on a card. No layout shift.

## The checklist, before you call a page done

- [ ] No horizontal scroll at 320 pixels
- [ ] Every tappable thing is at least 44 x 44 pixels, with gaps between
- [ ] Body text is 16px or more, with `line-height` 1.5 or more
- [ ] Body text contrast is at least 4.5:1, checked in devtools
- [ ] Works in light, dark **and** system-default themes
- [ ] Loading, empty and error states all exist and all read differently
- [ ] Every image has `alt`, `width` and `height`
- [ ] Keyboard only: `Tab` reaches everything and the focus ring is visible
- [ ] The viewport meta tag is present
- [ ] Wide content (a table, a map, a code block) scrolls inside its own container, not the page
- [ ] Zoomed to 200%, nothing is cut off or overlapping
