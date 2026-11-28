# Week 3, Day 4: pandas, and when it is the wrong tool

**3 hours.** The library everyone tells an analyst to learn, taught with an honest account of where it
helps and where it is a worse version of something you already know.

---

## 0:00 to 0:10, Why this matters at Cove

You have spent 2 weeks learning to answer questions in SQL. Today you learn a library that can answer
the same questions in Python, and the most valuable thing you will take from it is **knowing when not
to**.

Here is the pattern that ruins analytics teams:

1. An analyst learns pandas.
2. They write `select * from rental_listings` and pull 7,199 rows into Python.
3. They filter, group and aggregate in pandas.
4. It works, it is slower, and the logic now lives in a script nobody else can run.
5. Six months later there are 4 scripts producing 4 slightly different medians, and the database,
   which could have produced one definitive answer, is reduced to a dumb file store.

So the rule for this course, and it is not negotiable:

> **If SQL can answer it, SQL answers it.** pandas is for the shape of work SQL is bad at: reshaping
> an API payload before it is a table, writing a file, and local exploration of something you have
> already extracted.

Today you learn enough pandas to be useful at the 3 things it is genuinely best at, and you learn to
recognise the 4 situations where reaching for it is a mistake.

---

## 0:10 to 1:00, Concepts

### What a DataFrame is

A **DataFrame** is a table in memory: named, typed columns and indexed rows. It is the closest thing
in Python to the sheet you are used to.

```python
import pandas as pd

df = pd.DataFrame(rows)          # rows is a list of dicts, which is what your
                                 # clean_record() function already produces
print(df.shape)                  # (232, 18) -> rows, columns
print(df.columns.tolist())
print(df.dtypes)
print(df.head(3))
print(df.info())
```

**Run `.info()` on every DataFrame before you do anything else.** It shows the row count, each
column's type, and how many non-null values each has. That last column is a missing-data report for
free, and it is the fastest way to find out what you actually have:

```
 #   Column          Non-Null Count  Dtype
 0   id              232 non-null    object
 4   bedrooms        211 non-null    float64
 7   square_footage  219 non-null    float64
```

211 of 232 bedroom counts. That is week 1's NULL lesson, surfaced in 1 call.

### Selecting

```python
df["price"]                       # one column, as a Series
df[["id", "price", "bedrooms"]]   # several columns, as a DataFrame
df.iloc[0]                        # the first row, by position
df.iloc[0:3]                      # the first 3 rows
df.loc[df["price"] > 5000]        # rows by condition
```

**Gotcha 1: `df["price"]` is a Series and `df[["price"]]` is a DataFrame.** Single brackets give you
one column as a 1 dimensional thing; double brackets give you a table with one column. Half the
confusing pandas errors come from this, because the 2 have different methods.

### Filtering, and the operators that are not the Python ones

```python
df[df["price"] < 4000]
df[(df["price"] < 4000) & (df["bedrooms"] >= 3)]
df[(df["property_type"] == "House") | (df["property_type"] == "Villa")]
df[df["property_type"].isin(["House", "Villa"])]
df[df["bedrooms"].isna()]
df[df["bedrooms"].notna()]
df.query("price < 4000 and bedrooms >= 3")
```

**Gotcha 2: `&` and `|`, not `and` and `or`, and every condition needs brackets.**

```python
df[df["price"] < 4000 and df["bedrooms"] >= 3]
# ValueError: The truth value of a Series is ambiguous.
#             Use a.empty, a.bool(), a.item(), a.any() or a.all()

df[df["price"] < 4000 & df["bedrooms"] >= 3]
# TypeError, because & binds tighter than < and the comparison happens last
```

Both of those errors are confusing the first 3 times. The habit that avoids them entirely: bracket
every condition, use `&` and `|`.

`.query("price < 4000 and bedrooms >= 3")` is readable and uses the normal words, at a small speed
cost. For exploration it is the nicer option.

### Aggregating, which is `group by`

```python
df.groupby("property_type")["price"].mean()
df.groupby("property_type")["price"].median()

df.groupby("hood").agg(
    homes=("id", "count"),
    median_price=("price", "median"),
    median_per_room=("per_room", "median"),
).sort_values("median_per_room")
```

That last form, **named aggregation**, is the one to use. It names the output columns, which the older
`.agg({"price": ["median", "mean"]})` form does not, and it produces a flat result instead of a
multi-level column index you then have to flatten.

**Gotcha 3: `groupby` drops NULL keys by default.** `df.groupby("hood")` silently excludes every row
with no neighborhood, which in production is 5,998 of 7,199 homes. Pass `dropna=False` to keep them:

