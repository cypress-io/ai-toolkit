# Suite health

Workflows for flaky tests, slow specs, parallelization, skipped tests, and release reports.

Every workflow here needs a project, and most need a run. Resolve the project first, and find the
run when the user gave no run URL, as in [failure-triage.md](failure-triage.md) step 1. Reuse both.

## Flaky tests across runs

1. Call `cypress_get_runs` for the resolved project (and branch, if any) with a limit matching the
   user's window (for example the last 5 runs). Do not fetch more runs than asked.
2. Call `cypress_get_flaky_tests` for each run. If it returns a premium-feature error, the
   organization's plan does not include flaky detection; say so. As a fallback, call
   `cypress_get_tests` with `status: ["passed"]`, `limit: 25`, and
   `fields: ["attempts.attempt_status"]`, and count tests with at least one failed attempt; label
   the result as an approximation. This takes about one call per 25 passed tests in each run (use
   the passed counts from `cypress_get_runs`), against a default limit of 100 calls per hour. Tell
   the user the estimate first, and ask before going ahead if it would use more than about a third
   of that.
3. Aggregate by spec and test title: how many runs each test flaked in, and the errors on failed
   attempts.
4. Look for shared error patterns (same selector, same request, same timeout) across tests.
5. For the flakiest test, get the failed attempt's screenshot with `cypress_get_test_screenshots`,
   requesting that attempt explicitly. A passing attempt usually has no screenshot unless the spec
   calls `cy.screenshot()`; if none comes back, compare the failed screenshot against the error and
   the Test Replay link instead of retrying.
6. Read the local spec and explain the likely source of nondeterminism (uncontrolled network,
   animation, test ordering, shared state, time-dependent data), with a concrete fix.

## Slowest specs

1. Find the run as described at the top of this file. Call `cypress_get_specs` for the run with
   `fields: ["duration"]` and page through all results. Sort by duration.
2. For the slowest spec, call `cypress_get_tests` scoped to it to break its duration down by test.
3. Recommend whether to split the spec, and along which tests, or whether one slow test (long
   waits, heavy setup, repeated logins) is the real cost.

## Parallelization sizing

Do not use the run's own duration: for a parallel run it is wall-clock time, not total work.

1. Find the latest **passing** run on the default branch (see SKILL.md) for the resolved project
   with `cypress_get_runs`.
2. Page through every spec with `cypress_get_specs`, requesting `fields: ["duration"]` (spec name,
   status, and `group_name` come back as core fields). If specs belong to more than one `group` (for
   example one per browser), say so and do the rest of this workflow per group, since each group
   gets its own machines. Sum the spec durations in each group to get its serial total.
3. Note the slowest single spec in each group. No machine count can finish faster than that spec.
4. Estimate wall-clock run time for candidate machine counts as roughly
   `max(serialTotal / machines, slowestSpec) + setupTime`, where `setupTime` (install, cache
   restore, app boot) runs on every machine at once and so is added once, not per machine.
5. Weigh cost separately: total machine minutes are roughly `machines × setupTime + serialTotal`.
   Stop adding machines when the wall-clock time saved no longer justifies the extra setup minutes,
   or when `serialTotal / machines` is already below `slowestSpec`.
6. Recommend a machine count, show the arithmetic, and, if asked, update the CI configuration in
   the workspace. See https://docs.cypress.io/cloud/features/smart-orchestration/parallelization.

## Skipped and pending audit

Cypress reports these two statuses differently, so handle them separately:

- **Pending** tests were skipped in code: `it.skip`, `describe.skip`, `this.skip()`, or an `it()`
  with no body.
- **Skipped** tests did not run because a failure stopped them, usually a failed `before` or
  `beforeEach` hook in the same block.

1. Find the run as described at the top of this file. Call `cypress_get_tests` for the run filtered
   to skipped and pending statuses.
2. For **skipped** tests, find the failure that caused them with `cypress_get_failed_tests` (a hook
   failure's title names the hook, for example `"before each" hook`). Report them as a consequence
   of that failure, not as skips in the code.
3. For **pending** tests, group by spec, find the local `.skip`, `this.skip()`, or empty test, and
   note why it is skipped if the code or a comment says so.
4. Flag pending tests that look skipped by accident (left from debugging) separately from
   intentional ones.

## Release report

For "the latest run on main" (resolve the actual default branch name; see SKILL.md) or a named
release branch:

1. `cypress_get_runs` for the resolved project and branch, most recent run.
2. Report commit author, run status, duration, and test counts.
3. `cypress_get_specs` for the specs that ran (page through all of them if a full list is asked
   for).
4. `cypress_get_tests` filtered to skipped and pending tests. Report them separately, as in the
   Skipped and pending audit above.
5. If the run failed, add a short failure summary using [failure-triage.md](failure-triage.md)
   steps 1–3. If it has flakes, list them with `cypress_get_flaky_tests` (handling a
   premium-feature error as in the Flaky tests workflow above).

Keep the report short: a status line, a table of counts, then lists only where there is something
to act on.
