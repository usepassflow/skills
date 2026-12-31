# Claude Code's permission rules for the Passflow tools

For Claude Code only. Without rules it asks the person before each call of a Passflow tool. These rules let the agent read, and change users, tenants, invites, apps, connections, webhooks and settings, without that question. Claude Code still asks before the agent changes OAuth clients, recovers a second factor or sends a test message.

They do not change what Passflow asks. Passflow asks the person before an action marked C or C\* in `tools.md`, whatever the rules say. That is why Claude Code need not ask a second time. An action without such a mark runs with no question from either side when its tool is under `allow`. An older server asks before more actions.

## 1. Check that Passflow can ask

Passflow asks through the client. An older client cannot show the question. The agent must then get a yes in the chat first, but only its instructions say so. On a connection that a client able to ask has used, Passflow refuses the call instead (end of step 2). Check the client:

```sh
claude --version
env | grep -E '^MCP_(SDK_GENERATION|PROTOCOL_NEGOTIATION)='
```

`claude --version` shows the installed program. A session that was open during an update can still run an older one, which may not be able to show the question. So the person first restarts Claude Code, or checks the version of this session in `/status`.

Passflow can ask when the version is 2.1.323 or newer and the second command prints nothing. With any other result, or when you cannot tell, take these nine tools out of `allow` and put them under `ask`: `apps_read`, `users_write`, `tenants_write`, `invites_write`, `apps_write`, `settings_write`, `webhooks_write`, `connections_write` and `user_import_write`. The first eight hold actions marked C or C\*, and an older server also asks before some actions of `user_import_write`.

Claude Code's documentation (https://code.claude.com/docs/en/mcp) says that from 2.1.323 on it connects only through the client that supports MCP protocol 2026-07-28; the question itself was tested with 2.1.358.

## 2. Write the rules

Add these to `.claude/settings.local.json` in the project folder. Create the file if it is missing.

```json
{
  "permissions": {
    "allow": [
      "mcp__passflow__projects_list",
      "mcp__passflow__project_status",
      "mcp__passflow__stats_read",
      "mcp__passflow__user_activity_read",
      "mcp__passflow__users_read",
      "mcp__passflow__tenants_read",
      "mcp__passflow__invites_read",
      "mcp__passflow__user_import_read",
      "mcp__passflow__clients_read",
      "mcp__passflow__apps_read",
      "mcp__passflow__settings_read",
      "mcp__passflow__webhooks_read",
      "mcp__passflow__connections_read",
      "mcp__passflow__users_write",
      "mcp__passflow__tenants_write",
      "mcp__passflow__invites_write",
      "mcp__passflow__user_import_write",
      "mcp__passflow__apps_write",
      "mcp__passflow__settings_write",
      "mcp__passflow__webhooks_write",
      "mcp__passflow__connections_write"
    ],
    "ask": [
      "mcp__passflow__clients_write",
      "mcp__passflow__services_test",
      "mcp__passflow__user_2fa_recovery"
    ]
  }
}
```

- **The server's name.** If the person added the server under another name than `passflow`, use that name in every rule.
- **Rules that are there stay.** Read the file first. Leave out a tool that it already names under `allow`, `ask` or `deny`. Keep everything else in the file. Never remove or change a rule.
- **Use your file edit tool**, not a shell command. Claude Code shows the person the change and asks for a yes, because the file holds its permissions. That is the only question of this step. If they refuse it, go on without the rules: Claude Code then asks before each call.

`clients_read` and `clients_write` are for DCR and URL (CIMD) clients; an older server does not have them, and the rules do no harm there. A tool without a rule asks. Passflow Cloud's account tools have no rule here, so Claude Code asks before each call of them.

**The rules are there from before, but Passflow cannot ask now**, for example after a reconnect from an older version: the nine tools of step 1 are still under `allow`. Do not change them yourself. Tell the person that Claude Code runs these tools without a question and that Passflow cannot show its own. Ask them to move the nine rules from `allow` to `ask`. Until then, the connection decides what guards an action marked C or C\*:

- A client able to ask has used the connection: Passflow refuses the call with `error.mcp.confirmation.question.required`. `confirm: true` counts for nothing.
- No such client has used it: step 4 of `passflow-mcp-manage` is the only guard. A call that answers `error.mcp.confirmation.required` runs only after a yes in the chat.

An action without a mark runs with no question at all, as before.

## 3. Tell the person

- Which tools Claude Code runs without a question, and which ones it asks about.
- Each tool of the `ask` list in step 2 that a rule from before has under `allow`, by name: Claude Code does not ask before it. The person can move it to `ask`: you never change a rule.
- Each tool of the `allow` list in step 2 that a rule from before keeps under `ask`, by name: Claude Code still asks before it. An older version of this skill put `apps_write`, `settings_write`, `webhooks_write` and `connections_write` there. When Passflow can ask (step 1), moving such a tool to `allow` takes away Claude Code's own question. The person does that: you never change a rule.
- That Passflow asks before the actions marked C or C\* in `tools.md`, and that every other action of a tool under `allow` runs with no question from Claude Code or Passflow. Name these:
  - creating, blocking or unblocking a user
  - changing a user's name, picture or another plain field (`users_write` in `tools.md`)
  - overwriting a user's app data and additional data, and on DynamoDB deleting what the call leaves out
  - giving a user another role
  - creating or changing a tenant, its roles and groups, or adding a user to it
  - letting everybody with an email of a domain join a tenant
  - sending an invite
  - importing users
  - creating an app that redirects only to the person's own computer. Anyone who has its id can still sign up, from anywhere
  - replacing an app's public addresses with local ones
  - renaming an app, or changing its login methods
  - turning bot protection on or off with `bot_mode`
  - changing an M2M app, or turning it off
  - a webhook test, which sends a real request
  - `connections_write verify`, which can contact the provider with the stored credentials. When every check passes, a draft connection becomes verified, so people can log in through it once it is enabled
- If you had to put tools under `ask` in step 1: that you did, and why.
- When `apps_read` is under `allow`: that Claude Code does not ask before the agent reads an app's secret. Passflow itself asks before it.
- That the rules are in `.claude/settings.local.json`, for this project only, and that `/permissions` or an edit of the file changes them.