```python
df.groupby("hood", dropna=False)["price"].median()
```

**This is the single most dangerous default in pandas**, because it is the exact mistake week 1 day 2
spent 3 hours teaching you to avoid in SQL, and pandas makes it the default behaviour.

**Gotcha 4: `.mean()` of a column with NaN skips the NaN**, like SQL's `avg`. So your denominator is
the non-null count. `.count()` counts non-null, `len(df)` counts rows. Same distinction, same trap.

### Merging, which is `join`

```python
merged = df.merge(hoods_df, left_on="hood", right_on="slug", how="left")
```

| pandas | SQL |
| --- | --- |
| `how="inner"` | `inner join`. **This is the default** |
| `how="left"` | `left join` |
| `how="outer"` | `full join` |
| `how="cross"` | `cross join` |

**Gotcha 5: `how="inner"` is the default, so a careless merge silently drops rows.** In SQL you have to
type `inner join` or `left join`, which forces a decision. In pandas, saying nothing means inner.
**Always pass `how=` explicitly.**

**Gotcha 6: `merge` multiplies rows exactly as a SQL join does**, and pandas will not warn you. The
check is the same as week 1 day 4's, and pandas has a built-in version of it:

```python
merged = df.merge(hoods_df, left_on="hood", right_on="slug",
                  how="left", validate="many_to_one")
# MergeError if the right side's key is not unique
```

`validate="many_to_one"` is the best feature in `merge` and almost nobody uses it. It turns the silent
row-multiplication bug into an error at the point it happens.

**Gotcha 7: an `indicator=True` argument adds a `_merge` column** showing whether each row matched.
That is your anti-join, and it is how you find the 283 untagged rows:

```python
merged = df.merge(hoods_df, left_on="hood", right_on="slug",
                  how="left", indicator=True)
print(merged["_merge"].value_counts())
# left_only  -> rows with no matching neighborhood
```

### Reshaping, which is what pandas is actually for

This is the first thing today that SQL does not do better.

```python
# Normalise a nested JSON payload into flat columns
flat = pd.json_normalize(records, sep="_")
print([c for c in flat.columns if "Office" in c or "Agent" in c])
# ['listingOffice_name', 'listingAgent_name', 'listingAgent_email']
```

`pd.json_normalize` flattens nested dicts into columns with joined names. On an API payload with 3
levels of nesting, that one call replaces 20 lines of `(x or {}).get(y)`.

**Gotcha 8: `json_normalize` flattens dicts, not lists.** A `photos: []` field stays a list in one
cell. Lists need `.explode()`, which turns one row with 3 photos into 3 rows.

```python
# Long to wide, which is a pivot
wide = df.pivot_table(index="hood", columns="bedrooms",
                      values="per_room", aggfunc="median")

# Wide to long, which SQL finds genuinely awkward
long = wide.reset_index().melt(id_vars="hood",
                               var_name="bedrooms", value_name="median_per_room")
```

`melt` is the one to remember. Turning columns into rows is clumsy in SQL and 1 line here.

### Writing files

```python
df.to_csv(path, index=False)
df.to_json(path, orient="records", indent=1)
df.to_parquet(path)                      # columnar, compressed, typed
```

**Gotcha 9: always `index=False` on `to_csv`.** Without it you get an unnamed first column of row
numbers, which breaks whatever reads the file next and looks like a data problem.

**Gotcha 10: CSV loses every type.** Write a date, read it back, get a string. Write a NULL, read back
either `NaN` or the string `"nan"` depending on how it was written. Parquet keeps types and is
smaller. Use CSV only when a human or a spreadsheet will open it.

### NaN, None and NULL, which are 3 different things in 1 column

This is the part of pandas that costs the most time.

```python
import numpy as np

df = pd.DataFrame({"beds": [3, None, 4]})
print(df["beds"].dtype)        # float64, NOT int
print(df["beds"].tolist())     # [3.0, nan, 4.0]
```

**Gotcha 11: an integer column containing a single NULL becomes a float column**, and your bedroom
counts turn into `3.0` and `4.0`. Then they print with decimal points, write to CSV with decimal
points, and fail an integer comparison.

The classic pandas answer is to accept floats. The better one is the nullable integer type:

```python
df["beds"] = df["beds"].astype("Int64")      # capital I. Nullable integer
print(df["beds"].tolist())                   # [3, <NA>, 4]
```

**Gotcha 12: `np.nan == np.nan` is False**, just like SQL's `NULL = NULL`. So never compare to NaN.
Use `.isna()` and `.notna()`.

