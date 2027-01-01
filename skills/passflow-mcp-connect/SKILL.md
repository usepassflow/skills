---
name: passflow-mcp-connect
description: Connects an MCP client such as Claude Code or Codex to a Passflow server's admin MCP, and reconnects, narrows or ends that connection. Use when asked to connect an agent to Passflow, add the Passflow MCP server, approve it on the connect screen, turn a permission layer on or off, fix a 401 or invalid_token from /mcp, or disconnect an agent. Also the first step whenever passflow-mcp-health, passflow-mcp-manage or passflow-mcp-activity finds no Passflow MCP tools. Not for adding Passflow sign-in to an app (use passflow-node-api, passflow-nextjs, passflow-react-vite or passflow-tanstack-start).
compatibility: Passflow server v0.141.1 or newer with the admin panel on and an SQL or DynamoDB storage; any MCP client with Streamable HTTP and OAuth, such as Claude Code or Codex.
license: MIT
---

# Connect an agent to the Passflow admin MCP

## What this does

Connects the MCP client you run in to a Passflow server's admin MCP. You add the server's `/mcp` address to the client, send the person to the connect screen in their browser, and check the result with `projects_list`. You explain the permission layers and the lifetime, so the person turns on the least the task needs. You also reconnect with other layers, and tell the person where to disconnect.

This skill changes nothing in the Passflow project. It edits the client's MCP config (`claude mcp add`) only after the person agreed. In Claude Code it also writes permission rules for the Passflow tools into the project's `.claude/settings.local.json`, and tells the person what it wrote.

Tool names are written bare here (`projects_list`). A client shows them with a prefix: in Claude Code, `mcp__passflow__projects_list`, where `passflow` is the server name this skill gives the client. `references/tools.md` lists every tool.

## One product, one project

A project is one product with one pool of users: the product's team, customers, guests and admins are all in it. Another project is only for a completely different business. Never propose a second one to separate kinds of users, customers, regions, environments, apps or security levels: use tenants, roles and apps.

A powerful key is no reason for a second project either. The product invites people with the token of the logged-in member who manages the tenant (`POST /user/invite`), not with a management key. This needs a person who logged in through Passflow.

An environment (dev, prod) is a copy of the project for testing or for live use. Find out which environments the product has and set up only those. If you do not know, ask.

The whole model, with apps and tenants, is the first section of `references/tools.md`.

## Preconditions

1. **The admin panel address.** Ask the person for the URL they sign in to the admin panel at, such as `https://admin.example.com/adminpanel`, or `http://localhost:8765/adminpanel` for a local server. Never derive it from the issuer, an app's `PASSFLOW_ISSUER`, or a sign-in page URL: on many installs the admin address is another host.
2. **The person can sign in to that admin panel**, with the admin passkey or the emergency login. You never ask for, type or handle those credentials.
3. **Server v0.141.1 or newer with the admin MCP on.** Step 2 checks it. The connect screen needs admin panel 0.40.0 or newer.

## Steps

1. **Find the address.** Take the admin panel URL, drop `/adminpanel` and everything after it, and add `/mcp`. Keep any path before `/adminpanel`: it is a stage or gateway prefix. `https://admin.example.com/adminpanel/users` gives `https://admin.example.com/mcp`; `https://x.example.com/prod/adminpanel` gives `https://x.example.com/prod/mcp`. On an AWS install the address is `https://admin.<domain>/mcp`. More cases are in `references/address-and-errors.md`.

2. **Check it, read-only.** These two requests change nothing:

   ```sh
   curl -si <address>
   curl -s <origin><prefix>/.well-known/oauth-protected-resource/mcp
   ```

   The first must answer 401 with a `WWW-Authenticate: Bearer resource_metadata="..."` header. The second must show `resource` equal to the address, character for character. A 404 means the MCP is off or the address is wrong: see `references/address-and-errors.md`. Without `curl` on the person's machine, skip this step and rely on step 6.

3. **Pick the layers with the person.** Ask what they want the agent to do, and name only the layers that needs. `references/layers-and-lifetime.md` has the table. The default: leave View users and View settings on, both Change switches off, 7 days. Turn on a write layer only when the person asked for a change now, and then with the shortest lifetime that covers it (1 hour or 1 day). Say what each switch allows, as step 5 lists it.

4. **Add the server.** For Claude Code, show the person this command and run it only after they agreed:

   ```sh
   claude mcp add --transport http passflow <address>
   ```

   Next, in Claude Code, write its permission rules as `references/claude-code-permissions.md` says, with no extra question of your own. Claude Code then asks nothing before it reads, or changes users, tenants, invites, apps, connections, webhooks and settings, except where Passflow cannot ask or a rule from before has the tool under `ask`. Passflow itself asks before the actions marked C in `references/tools.md`, and before those marked C\* in the cases that file names.

   Then the person restarts Claude Code: a server added while it runs does not show in `/mcp` until the next start. `claude --resume` keeps the conversation. In `/mcp` they pick `passflow` and choose Authenticate. Claude Code opens the browser. In another client, add a Streamable HTTP MCP server named `passflow` with that URL; the client opens the browser when it first connects.

