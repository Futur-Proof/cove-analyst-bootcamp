# Week 3, Day 1: Python for people who know Excel

**3 hours.** The database stops being the only tool.

Read [Excel to Python](../../docs/04-excel-to-python.md) first if you have not. It is the translation
table for everything below.

Everything today runs by clicking the **Run** button (the triangle, top right of a `.py` file) in VS
Code. No terminal.

---

## 0:00 to 0:10, Why this matters at Cove

Two weeks of SQL answered every question about data that was **already in the database**. Nothing you
have learned so far can get it there.

The 7,199 listings arrived because a Python script called RentCast, read the JSON that came back,
reshaped it, and upserted it into Postgres. That script is 150 lines, it runs on somebody's laptop,
and it is the only reason the database has anything in it at all.

This week you build that. And you build it to the standard the real one is held to: a secret key that
never reaches a browser, a quota of about 50 requests a month, listings that arrive with missing
fields, and a job that must be safe to run twice.

Today is the groundwork. By 2:40 you will have written a script that reads 250 recorded listings,
counts them, finds the problems in them, and prints a summary. Tomorrow you make it a real program.

---

## 0:10 to 1:00, Concepts

### The shift that matters

In Excel you write one formula and fill it down 400 rows. You never say "do this 400 times".

In Python, **nothing happens that you did not write**. You want something done 400 times, you say so.
That is more words and it is also why Python can do things a formula cannot: call an API, write to a
database, retry a failure, skip a bad row and carry on.

The second shift: in Excel the data and the logic live in the same file. In Python they are separate.
Your script is logic. The data arrives from somewhere else, and it will be different tomorrow, so the
script has to cope.

### Running a file

Create a file. In VS Code, right-click in the file explorer, **New File**, name it
`my-answers/w3d1.py`. Type this:

```python
print("hello from Python")
```

Save (`Cmd/Ctrl+S`), then click the **Run** button, top right. Output appears in a panel at the
bottom.

**Gotcha 1: if Run is missing or the output says a module is not found**, your virtual environment is
not selected. Command palette, type `Python: Select Interpreter`, and pick the one with `.venv` in its
path. This is the single most common Python setup problem and it has nothing to do with your code.

### Variables and the 4 types you need today

```python
price = 4175                  # int, a whole number
per_room = 1391.67            # float, a decimal
hood = "coral-gables"         # str, text. Quotes required
is_active = True              # bool. Capital T. "true" is an error
beds = None                   # None, meaning absent. Python's NULL
```

A variable is a name pointing at a value. No declaration, no type annotation.

```python
print(type(price))            # <class 'int'>
print(type(hood))             # <class 'str'>
print(price + 100)            # 4275
print(hood + " FL")           # coral-gables FL
print(price + hood)           # TypeError
```

That last line gives:

```
TypeError: unsupported operand type(s) for +: 'int' and 'str'
```

**Read Python errors from the bottom.** The last line is what went wrong. The lines above are the
path that got there. Everyone skims to the top first and the top is the least useful part.

### Converting between types

```python
int("4175")        # 4175
str(4175)          # "4175"
float("1391.67")   # 1391.67
int(1391.67)       # 1391, TRUNCATED toward zero, not rounded
round(1391.67)     # 1392
int("4,175")       # ValueError: invalid literal for int() with base 10: '4,175'
```

**Gotcha 2: `int()` truncates and `round()` rounds.** `int(1391.67)` is 1391. If you are converting a
calculated price you want `round()`, and you will get this wrong once.

**Gotcha 3: a number with a comma or a dollar sign in it is text, and `int()` refuses it.** API data
is usually clean. Spreadsheet exports are not. You strip first:

```python
raw = "$4,175"
clean = int(raw.replace("$", "").replace(",", ""))   # 4175
```

### Indentation is the syntax

Most languages use braces for blocks. Python uses **indentation**, and it is not cosmetic.

```python
beds = 3
price = 4175

if beds >= 3:
    print("shareable")                 # runs only when beds >= 3
    print("still inside the if")       # also only then
print("always runs")                   # outside the if
```

**4 spaces per level. Be consistent.** Mixing tabs and spaces produces:

```
TabError: inconsistent use of tabs and spaces in indentation
```

VS Code converts tabs to spaces by default, which is why you should let it.