**Gotcha 13: `None` becomes `NaN` in a numeric column and stays `None` in an object column.** So the
same missing value has 2 representations depending on the column's type, and `.isna()` is the only
check that handles both.

### Chained assignment, the warning everyone ignores

```python
df[df["price"] > 5000]["price"] = 5000
# SettingWithCopyWarning: A value is trying to be set on a copy of a slice
```

That warning means **your assignment may have done nothing**. The filter produced a copy, you modified
the copy, and the original is unchanged. Use `.loc`:

```python
df.loc[df["price"] > 5000, "price"] = 5000
```

**Gotcha 14: `SettingWithCopyWarning` is not a style nag, it is "your edit may have been discarded".**
Fix it rather than silencing it.

### Reading from Postgres

```python
import pandas as pd
import psycopg

with psycopg.connect(os.environ["COVE_LOCAL_DB_URL"]) as conn:
    df = pd.read_sql_query(
        """
        select hood, beds, price, per_room, days_on_market
        from homes_for_rent
        where hood is not null
        """,
        conn,
    )
```

**Note what that query does: it filters and selects columns in SQL.** It does not say
`select * from homes_for_rent`. Push the work down. Every row you do not transfer is free.

### When pandas is right, and when it is not

| Task | Use | Why |
| --- | --- | --- |
| Filter, group, join, aggregate data already in Postgres | **SQL** | Faster, one definition, reviewable, no transfer |
| Flatten a nested API payload | **pandas** (`json_normalize`) | SQL has no good answer before the data is a table |
| Reshape wide to long | **pandas** (`melt`) | Genuinely awkward in SQL |
| Write a CSV, Excel file or Parquet | **pandas** | SQL cannot write files |
| Explore 200 rows you just extracted | **pandas** | Fast iteration, and nothing depends on it |
| A median by neighborhood for the website | **SQL** | It belongs in a view, used by everyone |
| A statistical model | **pandas** plus scikit-learn | SQL is not a modelling language |
| Anything over about 1 million rows | **SQL** | pandas holds everything in memory |
| A number another person or system will consume | **SQL**, in a view | One definition, or you will have several |

**The test, and it is a good one: if 2 people would need the same answer, it belongs in SQL.** If it
is yours, for today, for an exploration, pandas is fine.

**Gotcha 15: pandas holds the entire DataFrame in memory.** 7,199 rows is nothing. 50 million rows is
your laptop stopping. There is no partial loading and no spilling to disk, so the failure is abrupt.

> **Update your "Python versus SQL" panel.** Add a third column: pandas. The same 6 operations in all
> 3, with a verdict on each row. Then add the decision rule at the top, in your own words. You will
> reread this in your first week of a real job.

---

## 1:00 to 1:45, Walk through