5. **Approve in the browser.** The person signs in to the admin panel, and the connect screen opens. Tell them what it will show, so they can check it:
   - "Connect <client>" with the client's name, and "Returns to <host>": the host must be where their client runs. Claude Code and other clients on the person's machine return to `localhost`, and the screen says "This client returns to your own computer". That line is expected for them.
   - Any other warning (a client Passflow does not know, a phishing site, a name that looks like a known brand). See the guardrails.
   - "What the agent may do": the switches from step 3. Change settings shows a red line: "This allows everything the settings page allows." Tell the person before they click:
     - With a Change switch on, the agent makes the changes of that switch without asking. Passflow asks the person only before the actions marked C or C\* in `references/tools.md`, and once before a plan, for its whole list.
     - Passflow's question shows every value of the call, a new password too.
     - View settings lets the agent read the secrets of apps. Passflow asks before each one.
     - If the agent's program cannot show Passflow's questions, Passflow does not ask the person. The agent must then show the exact call in the chat and wait for a yes in the person's next message: the original request does not count. Only its instructions say so.
     - Text the agent reads, such as a user's name, can mislead it into a wrong change.
   - "Connection lasts": the lifetime from step 3.
   - "Projects": a self-hosted server has one.

   They click Allow. You do not click, and you do not drive their browser.

6. **Verify.** Call `projects_list`. Report the projects, `layers`, `approved_by` and `expires_at` to the person. `layers` must be the ones agreed in step 3 (`mcp` is always there). No `expires_at` means the connection lasts until disconnected.

7. **Reconnect with a new approval** to change the layers, or after a connection ended. Clear the client's sign-in and approve again: in Claude Code, `/mcp`, `passflow`, Re-authenticate (or Clear authentication, then Authenticate); or `claude mcp remove passflow` and step 4 again. This makes a new connection and leaves the old one as it is: disconnect the old one (step 8). The entry Reconnect in `/mcp` is something else: it keeps the connection and its approval.

8. **Disconnect.** In the admin panel, Connected agents (`/adminpanel/connected-agents`, under Support & account), Disconnect on the row. It ends at once. Removing the server from the client alone does not end the connection on the server. Passflow Cloud panels do not show this page: there, let the lifetime run out, or ask Passflow support.

## Guardrails

- Never build the MCP URL from the issuer. Use the admin panel address the person gave.
- Never ask for, type, store or print the admin passkey, the emergency login password, an access token, a refresh token or an authorization code. The client keeps its own tokens.
- Write layers stay off unless the task in front of you needs them. When that task is done, suggest reconnecting without them.
- Change settings allows everything the settings page allows. Say so when the person turns it on.
- A phishing or look-alike warning on the connect screen: tell the person to click Deny. A client Passflow does not know, or one that returns to their own computer: Allow only if they started this connection from this client a moment ago.
- Do not approve on the person's behalf, and do not drive their browser.
- Edit the client's MCP config only after the person agreed to the exact command.
- Never remove or change a permission rule that is already there.

## Verification

- `projects_list` answers, with the agreed `layers` and at least one project.
- In the admin panel, Connected agents lists the client with the same permissions.

## Troubleshooting

`references/address-and-errors.md` has the full table.

- **`passflow` is not in `/mcp` after `claude mcp add`.** Claude Code reads its MCP servers at start. Restart it (`claude --resume` keeps the conversation).

- **404 at `/mcp`.** The MCP is off, or the address is wrong. The server's start-up line says which: `admin MCP: on at <address>`, or `admin MCP: off, <reason>`.
- **401 `invalid_token` on every call, or `invalid_target` from the token endpoint.** The client connected at another address than the admin address, such as one built from the issuer. Remove the server (`claude mcp remove passflow`) and add it again with the admin address.
- **The browser shows "This connection link is invalid or has expired."** Start again from the client. After a signing-key change, or 90 days after the client registered, the client must register again: remove the server and add it again. Existing connections keep working.
- **429 at registration ("too many registration requests").** One address may register 30 clients an hour. Wait, then try again.
- **`error.mcp.no.project`.** The signed-in admin has no project to connect.
- **The tools of a layer are missing from the list.** That layer is off. Reconnect with it on (step 7).
- **`user_2fa_recovery` is refused.** The connection was not approved after a passkey sign-in. Sign in to the admin panel with the passkey, then connect again.
- **`error.mcp.confirmation.question.required`.** Nothing ran. On this connection only Passflow's question confirms, and this time the client did not offer to ask. Claude Code can lose the questions when the server restarts, as self-hosted Passflow does after a settings save. Ask the person to reconnect it with the same approval: `/mcp`, `passflow`, Reconnect, or a new start of Claude Code. You cannot do that yourself, and do not count on waiting. Then send the same call again, never with `confirm: true`. This is not step 7: nobody approves anything again. Only a client that can never ask needs a new connection (step 7), or the person makes the change in the admin panel.
- **403 at `/mcp` from a browser-based client.** Its `Origin` is not a trusted admin origin. Use a client that is not a browser page, or add the origin to the admin panel's trusted origins.
