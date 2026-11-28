"""Week 3, Day 2 exercises: lists, dicts, loops and functions

Copy into my-answers/ and fill in. Run after every question.
Expected answers are stated.
"""

import json
import pathlib
from collections import Counter

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent


# 1. Load ALL THREE fixture pages into one list. Expected: 250 records.
#    Careful: .append() and .extend() do different things here.



# 2. Using comprehensions, count across all 250:
#      no price, no bedroom count, propertyType == "Condo", listingOffice is None
#    Expected: 8, 22, 10, 8
#    Bonus: how many records are MISSING the squareFootage key entirely? (14)



# 3. A dict mapping id -> price, skipping records with no price.
#    Expected: 242 entries



# 4. Check for duplicate ids across all 250 records. Report the count of each.
#    In a comment: what would you do in the loader if duplicates appeared?



# 5. Write price_per_room(price, bedrooms) with a docstring. Return None when
#    either input is unknown. Test it with 6 inputs including 0 and None.



# 6. Write reject_reason(raw) returning a string or None, mirroring the
#    database's constraints (id, price present and positive, property type in
#    House/Townhome/Villa).
#    Run it over all 250 and print a Counter.
#    Expected: 232 loadable, 10 condos, 8 with no price.



# 7. Write clean_record(raw) producing snake_case keys matching rental_listings.
#    Strip whitespace from every text field. Use the (x or {}).get(y) idiom for
#    the office name.
#    Think about whether "hood" belongs in the output. It does not. Say why in a
#    comment.



# 8. Write clean_all(records) returning (rows, Counter).
#    Print 1 summary line plus 1 line per rejection reason.
#    Add an assert that rows + rejected == records received.



# 9. THE TRAP. Write a function with a mutable default argument, call it 3
#    times, show the bug. Then fix it.
#    In a comment: why does the default persist between calls?



# 10. Write to_int(text) handling "$4,175", " 4175 ", "4175.00", None, "" and
#     "four thousand".
#     Make a deliberate decision about "4175.00" and WRITE IT DOWN in a comment.



