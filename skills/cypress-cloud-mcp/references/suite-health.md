# Suite health

Workflows for flaky tests, slow specs, parallelization, skipped tests, and release reports.

## Flaky tests across runs

1. Call `cypress_get_runs` for the branch or project with a limit matching the user's window (for
   example the last 5 runs). Do not fetch more runs than asked.
2. Call `cypress_get_flaky_tests` for each run. If the tool is not available, the organization's
   plan does not include flaky detection; say so. As a fallback, look for tests with more than one
   attempt in `cypress_get_tests`, and label the result as an approximation.
3. Aggregate by spec and test title: how many runs each test flaked in, and the errors on failed
   attempts.
4. Look for shared error patterns (same selector, same request, same timeout) across tests.
5. For the flakiest test, compare screenshots of the failed attempt and the passing attempt with
   `cypress_get_test_screenshots`, requesting each attempt explicitly.
6. Read the local spec and explain the likely source of nondeterminism (uncontrolled network,
   animation, test ordering, shared state, time-dependent data), with a concrete fix.

## Slowest specs

1. Call `cypress_get_specs` for the run and page through all results. Sort by duration.
2. For the slowest spec, call `cypress_get_tests` scoped to it to break its duration down by test.
3. Recommend whether to split the spec, and along which tests, or whether one slow test (long
   waits, heavy setup, repeated logins) is the real cost.

## Parallelization sizing

Do not use the run's own duration: for a parallel run it is wall-clock time, not total work.

1. Find the latest **passing** run on the main branch with `cypress_get_runs`.
2. Page through every spec with `cypress_get_specs` and sum the spec durations to get the serial
   total.
3. Note the slowest single spec. No machine count can finish faster than that spec.
4. Estimate run time for candidate machine counts as roughly `max(serialTotal / machines,
   slowestSpec)` plus per-machine setup cost (install, cache restore, app boot). Stop adding
   machines when the time saved is smaller than the setup cost added.
5. Recommend a machine count, show the arithmetic, and, if asked, update the CI configuration in
   the workspace. See https://docs.cypress.io/cloud/features/smart-orchestration/parallelization.

## Skipped and pending audit

1. Call `cypress_get_tests` for the run filtered to skipped and pending statuses.
2. Group by spec. For each, find the local `it.skip`, `describe.skip`, `this.skip()`, or pending
   test and note why it is skipped if the code or a comment says so.
3. Flag tests that look skipped by accident (left from debugging) separately from intentional ones.

## Release report

For "the latest run on main" or a named release branch:

1. `cypress_get_runs` for the branch, most recent run.
2. Report commit author, run status, duration, and test counts.
3. `cypress_get_specs` for the specs that ran (page through all of them if a full list is asked
   for).
4. `cypress_get_tests` filtered to skipped tests.
5. If the run failed or has flakes, add a short failure summary using
   [failure-triage.md](failure-triage.md) steps 1–3.

Keep the report short: a status line, a table of counts, then lists only where there is something
to act on.