**Gotcha 4: moving a line in or out by 4 spaces changes what your program does, and nothing errors.**
This is the one real downside of Python's design. Turn on whitespace rendering: command palette,
`View: Toggle Render Whitespace`.

### Comparison and `if`

```python
price = 4175

if price < 2000:
    band = "cheap"
elif price < 4000:
    band = "mid"
else:
    band = "high"

print(band)    # high
```

| Operator | Means |
| --- | --- |
| `==` | Equal to |
| `!=` | Not equal to |
| `<` `>` `<=` `>=` | Comparisons |
| `and` `or` `not` | Combine conditions. Words, not `&&` and `||` |
| `in` | Is a member of |
| `is None` | Is absent |

**Gotcha 5: `=` assigns and `==` compares.** `if price = 4175` is a syntax error, which is merciful.
In some languages it silently assigns.

**Gotcha 6: use `is None`, never `== None`.** Both usually work. `is None` is the correct idiom and it
cannot be fooled by an object that redefines equality.

The one-line form, which you will see constantly:

```python
band = "high" if price >= 4000 else "mid"
```

That is Excel's `=IF(C2>=4000,"high","mid")`, with the condition in the middle.

### `None`, and why it behaves like SQL's NULL

```python
beds = None

print(beds)                # None
print(beds + 1)             # TypeError
print(beds == 0)            # False. None is not zero
print(beds is None)         # True
```

`beds + 1` gives:

```
TypeError: unsupported operand type(s) for +: 'NoneType' and 'int'
```

**This is the single most common error you will hit this week**, because API data is full of absent
fields. 22 of our 250 recorded listings have `bedrooms: null`.

Decide the default at the point you read the value:

```python
beds = record.get("bedrooms")

if beds is None:
    per_room = None                 # honest: unknown in, unknown out
else:
    per_room = round(price / beds)
```

Notice that is exactly week 1's `nullif` reasoning. An unknown bedroom count means an unknown price
per room, not a zero and not a crash. **Do not fabricate.**

The short form, and its trap:

```python
beds = record.get("bedrooms") or 0      # None becomes 0
```

That works, and it also turns a genuine `0` into `0` (fine) and a genuine `""` into `0` (sometimes a
bug), because `or` tests truthiness rather than absence. When it matters, be explicit:

```python
beds = record["bedrooms"] if record.get("bedrooms") is not None else 0
```

### Truthiness

```python
bool(0)        # False
bool(1)        # True
bool("")       # False
bool("0")      # True. A non-empty string is always True
bool([])       # False
bool(None)     # False
```

So `if rows:` means "if rows is non-empty", which is the idiomatic way to check. And `if price:` is a
bug when a price of 0 is meaningful, because 0 is falsy. Use `if price is not None:`.

### Strings

```python
hood = "coral-gables"

hood.upper()                   # "CORAL-GABLES"
hood.replace("-", " ")         # "coral gables"
hood.title()                   # "Coral-Gables"
hood.startswith("coral")       # True
len(hood)                      # 12
hood[0]                        # "c"
hood[0:5]                      # "coral". Counts from 0, end excluded
hood.split("-")                # ["coral", "gables"]
"  33133  ".strip()            # "33133". Removes leading and trailing whitespace
```

**Gotcha 7: strings are immutable.** `hood.upper()` returns a new string, it does not change `hood`.
If you want the change, reassign: `hood = hood.upper()`. People lose 20 minutes to this exactly once.

**`.strip()` matters today.** Several of our recorded listings have a zip code like `" 33133 "`. Stored
unstripped, that will never match `'33133'` in a `where` clause, and you will have 2 zip codes that
look identical on screen.

### f-strings

```python
hood = "kendall"
homes = 11
median = 983

print(f"{hood}: {homes} homes, median ${median} per room")
# kendall: 11 homes, median $983 per room
```

The `f` prefix is required. Anything in `{}` is evaluated.

```python
print(f"{median:,}")           # 983, with thousands separators on bigger numbers
print(f"{1234567:,}")          # 1,234,567
print(f"{0.4852:.1%}")         # 48.5%
print(f"{4135.6:.2f}")         # 4135.60
print(f"{hood:>15}")           # right-aligned in 15 characters
```

