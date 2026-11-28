# Setup

Do this before day 1. Budget 90 minutes.

**Nothing in this course requires you to type a terminal command.** Everything runs in 2 places: a
browser tab, and buttons inside VS Code. If you would rather use a terminal, there is an
[appendix](#appendix-the-terminal-equivalents) at the end, but you can ignore it completely.

## 1. VS Code

VS Code is your IDE. An IDE ("integrated development environment") is a text editor that also knows
about the language you are writing, runs your code, and talks to GitHub, all with buttons.

1. Download from <https://code.visualstudio.com> and install it.
2. Open it. Press `Cmd+Shift+P` (macOS) or `Ctrl+Shift+P` (Windows). That is the **command palette**.
   It is how you reach every feature in VS Code by typing its name. **This is the only shortcut you
   must memorise**, because it replaces every command you would otherwise type in a terminal.
3. Install these 4 extensions. Click the squares icon in the left bar, search each name, click
   **Install**.

| Extension | Gives you |
| --- | --- |
| **Claude Code** | Your pair mentor, in a side panel |
| **PostgreSQL** (Chris Kolkman) | Run SQL and see results in a grid, inside the editor |
| **Python** (Microsoft) | A green Run button on every Python file |
| **GitHub Pull Requests and Issues** | Your issues and Kanban cards in the sidebar |

**The 5 things you will click constantly:**

| Where | What it does |
| --- | --- |
| Command palette (`Cmd/Ctrl+Shift+P`) | Every feature, by name |
| Files icon, top of the left bar | Browse the course files |
| Source Control icon (the branching lines) | Save your work to GitHub. Replaces all git commands |
| Run button (the triangle, top right of a Python file) | Runs that file |
| `Cmd/Ctrl+P` | Jump to a file by typing part of its name |

## 2. Get the course onto your machine

All in the browser and VS Code. No commands.

1. Go to <https://github.com/Futur-Proof/cove-analyst-bootcamp> and sign in (create a free GitHub
   account if you do not have one).
2. Click **Fork**, top right, then **Create fork**. You now own a copy. Your work goes in your copy,
   which is what lets you have your own board and your own issues.
3. On **your** fork, click the green **Code** button, then **Open with GitHub Desktop**? No. Instead:
   copy the HTTPS URL shown there.
4. In VS Code: command palette, type `Git: Clone`, press Enter, paste the URL, press Enter, and pick
   a folder (your Documents folder is fine). When it asks "Would you like to open the cloned
   repository?", click **Open**.
5. VS Code will ask you to sign in to GitHub. Click **Allow** and complete it in the browser. This is
   what lets the Source Control panel push your work later.

You now have the course open in your editor and connected to your GitHub account.

## 3. The practice database

You will practise against **Supabase**, which is hosted Postgres with a browser-based SQL editor.
This is what Cove actually runs on, and it means your database lives in a tab, not on your machine.

Full walkthrough with every click: **[`cove/sql/README.md`](../cove/sql/README.md)**. In outline:

1. Sign up at <https://supabase.com>, click **New project**, name it `cove-sandbox`, save the
   generated database password in your password manager, choose the Free plan.
2. Wait about 2 minutes.
3. Open **SQL Editor** in the left sidebar, then **New query**.
4. Open each of these 5 files in VS Code, select all (`Cmd/Ctrl+A`), copy, paste into the SQL editor,
   click **Run**. In this order:
   `cove/sql/00-schema.sql`, `01-seed.sql`, `02-views.sql`, `03-indexes.sql`, `04-roles-and-rls.sql`
5. Confirm it worked. Paste this and Run:

```sql
select 'listings' as t, count(*) from public.rental_listings
union all select 'active',   count(*) from public.homes_for_rent
union all select 'tagged',   count(hood) from public.rental_listings
union all select 'quiz',     count(*) from public.quiz_responses;
```

You must get exactly these 4 numbers:

