# AI coding fundamentals

Source material: Matt Pocock's [AI Coding Crash Course](https://www.aihero.dev/workshops/ai-coding-crash-course),
exercise repo at <https://github.com/ai-hero-dev/ai-coding-crash-course>. That course teaches these
ideas against a TypeScript codebase. Everything below is the same set of ideas, rewritten in our own
words and applied to SQL, Python, and shipping a feature on Cove. If you want the original, take his
course. It is good, and it is the better version for a working engineer.

His 6 sections map onto this bootcamp like this:

| His section | Where it lands here |
| --- | --- |
| 1. Before we start | [Setup](00-setup.md) |
| 2. Concepts | This document, read before week 1 day 1 |
| 3. Getting to know Claude Code | This document, plus week 1 day 1 block 1 |
| 4. Fundamentals: explore, build, use skills | Week 2 day 5 and week 3 day 5 |
| 5. Steering: `CLAUDE.md`, custom skills, pruning context | Week 3 day 5 |
| 6. Planning: spec, phased tickets, phased build | Week 4 days 1 to 5. The whole week is run this way |

## 1. The mental model: context is everything

An agent is a text predictor with tools. Everything it "knows" about your work is the text currently
in its context window: your messages, the files it has read, the command output it has seen, and
`CLAUDE.md`. Nothing else.

Three consequences you will feel on day 1:

1. **It cannot see your database.** It has not run a query. If you want it to reason about your data,
   paste the output, or let it run a read-only query itself.
2. **It cannot see the file you did not mention.** "Why is my query wrong" with no query attached
   gets you a guess.
3. **It will forget what you did not write down.** A decision made in message 4 of a 60 message
   session is still there, buried, competing with 56 other things. If it matters, it goes in a file.

**The practical habit:** before you ask, ask yourself what the agent can actually see. Then make the
thing it needs visible.

## 2. Sessions, and why you should end them

A session is one continuous conversation. It accumulates everything, including your wrong turns.

- **One session per task.** Finished the exercise? `/clear`. Starting day 3? New session.
- **Long sessions get worse, not better.** By message 50 it is weighing a dead-end approach you
  abandoned 40 messages ago as heavily as the thing you just said.
- **Rewriting beats arguing.** If 2 corrections have not landed, you have a polluted context. Clear
  it and restate the problem cleanly in one message. This is faster than a third correction almost
  every time.
- **Context compaction is a warning sign, not a feature.** When the session summarizes itself to make
  room, detail is being thrown away and you do not get to choose what. If you are near that point,
  finish the thought and start fresh.

## 3. Permissions: decide once, deliberately

The agent asks before running commands. Granting things permanently is convenient and is also how
people lose a database. Set it up like this:

**Safe to allow without asking:**
- `psql ... -c "select ..."` and any read-only SQL
- `git status`, `git diff`, `git log`
- `python -c`, running a script in `week-0*/`
- `ls`, `cat`, `grep`

**Always ask:**
- Anything that writes to the database: `insert`, `update`, `delete`, `alter`, `truncate`
- `git push`, `git commit`
- Anything touching `.env`
- Anything calling RentCast, because every call costs quota out of about 50 a month

**Never allow:**
- `dropdb`, `drop table`, `drop schema`
- `git reset --hard`, `git checkout -f`, `git clean -fd`
- `rm -rf`
- Anything pointed at a production connection string

Write the allow list into `.claude/settings.json` in this repo once and stop thinking about it. The
`fewer-permission-prompts` skill will draft it from what you have actually run.

## 4. IDE integration

Running Claude inside VS Code rather than in a bare terminal buys you 3 things:

1. It can see which file and which lines you have selected, so "explain this" works with no copy and
   paste.
2. Its edits show up as a reviewable diff rather than a changed file you have to go find.
3. The terminal, the SQL results pane, and the chat are in one window, which matters more than it
   sounds when you are checking a query against a lesson's expected output.

## 5. Exploring a codebase you did not write