Those format specs are how you make readable output without a library. Worth knowing 3 of them:
`:,` for thousands, `:.1%` for percentages, `:.2f` for money.

### Numbers, and the float problem

```python
print(0.1 + 0.2)                 # 0.30000000000000004
print(0.1 + 0.2 == 0.3)          # False
print(4175 / 3)                  # 1391.6666666666667
print(4175 // 3)                 # 1391. Floor division, like SQL integer division
print(4175 % 3)                  # 2. The remainder
print(round(4175 / 3))           # 1392
```

**Gotcha 8: `0.1 + 0.2` is not `0.3`.** Binary floating point cannot represent those decimals exactly.
Excel has the same problem and hides it. This is why money is never a float, and why Cove stores
`price` as a whole number of dollars.

If you need exact decimals:

```python
from decimal import Decimal
print(Decimal("0.1") + Decimal("0.2"))      # 0.3
```

Note the strings. `Decimal(0.1)` passes the already-broken float in.

**Gotcha 9: `/` always gives a float in Python 3, and `//` truncates.** The opposite of SQL, where `/`
on 2 integers truncates. So the same expression means different things in the 2 languages you are now
using daily:

| | `price / bedrooms` | What you want |
| --- | --- | --- |
| SQL | 1391 (truncated) | `price::numeric / nullif(bedrooms,0)` |
| Python | 1391.6666 (float) | `round(price / beds)` |

### Comments and docstrings

```python
# A single line comment.

"""A string on its own at the top of a file or function is a docstring.
It documents what the thing is for, and tools can read it."""
```

Comment the **why**. The what is already in the code.

### Reading a file

```python
with open("cove/fixtures/rentcast_page_1.json") as f:
    text = f.read()

print(len(text))        # 52827 characters
```

`with` opens the file and closes it again when the block ends, even if something fails in between.
**Always use `with`.** The alternative leaves file handles open, and on a long-running script that
eventually breaks everything.

**Gotcha 10: the path is relative to where the script is run from, not where the file lives.** Run a
script in `my-answers/` and `open("cove/fixtures/...")` fails with
`FileNotFoundError: [Errno 2] No such file or directory`. Two fixes:

```python
# Option A: an absolute path built from this file's location. Always works.
import pathlib
ROOT = pathlib.Path(__file__).resolve().parent.parent     # adjust the parents
with open(ROOT / "cove" / "fixtures" / "rentcast_page_1.json") as f:
    text = f.read()

# Option B: in VS Code, set the working directory to the repo root once.
# Easier to get wrong. Prefer option A in anything you keep.
```

### JSON

JSON is the text format APIs return. Python reads it into dicts and lists, which is tomorrow's
lesson, but you need enough today to open the fixtures.

```python
import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent

with open(ROOT / "cove" / "fixtures" / "rentcast_page_1.json") as f:
    records = json.load(f)        # json.load reads from a FILE

print(type(records))              # <class 'list'>
print(len(records))               # 100
print(records[0]["id"])           # RC-00001
print(records[0]["price"])        # a number
```

| Function | Does |
| --- | --- |
| `json.load(f)` | Read JSON from an open file |
| `json.loads(s)` | Read JSON from a **s**tring |
| `json.dump(obj, f)` | Write JSON to an open file |
| `json.dumps(obj)` | Write JSON to a **s**tring |

**Gotcha 11: the `s` means string.** `json.load` versus `json.loads` is the most confusing naming in
the standard library and you will mix them up. The error is usually
`TypeError: the JSON object must be str, bytes or bytearray, not TextIOWrapper`, which means you used
`loads` on a file.

Useful for reading output:

```python
print(json.dumps(records[0], indent=2))
```

That prints one record formatted over several lines, which is how you find out what fields an API
actually sends.

### Imports

```python
import json                     # the whole module. Use as json.load(...)
import pathlib
from decimal import Decimal     # one name out of a module
```

Imports go at the top of the file. Standard library first, then third-party, then your own.

**Gotcha 12: never name your file after a module you import.** A file called `json.py` in your folder
will be imported instead of the real `json`, and the error will make no sense at all. Same for
`requests.py`, `csv.py` and `random.py`. This is a genuinely confusing afternoon.

