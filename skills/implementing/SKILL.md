---
name: implementing
description: Use this when an approved batch plan (from swandev:batching) has a pending batch and the user wants it built — ONE invocation takes ONE batch from pending to a CI-green PR that the USER merges. Trigger on "implement batch N", "next batch", "start building", "kick off the first batch", or "keep going" right after a batch's PR merges. You ORCHESTRATE only; all code is written by fresh subagents (an implementer, then a fresh-context reviewer). Do NOT trigger without an approved batch plan — that's swandev:batching (or swandev:specifying if no spec exists); an unexpected defect mid-batch routes to swandev:debugging; an explicitly requested deep audit is swandev:tribunal.
---

# Implementing

Take exactly one batch from the approved batch plan to a merge-ready PR, then
STOP. The user merges; the next invocation takes the next batch.

## Model split (hard rule)

You (the session model) orchestrate: dispatch, evaluate, ship. You do NOT write
implementation code or tests yourself. All code comes from **fresh
subagents** via the Agent tool (set each one's model with the tool's `model`
parameter):

- **Implementer** (the strongest available model) — builds the batch in the
  batch worktree, with tests that cover its acceptance criteria.
- **Reviewer** (the strongest available model) — fresh context by design:
  gets ONLY the diff, the batch's acceptance criteria and the repo's rules,
  never the implementation conversation.
- **Fixer** (a cheaper, fast model) — applies accepted findings. Narrow,
  pre-diagnosed work; the serial path stays on the strongest model.

## Base branch

`<default>` is the remote default branch:
`git symbolic-ref --short refs/remotes/origin/HEAD` (gives `origin/<default>`),
or `gh repo view --json defaultBranchRef`. Always `git fetch` first, then
branch from, diff against and rebase onto `origin/<default>` — never the local
main, which can be stale.

## Per-batch loop

1. **Preflight.** Find the batch plan (see Artifact location): the path the
   user or `swandev:batching` gave, else the plan in `<root>/batches/` that
   has a `pending` batch — ask if several do. If there is none, STOP: say
   that no approved batch plan exists and point to `swandev:batching`. The
   plan's `Spec:` line names the spec.
   Identify the target batch (the first `pending` one unless the user named
   one). Confirm the previous batch is `merged` — if its PR is still open,
   STOP and ask the user; never build on an unmerged batch. If the target is
   `blocked`, check its **Depends on:**; if it is met, mark the batch
   `pending`, else STOP and tell the user what it waits for. In the batch's
   **Repo:**, `git fetch` and create a fresh worktree + branch from
   `origin/<default>`. Follow the user's or project's worktree and branch-name
   conventions (CLAUDE.md, AGENTS.md, existing branches); with none, use
   `git worktree add ../<repo>-worktrees/<batch-id> -b feat/<batch-id> origin/<default>`.
   Code changes always happen in a worktree. Mark the batch `in-progress`
   with an edit of the local plan file.
2. **Dispatch the implementer** (fresh):

   ```text
   Implement batch <ID>: <title> in worktree <path> (branch <branch>).

   Observable outcome: <from batch entry>
   Acceptance criteria:
   <numbered list from batch entry>
   Relevant spec excerpt:
   <paste the spec sections this batch implements>

   Rules:
   - Read the repo's CLAUDE.md / AGENTS.md (and the files they point to) and
     follow them; they override these rules where they differ.
   - Every acceptance criterion ends up covered by a test, at the level this
     project already tests at (match the existing suite; extend an existing
     test file before creating a new one). Write tests whenever it is natural
     — before, alongside, or after the code. No mandated red step, no
     separate commit for failing tests.
   - Keep the suite lean: roughly one focused test per criterion. No tests
     for trivial glue, getters, or framework behavior; no tests that restate
     the implementation or assert on mocks.
   - Sequential identifiers (migration numbers, ports, enum tags): take the
     next free value now.
   - Before finishing, run the project's documented gate (e.g. `make check`,
     the CI script) and match local verification to the project's rules;
     with no documented gate, run its formatter, linter and tests.
   - Touch only what this batch needs; no drive-by refactors.
   - Return: files changed, gate commands with their output, and anything you
     could not satisfy.
   ```

