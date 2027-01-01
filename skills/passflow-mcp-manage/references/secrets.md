# Credential answers

Eleven actions answer a credential. Each one is confirmed. The server's audit records that the answer held a credential (`credential: true`), never the value. This file says what each value opens, for how long, where it should go, and what you say in the chat instead of the value. The field each one comes in is in the credential table of `tools.md`.

## The eleven actions

| Tool and action | What it opens | How long |
|---|---|---|
| `users_write reset_password_token` | A password change for that user, on the app named by `app_id` | Until it expires, or the account's address or password changes |
| `user_2fa_recovery bypass_code` | One sign-in past the user's second factor | Until `expires_at` |
| `user_2fa_recovery reset_link` | Replacing the user's authenticator app | Until `expires_at` |
| `invites_write create` | Joining as the invited person (tenant, group, role) | Until used, deleted, or `invitation.expires_at` |
| `apps_read secret` | Token requests as the app; it is also the app's request-signing key | Until rotated |
| `apps_write create` | Same, for the new app | Until rotated |
| `apps_write rotate_secret` | Same; the old secret stops working at once for token requests | Until rotated |
| `apps_write m2m_create` | Tokens as the M2M app. Shown only here; stored as a hash | Until rotated |
| `apps_write m2m_rotate_secret` | Same; the old secret stops working | Until rotated |
| `webhooks_write create` | Signing deliveries as this server. Shown only here | Until rotated |
| `webhooks_write rotate_secret` | Same; the old secret also signs for 24 hours | Until rotated |

No read shows these values again: `apps_read get`, `webhooks_read`, `invites_read` and the user reads leave them out. Only `apps_read secret` shows an existing app's secret, and it is a credential action too.

## Before the call: agree where it goes

Ask the person where the value should go before you make the call, and say it in the call you show (step 3 of `SKILL.md`). Take the first that fits:

1. **The place that uses it.** An app's secret goes into the app's environment as `PASSFLOW_CLIENT_SECRET`, through the person's secret manager or the env file they name. A webhook secret goes into the receiver's config, as the variable name the person gives. An M2M secret goes where the M2M client reads it.
2. **The user, by email.** An invite with `send_to_email: true` and a 2FA reset link (`email_sent: true`) reach the user without you. Do not send the value anywhere else.
3. **A file outside the repository.** Offer one by default, such as `~/.config/passflow/<name>.env`. A file inside the repository only when the person asks for it and git ignores it: check with `git check-ignore -q <path>`. Not ignored: say so and ask before you write; offer the path outside the repository, or adding the file to `.gitignore`.
4. **The chat, once.** Only when the person must copy the value by hand (a bypass code read out to a user on the phone, a secret pasted into a provider's dashboard). Show it once, in a code block, and say it will not be shown again.

The person asked for the value without saying where: ask. Do not pick the chat by default.

## Writing it

- Write the value with a file tool, or into the secret manager with the command the person gave. Never echo it in a shell command that prints it, and never `cat` the file afterwards.
- Make the file owner-only before the value goes in. A new file: create its folder and the empty file owner-only, `(umask 077; mkdir -p ~/.config/passflow && touch <path>)`. An existing file: `chmod 600 <path>`. Then write. Without a shell you cannot do this: say so before the call, and ask the person to create the file owner-only first (the same command, in their terminal), or to use their secret manager.
- An env file: write `NAME=value` on its own line. Keep the other lines. Do not write a variable the person did not name.
- Never put the value in a commit, a log line, a code comment, a test, a README, or a file git tracks.
- The value reaches you in the tool answer, and your file write carries it. A client may show tool calls and answers on screen. If the person wants nobody to see the value, say so before the call: the admin panel is then the better place (Apps, the app, its client secret), or a person at the receiving end.

## What you say instead of the value

- "The new webhook secret is in `~/.config/passflow/webhook.env` as `WEBHOOK_SECRET`. It is not shown again."
- "The app's new secret is in your secret manager as `PASSFLOW_CLIENT_SECRET`. The old one stopped working; restart the servers that use it."
- "The invite went to ann@example.com by email."
- "The reset link went to the user by email. It works until <expires_at>."

Refer to the value by where it is, never by its characters. Do not show a prefix, a suffix, a length or a hash of it.

## After a rotate

- **App secret.** The old secret fails at once for token requests, and within 3 minutes (30 before server v0.212.0) on every Passflow server for request signing. Every server that uses it fails until it has the new one. Refresh tokens issued before the rotation are refused, so every user of the app signs in again; a server that holds an earlier copy can still accept one at `POST /auth/refresh` for the same time. Say so before the call, and after it name the env variable to update.
- **M2M secret.** The old secret fails at once. Every client that uses it needs the new one.
- **Webhook secret.** The old secret also signs for 24 hours (`previous_secret_expires_at`), so the receiver can switch over. A second rotate within those 24 hours is refused with `error.api.webhook.rotation_pending`.

## Secrets you send

Some bodies carry a secret the person gives you: an email or SMS provider password or key in `settings_write update`, an upstream OIDC `client_secret` in `connections_write create` or `update`. When you show the call, name the field and leave the value out ("`client_secret`: the value you gave, not shown"). The value still travels in the call, and a client may show tool calls and its confirmation question on screen. If nobody should see it, the person makes the change in the admin panel.

## Lost or leaked

- **The value was lost before it reached its place** (the write failed, the session ended): do not repeat the call blindly. Read the object first. For an app, M2M app or webhook, a rotate gives a new value; the previous one is replaced. For an invite, delete the old invite and create a new one. For a reset token, bypass code or reset link, issue a new one; treat the earlier one as live until its `expires_at`.
- **The value appeared somewhere it should not** (the chat by mistake, a tracked file, a log): say so plainly, then offer the rotate (app, M2M app, webhook) or the delete (invite). Remove it from the file. If it reached a commit, say the commit holds it and that the person must rotate, because rewriting history does not take it back from copies.
