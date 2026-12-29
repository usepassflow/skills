# Claude Code's permission rules for the Passflow tools

For Claude Code only. Without rules it asks the person before each call of a Passflow tool. These rules let the agent read, and change users, without that question. A change of settings still asks.

They do not replace Passflow's own question. Passflow asks the person before an action marked C in `tools.md`, whatever the rules say: most changes of a user, every deletion, and showing an app's secret. A change of only a user's name or other plain profile fields runs without its question. The rules only end the second question, the one from Claude Code.

## 1. Check that Passflow can ask

Passflow asks through the client. An older client cannot show the question and confirms with an argument that the agent sends. Check the client:

```sh
claude --version
env | grep -E '^MCP_(SDK_GENERATION|PROTOCOL_NEGOTIATION)='
```

Passflow can ask when the version is 2.1.323 or newer and the second command prints nothing. With any other result, or when you cannot tell, take the four user-change tools (`users_write`, `tenants_write`, `invites_write`, `user_import_write`) out of `allow` and put them under `ask`.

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
      "mcp__passflow__user_import_write"
    ],
    "ask": [
      "mcp__passflow__clients_write",
      "mcp__passflow__apps_write",
      "mcp__passflow__settings_write",
      "mcp__passflow__webhooks_write",
      "mcp__passflow__connections_write",
      "mcp__passflow__services_test",
      "mcp__passflow__user_2fa_recovery"
    ]
  }
}
```

- **The server's name.** If the person added the server under another name than `passflow`, use that name in every rule.
- **Rules that are there stay.** Read the file first. Leave out a tool that it already names under `allow`, `ask` or `deny`. Keep everything else in the file. Never remove or change a rule.
- **Use your file edit tool**, not a shell command. Claude Code shows the person the change and asks for a yes, because the file holds its permissions. That is the only question of this step. If they refuse it, go on without the rules: Claude Code then asks before each call.

`clients_read` and `clients_write` are for registered OAuth clients; an older server does not have them, and the rules do no harm there. A tool without a rule asks.

**The rules are there from before, but Passflow cannot ask now**, for example after a reconnect from an older version: the four user-change tools are still under `allow`. Do not change them yourself. Tell the person that Claude Code would run these tools without any question, and ask them to move the four rules from `allow` to `ask`. Until then, show every change in the chat and wait for a yes.

## 3. Tell the person

- Which tools run without a question, and which ones ask.
- That Passflow still asks once before the other changes, every deletion and showing a secret. These changes run with no question from Claude Code or Passflow: setting a user's app data or additional data, creating a tenant, sending an import file, and cancelling an import. `passflow-mcp-manage` tells the agent to show the first two in the chat. If you had to put the user-change tools under `ask`, say so and why.
- That the rules are in `.claude/settings.local.json`, for this project only, and that `/permissions` or an edit of the file changes them.