> **Build the "Python versus SQL" panel** on your "How a query runs" artifact, or as a new page if it
> is getting long. Two columns, the same 6 operations in each: filter, group, join, divide, handle an
> unknown, and compute a percentage. Note where the 2 languages disagree, especially `/` and the
> integer division direction. You will refer to this all week.

---

## 1:00 to 1:45, Walk through

Create `my-answers/w3d1_walkthrough.py` and type each block, running after each one. **Type it, do
not paste.** Typing is where the syntax goes in.

```python
"""Week 3 day 1 walk through."""

import json
import pathlib

# 1. Variables and types
price = 4175
beds = 3
hood = "coral-gables"
is_active = True
unknown = None

print(price, type(price))
print(hood, type(hood))
print(unknown, type(unknown))

# 2. Division, both ways
print(price / beds)          # 1391.6666666666667
print(price // beds)         # 1391
print(round(price / beds))   # 1392
# Compare with SQL: price / bedrooms there gives 1391, the truncated one.
# Same expression, different answer, in the two languages you now use daily.

# 3. The float problem
print(0.1 + 0.2)
print(0.1 + 0.2 == 0.3)

# 4. None, and the error you will hit most
print(unknown is None)
print(unknown == 0)
try:
    print(unknown + 1)
except TypeError as e:
    print("TypeError:", e)
# Read the message. You will see it 20 times this week.

# 5. Strings
messy = "  33133  "
print(repr(messy))                # '  33133  '
print(repr(messy.strip()))        # '33133'
print(hood.replace("-", " ").title())
print(hood.split("-"))
# repr() shows you the quotes and the whitespace. Use it whenever a string
# "looks right" but will not match.

# 6. f-strings
homes = 11
median = 983
print(f"{hood}: {homes} homes, median ${median:,} per room")
print(f"share: {homes / 364:.1%}")

# 7. if, elif, else
if price < 2000:
    band = "cheap"
elif price < 4000:
    band = "mid"
else:
    band = "high"
print(band)

# 8. Open the fixtures
ROOT = pathlib.Path(__file__).resolve().parent.parent

with open(ROOT / "cove" / "fixtures" / "rentcast_page_1.json") as f:
    records = json.load(f)

print(type(records), len(records))

# 9. Look at ONE record properly, before writing any logic
print(json.dumps(records[0], indent=2))
# Read every field name. Note that bathrooms is a float, listingOffice is a
# nested object, and photos is an empty list. You cannot write correct code
# against a shape you have not looked at.

# 10. Reach into a record
first = records[0]
print(first["id"])
print(first["price"])
print(first["propertyType"])
print(first["listingOffice"])            # a nested dict
print(first["listingOffice"]["name"])    # the name inside it

# 11. The 3 ways a field can be missing, which is the real lesson
probe = records[10]
print("bedrooms via []    ->", probe["bedrooms"])        # may be None
print("bedrooms via .get  ->", probe.get("bedrooms"))

# A field that is absent entirely, not null:
print("squareFootage .get ->", probe.get("squareFootage"))
try:
    print(probe["squareFootage"])
except KeyError as e:
    print("KeyError:", e)

# A nested object that is null, not missing:
for r in records[:40]:
    if r.get("listingOffice") is None:
        print("office is None for", r["id"])
        try:
            print(r["listingOffice"]["name"])
        except TypeError as e:
            print("TypeError:", e)
        break

# THREE different failures from one idea ("the data is incomplete"):
#   KeyError    the key is not there at all
#   None value  the key is there and holds nothing
#   TypeError   you reached INTO something that was None
# Tomorrow you learn the patterns that handle all 3. Today, just see them.

# 12. Count something, the long way
count = 0
for r in records:
    if r.get("propertyType") == "House":
        count = count + 1
print(f"houses on page 1: {count} of {len(records)}")
# That is a loop. Tomorrow you write it in one line. Write it the long way
# once, so the short way means something.
```

---

## 1:45 to 2:40, Your turn

Copy `week-03-python-and-apis/exercises/day-01.py` into `my-answers/` and fill it in. Run it after
every question.

1. Create variables for a listing: id, price, bedrooms, property type, active flag. Print one line
   describing it with an f-string, with the price comma-formatted.
2. Compute price per room 3 ways: `/`, `//`, and `round(/)`. Print all 3 and, in a comment, say which
   matches what Cove's SQL view produces and why they differ.
