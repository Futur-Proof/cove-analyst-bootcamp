"""Week 3, Day 1 exercises: Python for people who know Excel

Copy this file into my-answers/ and fill it in. Run it after every question.

Expected answers are stated in the comments.
"""

import json
import pathlib

# Build a path to the repo root from THIS file's location, so the script works
# no matter where it is run from. Adjust the number of .parent calls if you
# move the file.
ROOT = pathlib.Path(__file__).resolve().parent.parent.parent


# ---------------------------------------------------------------------------
# 1. Variables for one listing: id, price, bedrooms, property type, active flag.
#    Print one line describing it with an f-string. Comma-format the price.



# ---------------------------------------------------------------------------
# 2. Price per room, three ways: /, //, and round(/).
#    Print all three.
#    In a comment: which matches Cove's SQL view, and why do they differ?



# ---------------------------------------------------------------------------
# 3. A price band: cheap under 2000, mid under 4000, high otherwise.
#    Test it with 1999, 2000, 3999 and 4000. Check the boundaries are where you
#    intended them.



# ---------------------------------------------------------------------------
# 4. beds = None. Compute a price per room that neither crashes nor fabricates
#    a number.
#    In a comment: what did you choose, and why?



# ---------------------------------------------------------------------------
# 5. Clean " $4,175 " into the integer 4175, in one expression.
#    Then clean "  33133  " into "33133" and prove it with repr().



# ---------------------------------------------------------------------------
# 6. Load cove/fixtures/rentcast_page_1.json with a path that works from
#    anywhere. Print the record count. Expected: 100



# ---------------------------------------------------------------------------
# 7. Pretty-print record 0 with json.dumps(..., indent=2).
#    In a comment: list every field whose value could be None or absent, based
#    on reading the file.



# ---------------------------------------------------------------------------
# 8. With a loop, count how many records on page 1 have:
#      a) no price
#      b) no bedroom count
#      c) propertyType == "Condo"
#    Expected on page 1: 3, 9 and 4.
#    Across all 250 records the totals are 8, 22 and 10.



# ---------------------------------------------------------------------------
# 9. Trigger all three incompleteness failures on purpose and print the error
#    message for each:
#      a) a KeyError from an absent key
#      b) a TypeError from None + 1
#      c) a TypeError from reaching into a None nested object
#    In a comment: which is most dangerous in a loader, and why?



