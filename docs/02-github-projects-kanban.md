# GitHub Projects as your Kanban board

Set this up before day 1. 15 minutes, all in the browser. No commands.

## Why a board at all

A Kanban board is a set of columns that work moves across, left to right. The point is not tidiness.
The point is that **you can only see what you have written down**, and work you cannot see is work
you cannot finish, estimate, or hand to anyone.

A board also gives you something a spreadsheet cannot: every card links to the real code, the real
discussion, and the real commit that closed it. In 3 weeks when someone asks "why is the Kendall
median different from what you said on the 4th", the card is the answer.

## The vocabulary, from zero

| Term | What it is |
| --- | --- |
| **Repository** (repo) | A folder of files whose entire history is tracked. This course is one |
| **Fork** | Your own copy of someone else's repo. You made one in setup |
| **Issue** | One unit of work, with a title, a description and a comment thread. One issue per lesson here |
| **Project** | A board. Columns, cards and custom fields. Cards are usually issues |
| **Label** | A tag on an issue. We use `week-1`, `sql`, `python`, `seo`, `blocked` |
| **Milestone** | A dated bucket of issues. One per week |
| **Commit** | A saved snapshot of your files, with a message saying why |
| **Branch** | A parallel copy of the files where you work without disturbing `main` |
| **Pull request** (PR) | A request to merge your branch into `main`, showing exactly what changed |

## Step 1. Create the board

1. Go to your fork on GitHub.
2. Click the **Projects** tab, then **Link a project**, then **New project**.
3. Choose the **Board** template. Name it `Cove Bootcamp`. Click **Create**.

## Step 2. Set up the 6 columns

The board starts with 3 columns. Rename and add until you have these 6, in this order. To add one,
click the **+** at the far right of the columns. To rename, click the column's **...** menu, then
**Edit details**.

| Column | Means | Rule |
| --- | --- | --- |
| **Backlog** | Written down, not started | Everything starts here |
| **This week** | Committed to for the current week | Exactly 5 cards, one per day |
| **In progress** | Being worked on right now | **Never more than 1.** This is the whole discipline |
| **Blocked** | Waiting on something else | Must carry a comment saying what it waits on |
| **Review** | Done, now checking against the solution and the Done-when list | |
| **Done** | Every box ticked and the log line written | |

## Step 3. Add the 5 custom fields

Click the **+** to the right of the last column header in table view, or use the board's **...** menu
then **Settings**, then **New field**.

| Field | Type | Options |
| --- | --- | --- |
| Week | Single select | 1, 2, 3, 4 |
| Skill | Single select | SQL, Python, API, UX, SEO, Agent |
| Hours | Number | Your estimate, set before you start |
| Actual | Number | What it really took. Fill this in |
| Confidence | Single select | Shaky, OK, Solid |

**Confidence is the most important field on the board.** At the end of each week, filter for `Shaky`
and redo those exercises with the Claude panel closed. That filter is your revision plan, generated
for free.

## Step 4. Turn on the 2 automations

Board **...** menu, then **Workflows**. Enable:

1. **Item added to project** sets Status to `Backlog`
2. **Item closed** sets Status to `Done`

The second one is why closing an issue moves its card by itself.

## Step 5. Create the 20 cards, in 2 clicks each

Your fork already contains [`board/CARDS.md`](../board/CARDS.md): the 20 lesson cards, written out,
one per lesson, each with its title, labels, and the Done-when checklist ready to tick.

The fast path, no commands:

1. On your fork, go to **Issues**, then **New issue**.
2. Pick the **Course lesson** template. It is pre-filled with the right structure.
3. Copy one card's block from `board/CARDS.md` into it, set the labels, click **Create**.
4. On the new issue, in the right sidebar, click **Projects** and pick `Cove Bootcamp`. Set `Week`
   and `Skill`.

