# Excel to Python, translated

Read before week 3 day 1. You do not need this in weeks 1 and 2.

## The one mental shift

Excel formulas are **declarative and parallel**: you write one formula, fill it down, and 400 rows
compute. You never say "do this 400 times".

Python is **imperative and sequential**: you say what to do, in order, and when you want something
done 400 times you say so explicitly with a loop (or a vectorised call that loops for you). Nothing
happens that you did not write.

The second shift: in Excel, data and logic live in the same artefact. In Python they are separate.
Your script is logic, the data arrives from somewhere else (an API, a file, a database), and the
script has to cope with the data being different tomorrow.

## The translation table

| In Excel | In Python | Note |
| --- | --- | --- |
| A cell holding `3475` | `price = 3475` | A variable. A name pointing at a value |
| A cell holding `"Kendall"` | `hood = "kendall"` | A string. Quotes required |
| `TRUE` / `FALSE` | `True` / `False` | Capitalised. `true` is an error |
| An empty cell | `None` | The Python equivalent of SQL's NULL |
| A row of values | a `dict`: `{"id": "RC-1", "price": 3475}` | Named fields, which is how JSON arrives |
| A column of values | a `list`: `[3475, 4100, 2900]` | Ordered, and the order is kept |
| A whole sheet | a `list` of `dict`s, or a pandas `DataFrame` | The DataFrame is the sheet |
| `=C2*12` | `annual = price * 12` | |
| `=CONCAT(A2," ",B2)` | `f"{street} {city}"` | An f-string. The `f` prefix is required |
| `=IF(C2>4000,"high","low")` | `"high" if price > 4000 else "low"` | |
| `=IFERROR(x, 0)` | `try: ... except: ...` | Week 3 day 2 |
| `=LEN(A2)` | `len(text)` | |
| `=UPPER`, `=LOWER`, `=TRIM` | `.upper()`, `.lower()`, `.strip()` | Methods, called with a dot |
| `=LEFT(A2,3)` | `text[:3]` | Slicing. Counts from 0 |
| `=ROUND(C2,0)` | `round(price, 0)` | |
| Fill a formula down 400 rows | `for row in rows:` | An explicit loop |
| `=SUM(C:C)` | `sum(prices)` | |
| `=COUNTA(A:A)` | `len(rows)` | |
| `=AVERAGE(C:C)` | `sum(prices) / len(prices)` or `df["price"].mean()` | |
| `=COUNTIF(A:A,"House")` | `sum(1 for r in rows if r["property_type"] == "House")` | |
| A PivotTable | `df.groupby("hood")["price"].median()` | |
| `=VLOOKUP` | `df.merge(other, on="hood", how="left")` | Same semantics as a left join |
| Remove Duplicates | `df.drop_duplicates(subset="id")` | |
| Sort by column | `df.sort_values("price", ascending=False)` | |
| Autofilter | `df[df["price"] < 4000]` | |
| Two filters | `df[(df["price"] < 4000) & (df["bedrooms"] >= 3)]` | `&` not `and`, and the brackets are required |
| Save As CSV | `df.to_csv("out.csv", index=False)` | `index=False` or you get a junk first column |
| Open a CSV | `pd.read_csv("in.csv")` | |
| Paste special, values only | Nothing. Values are all there ever were | |
| A named range | A variable, or a constant at the top of the file | |
| A macro | A function | |

## The 7 things that will trip you up

### 1. Indentation is the syntax

In most languages blocks are marked with braces. In Python they are marked with **indentation**, and
it is not cosmetic. 4 spaces, consistently.

```python
for home in homes:
    if home["bedrooms"] >= 3:
        print(home["id"])          # runs for 3+ bedroom homes
    print("checked")               # runs for every home
print("done")                      # runs once, at the end
```

Move `print("checked")` in by 4 spaces and it only runs for 3+ bedroom homes. Nothing errors. The
answer is just different. Let your editor show whitespace.

### 2. Counting starts at 0

`items[0]` is the first item. `items[1]` is the second. `items[-1]` is the last, which is genuinely
useful. A slice `items[0:3]` gives you items 0, 1 and 2, **not** 3. The end is excluded, always, in
slices and in `range()`.

```python
beds = [3, 4, 2, 5]
beds[0]       # 3
beds[-1]      # 5
beds[0:2]     # [3, 4]
len(beds)     # 4
beds[4]       # IndexError: list index out of range
```

### 3. `=` is not `==`

`=` assigns. `==` compares. `price = 4000` sets the price. `price == 4000` asks a question.

### 4. `None` is not 0 and not ""

Like SQL's NULL, `None` means absent. `None + 1` is a `TypeError`, not 1. API data is full of `None`
where a field was missing, and the error you get is:

```
TypeError: unsupported operand type(s) for +: 'NoneType' and 'int'
```

Whenever you read an optional field, decide the default on the spot:

```python
beds = home.get("bedrooms") or 0        # None becomes 0
hood = home.get("hood") or "untagged"   # None becomes a label you can group by
```

Be careful: `or 0` also turns a real 0 into 0 and a real `""` into the default, which is usually fine
and occasionally a bug. When it matters, be explicit:

```python
beds = home["bedrooms"] if home.get("bedrooms") is not None else 0
```

### 5. Floats do not add up the way you expect

```python
0.1 + 0.2        # 0.30000000000000004
0.1 + 0.2 == 0.3 # False
```

This is binary floating point, it is the same in Excel (Excel just hides it), and it is why money is
never stored as a float. Cove stores `price` as an `integer` number of whole dollars for exactly this
reason. If you need exact decimals, use `decimal.Decimal`.

### 6. A dict lookup that fails raises, a `.get()` returns None

```python
home["hood"]          # KeyError if the key is absent. Your script stops
home.get("hood")      # None if absent. Your script continues
home.get("hood", "")  # "" if absent
```

With API data, `.get()` is almost always what you want, because the API will one day stop sending a
field and you would rather produce a slightly wrong row than crash at 2am.

### 7. Changing a list while looping over it

```python
for h in homes:
    if h["price"] > 9000:
        homes.remove(h)     # skips items. Never do this
```

Build a new list instead:

```python
homes = [h for h in homes if h["price"] <= 9000]
```

That last line is a **list comprehension**, and it is the most Pythonic thing in this doc. Read it as
"the list of h, for each h in homes, where the price is at most 9000".

## What "intermediate and functional" means here

By the end of week 3 you can do all of this without looking anything up:

- [ ] Read and write variables, strings, numbers, lists, dicts
- [ ] Write a `for` loop, an `if`, and a list comprehension
- [ ] Write a function with arguments, a return value, and a docstring
- [ ] Read a JSON response and pull nested fields out of it safely
- [ ] Call a REST API with headers, check the status code, and handle 401, 404 and 429
- [ ] Page through results until there are no more
- [ ] Load rows into Postgres with an upsert, so re-running changes nothing the second time
- [ ] Wrap risky work in `try`/`except` and log what failed with enough detail to fix it
- [ ] Read values out of `.env` instead of hardcoding a key

What is explicitly **not** in scope: classes, decorators, async, type generics, packaging, web
frameworks. You can have a whole analytics career without them, and chasing them now costs you SQL
practice you cannot afford to lose.
