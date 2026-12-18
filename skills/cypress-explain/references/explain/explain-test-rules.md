# Explain Test Rules

You MUST read and follow [../documentation/documentation-rules.md](../documentation/documentation-rules.md) when citing or looking up Cypress API and concepts.

Keep explanations scannable: use bullets and short paragraphs unless the user asks for deeper detail.

When the user asks why a test is flaky or why it failed, emphasize dependencies, assumptions, and risks over structure.

1. Start With the Test's Intent

    Explain what the test is verifying and why it exists. Focus on the user behavior or system behavior, not the implementation. Allow the user to ask for a more comprehensive explanation of a specific area.

    Key questions to answer:

    - What feature is being tested?
    - What outcome should happen?

2. Outline the Test Structure

    Briefly describe the phases and layout of the test.

3. Explain Important Cypress Behavior

    Highlight how Cypress mechanics affect the test. Attempt to identify how these behaviors may contribute to test performance or stability/instability.

    When a test calls `cy.puppeteer()` (the `@cypress/puppeteer` plugin), explain that the named handler is registered in the Cypress config and runs in Node.js against the Cypress-launched browser via `cy.task()`. It runs once without retrying, and appears as a single Command Log entry. Read the handler to explain what happens in the other tab.

4. Identify Critical Dependencies or Assumptions

    Call out things the test relies on that may not be obvious. Identify what could break the test or cause it to behave unpredictably or be flaky.

5. Point Out Risks or Potential Problems

    Always mention weak points or maintainability issues.

    Common Cypress test risks:
    - brittle selectors
    - mixing async and sync code
    - timing assumptions
    - unnecessary `cy.wait()`
    - UI coupling
    - missing assertions
    - overly long tests
    - `cy.puppeteer()` misuse (see [the multi-tab guide](https://docs.cypress.io/app/guides/multi-tab-testing)):
      - waiting outside the handler, or expecting a chained `.should()` to re-run it
      - `Page` or element handles cached between `cy.puppeteer()` calls
      - URL matching in `browser.pages()` that could also match the Cypress tab (its URL contains `/__/`)
      - tabs or browser contexts left open after the test
      - `browser.newPage()`, `createBrowserContext()`, other-tab screenshots, or popup `window.opener` used in a spec that may run in Electron, where they fail
      - a second tab used where asserting the link's `target`/`href`, removing `target`, or stubbing `window.open` would cover the behavior

6. Best Practices

    In one short pass, note where the test diverges from what sections 1-5 already imply and from authoritative Cypress docs.

7. Corrections

    - Attempt to associate the title for the test and parent blocks to the identified test behavior. If misleading or incorrect titles are found then mention them in the output and suggest corrections.
    - Do not assume comments are always correct. If misleading or incorrect comments are found then mention them in the output and suggest corrections.
