# Credential answers

Twelve actions answer a credential. The C column of `tools.md` says before which of them Passflow asks the person. Three can run without that question: `invites_write create` for any role except `owner` and `admin`, `clients_write create_token`, and `apps_write create` with only plain fields. The server's audit records that the answer held a credential (`credential: true`), never the value. This file says what each value opens, for how long, where it should go, and what you say in the chat instead of the value. The field each one comes in is in the credential table of `tools.md`.

## The twelve actions

| Tool and action | What it opens | How long |
|---|---|---|
| `users_write reset_password_token` | A password change for that user, on the app named by `app_id` | Until it expires, or the account's address or password changes |
| `user_2fa_recovery bypass_code` | One sign-in past the user's second factor | Until `expires_at` |
| `user_2fa_recovery reset_link` | Replacing the user's authenticator app | Until `expires_at` |
| `invites_write create` | Joining as the invited person (tenant, group, role). After `send_to_email`, also an account that holds the invited address as verified. `invitation.token` opens the same as `link`: treat both the same | Until used, deleted, or `invitation.expires_at` |
| `clients_write create_token` | Registering OAuth clients at this server. Shown only here | Until it expires, its `max_uses` are used up, or it is revoked |
| `apps_read secret` | Token requests as the app; it is also the app's request-signing key | Until rotated |
| `apps_write create` | Same, for the new app | Until rotated |
| `apps_write rotate_secret` | Same; the old secret stops working at once for token requests | Until rotated |
| `apps_write m2m_create` | Tokens as the M2M app. Shown only here; stored as a hash | Until rotated |
| `apps_write m2m_rotate_secret` | Same; the old secret stops working | Until rotated |
| `webhooks_write create` | Signing deliveries as this server. Shown only here | Until rotated |
| `webhooks_write rotate_secret` | Same; the old secret also signs for 24 hours | Until rotated |

No read shows these values again: `apps_read get`, `webhooks_read`, `invites_read`, `clients_read` and the user reads leave them out. Only `apps_read secret` shows an existing app's secret, and it is a credential action too.

## Where the value goes

1. **The person named a place:** an env file, another file, a secret manager, the chat. The value goes there. Name the place in the text before the call. Only in this case do you make a file ("Writing it"). The chat needs no file and no file tool: show the value once, in a code block, and say that you will not show it again.
2. **They named no place, and the only use of the value is to hand it over:** ask where it goes, before the call. That is a question about a missing fact, and the answer is not a yes to the call. These are:
   - `users_write reset_password_token` and `user_2fa_recovery bypass_code`.
   - `apps_read secret`. "Show me the secret" names the chat.
   - `invites_write create` without `send_to_email: true`. Offer the email first: then nothing is left to place.
   - `user_2fa_recovery reset_link`, only when Passflow cannot email the user: in `users_read get`, `email_verified` is not `true`, or `email_undeliverable` is `true`. Otherwise Passflow emails the link: call without this question. If the answer says `email_sent: false`, say so, and if the person named no place, ask then where the link goes.
3. **They named no place, for any other credential:** a new app, M2M app or webhook, a rotate, `clients_write create_token`. Make no file, and do not ask for a place or wait for one. The yes to the call is a separate matter (step 4 of `SKILL.md`). After the call say in one or two sentences that the value is not saved anywhere, that it is in this session's transcript, and that the person can name a place now or get it later:

   | Credential | Later |
   |---|---|
   | App secret | The admin panel (Apps, the app), or `apps_read secret`: Passflow asks. By default an app of type `spa` or `cli` needs none: say that instead, and never put the value in the app's code |
   | M2M secret | `m2m_rotate_secret`: Passflow asks, and the old secret stops at once |
   | Webhook secret, after a create | `webhooks_write rotate_secret`: Passflow asks |
   | Webhook secret, after a rotate | For 24 hours the old secret signs too, and Passflow refuses another rotate. After that only the new secret signs, and `webhooks_write rotate_secret` gives another one. So the person names a place now if they can |
   | Token for registering clients | `clients_write revoke_token` with its `jti` (`clients_read tokens` lists it), then a new one |

A link that Passflow sent by email is written nowhere and sent nowhere else, unless the person also named a place for it. An invite that bank lock holds (`bank_lock_request` in the answer) has no credential and sent no email: see "Answers" in `tools.md`.

Never print a value in the chat unless the person asked to see it there. It is in your transcript in every case: the model's provider gets that, and a client can keep it in a file on this computer, as Claude Code does. Say so once.

## Writing it

Make the place ready with one command, so that the client asks at most once: before the call, or when the person names the place after it. `<folder>` and `<name>` are the two parts of `<file>`. Write full paths, without `~`, and keep the single quotes. `NAME` is the variable: only letters, digits and `_`, and no prefix that puts the value into browser code, such as `VITE_` or `NEXT_PUBLIC_`. If the person chose such a name, say why it does not work and ask for another.

