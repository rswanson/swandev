# swandev

Spec-driven development workflow skills for Claude Code, packaged as a plugin:
interrogate an idea into a high-detail spec, slice it into the smallest
deployable batches, ship each batch as its own CI-green PR — plus an optional
adversarial deep-audit branch.

## Skills

- `swandev:specifying` — idea → high-detail spec via question-by-question
  dialogue; an assumption ledger blocks approval until every unknown is
  resolved, from the code where it answers and by the user otherwise
- `swandev:batching` — approved spec → strictly serial batch plan; every batch
  is the smallest observable vertical slice that merges with CI green
- `swandev:implementing` — one batch → one merge-ready PR; fresh
  subagents write the code (with tests covering the acceptance criteria) and
  review it fresh-context, the session model orchestrates
- `swandev:debugging` — root-cause-first debugging discipline
- `swandev:prosecuting` — one-lens adversarial reviewer: exhaustive case that a
  diff is bad, written to a findings file
- `swandev:judging` — verify/score adversarial findings against the code,
  user-gated dispatch of fixes to fixer subagents
- `swandev:tribunal` — orchestrate the adversarial pipeline: parallel
  prosecutors (one per lens) → one judge

## Workflow loop

```
specifying ──→ batching ──→ implementing (batch 1) ──→ PR, CI green ──→ you merge
   (spec)      (slices)     implementing (batch 2) ──→ ...
                            implementing (batch N) ──→ done
```

`specifying` builds the spec section by section (all at once for a small
change), refusing approval while any assumption-ledger entry is unresolved —
the model never runs on silent assumptions. The code resolves what it can;
the user resolves intent and preference. `batching` slices the approved spec
into strictly serial batches: each the smallest observable vertical slice that
merges to main with CI green (trunk-based — "deployable" means main stays
releasable; no dead code, no feature flags). A batch is user-visible where
possible, else observable to an operator or a test. A batch that waits on
another repo or a release is `blocked` until that dependency is met. `implementing` takes exactly one batch per invocation to a
merge-ready PR and stops — you merge, then the next invocation picks up the
next batch. `debugging` is invoked any time an unexpected defect appears.

**Artifacts stay local.** Specs, batch plans and review runs are planning
files, not project files: no skill commits them, pushes them or puts them in a
PR, and none needs a worktree to hold them (code changes still happen in a
worktree). All skills share one location:

```
<root>/specs/YYYY-MM-DD-<topic>-spec.md          written by specifying
<root>/batches/YYYY-MM-DD-<topic>-batches.md     written by batching, status kept by implementing
<root>/reviews/<YYYY-MM-DD-HHMMSS>-<desc>/       findings and verdict from tribunal/prosecuting/judging
```

`<root>` is `$SWANDEV_ARTIFACTS` if set, else a directory that a user or
project instruction (CLAUDE.md, AGENTS.md) names for swandev artifacts, else
`~/.claude/swandev/<repo>/`. `<repo>` is the directory name of the main
checkout, so every worktree of a repo shares one root. Each skill finds the
previous skill's file there: `batching` finds the approved spec, and
`implementing` finds the batch plan, whose `Spec:` line names the spec.

**Model tiering:** `specifying`, `batching`, and all orchestration run on the
session model. All code inside `implementing` is written by fresh subagents —
an implementer on the strongest available model, then a fresh-context reviewer
on the same tier that sees only the diff, the batch's acceptance criteria and
the repo's own rules. Fix passes, which apply narrow pre-diagnosed findings,
run on a cheaper, fast model. Skills name roles, not models; the Agent tool's
`model` parameter picks the model for each role.

**Shipping a batch:** `implementing` branches from and rebases onto the
fetched remote default branch (`origin/<default>`), never the local main. It
follows the repo's worktree, branch, commit and PR conventions. Review loops
only on blocker and major findings. `simplify` runs as a review whose findings
the orchestrator triages against the acceptance criteria. Before CI it checks
that the PR is mergeable, and it asks before any force-push. A gate failure
that also occurs on a clean `origin/<default>` is recorded in the PR, not
debugged in the batch.

