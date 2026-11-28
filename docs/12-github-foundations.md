# GitHub foundations

**You do not need to read this before day 1.** Week 1 teaches GitHub a piece at a time, inside the
lessons, in the order you actually need it. This page is the reference you come back to, and the place
that explains the words.

Everything here is done with buttons: in your browser, or in VS Code's sidebar. No terminal.

## Where GitHub shows up in the course

| Day | What you learn | Lesson section |
| --- | --- | --- |
| W1 D1 | What a repo is, the fork you already made, where files live, how to read a file on github.com | [Day 1, GitHub block](../week-01-sql-foundations/lessons/day-01-reading-a-table.md#github-block-your-repo-and-your-first-commit) |
| W1 D1 | Your first commit, from the Source Control panel | same |
| W1 D2 | Branches: what they are, why you use one per day, how to switch | [Day 2, GitHub block](../week-01-sql-foundations/lessons/day-02-filtering-and-null.md#github-block-branches) |
| W1 D3 | Pushing, and what "origin" means | [Day 3, GitHub block](../week-01-sql-foundations/lessons/day-03-aggregates-and-group-by.md#github-block-push-and-remotes) |
| W1 D4 | Pull requests, diffs, and `Closes #7` | [Day 4, GitHub block](../week-01-sql-foundations/lessons/day-04-joins.md#github-block-pull-requests) |
| W1 D5 | Issues as your Kanban cards, labels, milestones | [Day 5, GitHub block](../week-01-sql-foundations/lessons/day-05-subqueries-ctes-temp-tables.md#github-block-issues-are-the-board) |
| W2 D5 | Reading someone else's history: blame, log, and why commit messages matter | Week 2 day 5 |
| W3 D5 | Merge conflicts, and resolving one on purpose | Week 3 day 5 |
| W4 D1 | Connecting a repo to a deploy, so pushing publishes | Week 4 day 1 |

## The words, in one place

| Term | Plain meaning | Where you see it |
| --- | --- | --- |
| **Git** | The thing that records every version of every file | Under everything. You never call it by name |
| **GitHub** | A website that stores git repositories and adds issues, boards and reviews | github.com |
| **Repository** (repo) | One project's folder, with its entire history | `Futur-Proof/cove-analyst-bootcamp` |
| **Fork** | Your own copy of someone else's repo, on your account | You made one in setup |
| **Clone** | A copy of a repo on your computer | What VS Code opened |
| **Working tree** | The files as they are right now on your disk | What you see in the editor |
| **Stage** | Marking a change as "include this in my next save" | The `+` next to a file in Source Control |
| **Commit** | A saved snapshot, with a message saying why | The Commit button |
| **Branch** | A parallel line of commits, so you can work without disturbing `main` | Bottom-left of VS Code |
| **`main`** | The branch everyone treats as the real version | The default |
| **Remote** | A copy of the repo that lives somewhere else | `origin` is your fork on GitHub |
| **`origin`** | The nickname for the remote you cloned from | Push goes here |
| **Push** | Send your commits up to GitHub | The sync arrows in VS Code |
| **Pull** | Bring down commits other people made | Same button |
| **Pull request** (PR) | "Please merge my branch", with a reviewable diff | A page on github.com |
| **Diff** | The lines that changed, red for removed, green for added | Shown in every PR and commit |
| **Merge** | Combine a branch into another, usually into `main` | The green button on a PR |
| **Merge conflict** | Two branches changed the same lines, so git needs you to choose | Week 3 day 5 |
| **Issue** | One unit of work or a question, with a comment thread | Your Kanban cards |
| **Label** | A tag on an issue | `week-1`, `sql`, `blocked` |
| **Milestone** | A dated bucket of issues | One per week |
| **`.gitignore`** | A list of files git must never save | Keeps `.env` out of the repo |
| **README** | The page GitHub shows when someone opens your repo | The front door |

## The daily loop, as 6 buttons

This is the whole workflow. You will do it 20 times.

1. **Branch.** Bottom-left of the VS Code window, click the branch name, then **Create new branch**.
   Name it `w1d3-group-by`.
2. **Work.** Edit files. Save with `Cmd/Ctrl+S`.
3. **Stage.** Source Control icon in the left bar. Hover a changed file, click **+**.
4. **Commit.** Type a message in the box at the top, click **Commit**.
5. **Publish.** Click **Publish Branch** (first time) or the sync arrows (after that).
6. **PR and merge.** GitHub shows a **Compare and pull request** banner on your fork. Click it, put
   `Closes #7` in the description, create, merge, delete branch.

## The 8 things that confuse everyone at the start

**1. Saving a file is not committing it.** `Cmd+S` writes to your disk. A commit records it in
history. Until you commit, the change exists on your machine only and is not recoverable if you
overwrite it.

**2. Committing is not pushing.** A commit is local. Until you **push**, nothing on github.com has
changed, nobody else can see it, and losing your laptop loses the work. Push at the end of every
lesson, minimum.

**3. Your fork does not update itself.** If the course repo gains a lesson, your fork stays as it was.
On your fork's main page GitHub shows a **Sync fork** button when you are behind. Click it, then in
VS Code click the sync arrows to bring it down.

**4. `main` is not special to git, only to people.** Nothing stops you committing directly to `main`.
The reason not to is that a branch per day gives you a clean diff, a PR to review, and a way to
abandon a bad afternoon without unpicking it.

**5. A commit message is written for a stranger, and the stranger is you in 3 weeks.** "updates" and
"fix" are worthless. Say what changed and why: `w1d3: group by exercises 1 to 5, stuck on HAVING`.

**6. `.gitignore` only protects files you have not already committed.** If you commit `.env` once, it
is in the history forever, even after you delete it. Which is why the rule is: **never put a secret
in a file that is not already in `.gitignore`.** Check before you save, not after.

**7. A red `1` on the Source Control icon is not an error.** It is a count of changed files. It is
telling you that you have work to commit.

**8. "Behind" and "ahead" are about commits, not time.** "2 ahead" means you have 2 local commits not
yet pushed. "3 behind" means GitHub has 3 commits you do not have locally.

## Reading a repo you have never seen

This is a real skill and GitHub is built for it. On any repo page:

| What you want | Where to click |
| --- | --- |
| What is this project | The README, shown automatically on the front page |
| The file list | The main page, above the README |
| One file's contents | Click the file. Click a line number to link to it |
| Who changed this line, and why | Open the file, click **Blame**. Every line shows its commit |
| What changed recently | **Commits**, top right of the file list |
| What is being worked on | **Issues** and **Pull requests** tabs |
| Find a word anywhere in the repo | Press `/` on the repo page, or the search box |
| Jump to a file by name | Press `t` on the repo page, then type |

Those last two shortcuts (`/` and `t`) are worth memorising. They are faster than any file browser.

## Safety rules

1. **Never commit `.env`, a key, a password, or a connection string.** If you think you might have,
   say so immediately rather than quietly deleting it. A pushed secret has to be rotated, not removed.
2. **Never `git reset --hard`.** It deletes uncommitted work with no recovery. If you are lost, make a
   new branch from where you are and ask for help.
3. **Force push is not a fix.** If a push is rejected, pull first.
4. **Public means public.** This course repo is public, and so is your fork by default. Nothing in it
   should ever contain a real credential or anyone's personal data. That is also why the practice
   database is synthetic.
5. **Commit before you experiment.** A commit is a save point. Make one, then break things freely.

## When something goes wrong

| Symptom | What it means | What to do |
| --- | --- | --- |
| "Your branch is behind" | GitHub has commits you do not | Click the sync arrows in VS Code |
| Push rejected | Someone else pushed to that branch | Pull (sync arrows), resolve anything flagged, push again |
| "Merge conflict" | Two changes to the same lines | VS Code shows both and lets you pick. Week 3 day 5 teaches this on purpose |
| Changed a file and want it back | You have not committed yet | Source Control, hover the file, click the undo arrow |
| Committed something wrong | It is in history, locally | Make a new commit that fixes it. Do not rewrite history on a shared branch |
| Cannot find your changes | You are probably on a different branch | Check the branch name, bottom-left |
