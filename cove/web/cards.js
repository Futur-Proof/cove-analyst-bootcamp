// Week 4 day 2: the neighborhood cards.
//
// This file is a scaffold with the hard decisions already made and the work
// left to you. Read every comment before you write anything.
//
// The data comes from the `neighborhood_stats` view through Supabase's
// auto-generated REST API. The view already applies every rule weeks 1 and 2
// established: Active homes only, per_room computed once, all 12 neighborhoods
// present including the one with zero listings.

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

  // Show exactly one state at a time. A page that shows a spinner AND an error
  // is a page nobody trusts.
  function setState(name) {
    els.loading.hidden = name !== "loading";
    els.empty.hidden = name !== "empty";
    els.error.hidden = name !== "error";
    els.cards.hidden = name !== "loaded";
  }

  // Money, formatted once, in one place. Doing this inline in the template is
  // how 3 different formats end up on one page.
  const money = new Intl.NumberFormat("en-US", {
    style: "currency",
    currency: "USD",
    maximumFractionDigits: 0,
  });

  function fetchStats() {
    // TODO (exercise 2): build the PostgREST URL.
    //
    // Pattern:
    //   `${cfg.supabaseUrl}/rest/v1/neighborhood_stats` +
    //   `?select=slug,name,walk_score,homes,median_per_room,median_days_on_market` +
    //   `&order=median_per_room.asc`
    //
    // Headers:
    //   apikey: cfg.supabasePublishableKey
    //   Authorization: `Bearer ${cfg.supabasePublishableKey}`
    //
    // Check response.ok BEFORE calling response.json(). A failing PostgREST
    // returns a JSON error object, and parsing it as data gives you a
    // confusing crash instead of a clear message.
    throw new Error("not implemented: see week 4 day 2 exercise 2");
  }

  function cardHtml(row) {
    // TODO (exercise 3): return the HTML for one card.
    //
    // Three rules, all from earlier weeks:
    //
    // 1. ALWAYS print the home count next to the median. Week 2 day 2: a
    //    median with no denominator is not a finding.
    //
    // 2. When homes < cfg.minHomesForMedian, DO NOT show a median. Show
    //    "Too few listings to quote a typical price yet" and the real count.
    //    A median from 5 homes moves hundreds of dollars when one listing
    //    changes.
    //
    // 3. When homes is 0, show 0, not a blank. Week 1 day 4: Morningside
    //    exists, has a card, and has no homes. A blank card looks broken.
    //
    // And escape anything that came from the database before putting it in
    // HTML. The names here are editorial and safe, but the habit is not
    // optional: see escapeHtml below.
    throw new Error("not implemented: see week 4 day 2 exercise 3");
  }

  // Never interpolate a value into HTML without escaping it. This is the
  // browser equivalent of using %s placeholders instead of an f-string.
  function escapeHtml(value) {
    return String(value === null || value === undefined ? "" : value)
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;")
      .replace(/'/g, "&#39;");
  }

  function provenanceLine(rows) {
    // TODO (exercise 5): the sentence that makes the numbers usable.
    //
    // It must say: how many neighborhoods have a quotable median and how many
    // do not; what the floor is; that price per room is rent divided by
    // bedrooms; that the figures cover TAGGED homes only and what share of
    // listings that is; and the as-of date.
    //
    // Week 2 day 2 exercise 9 wrote this paragraph. Shorten it for a web page,
    // but do not drop the population or the date.
    return "";
  }

  async function render() {
    setState("loading");
    try {
      const rows = await fetchStats();

      if (!rows || rows.length === 0) {
        setState("empty");
        return;
      }

      els.cards.innerHTML = rows.map(cardHtml).join("");
      els.provenance.textContent = provenanceLine(rows);
      setState("loaded");
    } catch (err) {
      // Log the real error for you, show a sentence to the visitor. Never put
      // a raw error message on the page: it is noise to them and sometimes
      // tells a stranger about your stack.
      console.error("[cove] neighborhood cards failed:", err);
      setState("error");
    }
  }

  els.retry.addEventListener("click", render);
  render();
})();
