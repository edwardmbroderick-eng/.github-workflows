# .github-workflows

Shared GitHub Actions pieces for TheBreachPatrol repositories, referenced by full commit SHA from each
repository's own `ci.yml`. Conventions: THE-87 section 5. This repository is public so that repositories in
both `edwardmbroderick-eng` and `thebreachpatrol` can use it; it carries the same branch ruleset as the code
repositories (`infrastructure/rulesets/default.json`), so a change here is a reviewed pull request with a
green `gate`.

| Piece | Kind | Purpose | Caller template |
| --- | --- | --- | --- |
| `gate-baseline/` | composite action | Pinned-source gitleaks build, history and tree scan, Trivy audit of the binary, scanner self-test. Runs inside the caller's `gate` job after the caller's checkout. | `infrastructure/rulesets/ci-template.yml` |

`gate-baseline/gitleaks/` holds the pinned build, audit and self-test scripts and the committed `go.mod` and
`go.sum` patch (THE-326, option 1). A composite action's files are checked out at the referenced commit
(`github.action_path`), so a caller pinned to a SHA always runs the scripts of that SHA. A `workflow_call`
workflow cannot do this: `github.job_workflow_sha` is empty for both same-repository and cross-repository
references (tested on THE-640, 2026-12-17).

`ci.yml` here runs `./gate-baseline` as its own self-test and lints the scripts and workflow files.

## Updating a caller

1. Merge the change here; note the merge commit SHA.
2. In each repository, change the `@<sha>` in `ci.yml` by pull request (a `.github/` change: pipeline reviewer).
   Dependabot keeps these pins current once configured for `github-actions` in that repository.
3. Before trusting a new pin, prove it is on this repository's `main`: `gh api repos/edwardmbroderick-eng/.github-workflows/compare/<sha>...main --jq .status`
   must print `ahead` or `identical`. `behind` or `diverged` means an unmerged or foreign commit (a `uses:` pin resolves any
   commit in the fork network). The caller template's verify step enforces this on every run (THE-689 C2).
