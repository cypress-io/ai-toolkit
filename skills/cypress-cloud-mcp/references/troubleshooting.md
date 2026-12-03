# Troubleshooting

Diagnose the problem from what the tools return, explain it to the user, and tell them the step
they need to take. You cannot fix organization settings or sign in on the user's behalf.

Full setup instructions for every client: https://docs.cypress.io/cloud/integrations/cloud-mcp

## No Cypress Cloud tools are available

The `cypress-cloud` MCP server is not installed or not connected in this client.

- The server URL is `https://mcp.cypress.io/mcp` (streamable HTTP).
- The Cypress plugin for Claude Code and Cursor, and the VS Code extension
  `Cypress-io.vscode-cypress-cloud-mcp`, configure it automatically.
- From inside a session, a missing server and a disconnected one look the same. Check first: in
  Claude Code run `claude mcp list` and look for a Cypress Cloud entry (any name pointing at
  `https://mcp.cypress.io/mcp`); in other clients, ask the user whether the Cypress plugin,
  connector, or extension is installed.
- If a Cypress Cloud server is already configured (from the plugin, connector, extension, or a
  manual entry) but disconnected, have the user reconnect and sign in to it (in Claude Code, run
  `/mcp`). Do not add another server.
- Only when no Cypress Cloud server is configured at all, Claude Code users can add one manually:

  ```bash
  claude mcp add cypress-cloud https://mcp.cypress.io/mcp --transport http --scope user
  ```

  Then run `/mcp` and sign in.
- For other clients, point the user to the setup docs above.
- If the user has more than one Cypress listing installed (for example both the Claude connector and
  the plugin), recommend keeping only one so a single Cypress Cloud server appears.

If the `cypress-cloud-cli` skill and `cy-cloud` CLI are available, they can answer most run and
failure questions in the meantime.

## Authentication errors

- **OAuth (recommended):** the client opens a browser to sign in to Cypress Cloud; sessions last 30
  days. If no browser opens, remove and re-add the server. The browser must be able to reach
  `https://cloud.cypress.io`. Sessions can be reviewed and revoked on the Cypress Cloud Manage
  Profile page.
- **Personal access token:** sent as `Authorization: Bearer <token>`, conventionally from the
  `CYPRESS_MCP_TOKEN` environment variable. An error usually means the token expired; the user can
  check and regenerate it on the Manage Profile page.
- **Switching from a token to OAuth:** remove the `Authorization` header or token variable from the
  config and reconnect.

Never ask the user to paste a token into the conversation, and never print or echo one.

## "Not enabled" errors

An organization admin must enable Cypress MCP on the organization's Integrations page in Cypress
Cloud. No client setting fixes this. Disabling it there revokes access for every user.

## The run cannot be found

- Confirm the organization the run belongs to has the integration enabled, and that the user's
  account can see that project. Results are scoped to the signed-in user's permissions.
- Compare the branch name recorded in CI with the one you queried; CI may report a different name
  (for example a detached HEAD or a `refs/` prefix).
- A red CI job does not mean no run was recorded. Query by branch, run number, or run URL, and by
  commit only if the `cypress_get_runs` schema supports it.
- If a CI or GitHub tool can read the job log, the Cypress run URL is printed near the end of the
  Cypress output; read the tail of the log and pass that URL.
- Older runs may be outside the plan's data retention.

## Network and rate limits

- Corporate networks may need `https://mcp.cypress.io` allowlisted.
- The limit is 100 tool requests per hour. When it is reached, stop calling tools and tell
  the user; increases go through Cypress support.

## Feedback

If the user wants to report a problem or request a tool, use `submit_mcp_feedback` with their
wording, or point them to https://on.cypress.io/mcp-feedback. Do not send feedback unprompted.
