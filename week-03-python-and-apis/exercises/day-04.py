"""Week 3, Day 4 exercises: pandas, and when it is the wrong tool

Copy into my-answers/ and fill in. Expected answers are stated.
"""

import json
import pathlib
import pandas as pd

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent


# 1. Load all 250 fixture records and flatten with pd.json_normalize(sep="_").
#    Report the shape and list every column whose name contains an underscore.
#    Expected: shape (250, 21), 3 flattened nested columns.



# 2. Run .info(). In a comment, list every column with fewer than 250 non-null
#    values and the count for each.
#    Expected: bedrooms 228, squareFootage 236, price 242,
#              listingOffice_name 242, and 3 entirely empty columns.



# 3. Show that bedrooms is float64. Convert it to Int64. Show how the values
#    print before and after.



# 4. Filter to loadable records: price present and positive, propertyType in
#    (House, Townhome, Villa). Expected: 232, of which only 210 have a bedroom
#    count. Add a per_room column.
#    Use .copy() and say why in a comment.



# 5. Break the "and" versus "&" rule on purpose. Record the exact ValueError.
#    Then do it correctly.



# 6. Group by propertyType with named aggregation: count, median price, median
#    per_room.
#    Expected: House 180 / 3962.5 / 1203, Townhome 45, Villa 7.
#    Then group by bedrooms twice, with and without dropna=False, using .size()
#    to count the groups. Expected: 6 and 7.



# 7. Merge the listings against a 2 row neighborhoods DataFrame with
#    how="left", validate="many_to_one" and indicator=True.
#    Report the _merge value counts.
#    Then give the right-hand side a duplicate slug and record the MergeError.



# 8. Pivot median per_room by propertyType and bedrooms, then melt it back to
#    long form.



# 9. Write the clean data to CSV twice: with index=False and without. Read both
#    back and show the difference in columns.



# 10. THE VERDICT. Write "median price per room by property type, with a count"
#     in BOTH pandas and SQL. Run the pandas one.
#     Then a paragraph in a comment: which goes in production, and 3 specific
#     reasons. Then name 2 tasks from today where pandas was the right answer
#     and SQL would have been painful.



