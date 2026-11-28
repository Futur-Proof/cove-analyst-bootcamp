"""Confirms your Python environment is ready. Click the Run button, top right.

You should see 'setup complete' on the last line. If a line says MISSING, open
the command palette and run 'Python: Create Environment' again, making sure the
requirements.txt box is ticked.
"""

import sys

MIN = (3, 11)

if sys.version_info < MIN:
    print(f"python TOO OLD: you have {sys.version_info.major}.{sys.version_info.minor}, "
          f"need {MIN[0]}.{MIN[1]} or newer")
    sys.exit(1)

print(f"python ok ({sys.version_info.major}.{sys.version_info.minor})")

ok = True
for name in ("requests", "psycopg", "pandas", "dotenv"):
    try:
        __import__(name)
        print(f"{name} ok")
    except ImportError:
        print(f"{name} MISSING")
        ok = False

print("setup complete" if ok else "setup incomplete, see MISSING lines above")
