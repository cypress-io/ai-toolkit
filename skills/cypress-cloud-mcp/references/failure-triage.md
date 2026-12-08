# Failure triage

Use this workflow to summarize failures in a run or to diagnose and fix them.

## 1. Find the run

- **Run URL given:** pass it to `cypress_get_runs` (or directly to the run-scoped tool that accepts
  it). Skip project discovery.
- **Resolve the project first** when there is no run URL. Use the `projectId` in the local Cypress
  config if present; otherwise call `cypress_get_projects` once, pick the project that matches the
  workspace, and reuse it.
- **"This branch" / "latest run":** resolve the branch locally as described in SKILL.md (handle an
  empty result on a detached HEAD), then call `cypress_get_runs` for that project and branch. Take
  the most recent run unless the user asked for a specific one. A failed CI job may still have
  recorded a run; check Cloud before assuming none exists.

Report the run number, status, branch, commit author, and test counts before going deeper so the
user can confirm it is the right run.

## 2. Collect failures

1. Call `cypress_get_failed_tests` for the run. It returns each failed attempt's error message,
   stack trace, and Test Replay link. For a summary or for grouping, request only
   `fields: ["spec_filepath", "test_replay_url", "attempts.error_message"]`, and fetch
   `attempts.stack_trace` later only for the tests you diagnose.
2. If many tests fail, group them by error message and spec before drilling in. A shared error
   (same selector, same network failure, same `baseUrl` problem) usually means one root cause.
3. For a summary-only request, stop here: list failures grouped by cause, with spec, test title,
   error, and Test Replay link.

## 3. Add visual evidence when useful

`cypress_get_failed_tests` returns no artifacts. Call `cypress_get_test_screenshots` for the tests
whose error is ambiguous without seeing the page (element not visible, wrong text, unexpected
state). It returns the last attempt by default; request an earlier attempt explicitly when a
flaky test's failure was on an earlier attempt. A passing attempt usually has no screenshot unless
the spec calls `cy.screenshot()`. Look at the screenshot rather than describing it from the error
alone.

## 4. Connect to local code

For each distinct cause:

1. Map the stack trace's spec path and line to the local spec file and read the failing test.
2. Read the custom commands, page objects, fixtures, or app code the failing line depends on.
3. Check whether local changes on the branch (`git log`, `git diff` against the base branch) touched
   the selector, route, component, or fixture involved. To check whether the failure is new on this branch,
   call `cypress_get_test` with `include_previous_runs`: it returns the test's recent history on the
   branch and the default branch, and the last change to its code.
4. Decide whether the failure is a test problem (selector, timing, stale fixture, ordering) or an
   application regression. Say which, and why.

## 5. Propose or apply the fix

- When the user asked for a fix, make it in the workspace. If the `cypress-author` skill is
  available, follow it for test changes.
- If the cause is an app regression, point to the change that introduced it rather than weakening
  the test.
- Do not paper over failures with longer timeouts, `{ force: true }`, or retries unless the data
  shows a genuine timing issue and you explain why.
- If the evidence is insufficient, say what is missing and offer the Test Replay route described in
  SKILL.md.

## Output

- One section per root cause: affected tests, error, evidence (stack frame, screenshot finding),
  diagnosis, and fix (or proposed fix).
- Include the run URL and the Test Replay link for each affected test.