| t | count |
| --- | --- |
| listings | 400 |
| active | 364 |
| tagged | 117 |
| quiz | 260 |

If `tagged` is not 117, re-run `01-seed.sql` **whole, in one Run**. The `select setseed(0.42)` line
at the top fixes the random numbers, and it only applies to the Run that contains it.

### Optional: see your SQL results inside VS Code

Nice to have, not required. In Supabase go to **Project Settings**, then **Database**, and copy the
connection string. In VS Code: command palette, `PostgreSQL: Add Connection`, paste it. Now you can
run SQL from a `.sql` file with `Cmd/Ctrl+Shift+E` and see the grid in the editor. Most people stay
in the Supabase tab for weeks 1 and 2 and that is fine.

## 4. Python, without a terminal

Needed from week 3 only. Set it up now anyway so it is not in your way later.

1. Install Python 3.11 or newer. macOS and Windows: download from <https://www.python.org/downloads>
   and run the installer. **On Windows, tick "Add Python to PATH"** on the first screen.
2. Restart VS Code so it notices.
3. Command palette, type `Python: Create Environment`, press Enter.
   - Choose **Venv**
   - Choose the Python version you just installed
   - When it offers to install from `requirements.txt`, **tick it** and press OK
4. Wait for the progress bar. VS Code has now created a private package folder for this project and
   installed everything the course needs. You did not open a terminal.
5. Check it. Open `cove/scripts/check_setup.py` and click the **Run** button (the triangle, top
   right). The output panel should print:

```
python ok
requests ok
psycopg ok
pandas ok
dotenv ok
setup complete
```

If a line says `MISSING`, run `Python: Create Environment` again and make sure the `requirements.txt`
box is ticked.

## 5. Claude Code

1. In VS Code, click the Claude icon in the left bar (installed in step 1).
2. Click **Sign in** and complete it in the browser. You need a Claude Pro or Max subscription.
3. Check that mentor mode is on: in the Claude panel, ask **"what is your role in this repo?"**

It should say it explains, reviews and quizzes, and will not write your exercise answers. That is
because it reads `CLAUDE.md` at the top of this repo automatically. If it instead offers to do your
exercises for you, tell it to read `CLAUDE.md` and try again.

## 6. Your Kanban board

Done entirely in the browser. 10 minutes, walked through click by click in
[GitHub Projects as your Kanban](02-github-projects-kanban.md). Do that now, before day 1.

## 7. Accounts to create

| Account | Needed for | Cost |
| --- | --- | --- |
| GitHub | Everything. Your fork, your issues, your board | Free |
| Supabase | The practice database, every week | Free |
| Claude Pro or Max | Your pair mentor and your artifact pages | Paid |
| Google Search Console | Week 4. Use a Google account you will keep | Free |
| RentCast | Week 3, **optional**. The repo ships recorded API responses so you can skip this entirely | Free trial |

## Done when

- [ ] VS Code opens your fork of the course, with 4 extensions installed
- [ ] The Source Control icon shows your repo and you are signed in to GitHub
- [ ] The Supabase check returns 400, 364, 117, 260
- [ ] `check_setup.py` prints `setup complete`
- [ ] Claude describes itself as a mentor that will not write your exercises
- [ ] Your board exists with 6 columns and 20 cards
- [ ] You can open the command palette without looking it up

---

## Appendix: the terminal equivalents

Only if you prefer it. Nothing in the course requires these.

```bash
# clone
gh repo fork Futur-Proof/cove-analyst-bootcamp --clone --remote

# local database instead of Supabase
createdb cove_local
for f in cove/sql/0*.sql; do psql -v ON_ERROR_STOP=1 cove_local -f "$f"; done
psql cove_local -c "select count(*) from public.homes_for_rent;"   # 364

# python
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt && python cove/scripts/check_setup.py

# board
bash cove/scripts/seed-board.sh
```
