---
name: passflow-mcp-health
description: Checks a Passflow project's health through the Passflow admin MCP, read-only. Use when asked whether a Passflow server is up, which version it runs, why the admin panel shows settings errors, whether a storage is down, or to review the settings, apps, webhooks and SSO connections for mistakes before or after a change. Calls project_status, settings_read, apps_read, webhooks_read and connections_read, and never changes anything or reads a secret. Needs the Passflow MCP tools (projects_list); without them, follow passflow-mcp-connect first. Not for making a fix (use passflow-mcp-manage) or for user activity and statistics (use passflow-mcp-activity).
compatibility: Passflow server v0.141.1 or newer with the admin panel on and an SQL or DynamoDB storage; any MCP client with Streamable HTTP and OAuth, such as Claude Code or Codex.
license: MIT
---

# Check a Passflow project's health

## What this does

Reads a Passflow project's status through its admin MCP: the server version, the settings errors and the storage health. When the person asks for it, it also reviews the settings, apps, webhooks and SSO connections. You report what is wrong, worst first, with where it is and how to fix it.

This skill is read-only. You call no write tool, you never pass `confirm`, and you never call `apps_read secret`. A fix goes to `passflow-mcp-manage` or the admin panel.

Tool names are written bare here (`project_status`). A client shows them with a prefix: in Claude Code, `mcp__passflow__project_status`, where `passflow` is the server name `passflow-mcp-connect` gives the client. `references/tools.md` lists every tool.

## Preconditions

1. **The Passflow MCP tools are listed.** `projects_list` is among your tools. If it is not, follow `passflow-mcp-connect` first.
2. **The layers.** `project_status` needs only `mcp`, which every connection has. A review of settings, apps, webhooks or SSO connections needs `settings:read` (View settings on the connect screen). Ask for it only when the person asked for that review. Never ask for a write layer.
3. **The project.** Call `projects_list`. With several projects, ask the person which one, and pass `project` on every call. A self-hosted server has one project, `default`.

## Steps

1. **Read the status.** Call `project_status`. Report:
   - `version.version`, the release the server runs (`v0.141.1`).
   - `settings_errors.errors`, each line as it is, and `settings_errors.field_errors`, each as `field`: `message`.
   - `storage.storage`: `ok` or `error`.

   A part that failed holds the admin API's error, or `{status: <code>}`, in its own field. The call fails only when all three parts fail.

2. **Settings errors.** If `settings_errors.errors` is not empty, explain each line with `references/settings-errors.md`. Tell the person plainly:
   - Every write through the MCP is refused while they are there, after its confirmation.
   - Most reads are closed too. Only `projects_list`, `project_status`, `settings_read` `get`, `schema` and `oidc`, and, on a server that has it, `apps_read token_claim_catalogue` still answer.
   - The fix is made in the admin panel: the page the field belongs to (`references/settings-errors.md` maps each one), or Server settings.

3. **Storage down.** If `storage.storage` is `error`, a storage did not start. Report `storage.error_id` (`error.storage.connection.error`). The storage's own error, which can name hosts and accounts, is only in the server log: ask the person to read it there. This field does not cover the storage that holds the MCP connections. If that one were down, no tool would answer at all.

4. **Review, only when asked.** This needs View settings, and the settings must have no errors (step 2). Read:
   - `settings_read get`. Secrets come back masked. Never copy a masked value into the chat.
   - `apps_read list`, then `apps_read get` for each app the person cares about.
   - `webhooks_read list`, and `webhooks_read deliveries` for an endpoint that looks wrong.
   - `connections_read list`, then `connections_read get` for each SSO connection the person cares about. A connection names no app: it serves every app with `supports_sso` on.

   Check each one against `references/review-checklist.md`.

5. **Report.** One short list, worst first. Each item says what is wrong, where (tool, action, object id, field), and the fix: which page of the admin panel, or `passflow-mcp-manage` with the action that makes it. Say what you did not check, such as a review the person did not ask for.

## Guardrails

- Read-only. Call no `*_write` tool, `user_2fa_recovery` or `services_test`. If the person asks for a fix, say what the fix is and hand over to `passflow-mcp-manage`.
- Never pass `confirm`. No action this skill calls takes it.
- Never call `apps_read secret`. It is a credential read and needs a confirmation. No health check needs the secret's value.
- Never print a secret, a masked value, an encryption key, or an SMTP or provider password, masked or not. Name the field instead (`external_services.email_service.mailgun`).
- Do not retry `settings_read email_templates` or any other read that answers `error.native.login.config.errors`. It is closed while the settings have errors.
- Report what the tools answered. Do not guess at a cause the answer does not show; say the server log has it.

## Verification

- Each finding names its source: tool, action and field.
- After the person says they fixed something, call `project_status` again. `settings_errors.errors` is empty and `storage.storage` is `ok`.

## Troubleshooting

- **Every write is refused, and most reads answer `error.native.login.config.errors`.** The settings have errors. See step 2.
- **`project_status` fails in all three parts.** The admin API did not answer inside the server. The server log has the cause.
- **`/mcp` answers 500 before any tool runs.** The storage that holds the MCP connections is down. The person checks the server log and the database.
- **`settings_errors.errors` shows "the settings could not be read; see the server log".** The settings could not be read, or the server hit another start-up error whose text stays in the log. The person reads the server log.
- **`error.mcp.layer.missing` on `settings_read`, `apps_read`, `webhooks_read` or `connections_read`.** View settings is off. Reconnect with it on (`passflow-mcp-connect`, step 7).
- **`error.mcp.project.required`.** The connection holds several projects. Pass `project`.
- **`error.mcp.project.no.access`.** The person no longer administers this project, or it no longer exists.
