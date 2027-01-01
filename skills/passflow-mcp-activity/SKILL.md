---
name: passflow-mcp-activity
description: Reads a Passflow user's activity log and the project's usage statistics through the Passflow admin MCP, read-only, to debug a sign-in problem, monitor sign-ins and failures, or audit who changed an account. Use when asked why a user cannot sign in, what happened to an account, whether an admin, a management key or an MCP client blocked or changed it, how many users signed in this week, why a company's SSO login fails, or for the monthly active-user receipts. Calls user_activity_read and stats_read, plus users_read to find the user. Needs the Passflow MCP tools (projects_list); without them, follow passflow-mcp-connect first. Not for changing anything (use passflow-mcp-manage) or for settings errors and server status (use passflow-mcp-health).
compatibility: Passflow server v0.141.1 or newer with the admin panel on and an SQL or DynamoDB storage; any MCP client with Streamable HTTP and OAuth, such as Claude Code or Codex.
license: MIT
---

# Read a Passflow user's activity and the project's statistics

## What this does

Finds a user, reads their activity log page by page, and explains the events in order: what happened, through which surface, and who did it. It also reads the project's statistics dashboard and the monthly active-user receipts. You use it to debug a sign-in problem, to monitor sign-ins and failures, and to audit changes to an account.

This skill is read-only. You call no write tool and never pass `confirm`. A fix goes to `passflow-mcp-manage`.

Tool names are written bare here (`user_activity_read`). A client shows them with a prefix: in Claude Code, `mcp__passflow__user_activity_read`, where `passflow` is the server name `passflow-mcp-connect` gives the client. `references/tools.md` lists every tool.

## Preconditions

1. **The Passflow MCP tools are listed.** `projects_list` is among your tools. If it is not, follow `passflow-mcp-connect` first.
2. **The layers.** `user_activity_read` and `stats_read` need only `mcp`, which every connection has. Finding a user by email or name needs `users_read`, which needs View users (`users:read`). With the user's id, it is not needed. Never ask for a write layer.
3. **The project.** Call `projects_list`. With several projects, ask the person which one, and pass `project` on every call.
4. **The question.** The person names the user (email, phone or id) and the time they care about. If they did not say when, ask, or read the last few pages and say how far back you read.

## Steps

1. **Find the user.** Call `users_read list` with `query.email`, or `users_read search` with a body such as `{"email": "..."}` (it also takes `user_id`, `phone` and `name`). Several matches: ask which one. Use the `id` from the answer; never guess one. Call `users_read get` only when the profile helps: `blocked` and `blocked_details`, `email_verified`, `password_reset_required`, `password_change_forced`, `connection_id`.

2. **Read the log.** Call `user_activity_read list` with `user_id` and `query.limit` up to 50 (default 20). The answer is `{logs, next_page_skip, limit, total, window_days}`. For the next page, pass `next_page_skip` as `query.skip`. Stop once you have read back past the time asked, or when `next_page_skip` is empty. `window_days` is how many days back the log reads; `0` means no bound. Sort the entries by `created_at` yourself before you explain them.

3. **Explain.** Use `references/events.md`. Go in time order. For each relevant event give its `event`, its `created_at`, its `source` (`user`, `admin`, `management_api`, `mcp` or `unknown`), and what the data says: `data.actor_id` on an account change, `data.reason` or `data.error` on a failure, `data.app_id` for the app. For a user who cannot sign in, look for:
   - `blocked` with no later `unblocked`, or `blocked` on the profile.
   - `login_failure` and its `data.reason`.
   - `sso_login_failure`, for a login through their company. Most of these are in no user's log: follow "A company login fails" in `references/events.md`.
   - `two_factor_required` with no sign-in after it.
   - `email_verification_required`, `registration_pending`.
   - `rate_limited`, `anti_bot_failed`, `sign_in_hook_denied`, `sign_in_hook_failed`, `token_function_failed`.
   - `password_reset_required` or `password_change_forced` on the profile.
   - Nothing at all in the time asked: the attempts never reached the server, or used another account.

4. **Audit.** Who changed the account: the account events (`created`, `delete`, `blocked`, `unblocked`, `email_change`, `profile_update`, `session_revoked`, `sessions_revoked`, `mfa_recovery`) with `source` and `data.actor_id`. Say that the MCP's own call records (`mcp_tool_call`, `mcp_connection`) are never in a user's log: they have no user, and go to the server's activity-log destinations and its log. A change made through the MCP shows in the user's log as its effect, with `source` `mcp`.

5. **Statistics.** Use `references/stats.md`.
   - `stats_read dashboard` with `query.period` (`hour`, `day`, `week` or `month`), and `query.from` and `query.to` (RFC 3339) for an exact window, and `query.app` for one app.
   - `stats_read sso` with the same `query.period`, `query.from` and `query.to`, and `query.connection_id` for one SSO connection (server v0.206.0 or newer).
   - `stats_read receipts` with `query.period` as a month, `YYYY-MM`.

   Report the numbers asked for, with the window the answer covers (`from` and `to` in the answer) and which series you read.

## Guardrails

- Read-only. Call no `*_write` tool, `plan_run`, `user_2fa_recovery` or `services_test`, and never pass `confirm`. If the person wants something changed, say what and hand over to `passflow-mcp-manage`.
- Quote what the person needs: event, time, source, reason. Never paste whole `data` objects into the chat. Never repeat IP addresses (`data.remote_addr`), user agents, device ids, or any email or phone number other than the user asked about, unless the person asks for that one value.
- Do not infer intent from a `source` of `mcp` or `admin`. Name the actor id and let the person decide who that is.
- An event name you do not find in `references/events.md`: report it as it is. Do not guess what it means.

## Verification

- Every claim cites the event (`event`, `created_at`) or the statistics field it comes from.
- When the log's window (`window_days`) or the logger's retention ends before the time asked, say so: older events are not there to read.

## Troubleshooting

- **503 `error.user.activity.log.storage.not.configured`.** The server has no `user_activity_log` logger. The person adds one in the admin panel (`/adminpanel/server-settings/activity-log`). The log starts from then; earlier events are lost.
- **503 `error.user.activity.log.query.failed`.** The log's query service failed or timed out. Try again later.
- **`stats_read` answers 503 (`api.internal_server_error`).** Statistics are off on this server: `stats.type` is `none`, or its storage is not set up.
- **`error.native.login.config.errors` on `user_activity_read`, `stats_read` or `users_read`.** The server's settings have errors, and these reads are closed until they are fixed. Use `passflow-mcp-health`.
- **An empty log for a user who did things.** `window_days` cuts it off, the logger's `retention_days` deleted the entries, or the events came before the logger was added.
- **`error.mcp.layer.missing` on `users_read`.** View users is off. Ask the person for the user's id, or reconnect with View users (`passflow-mcp-connect`, step 7).
- **`error.mcp.argument.invalid` naming `user_id`.** A user id takes letters and digits only. Find the id with `users_read` first.
