"""Week 3, Day 3 exercises: APIs, status codes and pagination

No network and no API key. Everything runs against the local stand-in at
cove/scripts/fake_rentcast.py. Read that file: it is 120 lines and it will
teach you as much as the lesson.

Copy into my-answers/ and fill in.
"""

import json
import pathlib
import sys
from collections import Counter

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "cove" / "scripts"))

import fake_rentcast as api

PATH = "/v1/listings/rental/long-term"
KEY = "demo-key"


# 1. One request for 5 records. Print the status code, the record count, and
#    X-Total-Available. Expected: 200, 5, 250



# 2. Trigger a 401, a 404 and TWO different 400s. Print each code and message.
#    In a comment: which of the four would you ever retry, and why?



# 3. Using api.usage(), show that a 401 costs 0 requests and a 200 costs 1.



# 4. Compare X-Total-Available with no filter, with propertyType=Townhome, with
#    city=Coral Gables, and with status=Inactive.
#    Expected: 250, 48, 21, 20
#    In a comment: how many requests would each approach cost to collect just
#    the townhomes?



# 5. Write fetch_all(key, page_size, max_requests) returning (rows, requests_made).
#    Run it at page size 100, then 50, then 250.
#    Expected: 250 records in 3 requests; 250 in 6; and a 400 at 250.
#    In a comment: why does page size 50 cost twice as much?



# 6. Prove the budget guard works: call fetch_all with max_requests=2 and show
#    it stops with a clear message instead of looping.



# 7. Page using X-Total-Available so an exact multiple costs no extra request.
#    At page size 50, expected: 5 requests instead of 6.
#    In a comment: when would trusting that total be the wrong choice?



# 8. Write get_with_retry that retries ONLY 429 and 5xx.
#    Test it with api.reset(force_429_every=3) and 5 calls.
#    Show with api.usage() that the retries cost quota.



# 9. Write check_budget(planned) that refuses to run when fewer than `planned`
#    requests remain. Prove it by burning requests first.
#    In a comment: why should `planned` be more than the number of pages?



# 10. THE DELIVERABLE. Write pull_and_report(key) that:
#       - checks the budget
#       - pages with a guard
#       - cleans with yesterday's reject_reason
#       - checks for duplicate ids
#       - returns a pull log dict with requests, rows_seen, rows_loadable,
#         rows_rejected and a notes string naming every rejection reason
#     Expected: 3 requests, 250 seen, 232 loadable, 18 rejected.
#     Add an assert that loadable + rejected == rows_seen.