```python
"""Week 3 day 4 walk through."""

import json
import pathlib
import sys
import pandas as pd

ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "cove" / "scripts"))

records = []
for page in (1, 2, 3):
    with open(ROOT / "cove" / "fixtures" / f"rentcast_page_{page}.json") as f:
        records.extend(json.load(f))

print(f"{len(records)} raw records")                 # 250

# 1. json_normalize: the thing pandas is genuinely best at
flat = pd.json_normalize(records, sep="_")
print(flat.shape)                                  # (250, 21)
print([c for c in flat.columns if "_" in c])
# ['listingAgent_name', 'listingAgent_email', 'listingOffice_name']
# Three levels of nesting flattened in ONE call. Compare that to writing
# (r.get("listingOffice") or {}).get("name") for every nested field.

# 2. info() is your missing-data report
flat.info()
# bedrooms 228, squareFootage 236, price 242, listingOffice_name 242, and
# three columns that are entirely empty: listedDate, listingAgent_email and
# listingOffice (the latter because json_normalize kept the null objects as a
# column of their own).
# Read the Non-Null Count column. bedrooms, price, squareFootage and
# listingOffice_name are all short of 250, and now you know by how much.

# 3. The float problem, immediately
print(flat["bedrooms"].dtype)            # float64, because of the 22 nulls
print(flat["bedrooms"].head(3).tolist()) # [3.0, 3.0, 3.0]
flat["bedrooms"] = flat["bedrooms"].astype("Int64")
print(flat["bedrooms"].dtype)            # Int64
print(flat["bedrooms"].head(3).tolist()) # [3, 3, 3]

# 4. Filtering, with the operators that are not the Python ones
print(len(flat[flat["propertyType"] == "House"]))
print(len(flat[(flat["price"] < 4000) & (flat["bedrooms"] >= 3)]))
print(len(flat[flat["propertyType"].isin(["House", "Villa"])]))
print(len(flat.query("price < 4000 and bedrooms >= 3")))

# Break gotcha 2 on purpose and read the error
try:
    _ = flat[flat["price"] < 4000 and flat["bedrooms"] >= 3]
except ValueError as e:
    print("ValueError:", str(e)[:80])

# 5. Clean it to the database's shape
VALID = ("House", "Townhome", "Villa")
clean = flat[
    flat["price"].notna()
    & (flat["price"] > 0)
    & flat["propertyType"].isin(VALID)
].copy()
print(f"{len(clean)} loadable of {len(flat)}")    # 232 of 250

# .copy() matters. Without it, later assignments on `clean` raise
# SettingWithCopyWarning and may do nothing. Gotcha 14.

clean["per_room"] = (clean["price"] / clean["bedrooms"]).round()

# 6. groupby, and the default that will cost you
print(clean.groupby("propertyType")["price"].median())
print(clean.groupby("propertyType").agg(
    homes=("id", "count"),
    median_price=("price", "median"),
    median_per_room=("per_room", "median"),
))

# Gotcha 3, demonstrated on bedrooms, which does have nulls
print("groups, dropna default:", len(clean.groupby("bedrooms").size()))         # 6
print("groups, dropna=False:   ", len(clean.groupby("bedrooms", dropna=False).size()))  # 7
# 6 versus 7. The default silently excludes the 22 homes with an unknown
# bedroom count. Use .size() to count groups: len() on a groupby object raises
# on a nullable Int64 key, which is its own small gotcha.

# 7. count() vs len()
print("rows:", len(clean))
print("non-null bedrooms:", clean["bedrooms"].count())
print("mean price:", round(clean["price"].mean()))
print("median price:", clean["price"].median())
# count() is non-null, len() is rows. Week 1 day 3, in a new language.

# 8. merge, and the 3 arguments nobody passes
hoods = pd.DataFrame([
    {"slug": "kendall", "name": "Kendall", "walk_score": 48},
    {"slug": "mimo", "name": "MiMo", "walk_score": 68},
])

sample = clean.head(20).copy()
sample["hood"] = ["kendall", "mimo"] * 10

merged = sample.merge(hoods, left_on="hood", right_on="slug",
                      how="left", validate="many_to_one", indicator=True)
print(merged["_merge"].value_counts())
print(merged[["id", "hood", "name", "walk_score"]].head(3))

# validate="many_to_one" would raise if `hoods` had a duplicate slug, which is
# week 1 day 4's uniqueness check, built in. indicator=True adds the _merge
# column, which is your anti-join.

# 9. melt: wide to long
wide = clean.pivot_table(index="propertyType", columns="bedrooms",
                         values="per_room", aggfunc="median")
print(wide)

long = wide.reset_index().melt(id_vars="propertyType",
                               var_name="bedrooms", value_name="median_per_room")
print(long.dropna().head(8))
# Columns into rows, in one call. This is the shape SQL finds awkward and
# pandas finds trivial, and it is a legitimate reason to reach for pandas.

# 10. Writing files
out_dir = ROOT / "my-answers"
out_dir.mkdir(exist_ok=True)

clean.drop(columns=["_merge"], errors="ignore").to_csv(
    out_dir / "clean_listings.csv", index=False)
print("wrote CSV")

# Gotcha 9, demonstrated. Write it wrong and read it back.
clean.head(3).to_csv(out_dir / "bad.csv")              # no index=False
print(pd.read_csv(out_dir / "bad.csv").columns.tolist()[:3])
# ['Unnamed: 0', 'id', ...]  <- a junk column of row numbers

# 11. Gotcha 14, the warning that means your edit did nothing
df_test = clean.head(10).copy()
try:
    df_test[df_test["price"] > 4000]["price"] = 4000     # may silently do nothing
    print("after chained assignment, max price:", df_test["price"].max())
except Exception as e:
    print("raised:", type(e).__name__)

df_test.loc[df_test["price"] > 4000, "price"] = 4000     # correct
print("after .loc, max price:", df_test["price"].max())  # 4000

# 12. The verdict. The same question, both ways.
print("\npandas:")
print(clean.groupby("propertyType")["per_room"].median())

print("\nSQL (run this in Supabase):")
print("""
select property_type,
       percentile_cont(0.5) within group (order by per_room) as median_per_room,
       count(*) as homes
from homes_for_rent
group by property_type
order by median_per_room;
""")
# Same answer. The SQL version lives in the database, every analyst and the
# website read the same definition, and it does not require anyone to run a
# script. That is why it wins for anything 2 people need.
```

---

