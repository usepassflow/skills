# Layers and lifetime

What the person chooses on the connect screen, and what each choice allows.

## Layers

Each layer is one OAuth scope. The client sees only the tools of the layers the connection holds; a call to any other tool answers `error.mcp.layer.missing`.

| Scope | Switch on the connect screen | Starts | Tools |
|---|---|---|---|
| `mcp` | none: always granted | on | `projects_list`, `project_status`, `stats_read`, `user_activity_read` |
| `users:read` | View users | on | `users_read`, `tenants_read`, `invites_read` |
| `users:write` | Change users | off | `users_write`, `user_2fa_recovery`, `tenants_write`, `invites_write` |
| `settings:read` | View settings | on | `apps_read`, `settings_read`, `webhooks_read`, `connections_read` |
| `settings:write` | Change settings | off | `apps_write`, `settings_write`, `webhooks_write`, `connections_write`, `services_test` |

- The read switches start on and the write switches start off, whatever the client asked for.
- **A write layer does not include its read layer.** Change users without View users cannot find a user first. Keep the read layer on with its write layer.
- With every switch off, the agent sees only the server's status and statistics ("Status only").
- Change settings shows a red line: "This allows everything the settings page allows." That covers apps and their secrets, webhooks, sign-in connections, email templates and every server setting.

## Which layers a task needs

| Task | Layers |
|---|---|
| Check health: version, settings errors, storage | `mcp` |
| Review the settings, apps, webhooks or sign-in connections | `mcp`, `settings:read` |
| Usage statistics, monthly receipts | `mcp` |
| Read a user's activity log, by user id | `mcp` |
| Read a user's activity log, finding the user by email | `mcp`, `users:read` |
| Block, unblock, create, change or delete a user | `users:read`, `users:write` |
| Tenants, roles, groups, invites | `users:read`, `users:write` |
| Recover a user's second factor | `users:read`, `users:write`, and a connection approved after a passkey sign-in |
| Create an app, rotate an app secret | `settings:read`, `settings:write` |
| Change a setting, an email template, a webhook or a sign-in connection | `settings:read`, `settings:write` |
| Send a test email or text | `settings:write` |

Never turn on both write layers when one does.

## Second factor recovery and the passkey

`user_2fa_recovery` needs a connection approved after an AAL2 sign-in: the admin passkey. The emergency login signs in with a password only, so a connection approved after it cannot recover a second factor. To get one that can, sign in to the admin panel with the passkey, then connect again.

## Lifetime

"Connection lasts" on the connect screen:

| Choice | Value |
|---|---|
| 1 hour | `1h` |
| 1 day | `1d` |
| 7 days | `7d`, the default |
| 30 days | `30d` |
| Until disconnected | `none` |

Any connection also ends after 30 days without use, whatever its lifetime. `projects_list` shows the end as `expires_at`; a connection that lasts until disconnected has none.

For a write layer, pick the shortest lifetime that covers the task: 1 hour or 1 day.

## Reconnect

A reconnect approves a new connection. It does not change the old one, which stays until it ends or is disconnected. So after a reconnect there are two rows in Connected agents: disconnect the older one.

Reconnect when:

- the layers must change (on or off);
- the connection ended (its lifetime, or 30 days without use);
- the client must register again (after a signing-key change on the server, or 90 days after it registered).

## Confirmation by question is one-way

When a client that can ask the person questions (MCP protocol `2026-07-28` or later with form elicitation) calls any tool on a connection, the connection is marked. From then on, a confirmed action on that connection is confirmed only by the client's question; `confirm: true` from another client answers `error.mcp.confirmation.question.required`. The mark is never cleared. To use a client that cannot ask, connect again from that client.

## Disconnect

In the admin panel: Connected agents (`/adminpanel/connected-agents`, under Support & account). The table shows Client, Permissions, Approved by, Connected, Last used and Expires. Disconnect on a row ends that connection at once: its next request fails.

Removing the server from the client (`claude mcp remove passflow`) does not end the connection on the server. Disconnect it in the panel too.

Passflow Cloud panels do not show Connected agents. There, let the lifetime run out, or ask Passflow support to end the connection.
