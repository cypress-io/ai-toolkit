---
name: cypress-cloud-mcp
description: Uses the Cypress Cloud MCP server tools to answer questions about recorded Cypress Cloud data. Use when Cypress Cloud MCP tools are available and the user asks about Cypress Cloud runs, a run URL, the latest run on a branch, failing, flaky, skipped, or slow tests, spec durations, parallelization sizing, release readiness, Accessibility violations, or UI Coverage gaps.
allowed-tools: Read, Grep, Glob, Bash(git branch --show-current), Bash(git rev-parse:*), Bash(git symbolic-ref:*), Bash(git remote show:*), Bash(git log:*), Bash(git diff:*), Bash(claude mcp list)
metadata:
  version: 1.0.0
---

# Cypress Cloud MCP

Use the Cypress Cloud MCP tools to read recorded Cypress Cloud data, then act on it: connect
failures to local code, propose fixes, and report conclusions supported by the returned data. Do not
send the user to the Cloud UI when a tool can answer the question.

The server is read-only. It cannot change test code, rerun tests, or delete runs. Any fix happens
in the user's workspace with your normal editing tools.

## Confirm the tools are available

Tool names are exposed by the `cypress-cloud` server (clients may prefix them, for example
`mcp__cypress-cloud__cypress_get_runs`). If no `cypress_*` tools are available, or a call returns an
authentication or "not enabled" error, stop and read [troubleshooting.md](references/troubleshooting.md).
Do not fabricate run data or fall back to guessing.

Each tool's input schema, as exposed by the server, is authoritative for parameter names, filters,
and pagination. This skill describes what each tool is for, not its exact arguments; the server may
be newer than these instructions and may add tools on the next connect.

## Tool map

| Tool | Use it for |
| --- | --- |
| `cypress_get_projects` | List projects in the user's organizations; find a `projectId`. |
| `cypress_get_runs` | Run summaries by project, run URL, Git branch, or commit SHA, filterable by status: run number, status, URL, tags, test counts, commit branch, SHA, and author, duration, CI build ID. |
| `cypress_get_specs` | Per-spec results for a run: status, duration (ms), group, test counts. Paginated (10 per page by default, `limit` up to 25). |
| `cypress_get_tests` | Per-test results for a run at any status, including skipped and pending; test and attempt durations; Test Replay link. |
| `cypress_get_test` | One test from a run with attempts and errors. With `include_previous_runs`: recent history on the branch and default branch, failure and flaky rates, and the last change to its code. |
| `cypress_get_failed_tests` | Failed attempts: error, stack trace, durations, Test Replay link. No screenshots or other artifacts. |
| `cypress_get_flaky_tests` | Flaky tests in a run with per-attempt durations. Returns a premium-feature error on plans without flaky test detection. |
| `cypress_get_test_screenshots` | Failure and `cy.screenshot()` screenshots. Defaults to the last attempt. |
| `cypress_get_accessibility_report` | Accessibility summary: violations by severity, failing rules, top views. Requires Cypress Accessibility. |
| `cypress_get_accessibility_views` | Paginated views ranked by failing-rule count. |
| `cypress_get_accessibility_rule_failures` | Paginated failing elements for one rule (selector, view, message), optionally scoped to a view. |
| `cypress_get_ui_coverage_report` | UI Coverage summary: score, tested/untested counts, riskiest views. Requires UI Coverage. |
| `cypress_get_ui_coverage_views` | Paginated views ranked by untested elements and links. |
| `cypress_get_ui_coverage_elements` | Paginated interactive elements, filterable by tested/untested, optionally scoped to a view. |
| `submit_mcp_feedback` | Send feedback to Cypress. Only when the user explicitly asks to send feedback. |

Tools for Accessibility and UI Coverage only appear when the organization has the matching
subscription. `cypress_get_flaky_tests` is always listed, but returns a premium-feature error when
the plan lacks flaky test detection. If a tool is missing or returns that error, say so. Do not
approximate Accessibility or UI Coverage data with other tools; the one sanctioned fallback is the
labelled flaky-test approximation in [suite-health.md](references/suite-health.md).

