# Claude Code's permission rules for the Passflow tools

For Claude Code only. Without rules it asks the person before each call of a Passflow tool. These rules let the agent read, and change users, tenants, invites, apps, connections, webhooks and settings, without that question. Claude Code still asks before the agent uses `clients_write` (DCR and URL clients), recovers a second factor or sends a test message. An OAuth client that an administrator registered is changed with `apps_write`, by the same rule as an app.

They do not change what Passflow asks. Passflow asks the person before an action marked C in `tools.md`, and before one marked C\* in the cases that file names, whatever the rules say. That is why Claude Code need not ask a second time. An action without such a mark runs with no question from either side when its tool is under `allow`. An older server asks before more actions.

## 1. Check that Passflow can ask

Passflow asks through the client. An older client cannot show the question. The agent must then show the exact call in the chat and wait for a yes in the person's next message: the original request does not count. Only its instructions say so. On a connection that a client able to ask has used, Passflow refuses the call instead (end of step 2). Check the client:

```sh
claude --version
env | grep -E '^MCP_(SDK_GENERATION|PROTOCOL_NEGOTIATION)='
```

`claude --version` shows the installed program. A session that was open during an update can still run an older one, which may not be able to show the question. So the person first restarts Claude Code, or checks the version of this session in `/status`.

Passflow can ask when the version is 2.1.323 or newer and the second command prints nothing. With any other result, or when you cannot tell, take these ten tools out of `allow` and put them under `ask`: `plan_run`, `apps_read`, `users_write`, `tenants_write`, `invites_write`, `apps_write`, `settings_write`, `webhooks_write`, `connections_write` and `user_import_write`. `plan_run` can hold actions of the others. The next eight hold actions marked C or C\*, and an older server also asks before some actions of `user_import_write`.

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
      "mcp__passflow__connections_write",
      "mcp__passflow__plan_run"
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

**The rules are there from before, but Passflow cannot ask now**, for example after a reconnect from an older version: tools of step 1 are still under `allow`. Do not change them yourself. Tell the person that Claude Code runs these tools without a question and that Passflow cannot show its own. Ask them to move these rules from `allow` to `ask`, unless a reconnect helps (first point below). Until then, the connection decides what guards an action marked C or C\*:

- A client able to ask has used the connection: Passflow refuses the call with `error.mcp.confirmation.question.required`. `confirm: true` counts for nothing. First ask the person to reconnect with the same approval (`/mcp`, `passflow`, Reconnect): if Passflow can ask again, the rules stay as they are.
- No such client has used it: step 4 of `passflow-mcp-manage` is the only guard. A call that answers `error.mcp.confirmation.required` runs only after the person's next message says yes to exactly that call.

An action without a mark runs with no question at all, as before.

## 3. Tell the person

- Which tools Claude Code runs without a question, and which ones it asks about.
- Each tool of the `ask` list in step 2 that a rule from before has under `allow`, by name: Claude Code does not ask before it. The person can move it to `ask`: you never change a rule.
- Each tool of the `allow` list in step 2 that a rule from before keeps under `ask`, by name: Claude Code still asks before it. An older version of this skill put `apps_write`, `settings_write`, `webhooks_write` and `connections_write` there. When Passflow can ask (step 1), moving such a tool to `allow` takes away Claude Code's own question. The person does that: you never change a rule.
- That Passflow asks before the actions marked C in `tools.md`, and before those marked C\* in the cases that file names. Everything else that a tool under `allow` does runs with no question from Claude Code or Passflow. Name these:
  - creating a user, also with a password that the agent chose, and blocking or unblocking one
  - changing a user's name, picture or another plain field (`users_write` in `tools.md`)
  - overwriting a user's app data and additional data, and on DynamoDB deleting what the call leaves out
  - giving a user another role in a tenant, except `owner` and `admin`, or taking a role away with `change_role`, also the role `owner` from the last owner. An empty list, or no list, asks
  - creating or changing a tenant, its groups and its roles, except a role that gets the name `owner` or `admin`. A new name for the role `owner` or `admin` that is neither of these two takes that role from everybody who holds it, and that runs too
  - adding a user to a tenant with any role except `owner` and `admin`
  - creating a group in a tenant. The call makes no person whom the agent names its owner
  - letting everybody who signs up with a verified email of a domain join a tenant
  - creating an invite for any role except `owner` and `admin`. The answer gives the agent its link, also when Passflow emails it. An account that signs up with the link of an emailed invite holds the invited address as verified, although nobody opened the email, unless another account has already verified that address
  - importing users, also with password hashes
  - creating an app that redirects only to the person's own computer. Anyone who has its id can still sign up, from anywhere
  - replacing an app's public addresses with local ones
  - renaming an app, or changing its login methods
  - turning an app's bot protection on or off with `bot_mode`
  - renaming an OAuth client that an administrator registered, or putting local addresses in place of its public ones
  - replacing the `origins` that all DCR clients or all URL clients share with local ones
  - changing an M2M app, or turning it on or off
  - a webhook test, which sends a real request
  - `connections_write verify`, which can contact the provider with the stored credentials. When every check passes, a draft connection becomes verified. If it is enabled already, people can log in through it at once
- That these add up: the agent can create a user with a password it chose and add that user to a tenant as a member, or create an invite and get its link, with no question. Passflow asks when a call names the role `owner` or `admin`, for a person or as the name of a role. It does not ask for another role that may manage the tenant (`security.management_roles`), and a login with such a role can then make people `admin` through the product. Whoever wants a question before the agent adds or invites somebody to a tenant moves `tenants_write`, `invites_write` and `plan_run` to `ask`. A plan can hold actions of other tools, and Claude Code sees only `plan_run`: a rule for another tool, `deny` too, does not stop that tool in a plan. When Passflow can ask (step 1), it asks once before each plan and shows its whole list. When it cannot, only the agent's instructions make it show the list in the chat and wait for a yes in the person's next message. Passflow refuses `user_2fa_recovery`, `clients_write`, `services_test` and the account tools there. For the rest, only the agent's instructions keep it out.
- That a plan holds up to 30 actions, deletions too. One yes covers them all, so the person reads the whole list first, where Passflow marks each deletion.
- If you had to put tools under `ask` in step 1: that you did, and why.
- When `apps_read` is under `allow`: that Claude Code does not ask before the agent reads an app's secret. Passflow itself asks before it.
- That the rules are in `.claude/settings.local.json`, for this project only, and that `/permissions` or an edit of the file changes them.