This is the skill that makes you useful in week 1 of a real job. The wrong move is to open files at
random. The right move is 4 questions, in order:

1. **Where does data come in?** For Cove: `cove/scripts/` and the RentCast API.
2. **Where does it live?** `cove/sql/`. Read the schema before anything else. The schema is the
   product's actual data model, and comments on columns are the cheapest documentation there is.
3. **Where does it go out?** The view `homes_for_rent`, the REST endpoint, and `cove/web/`.
4. **What does the code say it is for?** `README.md`, `CLAUDE.md`, and column comments.

A good exploration prompt, which does not replace doing it yourself:

> Read `cove/sql/00-schema.sql` and `cove/sql/02-views.sql`. Then draw me the data model in words:
> what are the tables, what links to what, and which columns can be NULL. Do not read anything else
> yet.

Notice the last sentence. Scoping what it reads is most of the skill.

## 6. Steering with files

Every correction you repeat is a missing line in a file.

- **`CLAUDE.md`** is instructions for the agent in this repo. Project facts, house style, what not to
  do. Ours sits at the repo root. Read it. You are allowed to add to it as you learn what annoys you.
- **A custom skill** is a reusable procedure. If you find yourself explaining the same 6 step process
  a third time, write it as a skill and invoke it by name instead.
- **Keep both short.** A 400 line `CLAUDE.md` is 400 lines competing for attention with your actual
  question. Every line must change behaviour or it is noise.

The test for a good instruction: could the agent follow it wrongly? "Write good SQL" fails the test.
"Lowercase keywords, one clause per line, CTEs instead of nested subqueries" passes.

## 7. Planning: spec, then phases, then build

The most expensive mistake with an agent is letting it start building before you know what you want.
It will build something. It will be plausible. It will be wrong in a way you only discover in hour 3.

Week 4 runs the real version of this loop:

1. **Write a spec** before any code. What is the feature, who is it for, what does done look like,
   what is explicitly out of scope. The `write-prd` skill will interview you into one and file it as
   a GitHub issue.
2. **Get it attacked.** Run the `grilling` skill on your spec. It will ask the questions your
   stakeholder would ask on the day you demo it. Every hole it finds now is an hour saved later.
3. **Split it into phases.** Each phase is one Kanban card, independently checkable, 2 hours or less.
   A phase that cannot be verified on its own is 2 phases.
4. **Build one phase.** Verify it. Commit it. Then the next. Do not let it run 4 phases ahead, because
   when phase 2 is wrong, phases 3 and 4 are wrong in ways that are harder to see.
5. **Hand off when you stop.** Before closing the laptop, write 5 lines: what is done, what is
   half-done, what the next step is, what surprised you. The `handoff` idea from the crash course.
   This is what makes the next morning cost 5 minutes instead of 45.

## 8. The skills worth knowing by name

These are installed and invoked by name. You do not need all of them. You need to know these 5 exist.

| Skill | Use it when |
| --- | --- |
| `grilling` | You have a plan and want it stress-tested before you commit to it |
| `write-prd` | You have a rough feature idea and need a reviewable spec |
| `code-review` | You finished a chunk of work and want a second read before it ships |
| `diagnosing-bugs` | Something is broken and your first 3 guesses were wrong |
| `research` | You need to establish a fact from primary sources, with the sources written down |

## 9. Honest limits

Things an agent is reliably good at: explaining a concept 5 different ways until one lands, reading
an error message, remembering syntax you use twice a year, writing the boring 80% of a script,
reviewing your work for things you stopped seeing.

Things to verify every single time: any number, any claim about your data, any API's current
behaviour, any statement about what a tool's flag does, anything involving money or someone's
personal information. Not because it is usually wrong, but because the cost of the rare wrong one is
paid by you, in front of other people.

## Done when

- [ ] You can explain in one sentence why a long session gets worse
- [ ] Your `.claude/settings.json` has an allow list you chose on purpose
- [ ] You have read the repo root `CLAUDE.md` and can say what mentor mode forbids
- [ ] You know which 5 skills to reach for, by name
