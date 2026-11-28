// A tiny test harness for the pure functions in cards.js, runnable with node.
//
//     node week-04-cove-ship-it/solutions/test_cards.js
//
// The point is not the framework. It is that cardHtml, figureHtml, quotable
// and provenanceLine take data and return a string, with no DOM involved, so
// they CAN be tested. A render function that reaches into the document in the
// middle of its logic cannot, which is the whole argument for separating them.

const fs = require("fs");
const path = require("path");

// Minimal fakes for the 6 elements and the config.
const made = {};
function el() {
  return { hidden: false, innerHTML: "", textContent: "",
           addEventListener() {} };
}
global.window = {
  COVE_CONFIG: {
    supabaseUrl: "https://example.supabase.co",
    supabasePublishableKey: "test-key",
    minHomesForMedian: 8,
  },
};
global.document = {
  getElementById(id) {
    made[id] = made[id] || el();
    return made[id];
  },
};
global.fetch = async () => { throw new Error("no network in tests"); };
global.console = console;

const src = fs.readFileSync(
  path.join(__dirname, "cards.js"), "utf8");
eval(src);

const { cardHtml, figureHtml, quotable, provenanceLine, escapeHtml } =
  global.window.__coveCards;

let passed = 0;
let failed = 0;

function check(name, condition, detail) {
  if (condition) {
    passed += 1;
    console.log(`  ok   ${name}`);
  } else {
    failed += 1;
    console.log(`  FAIL ${name}${detail ? "  <- " + detail : ""}`);
  }
}

const kendall = { slug: "kendall", name: "Kendall", walk_score: 48,
                  brightline: false, homes: 11, median_per_room: 983,
                  median_days_on_market: 38 };
const aventura = { slug: "aventura", name: "Aventura", walk_score: 62,
                   brightline: true, homes: 5, median_per_room: 1338,
                   median_days_on_market: 44 };
const morningside = { slug: "morningside", name: "Morningside", walk_score: 64,
                      brightline: false, homes: 0, median_per_room: null,
                      median_days_on_market: null };
const nobeds = { slug: "wynwood", name: "Wynwood", walk_score: 80,
                 brightline: false, homes: 9, median_per_room: null,
                 median_days_on_market: 20 };

console.log("quotable:");
check("11 homes with a median is quotable", quotable(kendall) === true);
check("5 homes is not quotable", quotable(aventura) === false);
check("0 homes is not quotable", quotable(morningside) === false);
check("9 homes with a NULL median is not quotable", quotable(nobeds) === false,
      "homes passes the floor but there is no figure to show");

console.log("figureHtml:");
check("quotable shows the money figure", figureHtml(kendall).includes("$983"));
check("quotable prints the home count", figureHtml(kendall).includes("11 homes"));
check("suppressed shows the count, not a median",
      figureHtml(aventura).includes("5 homes") &&
      !figureHtml(aventura).includes("$1,338"));
check("suppressed says why", figureHtml(aventura).includes("Too few listings"));
check("zero homes shows 0", figureHtml(morningside).includes(">0<"));
check("zero homes does not say 'too few'",
      !figureHtml(morningside).includes("Too few"));
check("NULL median with enough homes is suppressed, not NaN",
      !figureHtml(nobeds).includes("NaN") &&
      figureHtml(nobeds).includes("Too few listings"));

console.log("cardHtml:");
check("name appears", cardHtml(kendall).includes("Kendall"));
check("walk chip appears", cardHtml(kendall).includes("Walk 48"));
check("brightline chip only when true",
      cardHtml(aventura).includes("Brightline") &&
      !cardHtml(kendall).includes("Brightline"));
check("no days-on-market chip on a suppressed card",
      !cardHtml(aventura).includes("days on market"));
check("days-on-market chip on a quotable card",
      cardHtml(kendall).includes("38 days on market"));

console.log("escaping:");
const nasty = { ...kendall, name: '<script>alert("x")</script>' };
check("a name containing HTML is escaped",
      cardHtml(nasty).includes("&lt;script&gt;") &&
      !cardHtml(nasty).includes("<script>"));

console.log("provenance:");
const all = [kendall, aventura, morningside, nobeds];
const line = provenanceLine(all);
check("names how many are quoted", line.includes("1 of 4"));
check("names the floor", line.includes("8 or more"));
check("defines price per room", line.includes("divided by its bedroom count"));
check("says tagged homes only", line.includes("tagged"));
check("carries an as-of date", /As of \d{4}-\d{2}-\d{2}/.test(line));

console.log(`\n${passed} passed, ${failed} failed`);
process.exit(failed === 0 ? 0 : 1);
