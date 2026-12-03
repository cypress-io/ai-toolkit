# Accessibility and UI Coverage

These tools appear only when the organization subscribes to Cypress Accessibility or UI Coverage.
If they are missing, tell the user which product the question needs instead of approximating it.

Both reports are tied to a run. Find the run first (see [failure-triage.md](failure-triage.md),
step 1); use the latest run on the default branch (see SKILL.md) when the user does not name one.

## Accessibility triage

1. Call `cypress_get_accessibility_report` for the run. It returns violation counts by severity,
   failing rules with element counts, and the top views by failure count.
2. Focus on what the user asked for, defaulting to critical and serious violations. Group by rule.
3. Call `cypress_get_accessibility_views` to identify the most-affected views. Page only as far as
   needed.
4. For each rule worth fixing, call `cypress_get_accessibility_rule_failures` to get the failing
   elements (CSS selector, view, message). Scope it to a view when the user is focused on one page.
5. Map selectors to components in the workspace, explain the violation in plain terms, and propose
   or apply the fix in the application code. Prefer fixing a shared component once over patching
   every view.

Guide: https://docs.cypress.io/accessibility/work-with-ai-agents

## UI Coverage gaps

1. Call `cypress_get_ui_coverage_report` for the run: overall score, tested and untested element and
   link counts, riskiest views.
2. Call `cypress_get_ui_coverage_views` to rank views by untested elements and links.
3. For the riskiest view (or the one the user named), call `cypress_get_ui_coverage_elements`
   filtered to untested elements, scoped to that view.
4. Turn the untested elements into concrete test cases: which user flow reaches them and what to
   assert. If the user asks for the tests, write them in the workspace, following the
   `cypress-author` skill when it is available and reusing existing specs for that view.

Guide: https://docs.cypress.io/ui-coverage/work-with-ai-agents
