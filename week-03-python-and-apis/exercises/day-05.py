"""Week 3, Day 5 exercises: the loader

Write it yourself. The reference is cove/scripts/load_listings.py and you open
it at 2:40, not before.

Needs COVE_LOCAL_DB_URL in your .env.
Record your 3 starting numbers in Supabase first:
    select count(*) from rental_listings;      -- 400
    select count(hood) from rental_listings;   -- 117
    select count(*) from rentcast_pulls;       -- 3
"""

import argparse
import os
import pathlib
import sys
from collections import Counter

import psycopg
from psycopg.types.json import Jsonb

ROOT = pathlib.Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "cove" / "scripts"))
import fake_rentcast as api

PATH = "/v1/listings/rental/long-term"


# 1. Connect and print the 3 starting numbers: listings, tagged, pulls.
#    Expected: 400, 117, 3



# 2. Write COLUMNS and UPDATE_COLUMNS.
#    In a comment: name every column you deliberately EXCLUDED and why for each.
#    There are 3.



# 3. Write build_upsert_sql() generating the statement from COLUMNS. Print it.
#    In a comment: why is the f-string acceptable here when an f-string around
#    a VALUE never is?



# 4. Write reject_reason, clean_record and clean_all.
#    clean_all returns (rows, Counter, duplicate_count) and asserts they
#    reconcile with what was received.
#    Expected: 232 rows, 18 rejected, 0 duplicates



# 5. Write upsert(conn, rows) using executemany in batches. Return how many
#    were written.



# 6. Write log_pull(...) returning the new pull_id, using "returning".



# 7. Write main() with a --dry-run flag. Orchestration only, no logic.
#    Run the dry run first.



# 8. Run it for real, then run it AGAIN. Report all 3 numbers after each run.
#    Expected: 400 and 117 both unchanged, pulls up by 1 each time.



# 9. BREAK IT THREE WAYS, then fix each. Record what happened:
#    a) Add "hood" to COLUMNS with a None value. What does count(hood) become?
#       Restore the sandbox with 01-seed.sql afterwards.
#    b) Remove conn.commit(). What does the script report, and what is in the
#       table?
#    c) Remove the reject_reason filter and load all 250 records. What error,
#       and how many rows were written?



# 10. THE DELIVERABLE. In a comment at the end, write the handover note for the
#     next analyst: what the script does, how to run it, what it owns and does
#     not own, what it costs in quota, what happens if it is run twice, and the
#     3 things that would break it. Under 300 words.



