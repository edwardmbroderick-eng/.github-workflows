# .github-workflows

Reusable GitHub Actions workflows for TheBreachPatrol repositories (`on: workflow_call`), referenced by
full commit SHA from each repository's own `ci.yml`. Conventions: THE-87 section 5. This repository is
public so that repositories in both `edwardmbroderick-eng` and `thebreachpatrol` can call it; it carries the
same branch ruleset as the code repositories (`infrastructure/rulesets/default.json`), so a change here is a
reviewed pull request with a green `gate`.

| Workflow | Job | Purpose | Caller template |
| --- | --- | --- | --- |
| `.github/workflows/gate-baseline.yml` | `secret-scan` | Pinned-source gitleaks build, history and tree scan, Trivy audit of the binary, scanner self-test. The caller's `gate` job `needs:` it. | `infrastructure/rulesets/ci-template.yml` |

`gitleaks/` holds the pinned build, audit and self-test scripts and the committed `go.mod` and `go.sum`
patch (THE-326, option 1). The workflow fetches them at its own commit (`github.job_workflow_sha`), so a
caller pinned to a SHA always runs the scripts of that SHA.

`ci.yml` here calls `gate-baseline.yml` locally as its own self-test and lints the scripts and workflows.

## Updating a caller

1. Merge the change here; note the merge commit SHA.
2. In each repository, change the `@<sha>` in `ci.yml` by pull request (a `.github/` change: pipeline reviewer).
   Dependabot keeps these pins current once configured for `github-actions` in that repository.