## 1:45 to 2:40, Your turn

`week-03-python-and-apis/exercises/day-04.py`.

1. Load all 250 fixture records and flatten them with `json_normalize`. Report the shape and list
   every column whose name contains an underscore. **Expected: 3 flattened nested columns.**
2. Run `.info()`. In a comment, list every column with fewer than 250 non-null values and the count
   for each. **Expected: bedrooms 228, squareFootage 236, price 242, listingOffice_name 242, and 3
   columns that are entirely empty: listedDate, listingAgent_email, listingOffice.**
3. Show that `bedrooms` is `float64`, convert it to `Int64`, and show the difference in how the values
   print.
4. Filter to loadable records (price present and positive, property type in the 3 valid ones).
   **Expected: 232, of which only 210 have a bedroom count.** Add a `per_room` column. Use `.copy()`
   and say why in a comment.
5. Break the `and` versus `&` rule on purpose and record the exact `ValueError`. Then do it correctly.
6. Group by `propertyType` with named aggregation: count, median price, median price per room.
   **Expected: House 180 / 3,962.50 / 1,203. Townhome 45. Villa 7.** Then group by `bedrooms` twice,
   with and without `dropna=False`, using `.size()` so you can count the groups. **Expected: 6 groups
   and 7 groups.** The extra group is the 22 homes with an unknown bedroom count.
7. Merge the listings against a 2 row neighborhoods DataFrame using `how="left"`,
   `validate="many_to_one"` and `indicator=True`. Report the `_merge` value counts. Then make the
   right-hand side have a duplicate slug and record the `MergeError`.
8. Pivot median `per_room` by property type and bedroom count, then `melt` it back to long form.
9. Write the clean data to CSV twice: once with `index=False` and once without. Read both back and
   show the difference in the columns.
10. **The verdict.** Write the same question, "median price per room by property type with a count",
    in both pandas and SQL. Run both. Then write a 1 paragraph comment: which would you put in
    production, and name 3 specific reasons. Then name 2 tasks from today where pandas was the right
    answer and SQL would have been painful.

---

## 2:40 to 2:55, Check yourself

`solutions/day-04.py`.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| `df[a and b]` | `ValueError: The truth value of a Series is ambiguous` | Use `&`, and bracket each condition |
| `df[a & b]` with no brackets | A confusing `TypeError` | `&` binds tighter than `<`. Bracket each side |
| `df.merge(...)` with no `how=` | Rows silently dropped | `inner` is the default. Always pass `how=` |
| Merged without checking key uniqueness | A row count that grew | Pass `validate="many_to_one"` |
| `df.groupby("hood")` | Rows with no neighborhood silently excluded | `dropna=False` |
| `.mean()` on a column with NaN | A smaller denominator than you said | NaN is skipped, like SQL's `avg` |
| Integer column became `3.0` | Floats in your bedroom counts | One NULL promotes `int64` to `float64`. Use `Int64` |
| Compared a value to `np.nan` | Always False | `nan != nan`. Use `.isna()` |
| `df[cond]["col"] = x` | `SettingWithCopyWarning`, and no change | Use `df.loc[cond, "col"] = x` |
| `to_csv(path)` | An `Unnamed: 0` column on read-back | `index=False` |
| Read a date back from CSV | A string | CSV has no types. Use Parquet, or parse on read |
| `select *` then filtered in pandas | A slow script and a second definition of the truth | Filter in SQL |
| Did a median by neighborhood in pandas for the website | A number only you can reproduce | It belongs in a view |

### Gotcha review

1. Why does an integer column with one NULL become `float64`, and what is the fix?
2. What is the default `how` in `merge`, and why is that dangerous?
3. What does `validate="many_to_one"` prevent, and which week 1 lesson is it?
4. What does `groupby` do with NULL keys by default, and which SQL lesson does that repeat?
5. What does `SettingWithCopyWarning` actually mean for your data?
6. What is the difference between `.count()` and `len(df)`?
7. Name 3 tasks where pandas beats SQL, and 3 where it does not.
8. What is the test for whether an answer belongs in SQL rather than a script?

---

## 2:55 to 3:00, Done when

- [ ] All 10 exercises written and run, answers matching the stated numbers
- [ ] I pass `how=` to every merge without thinking
- [ ] I know `groupby` drops NULL keys by default
- [ ] I can state the "if 2 people need it, it belongs in SQL" rule and defend it
- [ ] The "Python versus SQL" panel has a pandas column and a decision rule
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

The loader. Everything from this week in one script: budget check, page, clean, upsert, log. Safe to
run twice, and the last day before you ship a feature.