3. Write a function-free price band: cheap under 2,000, mid under 4,000, high otherwise. Test it with
   1,999, 2,000, 3,999 and 4,000, and check the boundaries are where you intended.
4. Given `beds = None`, compute a price per room that does not crash and does not fabricate a number.
   In a comment, say what you chose and why.
5. Clean `" $4,175 "` into the integer 4175, in one expression. Then clean `"  33133  "` into
   `"33133"` and prove it with `repr()`.
6. Load `rentcast_page_1.json` using a path that works no matter where the script is run from. Print
   the record count. **Expected: 100.**
7. Pretty-print record 0 with `json.dumps(..., indent=2)`. Then, in a comment, list every field whose
   value could be `None` or absent, based on reading the file.
8. Count, with a loop, how many records on page 1 have: no price, no bedroom count, and a
   `propertyType` of `Condo`. **Expected on page 1: 3, 9 and 4. Across all 250 records: 8, 22 and 10.**
9. Trigger all 3 incompleteness failures on purpose and print the error message for each: a
   `KeyError`, a `TypeError` from `None + 1`, and a `TypeError` from reaching into a `None` nested
   object. In a comment, say which of the 3 is most dangerous in a loader and why.

---

## 2:40 to 2:55, Check yourself

`solutions/day-01.py`.

### Common mistakes

| What you did | What you saw | Why |
| --- | --- | --- |
| Clicked Run, got a module error | `ModuleNotFoundError` | The wrong interpreter. `Python: Select Interpreter`, pick `.venv` |
| Mixed tabs and spaces | `TabError: inconsistent use of tabs and spaces` | 4 spaces, consistently. Let VS Code convert |
| Moved a line by 4 spaces | A different answer, no error | Indentation is the syntax. Render whitespace |
| `if price = 4175` | `SyntaxError: invalid syntax` | `=` assigns, `==` compares |
| `int(1391.67)` expecting 1392 | 1391 | `int()` truncates. Use `round()` |
| `int("4,175")` | `ValueError: invalid literal for int()` | Strip the comma first |
| `None + 1` | `TypeError: unsupported operand type(s)` | `None` is not 0. Decide the default where you read it |
| `record["squareFootage"]` | `KeyError: 'squareFootage'` | The key is absent. Use `.get()` |
| `record["listingOffice"]["name"]` | `TypeError: 'NoneType' object is not subscriptable` | The nested object itself is `None` |
| `hood.upper()` expecting `hood` to change | Nothing changed | Strings are immutable. Reassign |
| `json.loads(f)` on a file | `TypeError: the JSON object must be str...` | `load` for files, `loads` for strings |
| `open("cove/fixtures/...")` | `FileNotFoundError` | Relative to the working directory. Build a path from `__file__` |
| Named a file `json.py` | Imports broke in a way that made no sense | It shadowed the standard library module |
| `if price:` with a price of 0 | The row was skipped | 0 is falsy. Use `is not None` |
| Read the error from the top | Confusion | Read Python errors from the **bottom** |

### Gotcha review

1. What does `price / beds` give in Python, and what does the same expression give in SQL?
2. Why is `0.1 + 0.2 == 0.3` false, and what does Cove do about it?
3. What are the 3 distinct ways a field can be "incomplete" in API data, and what error does each
   produce?
4. When does `record.get("x")` behave differently from `record["x"]`?
5. Why `is None` rather than `== None`?
6. Why do you build file paths from `__file__` instead of writing a relative path?
7. What is wrong with `beds = record.get("bedrooms") or 0`, and when is it fine?
8. Which end of a Python traceback do you read first?

---

## 2:55 to 3:00, Done when

- [ ] All 9 exercises written and run by me
- [ ] I can run a Python file with the Run button and read the output panel
- [ ] I have seen `KeyError`, `TypeError` from `None`, and `TypeError` from a `None` nested object,
      and I know which is which
- [ ] I build paths from `__file__` without being reminded
- [ ] The "Python versus SQL" panel exists, with the division row on it
- [ ] `Confidence` and `Actual` set on the card
- [ ] 3 lines in `my-answers/log.md`

**Move the card to Review, then Done.**

### Tomorrow

Lists, dicts, loops and functions. Today's long-hand loop becomes one line, and you write the
functions the loader is made of.
