"""Week 3, Day 4 solutions: pandas, and when it is the wrong tool."""

import json
import pathlib
import numpy as np
import pandas as pd

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
OUT = ROOT / "my-answers"
OUT.mkdir(exist_ok=True)


# ---------------------------------------------------------------------------
# 1. Load and flatten.
records = []
for page in (1, 2, 3):
    with open(ROOT / "cove" / "fixtures" / f"rentcast_page_{page}.json") as f:
        records.extend(json.load(f))

flat = pd.json_normalize(records, sep="_")
print(f"1. shape {flat.shape}")
print(f"1. nested: {[c for c in flat.columns if '_' in c]}")
# 1. shape (250, 21)
# 1. nested: ['listingAgent_name', 'listingAgent_email', 'listingOffice_name']

# json_normalize is the single best reason to have pandas installed. Three
# levels of nesting became flat columns in one call. The alternative is
# (r.get("listingAgent") or {}).get("email") written once per nested field,
# and on a real API payload with 40 nested fields that is 40 chances to get it
# wrong.
#
# Note it produced 21 columns from 18 top-level fields: the 2 nested objects
# became 3 columns, and the original nested keys are gone.


# ---------------------------------------------------------------------------
# 2. The missing-data report.
flat.info()

incomplete = {c: int(n) for c, n in flat.notna().sum().items() if n < len(flat)}
print(f"2. incomplete columns: {incomplete}")
# 2. incomplete columns: {'bedrooms': 228, 'squareFootage': 236, 'price': 242,
#                         'listedDate': 0, 'listingAgent_email': 0,
#                         'listingOffice_name': 242, 'listingOffice': 0}

# Read it as 3 separate findings:
#
#   PARTIALLY missing: bedrooms (22 absent), squareFootage (14), price (8),
#   listingOffice_name (8). These are the ones the loader has to decide about.
#
#   ENTIRELY empty: listedDate and listingAgent_email, 0 non-null out of 250.
#   A column that is always empty is not a data quality problem, it is a
#   product constraint: RentCast does not supply it on this plan. Worth
#   knowing BEFORE you build a feature that needs a listing date.
#
#   listingOffice at 0 is an artefact of json_normalize: where the nested
#   object was null it could not be flattened, so it left the original column
#   holding nothing. A small gotcha and a good reason to read .info() rather
#   than assume the flattening was clean.
#
# .info() in 1 call replaces about 20 lines of counting, and it is the first
# thing to run on any DataFrame. The Non-Null Count column IS the missing-data
# report.


# ---------------------------------------------------------------------------
# 3. The float promotion.
print(f"3. dtype before: {flat['bedrooms'].dtype}")
print(f"3. values before: {flat['bedrooms'].head(4).tolist()}")

flat["bedrooms"] = flat["bedrooms"].astype("Int64")

print(f"3. dtype after:  {flat['bedrooms'].dtype}")
print(f"3. values after:  {flat['bedrooms'].head(4).tolist()}")
# 3. dtype before: float64
# 3. values before: [3.0, 3.0, 3.0, 2.0]
# 3. dtype after:  Int64
# 3. values after:  [3, 3, 3, 2]

# Why it mattered: numpy's int64 has no representation for "missing", so a
# single null in an integer column forces the whole column to float64 and every
# bedroom count becomes 3.0.
#
# The consequences are all small and all annoying: the values print with
# decimal points in any report, they write to CSV with decimal points, and
# "bedrooms == 3" still works while "bedrooms is 3" and string comparisons do
# not.
#
# "Int64" with a capital I is pandas' own nullable integer type. It holds
# missing values as pd.NA and keeps the integers as integers. Use it for any
# integer column that can be missing, which in API data is most of them.


# ---------------------------------------------------------------------------
# 4. Filter to loadable, and add per_room.
VALID_PROPERTY_TYPES = ("House", "Townhome", "Villa")

clean = flat[
    flat["price"].notna()
    & (flat["price"] > 0)
    & flat["propertyType"].isin(VALID_PROPERTY_TYPES)
].copy()

