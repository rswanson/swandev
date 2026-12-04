---
name: batching
description: Use this AFTER a spec is approved (via swandev:specifying) and BEFORE any code, to slice the spec into the smallest strictly-serial batches that are each independently deployable — merges to main with CI green, main stays releasable — and observable, user-visible where possible. Trigger when the user says "slice/batch the spec", "break this into deployable chunks", "smallest shippable pieces", "what's the build order", or right after spec approval with no batch plan yet. If no approved spec exists, defer to swandev:specifying; when the user wants to build a batch from an approved batch plan, that's swandev:implementing. Stops at the approved batch plan; writes no code.
---

# Batching

Slice an approved spec into the smallest serially-ordered batches that are each
deployable and testable on their own. The batch plan is the deliverable.

## Batch definition (every clause required)

- A **thin vertical slice with an observable behavior change** — user-visible
  where possible. When no smaller user-visible slice exists, a batch may be
  observable only to an operator or through a test (a migration applied, an
  endpoint answering, an e2e proof). No dead code, no feature flags — if
  nothing observable changed after merge, it is not a valid batch.
- The **smallest** change meeting that bar. If a batch can be split into two
  slices that are each independently deployable and observable, split it.
- **Deployable:** merges to main with CI green; main remains releasable after.
- **Testable:** numbered acceptance criteria concrete enough to verify — by a
  test or by direct observation — plus a one-line "how to observe it".
- **Slice test** every batch must pass: *"If we stopped after this batch, did
  we ship something coherent and observable?"*

## Ordering

Strictly serial within one repo. Batch N is planned assuming batches 1..N−1
are merged to main. No waves, no parallel tasks, no cross-batch file
bookkeeping. A batch that needs work outside this plan (another repo's PR
merged, a migration applied, a release cut) names it in **Depends on:**; while
that dependency is unmet, its status is `blocked`, not `pending`.

## Each batch entry

```markdown
## B<N>: <title>
- **Status:** pending | blocked | in-progress | merged
- **Repo:** <repo the PR goes to>
- **Depends on:** none | <external PR merged / migration applied / release cut>
- **Observable outcome:** <1–2 sentences; who observes it: user, operator, or test>
- **Acceptance criteria:**
  1. <concrete, verifiable>
  2. ...
- **How to observe:** <command / UI action that shows the change>
- **Touches:** <files/areas expected>
```

## Rules

- No placeholders: no "TBD", "TODO", "handle edge cases later", "criteria to be
  refined". A vague criterion is a batching failure.
- Do not fix sequential identifiers (migration numbers, ports, enum tags) in
  the plan: name them by purpose ("the migration that adds `users.email`"). The
  implementer takes the next free value at build time.
- If slicing exposes a question the spec doesn't answer, ASK THE USER (or send
  it back through `swandev:specifying` as a spec amendment). Never assume.
- Present the batch list (IDs, titles, outcomes) for user approval BEFORE
  writing the full plan detail if the split is contentious; always get explicit
  approval of the final plan.

## Artifact location

`<root>` is `$SWANDEV_ARTIFACTS` if set, else the directory a user or project
instruction (CLAUDE.md, AGENTS.md) names for swandev artifacts, else
`~/.claude/swandev/<repo>/`. `<repo>` is the main checkout's directory name —
`basename "$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")"`
gives the same name from every worktree. Specs, batch plans and review runs are
local files under `<root>`: never write them into the project repo, and never
commit, push or open a PR for them.

**Find the spec:** the path `swandev:specifying` or the user gave, else the
`Status: APPROVED` spec in `<root>/specs/` that matches the topic. If several
match, ask; if none does, defer to `swandev:specifying`.

## Save and hand off

Save to `<root>/batches/YYYY-MM-DD-<topic>-batches.md`, with a first line
`Spec: <spec path>`. It is a local file: no worktree, no commit, no PR. After
user approval, invoke `swandev:implementing` for the first pending batch with
the plan's path. That is the ONLY skill you invoke next.
