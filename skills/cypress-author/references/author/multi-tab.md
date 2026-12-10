# Multi-tab, Popup, and Multi-user Flows (`@cypress/puppeteer`)

Cypress runs each test in a single tab. `@cypress/puppeteer` adds `cy.puppeteer()`, which runs a named Puppeteer handler (registered in the Cypress config) against the browser Cypress launched and yields the handler's return value. Use it only when a test truly needs to work outside the Cypress tab.

Authoritative sources: the [Multi-tab testing guide](https://docs.cypress.io/app/guides/multi-tab-testing) and the [plugin README](https://github.com/cypress-io/cypress/tree/develop/npm/puppeteer).

## 1. Decide whether a second tab is needed

Prefer single-tab techniques when the test only checks that the app *opens* the right page and nothing passes between tabs. They run in every browser, retry, and log every step.

- **Link opens a new tab** — assert the link instead of following it:
  `cy.contains('a', 'View receipt').should('have.attr', 'target', '_blank').and('have.attr', 'href', '/receipt.html')`
- **Need the destination page too** — open it in the Cypress tab:
  `cy.contains('a', 'View receipt').invoke('removeAttr', 'target').click()`
  (wrap later commands in `cy.origin()` if the destination is another origin)
- **App calls `window.open`** — stub it before the page loads and assert the call:
  `cy.visit('/connect', { onBeforeLoad (win) { cy.stub(win, 'open').as('open') } })` → `cy.get('@open').should('have.been.calledWith', '/authorize')`

Use `cy.puppeteer()` when the test depends on what happens *inside* the other tab or on the tabs interacting:

- Reading or acting on content in a tab the app opened (receipt, invoice, export preview)
- A popup flow that reports back to the app (sign-in, payment, account linking via `window.opener`)
- Cross-tab updates (`storage` events, signing out in one tab signs out the others)
- Two users at once (chat, comments, shared documents) via a separate browser context
- The user explicitly asks for it, or the spec already uses `cy.puppeteer()`

**Do NOT use `cy.puppeteer()`:**

- For anything Cypress commands can do in the Cypress tab — including clicking, typing, or asserting on the main app page. Handlers don't retry and log as a single Command Log entry.
- In component tests.
- As a substitute for `cy.origin()` when a same-tab navigation crosses origins.
- As a general-purpose Puppeteer escape hatch (e.g. driving a whole flow in Puppeteer and asserting at the end).
- When the project must run the spec in Firefox or WebKit.

If you choose a single-tab technique for a request that mentioned tabs or popups, say so briefly and why.

## 2. Check the project before writing

- **Installed?** Look for `@cypress/puppeteer` in `package.json`. If missing, do not install it; tell the user to install it as a dev dependency with the project's package manager (detect it from the lockfile: `npm install --save-dev @cypress/puppeteer`, `yarn add --dev @cypress/puppeteer`, `pnpm add --save-dev @cypress/puppeteer`), add `import '@cypress/puppeteer/support'` to the E2E support file, and (TypeScript) add `"@cypress/puppeteer/support"` to `compilerOptions.types`. You may add the support import and handlers yourself once the user agrees.
- **Versions.** Handlers receive a raw Puppeteer `Browser`, so the plugin's bundled `puppeteer-core` major decides which Puppeteer APIs are valid:

  | Plugin | Cypress | Node (config process) | `puppeteer-core` |
  | --- | --- | --- | --- |
  | 2.x | ≥ 15.0.0 | ≥ 22.12.0 | 25 |
  | 1.x | ≥ 14.0.0 | ≥ 18 | 24 |
  | 0.x | ≥ 13.6.0 | — | 21 |

  Common traps: v25 removed `browser.isConnected()` (use `browser.connected`) and the `clickCount` option (use `count`); v22 removed `page.waitForTimeout()`, `page.$x()`, and `page.waitForXPath()` (use `::-p-xpath(...)` selectors) and renamed `createIncognitoBrowserContext()` to `createBrowserContext()` (so none of these v22 removals exist in the 1.x plugin's v24 either).
- **Existing handlers.** Find the existing `setup({ on, onMessage })` call in `setupNodeEvents` and reuse its handlers where possible. Add new handlers to that same `onMessage` object — a second `setup()` call replaces the handlers from the first.
- **Browser.** Check which browser the project runs (`--browser` in scripts/CI, `defaultBrowser` in config). See section 5.

## 3. Write message handlers (Cypress config, Node.js)

- Signature is `(browser, ...args)`. Handlers run in Node.js: no `cy` commands, no DOM APIs outside `page.evaluate()`/`$eval()`.
- Each `cy.puppeteer()` call gets a fresh connection. Look up pages inside every handler; never cache a `Browser`, `Page`, or element handle across calls.
- Find a tab with `browser.pages()` and a distinctive URL fragment. That list includes the Cypress tab (its URL contains `/__/`); never match or close it.
- Wait for tabs and content **inside** the handler with `retry()` from `@cypress/puppeteer` (default `timeout: 4000`, `delayBetweenTries: 200`) or `page.waitForSelector()`. Never use fixed sleeps.
- Call `page.bringToFront()` before interacting with a tab you found.
- Return small serializable values (strings, numbers, booleans, plain objects/arrays) — never a `Page` or element handle. Returning `undefined` yields `null`.
- Close tabs and browser contexts the handler opened or found once done, so they don't leak into the next test.
- Name handlers for the behavior (`readNewTab`, `allowAccessInPopup`, `clickInNewTab`) and parameterize with arguments rather than hardcoding URLs, selectors, or hosts.
- Every call is bounded by `taskTimeout` (60s default); there is no per-call timeout. For slow handlers, raise `taskTimeout` on the test (`it('...', { taskTimeout: 120000 }, ...)`) rather than globally.
- Match the config file's language and module style; import Puppeteer types from `puppeteer-core` in TypeScript.

## 4. Write the spec

- Trigger the behavior with Cypress commands, call `cy.puppeteer('handlerName', ...args)`, then assert:
  - on the yielded value with `.should(...)`, or
  - on the Cypress tab with normal retrying commands (e.g. after a popup reports back).
- `cy.puppeteer()` runs the handler once. A failing chained `.should()` does **not** re-run it, so all waiting belongs in the handler.
- Pass values read from the page through `.then()`: `cy.url().then((url) => cy.puppeteer('clickInNewTab', url, '#sign-out'))`.
- For a second user, use `browser.createBrowserContext()` (`createIncognitoBrowserContext()` on the 0.x plugin) in the handler; `browser.newPage()` shares the Cypress tab's cookies and storage.
- If multiple tests open tabs, suggest a `closeExtraTabs` handler called from `afterEach` in the support file, guarded with `Cypress.isBrowser({ family: 'chromium' })` so other browsers still run the suite.

## 5. Browser constraints

| Browser | Tabs the app opens | `newPage()` / `createBrowserContext()` / screenshot other tabs / popup `window.opener` | Headed |
| --- | --- | --- | --- |
| Chrome for Testing, Chromium, Edge | Yes | Yes | Yes |
| Google Chrome ≤ 136 | Yes | Yes | Yes |
| Google Chrome ≥ 137 | Yes | Yes (headless) | **No** — launch fails whenever `setup()` is registered, even for specs that never call `cy.puppeteer()` |
| Electron (Cypress default) | Yes | **No** | Yes |
| Firefox, WebKit | No | No | No |

- If a test needs any capability Electron lacks, tell the user to run it with `--browser chrome` (or Chromium/Edge), and consider restricting the test with an allow-list: `it('reads the receipt', { browser: ['chrome', 'chromium', 'edge'] }, () => { … })`. Don't use `'!electron'` — it still runs the test in Firefox and WebKit. If the project runs Chrome for Testing, add its name as `cypress info` reports it. For tests that only need the plugin at all, `{ browser: { family: 'chromium' } }` skips Firefox and WebKit (Electron is in the Chromium family).
- If the user runs headed Google Chrome 137+, recommend Chrome for Testing or Chromium for headed runs; headless Chrome works in any version.