clean["per_room"] = (clean["price"] / clean["bedrooms"]).round()

print(f"4. {len(clean)} loadable of {len(flat)}, "
      f"{int(clean['bedrooms'].count())} with a bedroom count, "
      f"{int(clean['per_room'].count())} with a per_room")
# 4. 232 loadable of 250, 210 with a bedroom count, 210 with a per_room

# WHY .copy():
#
# flat[condition] returns a new object, but pandas does not guarantee whether
# it is a view onto the original or an independent copy. Assigning a new column
# to it then either works, or raises SettingWithCopyWarning and silently does
# nothing, depending on pandas version and the shape of the data.
#
# .copy() makes it unambiguously independent, so the assignment always lands.
# The habit: any time you filter and then assign, .copy() the filter result.
# It costs memory you can afford and removes a class of bug that is extremely
# hard to see, because the symptom is a column that is simply absent later.
#
# Also note: 232 loadable but only 210 have a per_room, because 22 have no
# bedroom count. Dividing by pd.NA gives pd.NA, which is exactly right: the
# same behaviour as SQL's nullif and Tuesday's price_per_room() returning None.
# Three layers, one consistent decision, no fabricated values.


# ---------------------------------------------------------------------------
# 5. The and versus & rule.
try:
    _ = clean[clean["price"] < 4000 and clean["bedrooms"] >= 3]
except ValueError as e:
    print(f"5. ValueError: {str(e)[:95]}")
# 5. ValueError: The truth value of a Series is ambiguous. Use a.empty,
#    a.bool(), a.item(), a.any() or a.all()

correct = clean[(clean["price"] < 4000) & (clean["bedrooms"] >= 3)]
print(f"5. correct: {len(correct)} rows")

also_correct = clean.query("price < 4000 and bedrooms >= 3")
print(f"5. .query(): {len(also_correct)} rows")

# Why "and" fails: Python's "and" needs each side to be a single True or False
# so it can short-circuit. Each side here is a Series of 232 booleans, and
# pandas refuses to guess whether you meant "any of them" or "all of them".
# Refusing is the right behaviour: guessing would produce a wrong answer
# silently.
#
# "&" is element-wise, which is what you want: compare row by row.
#
# The brackets are not optional. "&" binds TIGHTER than "<", so
# clean["price"] < 4000 & clean["bedrooms"] >= 3 is parsed as
# clean["price"] < (4000 & clean["bedrooms"]) >= 3, which is nonsense and
# raises a different and more confusing error.
#
# .query() uses the normal words and needs no brackets, at a small speed cost.
# For exploration it is the nicer option; in a script that runs on millions of
# rows, prefer the explicit form.


# ---------------------------------------------------------------------------
# 6. Named aggregation, and the dropna default.
by_type = clean.groupby("propertyType").agg(
    homes=("id", "count"),
    median_price=("price", "median"),
    median_per_room=("per_room", "median"),
)
print("6. by property type:")
print(by_type.to_string())
#               homes  median_price  median_per_room
# House           180        3962.5           1203.0
# Townhome         45        4000.0           1167.0
# Villa             7        3500.0           1333.0

n_default = len(clean.groupby("bedrooms").size())
n_keep_na = len(clean.groupby("bedrooms", dropna=False).size())
print(f"6. groups, dropna default: {n_default}, dropna=False: {n_keep_na}")
# 6. groups, dropna default: 6, dropna=False: 7

