---
name: tribunal
description: Use this to run a FULL ADVERSARIAL REVIEW PIPELINE on a diff/branch/PR — fan out parallel single-lens swandev:prosecuting agents (correctness, API ergonomics, architectural drift, security, performance, test adequacy, merge-worthiness), then hand all findings files to one swandev:judging pass (verify → user gate → dispatch fixes). This is the heavyweight, explicitly-invoked deep audit. Trigger on "adversarial review", "red-team this diff/PR", "tear this apart", "run the tribunal", "deep audit this change". Do NOT trigger for an ordinary review ("review this diff", "check my changes", "is this ready" — that's the fresh-context per-batch review inside swandev:implementing), for a single-lens attack (that's swandev:prosecuting), or when findings files already exist and only need judging (that's swandev:judging).
---

# Tribunal

Orchestrate the adversarial review pipeline: many prosecutors, one judge, user-gated
fixes. You do the scoping and fan-out; `swandev:prosecuting` does the attacking;
`swandev:judging` does everything from verdict onward.

## 1. Scope

- Establish the diff (`git diff main...HEAD`, a PR, or the working tree) and any
  requirements context (spec, task description) worth passing to reviewers.
- Create the run directory `<root>/reviews/<YYYY-MM-DD-HHMMSS>-<short-desc>/`
  and pass its absolute path to every agent. `<root>` is `$SWANDEV_ARTIFACTS`
  if set, else the directory a user or project instruction (CLAUDE.md,
  AGENTS.md) names for swandev artifacts, else `~/.claude/swandev/<repo>/`,
  where `<repo>` is the main checkout's directory name
  (`basename "$(dirname "$(git rev-parse --path-format=absolute --git-common-dir)")"`).
  Review runs are local files: never write them into the project repo, never
  commit them, and do not touch its `.gitignore` for them.

## 2. Select lenses

All seven by default: correctness, api-ergonomics, architectural-drift,
security-failure-modes, performance, test-adequacy, merge-worthiness. Drop only
obviously irrelevant ones (docs-only diff → drop test-adequacy and performance)
and TELL the user which were dropped and why. Never drop merge-worthiness —
every change defends its right to merge.

## 3. Fan out prosecutors (Workflow tool)

One `prosecuting` agent per lens, in parallel, with model tiering:

- **Opus** (`model: 'opus'`): correctness, security-failure-modes — finding
  real bugs and failure modes in an unfamiliar diff is reasoning work, and a
  miss here is a coverage hole the judge cannot recover.
- **Sonnet** (`model: 'sonnet'`): performance, test-adequacy — recall-oriented
  lenses where the judge filters. Prosecutors run in parallel, so wall-clock is
  the slowest lens; these save tokens and cost no time.
- **Session model** (omit `model`): architectural-drift, api-ergonomics,
  merge-worthiness — taste/judgment lenses where pattern-matching produces nitpicks
  that waste judge time. merge-worthiness especially: arguing a change has no
  right to exist takes holistic judgment, not pattern-matching.

Skeleton (adapt scope/run-dir; keep meta a pure literal):

```javascript
export const meta = {
  name: 'tribunal-fanout',
  description: 'Parallel single-lens adversarial reviewers',
  phases: [{ title: 'Prosecute' }],
}
const LENSES = [
  { lens: 'correctness', model: 'opus' },
  { lens: 'security-failure-modes', model: 'opus' },
  { lens: 'performance', model: 'sonnet' },
  { lens: 'test-adequacy', model: 'sonnet' },
  { lens: 'architectural-drift' },
  { lens: 'api-ergonomics' },
  { lens: 'merge-worthiness' },
]
phase('Prosecute')
const paths = await parallel(LENSES.map(l => () =>
  agent(
    `Invoke the Skill tool with skill "swandev:prosecuting" and follow it exactly. ` +
    `Lens: ${l.lens}. Scope: ${args.scope}. ` +
    `Write your findings file to ${args.runDir}/${l.lens}.findings.md and return that path.`,
    { label: `prosecute:${l.lens}`, ...(l.model ? { model: l.model } : {}) }
  )))
return { paths }
```

Pass `args: { scope, runDir }` in the Workflow call. Prosecutors get the diff plus
touched files only — bounded scope is a cost lever, restate it in the prompt if
the diff is large.

## 4. Handle casualties

A prosecutor that dies or returns nothing (null path / missing file) is a
**missing lens**, not a silent gap: list missing lenses in your summary and pass
them to the judge so the verdict records the coverage hole. Proceed regardless.

## 5. Judge

Invoke `swandev:judging` in the main conversation (NOT inside the workflow — the
user-approval gate needs interactivity) with the run directory, the scope, and
any missing lenses. The judge owns verify → verdict → user gate → dispatch.

## Boundary

The fresh-context per-batch review inside `swandev:implementing` remains the fast
gate; this pipeline is never invoked automatically by the core loop — only explicitly.