3. **Dispatch the reviewer** (fresh context). First `git fetch` and rebase the
   branch onto `origin/<default>`, so the review sees the diff that will ship.

   ```text
   Review this diff against the batch's acceptance criteria. You have no other
   context, by design. Run `git diff origin/<default>...HEAD` in <worktree>,
   and read the repo's CLAUDE.md / AGENTS.md.

   Acceptance criteria:
   <numbered list>

   Check: (a) every criterion is exercised by a test, and the tests are
   proportionate — redundant or implementation-detail tests are findings too;
   (b) correctness of the implementation; (c) code quality and the repo's
   own rules, as you would hold a PR to. Findings only, no fixes: file:line,
   what, severity (blocker / major / minor). If nothing is blocker or major,
   start your reply with the single word "clean", then list any minors.
   ```

4. **Fix loop.** Send blocker and major findings to a fresh fixer in the same
   worktree; re-review; repeat until the reviewer returns clean. If the same
   finding survives two fix passes, stop and show the user. Minor findings do
   not drive the loop: fix them all in one fixer pass (it may share a pass
   with blocker/major fixes), or list them in the PR body. A pass that fixes
   only minors gets no extra review, but its gate must pass.
5. **Simplify.** Once the reviewer is clean, run the `simplify` skill
   (`/simplify`) on the batch diff as a review — ask it for findings, not
   edits — always, even for tiny batches or a first-pass clean. Triage each
   finding yourself:
   - Reject any finding that weakens or removes coverage of an acceptance
     criterion.
   - When findings conflict (with each other or with the reviewer), the
     acceptance criteria and the project's rules decide; if they do not, ask
     the user.
   - None accepted → go to Ship.
   - Accepted findings → a fresh fixer applies them, then runs the gate. A
     failure goes to a fixer pass (as in step 4); never ship red. Then send
     the post-simplify diff back through the reviewer (step 3) and continue
     the fix loop until it returns clean again.
   - Simplify runs once per batch; do not re-run it after the re-review's fix
     passes, or the loop never converges.
6. **Ship.**
   - `git fetch` and rebase onto `origin/<default>`. If the branch is already
     pushed, ask the user before any force-push.
   - Run the project's documented gate yourself (e.g. `make check`, or
     `cargo fmt --check && cargo clippy && cargo test`). If a gate target
     cannot build on this OS, run the gate without it and name the omission
     in the PR body. If a failure also occurs on a clean `origin/<default>`
     checkout, it is pre-existing: record it in the PR body and do not block
     the batch.
   - Push. Open the PR in the repo's own shape: its PR template, title and
     commit conventions (CLAUDE.md, AGENTS.md, `.github/`). Put the batch's
     outcome, acceptance criteria and any open minor findings inside that
     shape.
   - Check `gh pr view <n> --json mergeable`. If it is `CONFLICTING`, STOP and
     ask the user before any rebase or force-push.
   - Watch CI with `gh pr checks <n> --watch` once checks exist. If it exits
     with no checks, re-check `mergeable`, wait, and watch again.
   - When CI is green, re-check `mergeable` before you report. Add the PR link
     to the batch entry in the local plan file, hand the user the PR link,
     and STOP. The user merges.
7. **Next invocation's preflight** marks the batch `merged` in the local plan
   file and proceeds to the next pending batch.

## Artifact location

`<root>` is `$SWANDEV_ARTIFACTS` if set, else the directory a user or project
instruction (CLAUDE.md, AGENTS.md) names for swandev artifacts, else
`~/.claude/swandev/<repo>/`. `<repo>` is the main checkout's directory name —
`basename "$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")"`
gives the same name from every worktree. Specs, batch plans and review runs are
local files under `<root>`: never write them into the project repo, and never
commit, push or open a PR for them. The batch PR contains code only.

## Failure routing

- An unexpected defect that the batch caused (code that already worked now
  failing, as opposed to a criterion not yet implemented) →
  `swandev:debugging` for root cause, then resume the loop. A failure that
  also occurs on a clean `origin/<default>` is pre-existing: record it in the
  PR (step 6); do not route it.
- The user wants a heavyweight audit (typically the final batch) →
  `swandev:tribunal`, explicitly invoked only.

## Hard rules

- One invocation, one batch. Never start batch N+1 in the same run, even if
  the user pre-approved the plan — merged main is the required starting state.
- Never merge the PR yourself.
- Never force-push, or rebase a pushed branch, without asking the user.
- Never commit the spec, the batch plan or review files, or add them to a PR.
- Never skip the reviewer, even for tiny batches.
- Never open the PR without the simplify review (step 5) having run and its
  accepted findings being re-reviewed clean.