# THE MOST DANGEROUS DEFAULT IN PANDAS.
#
# 6 groups versus 7. The 7th is the 22 homes whose bedroom count is unknown,
# and the default behaviour is to delete them from the result without saying
# so. No warning, no row, nothing in the output to indicate 22 records were
# excluded.
#
# This is precisely the mistake week 1 day 2 spent 3 hours teaching you to
# avoid in SQL, where "group by hood" at least leaves a visible NULL group.
# pandas removes it entirely and makes that the default.
#
# At Cove scale: group 7,199 production listings by hood with the default and
# you quietly analyse 1,201 of them. The headline would be wrong by a factor
# of 6 and the output would look complete.
#
# Always pass dropna=False, then decide what to do with the NA group. Same
# principle as coalesce(hood, 'untagged') in SQL: make the unknowns visible so
# somebody has to talk about them.
#
# Small aside: len() on a groupby object raises on a nullable Int64 key
# ("Categorical categories cannot be null"), which is why this uses
# .size() first. A gotcha inside a gotcha.
#
# On named aggregation: homes=("id", "count") names the output column, so the
# result is flat and usable. The older .agg({"price": ["median", "mean"]})
# form produces a 2 level column index you then have to flatten, and that
# flattening code is where names get mangled.


# ---------------------------------------------------------------------------
# 7. Merge, with the 3 arguments nobody passes.
hoods = pd.DataFrame([
    {"slug": "kendall", "name": "Kendall", "walk_score": 48},
    {"slug": "mimo",    "name": "MiMo",    "walk_score": 68},
])

sample = clean.head(20).copy()
sample["hood"] = (["kendall", "mimo"] * 10)[:len(sample)]

merged = sample.merge(hoods, left_on="hood", right_on="slug",
                      how="left", validate="many_to_one", indicator=True)
print(f"7. merged {len(sample)} -> {len(merged)} rows")
print(f"7. _merge counts: {merged['_merge'].value_counts().to_dict()}")
# 7. merged 20 -> 20 rows
# 7. _merge counts: {'both': 20, 'left_only': 0, 'right_only': 0}

# Now break it on purpose with a duplicate key on the right.
bad_hoods = pd.concat([hoods, hoods.head(1)], ignore_index=True)
try:
    sample.merge(bad_hoods, left_on="hood", right_on="slug",
                 how="left", validate="many_to_one")
except pd.errors.MergeError as e:
    print(f"7. MergeError: {e}")
# 7. MergeError: Merge keys are not unique in right dataset; not a many-to-one merge

# Without validate=, that merge would have SUCCEEDED and returned 30 rows from
# 20, because the 10 kendall listings each matched 2 kendall neighborhood rows.
# No error, 50% more rows, and every subsequent sum() and median() wrong.
#
# That is exactly week 1 day 4's row multiplication, and validate="many_to_one"
# is the built-in version of the uniqueness check you learned to run manually:
#     select slug, count(*) from neighborhoods group by slug having count(*) > 1;
#
# Pass it on every merge where you believe the right side's key is unique. It
# is free, and it converts the most expensive silent bug in data work into an
# exception at the line that caused it.
#
# indicator=True adds the _merge column: 'both', 'left_only', 'right_only'.
# Filtering for left_only is your anti-join, and it is how you would find the
# untagged listings in production.
#
# And how= should always be explicit. The DEFAULT IS "inner", so a merge
# written without it silently drops every unmatched row. In SQL you have to
# type the join type; in pandas, saying nothing means the destructive option.


# ---------------------------------------------------------------------------
# 8. Pivot and melt.
wide = clean.pivot_table(index="propertyType", columns="bedrooms",
                         values="per_room", aggfunc="median")
print("8. wide:")
print(wide.to_string())

long = (wide.reset_index()
            .melt(id_vars="propertyType", var_name="bedrooms",
                  value_name="median_per_room")
            .dropna())
print(f"8. long: {len(long)} rows")
print(long.head(6).to_string(index=False))

# pivot_table is a PivotTable: rows, columns, values, aggregation. Note that
# it defaults to aggfunc="mean", so passing "median" explicitly matters here
# for exactly the reasons week 2 day 2 covered.
#
# melt is the one worth remembering, because it is the operation SQL genuinely
# finds awkward. Turning N columns into N rows in SQL means a union per column,
# or a lateral join over an array of column names, and either way it is 15
# lines that have to be edited every time a column is added. melt is 1 line and
# does not care how many columns there are.
#
# This is a legitimate reason to reach for pandas, and one of only a few.


