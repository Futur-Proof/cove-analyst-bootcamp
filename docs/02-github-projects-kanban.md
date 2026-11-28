# GitHub Projects as your Kanban board

Read before day 1. Setting it up takes 20 minutes and it is the spine of the whole 4 weeks.

## Why a board at all

A Kanban board is a set of columns that work moves across, left to right. The point is not tidiness.
The point is that **you can only see what you have written down**, and work you cannot see is work
you cannot finish, estimate, or hand to someone else.

You also get something a spreadsheet cannot give you: every card links to the actual code, the actual
discussion, and the actual commit that closed it. In 3 weeks when someone asks "why is the Kendall
median different from what you said on the 4th", the card is the answer.

## The vocabulary, from zero

| Term | What it is |
| --- | --- |
| **Repository** (repo) | A folder of files whose entire history git tracks. This course is one |
| **Issue** | A unit of work or a question, with a title, a description, and a comment thread. One issue per lesson here |
| **Project** | A board. Columns, cards, and custom fields. Cards are usually issues |
| **Label** | A tag on an issue. We use `week-1`, `sql`, `python`, `seo`, `blocked` |
| **Milestone** | A dated bucket of issues. We use one per week |
| **Branch** | A parallel copy of the files where you work without disturbing `main` |
| **Commit** | A saved snapshot with a message explaining why |
| **Pull request** (PR) | A request to merge your branch into `main`, with a diff to review |

## Build the board

You can click through the GitHub UI, but doing it from the terminal teaches you the CLI you will use
all 4 weeks.

```bash
# 1. Fork the course repo so the board and issues are yours
gh repo fork Futur-Proof/cove-analyst-bootcamp --clone --remote
cd cove-analyst-bootcamp

# 2. Create the project board, owned by you
gh project create --owner "@me" --title "Cove Bootcamp"

# 3. Note the number it prints, then list to confirm
gh project list --owner "@me"
```

Open the board in the browser (`gh project view <number> --owner "@me" --web`) and set up these
**6 columns**. Order matters: it is the order work actually moves.

| Column | Means | Rule |
| --- | --- | --- |
| **Backlog** | Written down, not started | Everything starts here |
| **This week** | Committed to for the current week | Exactly 5 cards, one per day |
| **In progress** | Being worked on right now | **Never more than 1.** This is the whole discipline |
| **Blocked** | Waiting on someone or something else | Must have a comment saying what it waits on |
| **Review** | Done, checking against the solution and the Done-when list | |
| **Done** | Every box ticked and the log line written | |

Add these **custom fields** (board menu, then Settings, then New field):

| Field | Type | Options |
| --- | --- | --- |
| Week | Single select | 1, 2, 3, 4 |
| Skill | Single select | SQL, Python, API, UX, SEO, Agent |
| Hours | Number | Your estimate before you start |
| Actual | Number | What it really took. Fill this in. It is the most useful number on the board |
| Confidence | Single select | Shaky, OK, Solid |

**Confidence is the field that matters most.** At the end of each week, filter for `Shaky` and redo
those exercises with the chat closed. That filter is your revision plan, generated for free.

## Seed the 20 cards

One issue per lesson. Run this once:

```bash
bash scripts/seed-board.sh
```

It creates 4 milestones (one per week) and 20 issues with titles, labels, bodies that link to the
lesson file, and the Done-when checklist copied in so you can tick boxes on the card itself.

Read `scripts/seed-board.sh` before you run it. It is 40 lines of `gh` commands and it is the
clearest example in this repo of what the CLI can do.

## How a day moves across the board

1. **Morning.** Pull the day's card from **This week** into **In progress**. Set `Hours` to your
   estimate. If a card is already in **In progress**, you do not get to start another one.
2. **Make a branch.**
   ```bash
   git switch -c w1d3-group-by
   ```
   Branch names: `w<week>d<day>-<short-slug>`.
3. **Work.** Commit as you go, small and often. Message format: what changed and why.
   ```bash
   git add week-01-sql-foundations/my-answers/
   git commit -m "w1d3: group by exercises 1 to 5, stuck on HAVING vs WHERE"
   ```
   A commit is cheap. A lost afternoon is not.
4. **Stuck for 15 minutes?** Move the card to **Blocked** and comment on the issue with exactly what
   you tried and what the error said. Writing it down solves it about a third of the time on its own.
5. **Finished?** Move to **Review**. Open the solutions, compare, read the common mistakes table, set
   `Confidence`, fill in `Actual`.
6. **Close it properly.** Push the branch and open a PR that closes the issue:
   ```bash
   git push -u origin w1d3-group-by
   gh pr create --fill --body "Closes #7"
   gh pr merge --squash --delete-branch
   ```
   The words `Closes #7` in the PR body make GitHub close issue 7 and move the card to **Done**
   automatically when the PR merges. That automation is the reason to bother with PRs on a solo
   course.
7. **Log it.** 3 lines in `my-answers/log.md`.

## The 5 rules

1. **One card in progress.** Switching between 2 unfinished things is how both take twice as long.
2. **A card nobody can verify is not a card.** If "done" is a feeling, rewrite the card.
3. **Blocked cards carry a reason.** "Blocked" with no comment is just abandoned.
4. **Fill in `Actual`.** By week 3 you will estimate well, and that is a professional skill nobody
   teaches on purpose.
5. **The board is the truth.** If you did work that is not on the board, add the card retroactively,
   then move it to Done. A board that lies is worse than no board.

## Weekly review, 20 minutes, Friday

```bash
gh issue list --milestone "Week 1" --state all
```

Then answer 4 questions in your log:

1. What is still in **Blocked**, and who or what unblocks it?
2. Which cards came back `Shaky`? Those are next week's warm-up.
3. Where was `Actual` more than double `Hours`? What did you not know you did not know?
4. What is the one thing you could do unaided this Friday that you could not last Friday?

## Gotchas

1. **`gh project` commands need the `project` scope.** If you get a 403, run
   `gh auth refresh -s project,read:project`.
2. **A classic project and the new Projects are different products.** Everything here is the new one
   (`gh project`, not `gh api projects`). Old tutorials will send you the wrong way.
3. **Closing an issue does not move the card unless the board has the auto-add and auto-close
   workflows turned on.** Board menu, then Workflows, then enable "Item closed" to set status Done.
4. **`Closes #7` only works in the PR body or a commit message on the merged branch.** Writing it in
   a PR comment afterwards does nothing.
5. **Draft items are not issues.** A draft card on the board has no comment thread and no link to
   code. Convert it to an issue the moment you start work on it.
