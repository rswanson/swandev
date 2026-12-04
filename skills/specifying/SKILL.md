---
name: specifying
description: Use this BEFORE any code or batch plan exists, to turn an idea into a high-detail, assumption-free spec through relentless user questioning — deciding WHAT to build and pinning every detail. Trigger when the user says "let's build/design X", "I want to add", "spec this out", "I'm thinking about", "help me figure out", "flesh this out", or describes something to create with no approved spec. NEVER make large assumptions — every unknown becomes an assumption-ledger entry, resolved from the code where it answers and by the user otherwise. If an approved spec already exists and needs slicing into deployable batches, defer to swandev:batching; if an approved batch plan exists and the user wants to build, that's swandev:implementing; an observed defect in existing code is swandev:debugging. Writes no code, scaffolds nothing.
---

# Specifying

Turn an idea into a spec detailed enough to slice into deployable batches.
Extract maximum user input; assume nothing you can read or ask instead.

## Hard gates

- Do NOT write code, scaffold, or invoke `swandev:batching` until the user
  approves the spec.
- The spec CANNOT be approved while any assumption-ledger entry is OPEN.
- About to write "probably", "presumably", "we can assume", or silently pick
  between two plausible readings? STOP — that is a ledger entry, not prose.

## Process

1. **Explore first** — read relevant files, docs, and recent commits before
   asking anything. Never ask what the repo already answers.
2. **Scope check** — if the request spans multiple independent subsystems,
   decompose into sub-projects; each gets its own spec → batches → build cycle.
3. **Interview** — AskUserQuestion, multiple-choice with your recommendation
   first when possible. Ask one question at a time when its answer can change
   the next questions; 2–4 independent, closely related questions (or ledger
   confirmations) may share one AskUserQuestion call. Cover: purpose, users,
   constraints, interfaces, data, edge cases, failure modes, success criteria.
   When a decision has two or more structural options, first show a short
   comparison (a table; a diagram or artifact if the user wants one), then ask,
   and cite the comparison in the Decision log.
4. **Build the spec section by section**, in order: Goals & non-goals → Users &
   flows → Scope boundaries → Behavior (interfaces, data, commands) → Edge
   cases & failure modes → Testing & acceptance. Present each section and get
   explicit approval before drafting the next. For a small change — one
   component, no new interface or data model, likely one batch — draft all
   sections together and get one approval.
5. **Maintain the assumption ledger** throughout — a table in the spec doc:

   ```markdown
   | # | Question | Proposed default | Status |
   |---|----------|------------------|--------|
   | 1 | Should deletes cascade? | No — reject with 409 | OPEN |
   ```

   If the code or docs answer an entry, resolve it from them and record
   `resolved from code: <file:line>` in the Decision log. Intent and
   preference entries resolve ONLY when the user answers them or explicitly
   confirms the proposed default (record which). Sweep the ledger with
   AskUserQuestion as entries accumulate; resolved entries move to the
   Decision log.
6. **Write the spec** to `<root>/specs/YYYY-MM-DD-<topic>-spec.md` (see
   Artifact location) with `Status: DRAFT`. It is a local file: no worktree,
   no commit, no PR.
7. **Self-review** — scan for placeholders, contradictions, scope creep, and
   any "probably/presumably/assume" language that escaped the ledger. Fix
   inline.
8. **Approval gate** — present the spec. If any ledger entry is OPEN, the only
   valid outcomes are answers to those entries; do not accept approval over an
   open entry. Make requested changes and re-review. On approval, set
   `Status: APPROVED` in the file.
9. **Hand off** — invoke `swandev:batching` with the spec's path. That is the
   ONLY skill you invoke next.

## Artifact location

`<root>` is `$SWANDEV_ARTIFACTS` if set, else the directory a user or project
instruction (CLAUDE.md, AGENTS.md) names for swandev artifacts, else
`~/.claude/swandev/<repo>/`. `<repo>` is the main checkout's directory name —
`basename "$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")"`
gives the same name from every worktree. Specs, batch plans and review runs are
local files under `<root>`: never write them into the project repo, and never
commit, push or open a PR for them.

## Spec document skeleton

```markdown
# <topic> — spec

Status: DRAFT | APPROVED
Date: YYYY-MM-DD

## Goals / Non-goals
## Users & flows
## Scope boundaries
## Behavior (interfaces, data, commands)
## Edge cases & failure modes
## Testing & acceptance
## Assumption ledger   <- must be empty of OPEN entries at approval
## Decision log        <- every resolved entry, with who/what resolved it
```

## Principles

- One question at a time unless the questions are independent; multiple
  choice when possible; recommendation first.
- Let the code answer what it can; ask the user about intent and preference.
- YAGNI — cut features the user hasn't asked for from every draft.
- Prefer the user's words over your paraphrase for requirements.
- In existing codebases, follow established patterns; don't propose unrelated
  refactors.