That is about 45 seconds per card, 15 minutes for all 20, and doing it by hand once means you have
actually read the course plan before you start it. Most people regret skipping that.

**Even faster, if you want it:** open `board/CARDS.md` and paste the whole **Week 1** section into a
single new issue titled `Week 1`. Every `- [ ]` line in a GitHub issue body becomes a task-list item
with a **Convert to issue** button next to it on hover. One click per lesson, no typing. Repeat for
weeks 2 to 4, and you have 4 parent issues and 20 child issues in about 5 minutes.

## How a day moves across the board

Everything below happens in VS Code buttons and the browser.

**1. Morning.** Drag the day's card from **This week** to **In progress**. Set `Hours` to your
estimate. If something is already in **In progress**, you do not get to start another one.

**2. Make a branch.** In VS Code, click the branch name at the bottom-left of the window, then
**Create new branch**, and name it `w1d3-group-by`. The pattern is `w<week>d<day>-<short-slug>`.

**3. Work.** Save often (`Cmd/Ctrl+S`).

**4. Commit as you go.** Click the **Source Control** icon in the left bar. You will see every file
you changed. Hover a file and click **+** to stage it, type a message in the box at the top, then
click **Commit**. Message format: what changed and why.

```
w1d3: group by exercises 1 to 5, stuck on HAVING vs WHERE
```

Commit small and often. A commit is free. A lost afternoon is not.

**5. Stuck for 15 minutes?** Drag the card to **Blocked** and comment on the issue with exactly what
you tried and what the error said. Writing it out solves it on its own about a third of the time.

**6. Finished?** Drag to **Review**. Open the matching file in `solutions/`, compare, read the common
mistakes table, then set `Confidence` and fill in `Actual`.

**7. Publish and close.** In the Source Control panel click **Publish Branch** (or the sync arrows if
it already exists). GitHub will then show a banner on your fork offering **Compare and pull request**.
Click it, and in the description box write:

```
Closes #7
```

Those 2 words are what makes GitHub close issue 7 and move the card to **Done** when the PR merges.
Click **Create pull request**, then **Merge pull request**, then **Delete branch**.

**8. Log it.** 3 lines in `my-answers/log.md`.

## The 5 rules

1. **One card in progress.** Switching between 2 unfinished things makes both take twice as long.
2. **A card nobody can verify is not a card.** If "done" is a feeling, rewrite the card.
3. **Blocked cards carry a reason.** "Blocked" with no comment is just abandoned.
4. **Fill in `Actual`.** By week 3 you will estimate well, and nobody teaches that on purpose.
5. **The board is the truth.** Did work that is not on the board? Add the card, then move it to Done.
   A board that lies is worse than no board.

## Weekly review, 20 minutes, Friday

On your fork, go to **Issues** and filter by the week's milestone, including closed ones. Then answer
4 questions in your log:

1. What is still in **Blocked**, and what unblocks it?
2. Which cards came back `Shaky`? Those are next week's warm-up.
3. Where was `Actual` more than double `Hours`? What did you not know you did not know?
4. Name one thing you can do unaided this Friday that you could not last Friday.

## Gotchas

1. **The new Projects and the old "classic" projects are different products.** Everything here is the
   new one, reached from the **Projects** tab. Old tutorials will send you to the wrong screen.
2. **Closing an issue does nothing to the card unless you enabled the "Item closed" workflow.** Step 4.
3. **`Closes #7` only works in the PR description or a commit message on the merged branch.** Writing
   it as a PR *comment* afterwards does nothing.
4. **A draft card is not an issue.** Drafts have no comment thread and no link to code. Convert to an
   issue the moment you start work on it.
5. **A board on your personal account and a board on the repo are different places.** Create it from
   the repo's **Projects** tab, as in step 1, or your cards and your code will live apart.
6. **A board filter is not a saved view until you save it.** After filtering for `Confidence: Shaky`,
   click **Save changes** on the view, or it is gone when you close the tab.