# ---------------------------------------------------------------------------
# 9. The index=False trap.
cols = ["id", "city", "propertyType", "bedrooms", "price", "per_room"]

clean[cols].head(5).to_csv(OUT / "good.csv", index=False)
clean[cols].head(5).to_csv(OUT / "bad.csv")

good_back = pd.read_csv(OUT / "good.csv")
bad_back = pd.read_csv(OUT / "bad.csv")

print(f"9. with index=False: {good_back.columns.tolist()}")
print(f"9. without:          {bad_back.columns.tolist()}")
# 9. with index=False: ['id', 'city', 'propertyType', 'bedrooms', 'price', 'per_room']
# 9. without:          ['Unnamed: 0', 'id', 'city', ...]

# An "Unnamed: 0" column of row numbers, which:
#   breaks any loader that maps columns by position,
#   becomes a real column in a database table if somebody loads it blindly,
#   and looks like a data problem rather than a writing mistake.
#
# Always index=False, unless the index carries meaning you need, in which case
# .reset_index() it into a properly named column first.
#
# And while here: notice bedrooms came back from CSV as float64, because CSV
# has no types and the nulls forced the promotion again. Round trip a DataFrame
# through CSV and you lose every dtype decision you made in exercise 3. Use
# Parquet when a machine will read it and CSV only when a human will.


# ---------------------------------------------------------------------------
# 10. The verdict.
print("10. pandas:")
pandas_answer = clean.groupby("propertyType").agg(
    homes=("id", "count"),
    median_per_room=("per_room", "median"),
).sort_values("median_per_room")
print(pandas_answer.to_string())

print("""
10. SQL (run in Supabase):

    select
        property_type,
        count(*)                                                     as homes,
        percentile_cont(0.5) within group (order by per_room)        as median_per_room
    from homes_for_rent
    group by property_type
    order by median_per_room;
""")

# WHICH GOES IN PRODUCTION: the SQL version. Three specific reasons.
#
# 1. ONE DEFINITION. In SQL this becomes a view, and the website, the
#    neighborhood cards, a future report and the next analyst all read the same
#    object. The pandas version exists only while that script runs, so the
#    second person who needs the number writes their own, and now there are 2
#    medians that differ because one of them forgot the Active filter. That is
#    not hypothetical: it is the single most common way an analytics team loses
#    credibility.
#
# 2. IT DOES NOT MOVE THE DATA. The SQL version computes the median where the
#    rows already are and returns 3 numbers. The pandas version transfers every
#    row over the network into memory to produce the same 3 numbers. At 232
#    rows that is irrelevant. At 7,199 it is a slow page. At 7 million the
#    script fails, and it fails abruptly, because pandas holds everything in
#    memory with no spilling to disk.
#
# 3. IT IS REVIEWABLE AND SCHEDULABLE. The SQL is 6 lines a colleague can read,
#    paste and verify in the editor. The pandas version requires a working
#    Python environment, the right pandas version, the right dtypes, and a
#    person to run it. "It works on my laptop" is not a production answer.
#
# WHERE PANDAS WAS RIGHT TODAY, and SQL would have been painful:
#
# 1. json_normalize (exercise 1). Flattening 3 levels of nested JSON into
#    columns, in one call, BEFORE the data is a table at all. SQL cannot help
#    here: there is no table yet, and that is exactly the loader's job. Doing
#    it by hand is 40 lines of (x or {}).get(y).
#
# 2. melt (exercise 8). Turning columns into rows. In SQL that is a union per
#    column, rewritten every time a column is added. In pandas it is 1 line
#    that does not care how many columns exist.
#
# A third, worth naming: writing files. SQL cannot produce a CSV or a Parquet
# file, and somebody always needs one.
#
# THE RULE, stated once: if 2 people would need the same answer, it belongs in
# SQL. If it is yours, for today, for an exploration or for a file, pandas is
# the right tool and using it is not a compromise.
