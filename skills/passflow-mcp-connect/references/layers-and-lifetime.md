# Layers and lifetime

What the person chooses on the connect screen, and what each choice allows.

## Layers

Each layer is one OAuth scope. Every layer but `mcp`, which is always granted, is one switch on the connect screen. The table of layers, switches and tools is in `tools.md` (Layers). The client sees only the tools of the layers the connection holds; a call to any other tool answers `error.mcp.layer.missing`.

- The read switches start on and the write switches start off, whatever the client asked for.
- **A write layer does not include its read layer.** Change users without View users cannot find a user first. Keep the read layer on with its write layer.
- With every switch off, the agent still has the `mcp` layer: the projects, the server's status, statistics and users' activity logs (`projects_list`, `project_status`, `stats_read`, `user_activity_read`).
- Change settings shows a red line: "This allows everything the settings page allows." That covers apps, webhooks, SSO connections, email templates and every server setting.
- View settings lets the agent read the secrets of apps. Passflow asks before each one.

## Which layers a task needs

| Task | Layers |
|---|---|
| Check health: version, settings errors, storage | `mcp` |
| Review the settings, apps, webhooks or SSO connections | `mcp`, `settings:read` |
| Usage statistics, monthly receipts | `mcp` |
| Read a user's activity log, by user id | `mcp` |
| Read a user's activity log, finding the user by email | `mcp`, `users:read` |
| Block, unblock, create, change or delete a user | `users:read`, `users:write` |
| Tenants, roles, groups, invites | `users:read`, `users:write` |
| Recover a user's second factor | `users:read`, `users:write`, and a connection approved after a passkey sign-in |
| Create an app, rotate an app secret | `settings:read`, `settings:write` |
| Change a setting, an email template, a webhook or an SSO connection | `settings:read`, `settings:write` |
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

Here a reconnect means a new approval, which makes a new connection. The entry Reconnect in Claude Code's `/mcp` is something else: it keeps the connection and its approval. A new approval does not change the old connection, which stays until it ends or is disconnected. So after a reconnect there are two rows in Connected agents: disconnect the older one.

Reconnect when:

- the layers must change (on or off);
- the connection ended (its lifetime, or 30 days without use);
- the client must register again (after a signing-key change on the server, or 90 days after it registered).

## What Passflow asks

With a Change switch on, the agent makes the changes of that switch without asking. Passflow asks the person only before the actions marked C or C\* in `tools.md`, and once before a plan, for its whole list. If the agent's program cannot show Passflow's questions, Passflow does not ask the person. The agent must then show the exact call in the chat and wait for a yes in the person's next message: the original request does not count. Only its instructions say so.

A connection used once by a client that can ask questions confirms only by question from then on: `tools.md` (Confirmation) says why. To use a client that cannot ask, the person can connect again from that client: a new connection starts unmarked.

## Disconnect

In the admin panel: Connected agents (`/adminpanel/connected-agents`, under Support & account). The table shows Client, Permissions, Approved by, Connected, Last used and Expires. Disconnect on a row ends that connection at once: its next request fails.

Removing the server from the client (`claude mcp remove passflow`) does not end the connection on the server. Disconnect it in the panel too.

Passflow Cloud panels do not show Connected agents. There, let the lifetime run out, or ask Passflow support to end the connection.