**Testing:** every batch's acceptance criteria must be covered by tests, at
whatever level the project already tests at. The implementer decides when to
write them — there is no mandated red→green ritual — and the reviewer flags
excess tests as readily as missing ones. Lean suites over exhaustive ones.

## Adversarial deep audit (optional branch)

For big changes and pre-merge moments, `tribunal` runs the heavyweight audit —
deliberately the opposite temperament of `implementing`'s fast per-batch
review gate (which is never replaced by this):

```
tribunal ─→ N× prosecuting (parallel, one lens each) ─→ judging
             writes <root>/reviews/<run>/<lens>.findings.md│
                                       verify → user gate → fixers
```

Cost tiering: correctness and security lenses run on the strongest available
model; performance and test-adequacy lenses run on a cheaper, fast model
(parallel, so no wall-clock cost); taste
lenses (architecture, API ergonomics, merge-worthiness) and the judge run on
the session model. Artifacts land in `<root>/reviews/`, outside the
project repo. The merge-worthiness prosecutor argues the diff shouldn't merge at
all; a sustained motion reaches the user before any per-finding fixes.

## Install

```
/plugin marketplace add rswanson/swandev
/plugin install swandev@swandev-dev
```

## Updating the installed plugin

The plugin is consumed from a GitHub-source marketplace whose `source` is the repo
root (`"./"`), so **the marketplace is the unit of updates, not the plugin**.
Installing copies a snapshot pinned to the `version` in `.claude-plugin/plugin.json`;
an unchanged version is a no-op. To ship a change:

1. Merge it to `main`.
2. **Bump `version`** in both `.claude-plugin/plugin.json` and
   `.claude-plugin/marketplace.json` (keep them in sync — `claude plugin tag`
   validates this).
3. Restart the session — on startup the marketplace re-syncs from GitHub and applies
   the new version automatically. `claude plugin marketplace update swandev-dev`
   forces an immediate re-sync without restarting.

## Iterating on skills (fast dev loop)

To edit skills without the install/update dance, run a session against a clone:

```
claude --plugin-dir /path/to/swandev
```

`SKILL.md` edits are picked up live; run `/reload-plugins` for hooks/agents/MCP
changes.

## Quality checks

Three tiers, each stricter (and more expensive) than the last:

- **Tier 1 — `make lint`.** Deterministic, free, python3 stdlib only.
  Structural checks: eval/manifest JSON validity, SKILL.md frontmatter,
  skill/eval bijection, dangling `swandev:<name>` references, manifest
  version sync, a context-footprint budget, and no skill text naming a
  repo-local artifact path (`docs/specs`, `docs/batches`, `docs/plans`,
  `.reviews/`) outside a short allowlist of legacy reads. Also runs in CI on every
  PR via `.github/workflows/lint.yml`.
- **Tier 2 — `make eval`.** Routing accuracy: every skill's frontmatter
  description is pitted against its `evals/*.eval.json` queries via
  headless `claude -p` on `EVAL_MODEL` (Makefile, default
  `claude-haiku-4-5`; override with `make eval EVAL_MODEL=<model>`).
  Floors: overall accuracy ≥ 90%, each skill ≥ 80%. Prints a per-skill table and writes a gitignored `eval-results.json`.
- **Tier 3 — `make e2e`.** Behavioral scenarios: each explicitly invokes a
  skill (`/swandev:<skill> ...`) headless on `EVAL_MODEL` and asserts
  its hard gates hold (e.g. `specifying` interrogates instead of building). Prints
  per-scenario pass/fail.

`make test` runs all three (`lint eval e2e`) as one shorthand.

Tiers 2 and 3 need a logged-in `claude` CLI — they cannot run in CI (no
credentials there), which is why they're Makefile targets, not workflows.

The project-scoped `pre-pr-gate` skill (`.claude/skills/pre-pr-gate/`)
enforces these gates before any PR from this repo.

## License

MIT — see [LICENSE](LICENSE).
