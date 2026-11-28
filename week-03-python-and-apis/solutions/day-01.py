"""Week 3, Day 1 solutions."""

import json
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent


# ---------------------------------------------------------------------------
# 1. Variables and an f-string.
listing_id = "RC-00001"
price = 4175
bedrooms = 3
property_type = "House"
is_active = True

print(f"{listing_id}: {bedrooms} bed {property_type} at ${price:,} a month, "
      f"{'active' if is_active else 'inactive'}")
# RC-00001: 3 bed House at $4,175 a month, active

# The :, format spec is worth knowing by heart. Nobody reads 4175 as quickly as
# 4,175, and "it is only a comma" is how an analyst's output gets rewritten by
# whoever has to present it.


# ---------------------------------------------------------------------------
# 2. Three divisions.
print(price / bedrooms)           # 1391.6666666666667
print(price // bedrooms)          # 1391
print(round(price / bedrooms))    # 1392

# Which matches Cove's SQL view: NONE of them exactly, and that is the point.
#
# The view computes:
#     round(price::numeric / nullif(bedrooms, 0), 0)
# which casts to numeric FIRST, so the division is decimal, then rounds. That
# gives 1392, matching round(price / bedrooms) here.
#
# The trap is in the other direction. Plain SQL "price / bedrooms" on two
# integers gives 1391, the TRUNCATED value, because SQL integer division
# truncates. Python's / always produces a float, and // is the truncating one.
#
# So the same expression means different things in the two languages:
#     SQL      price / bedrooms   ->  1391   (truncated)
#     Python   price / bedrooms   ->  1391.67 (float)
#     SQL      price::numeric / bedrooms -> 1391.67
#     Python   price // bedrooms  ->  1391
#
# The practical consequence: a figure computed in a Python script and the same
# figure computed in the SQL view can differ by a dollar, forever, and nobody
# will find it because both look plausible. Compute it in ONE place, which for
# Cove is the view, and have Python read it rather than recompute it.


# ---------------------------------------------------------------------------
# 3. Price bands, with the boundaries checked.
for test_price in (1999, 2000, 3999, 4000):
    if test_price < 2000:
        band = "cheap"
    elif test_price < 4000:
        band = "mid"
    else:
        band = "high"
    print(f"{test_price} -> {band}")

# 1999 -> cheap
# 2000 -> mid
# 3999 -> mid
# 4000 -> high
#
# Testing the boundaries is the whole exercise. "< 2000" means 2000 itself is
# NOT cheap, which is a decision, and the only way to know you made it on
# purpose is to test the exact value. This is the same off-by-one that week 1
# day 2 found in "between 3000 and 4000", where 3 homes sat exactly on 4000.
#
# Every threshold in a business has this question attached, and the person who
# asked for it usually has not thought about it. Ask.


# ---------------------------------------------------------------------------
# 4. An unknown bedroom count.
beds = None

if beds is None:
    per_room = None
else:
    per_room = round(price / beds)

print(f"per_room = {per_room}")   # per_room = None

# What I chose: None, and why: unknown in, unknown out.
#
# The alternatives, and why each is worse:
#
#   per_room = 0        A lie. It says this is the cheapest room in the
#                       database, and it will sort to the top of any "cheapest
#                       rooms" list and be shown to a visitor.
#   per_room = price    Also a lie. It says the home has one bedroom.
#   skip the record     Throws away a real home that has an address and a
#                       price, just because one field is missing.
#   crash               Loses the other 249 records to one bad one.
#
# None propagates honestly: it is excluded from any aggregate (just as SQL's
# aggregates skip NULL), it shows as blank rather than as a number, and anyone
# counting will see count(per_room) < count(*) and ask the right question.
#
# This is the same reasoning as nullif(bedrooms, 0) in the SQL view, and the
# same reasoning as leaving the bedrooms column nullable in the schema. Three
# layers, one decision: never fabricate a value to avoid an inconvenience.


# ---------------------------------------------------------------------------
# 5. Cleaning strings.
messy_price = " $4,175 "
clean_price = int(messy_price.strip().replace("$", "").replace(",", ""))
print(clean_price, type(clean_price))    # 4175 <class 'int'>

messy_zip = "  33133  "
clean_zip = messy_zip.strip()
print(repr(messy_zip), "->", repr(clean_zip))
# '  33133  ' -> '33133'

# repr() is the tool here. print("  33133  ") and print("33133") look
# identical on screen, which is exactly why whitespace bugs survive review.
# repr() shows you the quotes and therefore the actual characters.
#
# Why this matters for Cove: 6 of the 250 recorded listings have a zip code
# with surrounding spaces. Load them unstripped and the database holds two
# values that are visually identical and never match each other, so
# "where zip_code = '33133'" silently misses them. The fix is one .strip() in
# the loader, and finding it later costs an afternoon.
#
# Note the order in the price expression: strip, then replace. Doing it the
# other way round also works here, but strip-first is the habit because the
# whitespace is the thing most likely to be invisible.


# ---------------------------------------------------------------------------
# 6. Loading the fixtures.
page_1_path = ROOT / "cove" / "fixtures" / "rentcast_page_1.json"

with open(page_1_path) as f:
    records = json.load(f)

print(f"{len(records)} records loaded from {page_1_path.name}")   # 100

# ROOT is built from __file__, so this works whether you run the file from the
# repo root, from my-answers/, or from anywhere else. A bare
# open("cove/fixtures/rentcast_page_1.json") works only when the working
# directory happens to be right, which it will be on your machine and will not
# be on a schedule or in a container.
#
# "with" closes the file even if json.load raises. Without it, a script that
# fails mid-loop leaks file handles, and on a long-running job that eventually
# breaks everything with "too many open files".


# ---------------------------------------------------------------------------
# 7. Reading one record properly.
print(json.dumps(records[0], indent=2))

# Fields that can be None or absent, from reading the file:
#
#   bedrooms          present but NULL on 22 of 250 records
#   squareFootage     ABSENT ENTIRELY on 14 records, not null. Different thing
#   price             present but NULL on 8 records
#   listingOffice     the whole nested object is NULL on 8 records
#   listedDate        null on every record in these fixtures
#   listingAgent.email  null on every record
#   photos            an empty list on every record (RentCast supplies no photos)
#   zipCode           present, but sometimes padded with spaces
#
# The habit this exercise is teaching: look at the data before writing logic
# against it. Not one record, several, and specifically the ones that are
# likely to be odd. Code written against an imagined shape fails on the real
# one, and it fails in production rather than in front of you.
#
# Also note "photos": [] on every record. That is why Cove has no listing
# photos and why the strategy book has a whole chapter on where to get them.
# A field that is always empty is a product constraint, not a data problem.


# ---------------------------------------------------------------------------
# 8. Counting the potholes, the long way.
no_price = 0
no_beds = 0
condos = 0

for record in records:
    if record.get("price") is None:
        no_price += 1
    if record.get("bedrooms") is None:
        no_beds += 1
    if record.get("propertyType") == "Condo":
        condos += 1

print(f"page 1: {len(records)} records")
print(f"  no price:    {no_price}")
print(f"  no bedrooms: {no_beds}")
print(f"  condos:      {condos}")

# page 1: 3 with no price, 9 with no bedroom count, 4 condos.
# Across all 3 pages (250 records) the totals are 8, 22 and 10.
#
# Three things worth noticing:
#
# .get() not [] throughout. price is present-but-null, but squareFootage is
# absent entirely, and .get() handles both without you having to remember
# which is which per field.
#
# "is None" not "not record.get('price')". A price of 0 would be falsy and
# would be counted as missing, which is a different fact. The database's check
# constraint forbids a price of 0, but your counting code should not depend on
# a constraint in a different system being correct.
#
# += 1 is the idiom. count = count + 1 works identically; += is what everyone
# writes.
#
# And the business point: 10 condos in 250 records, 4%, must be rejected by the
# loader. Cove's whole position is houses, townhomes and villas only. The
# database's check constraint will refuse them, so a loader that does not
# filter them first will crash on 4% of every pull. That is tomorrow's problem,
# and knowing the number now is why you count first.


# ---------------------------------------------------------------------------
# 9. The three failures.

# a) KeyError: the key is not there at all.
missing_sqft = next(r for r in records if "squareFootage" not in r)
try:
    print(missing_sqft["squareFootage"])
except KeyError as e:
    print(f"a) KeyError: {e}")
# a) KeyError: 'squareFootage'

# b) TypeError: arithmetic on None.
null_beds = next(r for r in records if r.get("bedrooms") is None)
try:
    print(4175 / null_beds["bedrooms"])
except TypeError as e:
    print(f"b) TypeError: {e}")
# b) TypeError: unsupported operand type(s) for /: 'int' and 'NoneType'

# c) TypeError: reaching INTO something that is None.
null_office = next((r for r in records if r.get("listingOffice") is None), None)
if null_office:
    try:
        print(null_office["listingOffice"]["name"])
    except TypeError as e:
        print(f"c) TypeError: {e}")
# c) TypeError: 'NoneType' object is not subscriptable

# Which is most dangerous in a loader, and why:
#
# (c), the None nested object, by a distance.
#
# (a) KeyError is loud and specific. The message names the exact key. You fix
# it in 30 seconds with .get().
#
# (b) TypeError on arithmetic is loud and names both types. Also quick.
#
# (c) is dangerous for three reasons:
#
#   The code LOOKS right. record["listingOffice"]["name"] is the obvious way to
#   read a nested field, it works on 242 of 250 records, and it passes any test
#   written against a normal record.
#
#   The message does not tell you WHICH field. "'NoneType' object is not
#   subscriptable" names no key and no record. On a 3 level nested payload you
#   then have to work out which of the 12 nested reads in that function was the
#   one that failed.
#
#   It is intermittent. It depends on the data, so the loader runs fine for
#   weeks and then fails at 2am on the pull where a listing happens to have no
#   office. The failure is in the DATA, not the code, which is the kind of bug
#   that gets filed as "the loader is flaky".
#
# The defensive pattern, which tomorrow formalises:
#
#     office = (record.get("listingOffice") or {}).get("name")
#
# "or {}" turns a None into an empty dict, so the second .get() has something
# to call. One idiom, and this entire class of failure is gone.
