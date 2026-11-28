# Setup

Do this before day 1. Budget 2 hours. Nothing here is optional, and nothing here assumes you have
installed developer tools before.

## 1. VS Code

VS Code is your IDE. An IDE ("integrated development environment") is a text editor that also knows
about the language you are writing, runs your code, talks to git, and hosts Claude.

1. Download from <https://code.visualstudio.com> and install it.
2. Open it. Press `Cmd+Shift+P` (macOS) or `Ctrl+Shift+P` (Windows). That is the **command palette**,
   and it is how you reach every feature by name. Learn this shortcut before anything else.
3. Install these 4 extensions. Click the squares icon in the left bar, search each name, click Install.

| Extension | Why |
| --- | --- |
| Claude Code | Your pair mentor, inside the editor |
| PostgreSQL (by Chris Kolkman) | Run SQL against the sandbox and see results in a grid |
| Python (by Microsoft) | Syntax, linting, and the Run button for week 3 |
| Even Better TOML | Reads config files without complaining |

4. Open the command palette, type "Terminal: Create New Terminal". A shell appears at the bottom of
   the window. Every command in this course is typed there.

**The 6 shortcuts worth memorising now:**

| Shortcut | Does |
| --- | --- |
| `Cmd/Ctrl+Shift+P` | Command palette, every feature by name |
| `Cmd/Ctrl+P` | Jump to a file by typing part of its name |
| `Cmd/Ctrl+Shift+F` | Search every file in the project |
| `Ctrl+` ` | Show or hide the terminal |
| `Cmd/Ctrl+S` | Save. Do it constantly |
| `F2` | Rename a thing everywhere at once |

## 2. Git and the GitHub CLI

Git tracks every version of every file. GitHub stores it online. The `gh` CLI drives GitHub from the
terminal, which is how you will run your Kanban board.

```bash
# macOS
brew install git gh
# Windows: install Git from git-scm.com, then gh from cli.github.com

git --version
gh --version
gh auth login            # choose GitHub.com, HTTPS, and log in through the browser
```

Then set who you are, once:

```bash
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"
git config --global init.defaultBranch main
git config --global pull.rebase true
```

Clone this course repo and make it your working folder:

```bash
gh repo clone Futur-Proof/cove-analyst-bootcamp
cd cove-analyst-bootcamp
code .                   # opens this folder in VS Code
```

## 3. Postgres

You need a Postgres server on your own machine. This is where the sandbox database lives.

```bash
# macOS
brew install postgresql@16
brew services start postgresql@16
echo 'export PATH="/opt/homebrew/opt/postgresql@16/bin:$PATH"' >> ~/.zshrc && source ~/.zshrc

# Windows: install from postgresql.org, accept the defaults, let it add psql to PATH
psql --version
```

`psql` is the Postgres command-line client. It is how you run SQL files and it is the fastest place
to check a number.

Build the sandbox:

```bash
createdb cove_local
psql cove_local -f cove/sql/00-schema.sql
psql cove_local -f cove/sql/01-seed.sql
psql cove_local -f cove/sql/02-views.sql
psql cove_local -f cove/sql/03-indexes.sql
psql cove_local -f cove/sql/04-roles-and-rls.sql
```

Confirm it worked. You should get exactly these 4 numbers:

```bash
psql cove_local -c "
select 'listings' as t, count(*) from rental_listings
union all select 'active', count(*) from homes_for_rent
union all select 'tagged', count(hood) from rental_listings
union all select 'quiz', count(*) from quiz_responses;"
```

| t | count |
| --- | --- |
| listings | 400 |
| active | 364 |
| tagged | 117 |
| quiz | 260 |

If `tagged` is not 117, your seed did not run with the fixed random seed. Drop the database with
`dropdb cove_local` and start again from `createdb`.

**4 `psql` things that will save you an hour each:**

| Command | Does |
| --- | --- |
| `\dt` | List tables |
| `\d rental_listings` | Describe one table, columns, types, indexes |
| `\x` | Toggle expanded output, so one wide row prints as a list |
| `\e` | Open the last query in your editor to fix it |

Type `\q` to quit.

## 4. Python

Week 3 needs Python 3.11 or newer.

```bash
python3 --version           # if this is below 3.11, install a newer one
```

macOS: `brew install python@3.12`. Windows: install from python.org and tick "Add Python to PATH".

Create a virtual environment. A virtual environment is a private folder of packages for this project
only, so installing something here cannot break anything else on your machine.

```bash
python3 -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install --upgrade pip
pip install -r requirements.txt
python -c "import pandas, requests, psycopg; print('ready')"
```

You must run `source .venv/bin/activate` in every new terminal. When it is active your prompt starts
with `(.venv)`. If an import fails, that is almost always the reason.

## 5. Claude Code

Install the CLI and sign in. The VS Code extension uses the same session.

```bash
npm install -g @anthropic-ai/claude-code    # needs Node 18+
claude                                       # first run walks you through sign-in
```

Inside this repo, Claude reads `CLAUDE.md` automatically, which puts it in mentor mode. Check that it
worked: start `claude` in the repo and ask "what is your role in this repo?". If it offers to write
your exercises for you, it has not read the file, and you should say so.

## 6. Accounts to create

| Account | Needed for | Cost |
| --- | --- | --- |
| GitHub | Everything. Your Kanban board lives here | Free |
| Google Search Console | Week 4. Use the Google account that will own the domain | Free |
| Supabase | Week 4, to see a hosted Postgres and PostgREST. The free tier is enough | Free |
| RentCast | Week 3, optional. The repo ships recorded fixtures so you can skip this | Free trial |

## Done when

- [ ] `code .` opens the repo and the 4 extensions are installed
- [ ] `gh auth status` says you are logged in
- [ ] The sandbox check returns 400, 364, 117, 260
- [ ] `python -c "import pandas, requests, psycopg; print('ready')"` prints `ready`
- [ ] `claude` runs in the repo and describes itself as a mentor, not an implementer
- [ ] You can name what `Cmd+Shift+P` does without looking
