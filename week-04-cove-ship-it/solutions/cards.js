// Week 4, Day 2 solution: the neighborhood cards.
//
// Copy over cove/web/cards.js once you have written your own.
//
// Every decision in here traces back to an earlier lesson, and the comments
// say which. That traceability is the point: by week 4 nothing should be a
// fresh judgement call.

(function () {
  "use strict";

  const cfg = window.COVE_CONFIG;

  const els = {
    cards: document.getElementById("cards"),
    loading: document.getElementById("cards-loading"),
    empty: document.getElementById("cards-empty"),
    error: document.getElementById("cards-error"),
    retry: document.getElementById("cards-retry"),
    provenance: document.getElementById("provenance"),
  };

  // Exactly one state visible at a time.
  function setState(name) {
    els.loading.hidden = name !== "loading";
    els.empty.hidden = name !== "empty";
    els.error.hidden = name !== "error";
    els.cards.hidden = name !== "loaded";
  }

  const money = new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
    maximumFractionDigits: 0,
  });

  const SELECT = [
    "slug",
    "name",
    "walk_score",
    "brightline",
    "homes",
    "median_per_room",
    "median_days_on_market",
  ].join(",");

  async function fetchStats() {
    // Name the columns. `select=*` would break the day somebody adds a column
    // to the view, and it moves data nobody reads. Week 1 day 1.
    //
    // Order in the DATABASE, not in JavaScript. PostgREST passes this straight
    // to SQL, so the index does the work. Same principle as pushing a filter
    // to the server rather than filtering a downloaded list. Week 3 day 3.
    //
    // nullslast matters: Morningside has a NULL median, and without it the
    // cheapest-first sort opens with the neighborhood that has no homes.
    // Week 1 day 1, gotcha 3.
    const url =
      `${cfg.supabaseUrl}/rest/v1/neighborhood_stats` +
      `?select=${encodeURIComponent(SELECT)}` +
      `&order=median_per_room.asc.nullslast`;

    const response = await fetch(url, {
      headers: {
        apikey: cfg.supabasePublishableKey,
        Authorization: `Bearer ${cfg.supabasePublishableKey}`,
        Accept: "application/json",
      },
    });

    // Status FIRST, body second. A failing PostgREST returns a JSON error
    // object, and parsing it as data gives you "rows.map is not a function"
    // instead of "401 Unauthorized". Week 3 day 3.
    if (!response.ok) {
      const body = await response.text();
      throw new Error(`HTTP ${response.status}: ${body.slice(0, 200)}`);
    }

    return response.json();
  }

  function escapeHtml(value) {
    return String(value === null || value === undefined ? "" : value)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;")
      .replace(/'/g, "&#39;");
  }

  // The honesty rule, in one place so it cannot be applied inconsistently.
  // Week 2 day 2: a median from 5 homes moves hundreds of dollars when one
  // listing changes, so it is not a neighborhood characteristic.
  function quotable(row) {
    return row.homes >= cfg.minHomesForMedian && row.median_per_room != null;
  }

  function figureHtml(row) {
    // Three distinct cases, three distinct messages. Collapsing any two of
    // them into one is where a page starts lying.
    if (row.homes === 0) {
      return `
        <div class="figure">0</div>
        <div class="n">No homes listed here yet</div>`;
    }

    if (!quotable(row)) {
      const n = row.homes === 1 ? "1 home" : `${row.homes} homes`;
      return `
        <div class="figure">${escapeHtml(n)}</div>
        <div class="suppressed">Too few listings to quote a typical price yet</div>`;
    }

    const perRoom = money.format(Math.round(row.median_per_room));
    const n = row.homes === 1 ? "1 home" : `${row.homes} homes`;
    return `
      <div class="figure">${escapeHtml(perRoom)}</div>
      <div class="n">median per room, across ${escapeHtml(n)}</div>`;
  }

  function cardHtml(row) {
    const chips = [];
    if (row.walk_score != null) {
      chips.push(`<span class="chip">Walk ${escapeHtml(row.walk_score)}</span>`);
    }
    if (row.brightline) {
      chips.push(`<span class="chip">Brightline</span>`);
    }
    if (quotable(row) && row.median_days_on_market != null) {
      chips.push(
        `<span class="chip">${escapeHtml(Math.round(row.median_days_on_market))} days on market</span>`
      );
    }

    return `
      <article class="card">
        <h2>${escapeHtml(row.name)}</h2>
        ${figureHtml(row)}
        <div class="meta">${chips.join("")}</div>
      </article>`;
  }

  function provenanceLine(rows) {
    const quoted = rows.filter(quotable).length;
    const suppressed = rows.length - quoted;
    const asOf = new Date().toISOString().slice(0, 10);

    // Shortened from the week 2 day 2 paragraph, but nothing load-bearing is
    // dropped: the population, the floor, the definition and the date all stay.
    return (
      `Median price per room for the ${quoted} of ${rows.length} mapped ` +
      `neighborhoods with ${cfg.minHomesForMedian} or more listed homes. ` +
      `${suppressed} have too few listings to quote. Price per room is the ` +
      `whole home's asking rent divided by its bedroom count. Figures cover ` +
      `homes tagged to a Cove neighborhood, which is a minority of all listed ` +
      `homes. As of ${asOf}.`
    );
  }

  async function render() {
    setState("loading");
    try {
      const rows = await fetchStats();

      if (!Array.isArray(rows) || rows.length === 0) {
        setState("empty");
        return;
      }

      els.cards.innerHTML = rows.map(cardHtml).join("");
      els.provenance.textContent = provenanceLine(rows);
      setState("loaded");
    } catch (err) {
      // The real error goes to the console for you. The visitor gets a
      // sentence. Putting a raw error on the page is noise to them and
      // occasionally tells a stranger about your stack.
      console.error("[cove] neighborhood cards failed:", err);
      setState("error");
    }
  }

  els.retry.addEventListener("click", render);
  render();

  // Exposed so the exercises can test the pure functions without a browser.
  window.__coveCards = { cardHtml, figureHtml, quotable, provenanceLine, escapeHtml };
})();