## Work efficiently

Tool calls are rate-limited on a one-hour window, and every response consumes context.

- **Reuse identifiers.** A Cloud run URL already identifies the project and run; pass it directly
  instead of discovering orgs and projects. Reuse `projectId`, run numbers, and test IDs from prior
  responses.
- **Resolve "this branch" locally.** When the user says "this branch" or "my latest run", read the
  current branch with `git branch --show-current` and query runs by that branch. If it prints
  nothing (detached HEAD, mid-rebase), never query with an empty branch: query `cypress_get_runs`
  by commit with the SHA from `git rev-parse HEAD` instead. If no run matches (rebased or merge
  commits are often never recorded), stop and ask the user for the branch or a run URL. Never match
  runs on commit author alone. When the user names a commit, query by that SHA (at least 7
  characters).
- **Resolve the default branch.** When a workflow calls for the default branch, do not assume it is
  `main`. Read it with `git symbolic-ref --short refs/remotes/origin/HEAD` (strip the `origin/`
  prefix). If that fails (shallow clone, `origin/HEAD` unset, differently named remote), check
  locally whether a `main` or `master` branch exists (`git rev-parse --verify --quiet <name>`).
  Only if network access is available, try the "HEAD branch" line of `git remote show <remote>`.
  Ask the user if all of these fail.
- **Narrow first.** Filter by status rather than listing everything: runs by run status (such as
  `failed`), tests by test status (such as `failed`, `skipped`, or `pending`). Flaky tests come
  from `cypress_get_flaky_tests`, not a status filter. Start with summaries (`cypress_get_runs`,
  `*_report`) and drill down only where the question requires.
- **Trim responses with `fields`.** Every data tool except `cypress_get_test_screenshots` accepts
  an optional `fields` array of dotted paths relative to the response's `data` (for example
  `duration` or `attempts.error_message`). Omit it to get everything. `fields: []` returns only the
  tool's core identifying fields; listing fields returns core plus those fields. Errors and
  pagination metadata are always kept. The valid values are an enum in each tool's schema and
  description; use only those. Request just what the current step will use, and add fields on a
  follow-up call if needed rather than fetching everything up front.
- **Page only as far as needed.** Page through all results only when the answer depends on the full
  set, such as summing every spec duration. When you do, set `limit` to its maximum (25) and trim
  with `fields` to keep each page small.
- **Stop on rate limits.** If a call reports the limit is exceeded, stop calling Cloud tools, report
  what you have, and tell the user. Do not retry in a loop.

## Route by task

Read only the references required for the current task:

- **Summarize or diagnose failures in a run, or propose fixes:** read
  [failure-triage.md](references/failure-triage.md).
- **Flaky tests, slow specs, parallelization sizing, skipped/pending audits, or a release report:**
  read [suite-health.md](references/suite-health.md).
- **Accessibility violations or UI Coverage gaps:** read
  [accessibility-and-ui-coverage.md](references/accessibility-and-ui-coverage.md).
- **Tools missing, authentication errors, or a run that cannot be found:** read
  [troubleshooting.md](references/troubleshooting.md).

## When to use Test Replay instead

The MCP returns Test Replay links but does not expose replay contents (command timeline, network,
console, DOM snapshots). When the error, stack trace, and screenshot do not explain a failure and
the cause depends on what happened during the test, and the `cypress-cloud-cli` skill and `cy-cloud`
CLI are available, use that skill to query Test Replay for the failed attempt. Otherwise give the
user the Test Replay link and state what remains unverified.

## Reporting

- Cite the run number, spec path, and test title for every finding, and include the run URL and
  Test Replay link when relevant.
- Separate what the Cloud data shows from your inference about the cause.
- Durations from the tools are in milliseconds; convert to seconds or minutes for the user.
- Never print or echo a personal access token, and never ask the user to paste one into the chat.