```sh
mkdir -p '<folder>' && git -C '<folder>' check-ignore -q '<name>' && test ! -L '<file>' && touch '<file>' && chmod 600 '<file>' && mktemp -d && sed -nE 's/^[[:space:]]*(export[[:space:]]+)?NAME[[:space:]]*=.*/NAME is taken/p' '<file>'
```

It prints a new folder that only the owner can open: `<dir>`. Say that only the owner can read the file from then on. Never open an env file with a file tool: its other secrets would enter the transcript.

- **It also prints `NAME is taken`:** the command below adds a second line and does not remove the old one. Many programs take the last line, but some take the first, such as Deno. Use the name again only for the same secret, as after a rotate, and say that the person must delete the old line before the program starts again. Otherwise use another name and check it the same way. If the person chose the name, or you do not know which secret the line holds, ask first.
- **It prints nothing, not even an error:** git tracks the file or does not ignore it, or the file is a link. Do not write there. Say so, and ask for another place. If the file is not a link and git does not track it, you can offer to add it to `.gitignore`.
- **git says `not a git repository`:** run it again without the git part.
- **Another step fails or is refused, the path holds a single quote, or you have no file tool:** ask for another place. Before you have one, make no call.

A secret manager needs only `mktemp -d`. Ask for another place before the call when its command takes the value only as an argument, and for a file in another format, such as JSON or YAML: you cannot add the value there without reading the file.

After the call, write the value to `<dir>/value` with a file tool, nowhere else. Never put it in a shell command.

- **An env file, or a new file that is not JSON or YAML:** write `NAME=value`. Put the value in single quotes when it holds a character such as `&`, as a link does. Then run this command. It prints nothing, and it only adds lines:

  ```sh
  echo >> '<file>' && cat '<dir>/value' >> '<file>' && echo >> '<file>' && rm -r '<dir>'
  ```
- **A secret manager:** write only the value, with no line break after it, then run `<command> < '<dir>/value' && rm -r '<dir>'`. Never give the value as an argument: other programs and the shell's history can see it.

If a command fails, the value is still in `<dir>/value`: say where, and do not repeat the Passflow call. When the cause is gone, run the same command again. If the call, or its step in a plan, did not run, delete `<dir>`.

Use the variable name the person gave, else the usual one, such as `PASSFLOW_CLIENT_SECRET`, and say which. Never put the value in a commit, a log, a comment, a test, or a file that git tracks. A client may show it on screen: if nobody must see it, say before the call that the admin panel is better.

## What you say instead of the value

- "The new webhook secret is in `server/.env.local` as `WEBHOOK_SECRET`. It is not shown again."
- "The M2M app's secret is not saved anywhere. It is only in this session's transcript. Name a place for it now, or rotate it later: Passflow asks you first, and the old secret stops at once."
- "The app's new secret is in your secret manager as `PASSFLOW_CLIENT_SECRET`. The old one stopped working; restart the servers that use it."
- "The invite went to ann@example.com by email."
- "The reset link went to the user by email. It works until <expires_at>."

Refer to the value by where it is, never by its characters. Do not show a prefix, a suffix, a length or a hash of it.

## After a rotate

The recipe of each rotate says what stops and when: say so before the call. After it, name the variable to update. Every server that uses an app or M2M secret needs the new one at once. The receiver of a webhook can switch over until `previous_secret_expires_at`.

## Secrets you send

Some bodies carry a secret the person gives you: a user's password in `users_write create` or `update`, an email or SMS provider password or key in `settings_write update`, an upstream OIDC `client_secret` in `connections_write create` or `update`. In the chat, name the field and leave the value out ("`client_secret`: the value you gave, not shown"). The value still travels in the call. A client may show tool calls on screen, and when Passflow asks, its question shows that value in full. Say so before the call. If nobody should see the value, the person makes the change in the admin panel.

## Lost or leaked

- **The value was lost** (the write failed and `<dir>/value` is gone, or the session ended): do not repeat the call blindly. Read the object first. The table under "Where the value goes" says how to get a new one. For an invite, delete the old one, then create a new one: a new invite does not always end the old one. For a reset token, bypass code or reset link, issue a new one. A new code or link ends the earlier one; an earlier reset token can work until it expires.
- **The value appeared somewhere it should not** (the chat by mistake, a tracked file, a log): say so plainly, then offer the rotate (app, M2M app, webhook), the delete (invite) or the revoke (a token for registering clients). Remove it from the file. If it reached a commit, say the commit holds it and that the person must rotate, because rewriting history does not take it back from copies.
