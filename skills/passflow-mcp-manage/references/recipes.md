# Recipes: one block per task

Each block names the read before the write, the call, the body, the answer and the read after. Check the request and make the call as steps 2 to 4 of `SKILL.md` say: several changes can go in one plan when at least one of them asks. (C) marks an action before which Passflow asks the person: make the first call without `confirm` and without a question of your own. If it answers `error.mcp.confirmation.required`, follow step 4 of `SKILL.md`: the person's original request is not the yes. (C*) asks or not, depending on the call. (K) marks a credential answer: follow `secrets.md`. "Say first" means in the message that makes the call; it is not a question.

Every call also takes `project` when the connection holds several projects. Id arguments (`user_id`, `tenant_id`, `app_id`, ...) are letters, digits, `_` and `-`, at most 128, and come from an answer, or in a plan from an earlier step. `query` takes only the keys listed for the action in `tools.md`. An action that takes a body and gets none sends `{}` as a single call, and is refused in a plan.

Bodies below are the smallest that work. A field you leave out keeps its default on a create and its stored value where an update says so. An app create and an SSO connection create or update refuse an unknown field; when you are unsure of a field, read the object or `settings_read schema` first.

## Users

Layers: View users and Change users.

### Find a user

- Read with: `users_read list`, query `{"email": "<email>"}` (or `{"search": "<text>"}`, `skip`, `limit`). For other fields, `users_read search` with body `{"user_id"?, "email"?, "phone"?, "name"?}`.
- Answer: the matching users with their `id`. Use that `id` as `user_id` from here on.

### Create a user

- Read with: `users_read list`, query `{"email": "<email>"}`. If a user already has the address, stop and ask.
- Call: `users_write create`.
- Body: `{"email": "mcp-test@example.com", "given_name": "Test", "family_name": "User"}`. Other fields: `username`, `phone_number`, `middle_name`, `nickname`, `locale` (a plain language tag such as `en`), `tags`, `external_id`, `connection_id`, `password_reset_required`, `password_change_forced`.
- Without a password: the user signs in with a passkey or a magic link and cannot sign in with a password until one is set (a reset token, below). This is the default. Prefer it.
- With a password: `"password": "..."` must meet the password policy. Add it only when the person gives it and wants it set. In the chat, name the field and leave the value out ("`password`: the value you gave, not shown"), as in step 4 of `SKILL.md`. The value still travels in the call, and a client may show the call on screen: if nobody should see it, the person sets it in the admin panel, or you create the user without one and send a reset token. `password_reset_required: true` refuses the password login until the user resets the password, and `password_change_forced: true` until the user changes it.
- Imported hash: `"password_hash"` with `"password_hash_scheme"`, instead of `password`, never both.
- Answer: the user, with `id`.
- Check after: `users_read get`, `user_id` from the answer.

### Change a profile

- Read with: `users_read get`.
- Say first: `blocked` `true`, a new `password`, and a replaced or removed `email` or `phone_number` end the user's sessions. The new password and the changed address also make Passflow forget the user's trusted devices. `password_reset_required` or `password_change_forced` `true` refuses the password login until the password is reset or changed.
- Say first, for a new `password`: whose password changes, by email, and that Passflow's question shows the new password in full. Name the field and leave the value out. If nobody should see it, the person sets it in the admin panel.
- It runs without a question when the body holds only plain fields (`users_write` in `tools.md`) and the connection also has View users. A new `username`, `preferred_username`, `email`, `phone_number`, `password`, `connection_id`, `password_reset_required` or `password_change_forced` asks: say first whose it is, by email, and the old and the new value (never a password).
- Call, after that text: `users_write update` (C*), `user_id`.
- Body: only the fields to change, such as `{"given_name": "Ann"}`. Fields: `username`, `email`, `given_name`, `family_name`, `middle_name`, `nickname`, `preferred_username`, `phone_number`, `password`, `picture`, `website`, `gender`, `birthday` (a full timestamp, `1990-03-04T00:00:00Z`; it can be changed but not cleared), `timezone`, `locale` (a language tag, such as `en` or `en-US`), `password_reset_required`, `password_change_forced`, `connection_id`, `blocked`, `blocked_details` (only together with `blocked`).
- Any other field is ignored, and the answer is still 200. An older server also ignores `picture`, `website`, `gender`, `birthday`, `timezone` and `locale`. Report a change only after the read below shows it.
- Check after: `users_read get`.

### Mark an email or phone verified

- Read with: `users_read get`.
- Call: `users_write verify_email` or `verify_phone` (C), `user_id`. No body.
- Check after: `users_read get`.

### Block or unblock

- Read with: `users_read get`. Say whether the user is blocked now.
- Say first: a block also ends the user's sessions and tokens. An unblock does not bring them back.
- Call: `users_write block` or `unblock`, `user_id`. The MCP action takes no body; the reason is recorded as "Blocked by admin".
- With a reason: `users_write update` (C*), `user_id`, body `{"blocked": true, "blocked_details": {"reason": "<reason>"}}`. On a connection that also has View users this body runs without a question.
- Check after: `users_read get`; `user_activity_read list` shows `blocked` or `unblocked` with `source: "mcp"`.

### Delete a user

- Read with: `users_read get`. Name the email and id in your message.
- Say first: the user's sessions end, and the user, their enrollments, trusted devices and tokens are gone. It cannot be undone.
- Call: `users_write delete` (C), `user_id`.
- Check after: `users_read get` answers not found.

### End all sessions

- Read with: `users_read sessions`.
- Call: `users_write revoke_sessions` (C), `user_id`. It ends every session and every token and grant issued up to now.
- Answer: `{"revoked", "tokens_valid_after"}`.
- Check after: `users_read sessions` is empty.

### End one session

- Read with: `users_read sessions`. Take the session's `id` from `sessions`. A session that has ended answers 404.
- Call: `users_write revoke_session` (C), `user_id`, `session_id`.
- Check after: `users_read sessions`.

### Invalidate all tokens

- Read with: `users_read invalidation_status`.
- Call: `users_write invalidate_tokens` (C), `user_id`. No body.
- Check after: `users_read invalidation_status`.

### Revoke a consent

- Read with: `users_read consents`. Take its `app_id`.
- Call: `users_write revoke_consent` (C), `user_id`, `app_id`.
- Check after: `users_read consents`.

### Detach a device

- Read with: `users_read devices`. Take the device's `id`.
- Call: `users_write detach_device` (C), `user_id`, `device_id`.
- Check after: `users_read devices`.

### Disable an enrollment

- Read with: `users_read enrollments` (query `type` to narrow). Take the enrollment's id.
- Call: `users_write disable_enrollment` (C), `user_id`, `enrollment_id`.
- Check after: `users_read enrollments`.

### Set app data or additional data

- Read with: `users_read app_data` or `additional_data`.
- Say first: what your change adds, changes or takes away. Passflow does not ask, not even for `[]`.
- Call: `users_write set_app_data` or `set_additional_data`, `user_id`.
- Body: the whole list, as read, with your change. On DynamoDB, an entry or a key that you leave out is deleted. On PostgreSQL and SQLite it stays, and this call cannot delete it.
  - App data: `[{"app_id": "<app id>", "data": {"plan": "pro"}}]`.
  - Additional data: `[{"bucket_name": "<name>", "bucket_data": {"key": "value"}}]`.
- Check after: the same read. When an entry or a key that you left out is still there, say so.

### Add an identity

- Read with: `users_read identities`.
- Call: `users_write add_identity` (C), `user_id`.
- Body: the whole list of identities, as read (each keeps its `id`), plus the new one without an `id`: `{"federated_type": "<type>", "external_id": "<id at the provider>"}`. It replaces the stored list: an identity you leave out is unlinked.
- 409: the list changed since you read it, or the identity is linked to another user. Read again.
- Check after: `users_read identities`.

### Issue a password reset token (K)

- Read with: `users_read list`, query `{"email": "<email>"}`. An unknown email answers ok with no token, so check the user exists first.
- Place: if the person named none, ask before the call where the `token` goes (`secrets.md`).
- Call: `users_write reset_password_token` (C, K).
- Body: `{"email": "<email>", "app_id": "<app id>"}`. `app_id` is the app the reset is finished on, never an OAuth client; without it the token names no app.
- Answer: `{"status": "ok", "token": "..."}`. No email is sent.
- Check after: nothing to read; `user_activity_read list` shows the reset once it is used.

## Second-factor recovery

Layer: Change users, on a connection approved after a passkey sign-in. The server needs a user activity log. The administrator's recovery budget applies. Each of the three actions also makes Passflow forget the user's trusted devices: say so before the call.

### Bypass code (K)

- Read with: `users_read get` and `users_read enrollments`.
- Say first: an earlier bypass code stops working at once.
- Place: if the person named none, ask before the call where the `code` goes (`secrets.md`).
- Call: `user_2fa_recovery bypass_code` (C, K), `user_id`. Body `{}` or none.
- Answer: `{"code", "expires_at", "email_sent"}`. The `code` lets the user past their second factor once, until `expires_at`. The email never holds the code, also when `email_sent` is true: the person gives the code to the user.

### Clear second factors

- Read with: `users_read enrollments`.
- Say first: it removes the user's authenticator app and recovery codes, and turns off codes by email and text message. Passkeys stay.
- Call: `user_2fa_recovery clear` (C), `user_id`. Body `{}` or none.
- Answer: `{"email_sent"}`. Check after: `users_read enrollments`.

### Reset link (K)

- Read with: `apps_read get` for the app, which must have two-factor on, and `users_read get` for `email_verified` and `email_undeliverable`.
- Say first: an earlier reset link stops working at once.
- Place: ask before the call where the `link` goes (`secrets.md`), but only when the person named none and Passflow cannot email the user: `email_verified` is not `true`, or `email_undeliverable` is `true`.
- Call: `user_2fa_recovery reset_link` (C, K), `user_id`.
- Body: `{"app_id": "<app id>"}`.
- Answer: `{"link", "token_id", "expires_at", "email_sent"}`. The link lets the user replace their authenticator app. When `email_sent` is true the user already has it by email: do not send it again, and write it nowhere unless the person named a place. When it is false, say that no email went out: nobody has the link yet, and it works until `expires_at`. If the person named no place, ask now where it goes. They give it to the user.

## Tenants, roles and groups

A tenant is one customer company or team inside the project. A person has one account and can be in several tenants, with different roles in each.

Layers: View users and Change users. There is no tenant list action: find a tenant id with `users_read tenants` for a member, or in `invites_read list`. Where bank lock protects a tenant, a change can wait for approval: see "Answers" in `tools.md`.

### Create a tenant

- Read with: ask the person for the name; check a member's `users_read tenants` if a tenant with that name might exist.
- Call: `tenants_write create`. It changes nothing that is there.
- Body: `{"name": "Acme"}`, optional `"logo"`.
- Check after: `tenants_read get` with the new id.

### Change a tenant

- Read with: `tenants_read get`.
- Say first, for `domains` with `auto_join`: everybody who signs up with a verified email of a listed domain joins the tenant with the role `user` (else `guest`; a tenant that has neither takes nobody in). Passflow does not check that the tenant owns the domain, and does not ask. Never list a public mail domain such as `gmail.com`.
- Call: `tenants_write update`, `tenant_id`.
- Body: `{"name": "Acme Ltd"}`. `logo` changes when sent non-empty. Domain policy: `"domains": ["acme.com"]` and `"auto_join": true`; a left-out field keeps its stored value, `"domains": []` clears the list.
- Check after: `tenants_read get`.

### Roles

- Read with: `tenants_read roles`.
- Create: `tenants_write create_role` (C*), `tenant_id`, body `{"name": "editor"}`.
- Rename: `tenants_write update_role` (C*), `tenant_id`, `role_id`, body `{"name": "author"}`. Say first: it ends the sessions of all who hold the role.
- Passflow asks before both when the new name is `owner` or `admin`. Then say first that everybody who holds a role with this name can by default manage the tenant.
- A new name for the role `owner` or `admin` takes that role from everybody who holds it. With this body Passflow asks only when the new name is itself `owner` or `admin`. Do it only when the person asked for exactly this, and say first who holds the role.
- Delete: `tenants_write delete_role` (C), `tenant_id`, `role_id`. Say first: it ends the sessions of all who hold the role.
- Check after: `tenants_read roles`.

### Groups

- Read with: `tenants_read get` (it lists the groups), then `tenants_read group`.
- Create: `tenants_write create_group`, `tenant_id`, body `{"name": "Support", "no_owner": true}`. Passflow does not ask. Always send `no_owner`. On servers before v0.214.0 the call without it can answer 500 and still make the group. After such an answer read `tenants_read get` and do not repeat the call: that makes a second group. To give the group an owner, add that person afterwards with the role `owner` ("Members" below): Passflow asks before that.
- Rename: `tenants_write update_group`, `tenant_id`, `group_id`, body `{"name": "Help desk"}`.
- Delete: `tenants_write delete_group` (C), `tenant_id`, `group_id`. Say first: it ends the sessions of all its members.
- Check after: `tenants_read group` or `tenants_read get`.

### Members

- Read with: `tenants_read group`, and `users_read tenants` for the user.
- Add to a group: `tenants_write add_user` (C*), `tenant_id`, `group_id`, body `{"user_id": "<id>", "role": "<role name>"}`.
- Set a member's roles: `tenants_write change_role` (C*), `tenant_id`, `group_id`, body `{"user_id": "<id>", "roles": ["<role>", ...]}`. The list replaces the member's roles in that group, and an empty list, or a body without `roles`, takes the user out of it, so Passflow asks first. Say first: it ends the sessions of a user already in the tenant. To take a user out, use `remove_roles` or `remove_user`, not an empty list.
- Passflow asks before both when the call names the role `owner` or `admin`. Then say first who gets it, by email, and in which tenant.
- When `change_role` takes `owner` or `admin` away, also from the last owner of the tenant, with this body Passflow asks only if the new list still names one of the two, or is empty. Say first who loses the role and who still holds `owner`. An empty list can leave the tenant with no member.
- Remove some roles: `tenants_write remove_roles` (C), `tenant_id`, `group_id`, body `{"user_id": "<id>", "roles": ["<role>"]}`. Say first: it ends the user's sessions.
- Remove from the tenant: `tenants_write remove_user` (C), `tenant_id`, `user_id`. Say first: it ends the user's sessions.
- Check after: `users_read tenants` for the user.

### Delete a tenant

- Read with: `tenants_read get`. Name the tenant, its groups and its members in your message.
- Say first: it ends the sessions of all members, turns off the tenant's SSO connections and archives its invites.
- Call: `tenants_write delete` (C), `tenant_id`.

## Invites

Layers: View users and Change users.

### Create an invite (K)

First the product's own way, then the administrator's:

- **The product invites people** (a member adds a colleague or a customer's user): its server or its web app calls `POST /user/invite` with the token of the logged-in member. The member holds a Passflow token, from any login through Passflow, SSO and federated logins included, and has a role that may invite in that tenant (`security.management_roles`, by default owner and admin); only an owner can invite an owner. No management key is needed, so none has to be protected. No tool of this MCP makes this call: say how the product must make it.
- **The administrator invites someone now**: `invites_write create` (C*, K), as below. `tenant` is required.

The administrator's call:

- Read with: `apps_read get` for the app that accepts the invite (needs View settings; or ask the person for the app id), and `invites_read list` to see whether the person was invited already. Take the tenant id from an answer, as under "Tenants, roles and groups".
- Call: `invites_write create` (C*, K). Passflow asks when `role` is `owner` or `admin`. Then say first that the invited person can then by default manage the tenant.
- Body: `{"app_id": "<app id>", "tenant": "<tenant id>", "email": "ann@example.com", "send_to_email": true}`. Optional: `group` (a group id; left out, the tenant's root group), `role` (a role name; left out, `user`, else `guest`, else another role of the tenant, never `owner` or `admin`; that other role can have power in the product, so name the role when the tenant has neither `user` nor `guest`), `callback` (must be a redirect URL of the app), `external_id`, `data`.
- `send_to_email: true` emails the link to the invitee. Prefer it: then the link need not go anywhere else. The answer holds the link all the same. An account that signs up with that link holds the invited address as verified, although nobody opened the email, unless another account has already verified that address. So do not sign up with it, and send it nowhere else, unless the person named a place for it. Without `send_to_email`, ask before the call where the link goes, if the person named no place (`secrets.md`). If the email fails, the invite still exists: read `invites_read list` before you try again.
- A new invite to the same email, tenant and group normally ends the earlier one. Where bank lock protects the tenant's invites, the earlier one stays valid: read `invites_read list` afterwards.
- Answer: `{"invitation", "link"}`. The `link` and `invitation.token` are the credential (`secrets.md`). With `bank_lock_request` instead, there is no invite and no email went out: see "Answers" in `tools.md`.
- Check after: `invites_read get` with the invitation's id. `invites_read` never shows the token.

### Delete an invite

- Read with: `invites_read list` or `get`.
- Call: `invites_write delete` (C), `invite_id`. The invite is archived and its link stops working.
- Check after: `invites_read list` with query `{"withArchived": true}`.

## Apps

An app is one front end of the product where people log in, such as web or mobile. An M2M app is an app too, and nobody logs in to it. An OAuth client (a third-party app) is not an app: it is another company's service. `apps_read list` also shows the clients that an administrator registered, with `oidc_settings.first_party` `false`.

Layers: View settings and Change settings.

### Create an app (K)

- Read with: `apps_read list`, query `{"search": "<name>"}`, to avoid a second app of the same name.
- Say first: a new app is open for sign-up. Anyone who has its id can make an account in the project, from anywhere: the redirect URLs do not limit that. For an app that is only for invited people, add `"invite_only_registration": true` to the body. Passflow asks then.
- Call: `apps_write create` (C*, K).
- Body: `{"name": "Web shop", "type": "web", "redirect_urls": ["https://shop.example.com/callback"], "origins": ["https://shop.example.com"]}`. `type` is `web`, `spa`, `bff`, `android`, `ios`, `desktop` or `cli`; never `m2m` (use `m2m_create`). Every left-out field keeps its default. The body is decoded strictly: an unknown field is refused.
- It runs without a question when the body holds only plain fields (`apps_write` in `tools.md`). The body above asks: its addresses are public.
- Answer: the app with `id` and `secret` (`secrets.md`).
- Check after: `apps_read get`. It shows no secret.

### Change an app

- Read with: `apps_read get`.
- Say first, for `active` `false`: it stops logins and refuses every refresh token from before, also after the app is on again, so every user of the app must log in again.
- Say first, for a `redirect_urls` or `origins` list that leaves out a stored address: logins that use that address stop working. For an `auth_strategies` list that leaves out a login method: that method is taken away. Passflow asks about neither when each list still holds an entry, the two address lists hold only local ones, and the rest of the body is plain.
- Call: `apps_write update` (C*), `app_id`.
- Body: `name` (always; the current one when it does not change) and each top-level member to change, such as `{"name": "Web shop", "redirect_urls": ["https://shop.example.com/callback", "https://shop.example.com/cb2"]}`. A member you send replaces the stored one whole, so send a list or a block complete: to add an address, send the stored ones with it. Members you leave out stay. `secret` is ignored.
- It runs without a question when the body holds only plain fields (`apps_write` in `tools.md`). `active`, `type` and the members below are not plain, so Passflow asks, before `null` too. An OAuth client that an administrator registered is changed with the same call, by the same rule. So are the settings profiles `passflow_profile_dcr` and `passflow_profile_cimd`: say first that the change reaches every client of that type. A client and a profile keep no login methods, `bot_mode` or other login settings (server v0.212.0 or newer): every save drops them. When you send login methods or `bot_mode`, the call still answers success. So never report such a change as done for a client. A save that turns on a required second factor, `supports_sso` or a sign-in hook event other than `token_claims`, or that sends new `screens`, answers 400. Make it on the project's own app where people log in, and say first that it then holds for everybody who logs in with that app. A save that makes an app a client drops the app's login settings too. Send only the members that change: a stored public address asks again when you send it back.
- `oidc_settings`: send it with every field read from `apps_read get`, and keep `first_party: true` on the person's own app. `first_party: false` makes the entry an OAuth client of another company, which gets tokens through OpenID Connect only. A `create` that leaves `first_party` out of the block makes one too, and so does an `update` on a server older than v0.212.0. A block that holds only `resources` does not. A newer server keeps what the entry is, and refuses `false` on its default login app with 400 `error.api.app.default_login_app.third_party`.
- `screens` (server v0.212.0 or newer): the screens the app shows itself. `base_url` is a full `https` address (`http` only on localhost) whose origin is in the app's `origins`, on another host name than Passflow's. Each flow is a path under it: `sign_in`, `sign_up`, `forgot_password`, `reset_password`, `invitation`, `push_approval`. It replaces the stored block whole, so send every path as read, with your change. The hosted login shows each flow you leave out, and `null` gives them all back to it, so say that first. Push approval has no hosted screen. A server without the hosted login needs every path except `push_approval`. Only the person's own app can have `screens`.
- `login_app_settings`: `otp_confirmation_url`, the app's page that a magic link opens. It replaces the stored block whole, and `null` takes the page away, so say that first. Otherwise leave it out. On a server older than v0.212.0 it also holds `reset_password_url` and `invitation_url`: send every address as read. A newer server refuses a body with those two, or with `login_url` or `register_url`, and a saved `screens` block takes their place.
- `supports_sso`: whether the app takes logins through the SSO connections. See "Turn on SSO in an app". Turning it off ends the app's SSO sessions at their next refresh.
- `default_scopes`: the scopes a sign-in gets when it names none. Start from the stored list. A list that names `id`, `2fa_setup`, or a scope starting with `access:` or `claim:` answers 400 `error.api.scope.removed`.
- `token_claims`: the app's claim lists, `id_token` and `access_token`, and the switch `access_token_claims_parameter`. The member replaces the stored one whole, so send all three as read, with your change. The app's own access token carries the user's tenants and roles when its list names `tenants`. Read the claims a list may name with `apps_read token_claim_catalogue`.
- Check after: `apps_read get`.

### Login style, 2FA settings

- Read with: `apps_read login_style` or `apps_read two_factor_settings`.
- Call: `apps_write set_login_style` (C) or `set_two_factor_settings` (C), `app_id`.
- Body: the object as read, with your change.
- Check after: the same read.

### Read an existing app's secret (K)

- Offer the admin panel first when the person named no place: Apps, the app, its client secret. Then the person sees it and you never hold it.
- Place: if the person named none, ask before the call where the secret goes (`secrets.md`).
- Call: `apps_read secret` (C, K), `app_id`. Answer `{"id", "secret"}`. 409 for an M2M app, 404 for an app without a secret.

### Rotate an app's secret (K)

- Read with: `apps_read get`.
- Say first: the old secret stops working at once for token requests. As the app's request-signing key it can still be accepted for up to 3 minutes (30 before server v0.212.0) on a server that holds an earlier copy of the app. Every server that uses it fails until it has the new one. Refresh tokens issued before the rotation are refused, so every user of the app signs in again; a server that holds an earlier copy can still accept one at `POST /auth/refresh` for the same time.
- Call: `apps_write rotate_secret` (C, K), `app_id`. No body.
- Answer: `{"id", "secret"}` (`secrets.md`).

### Clear a stored write-only secret

- Read with: `apps_read get`.
- Say first: clearing `webpush_vapid_private_key` on an app with push on makes a new key pair, which voids existing push subscriptions. Clearing an `attack_protection_*` value also turns that provider off for the app. Clearing `sign_in_hook_secret` turns every hook event of the app off.
- Call: `apps_write clear_secret` (C), `app_id`, `secret_name`: one of `debug_otp_code_for_registration`, `webpush_vapid_private_key`, `anti_bot_secret`, `sign_in_hook_secret`, `attack_protection_fingerprint_secret`, `attack_protection_stytch_secret`, `attack_protection_ipinfo_token`, `attack_protection_castle_secret`, `attack_protection_remote_secret`.
- `anti_bot_secret` answers 409 `error.api.app.anti_bot.secret_in_use` while the app is human-only and uses that provider.

### Delete an app

- Read with: `apps_read get`. Name the app, its type and its id in your message.
- Say first: its client id stops working and nobody can sign in to it. It cannot be undone.
- Call: `apps_write delete` (C), `app_id`.

## M2M apps

An M2M app is a service of the product that gets a token for itself. Nobody logs in to it. A powerful key is no reason to split the project: give the M2M app only the scopes and audiences it needs.

Layers: View settings and Change settings.

### Create (K)

- Read with: `apps_read m2m_list`.
- Call: `apps_write m2m_create` (C, K).
- Body: `{"name": "Billing worker", "allowed_scopes": ["..."], "allowed_audiences": ["..."]}`. Optional: `description`, `tenant_id`, `token_lifetime`, `rate_limit`.
- Answer: `{"app", "client_secret"}`. The secret is shown only here (`secrets.md`).
- Say how it is used: the worker gets its token at `/oauth2/token` with `grant_type=client_credentials`. From server v0.209.0 the login API (`/auth`, `/user`) refuses an M2M app's id with 403 `error.api.app.m2m.native_api`; use an app of another type there.

### Change

- Read with: `apps_read m2m_get`.
- Call: `apps_write m2m_update`, `app_id`. Body: only what changes, from `name`, `description`, `active`, `allowed_scopes`, `allowed_audiences`, `token_lifetime`, `rate_limit`. A list you send replaces the stored list. `active` `false` turns the M2M app off: it gets no token until it is on again.

### Rotate the secret (K)

- Say first: the old secret stops working at once.
- Call: `apps_write m2m_rotate_secret` (C, K), `app_id`. No body.
- Answer: `{"client_id", "client_secret"}` (`secrets.md`).

### Delete

- Call: `apps_write m2m_delete` (C), `app_id`.

## Settings

Layers: View settings and Change settings.

### Change a settings section

- Read with: `settings_read get`. Secret values come masked.
- Say first: the save restarts the server, which is gone for some seconds. Put all the changes into one save, and wait before the next call. The email template actions do not restart it.
- Call: `settings_write update` (C).
- Body: only the top-level sections you change, each one whole, as read, with your change. A masked value echoed exactly keeps the stored secret; a plain value replaces it; `""` clears it. Sections you leave out stay as stored.
- Never send a section you did not read in this session. Never copy a masked value into the chat; name the field.
- Check after: `settings_read get`, and `project_status` shows no `settings_errors`.

### Change the OIDC settings

- Read with: `settings_read oidc`.
- Say first: the save restarts the server, as above. Wait before the next call.
- Call: `settings_write update_oidc` (C). Body: the whole `oidc` section, as read, with your change.
- Check after: `settings_read oidc`.

### Save or reset an email template

- Read with: `settings_read email_templates`, query `locale`, `app_id` as needed.
- Save: `settings_write save_email_template` (C), body `{"header": {"template_type": "<type>", "subject": "...", ...}, "body": "...", "locale": "en", "app_id": "<app id or empty>"}`. Start from the template as read.
- Reset to the default: `settings_write reset_email_template` (C), query `{"template_type": "<type>", "locale": "en", "app_id": "<app id>"}`. `template_type` is required.
- Check after: `settings_read email_templates`.

## Webhooks

Layers: View settings and Change settings.

### Create (K)

- Read with: `webhooks_read event_types` (event names, and `delivery_available`), `apps_read list` (the app ids) and `webhooks_read list` (no second endpoint for the same URL).
- Call: `webhooks_write create` (C, K).
- Body: `{"name": "Orders", "url": "https://example.com/webhooks/passflow", "apps": ["<app id>"], "events": ["user.created"], "encryption_key": "<public key>"}`. `apps` and `events` are lists of app ids and of event names from `event_types`; `["*"]` means all. `encryption` is `"jwe"`, the default, which encrypts the payload to `encryption_key`, the receiver's public key (RSA or EC P-256, PEM or JWK), or `"off"`, which sends it readable inside TLS and takes no key. If the person named no key, ask for it. Use `"off"` or `["*"]` only when the person asks for it. `enabled` is true when left out. Never send `secret`.
- Answer: the endpoint with `secret`, shown once (`secrets.md`).
- Check after: `webhooks_read get`. It shows `secret_set: true`, never the value.

### Change

- Read with: `webhooks_read get`.
- Call: `webhooks_write update` (C), `webhook_id`. Body: the whole endpoint settings (`name`, `url`, `encryption`, `encryption_key`, `apps`, `events`, optional `enabled`), as read, with your change. Send the stored `encryption` and `encryption_key` again, `"off"` too (`webhooks_write` in `tools.md` says why). Left-out `enabled` keeps the stored value. The secret stays.

### Send a test event

- Say first: it sends a real `webhook.test` request to the receiver now, enabled or not.
- Call: `webhooks_write test`, `webhook_id`.
- Answer: the finished delivery, whether the receiver took it or not. 429: too many sends at once; wait.
- Check after: `webhooks_read deliveries`.

### Rotate the secret (K)

- Call: `webhooks_write rotate_secret` (C, K), `webhook_id`. No body.
- The old secret also signs for 24 hours (`previous_secret_expires_at`), so the receiver can switch over. A second rotate within that time is refused.
- Answer: the endpoint with the new `secret` (`secrets.md`).

### Delete

- Call: `webhooks_write delete` (C), `webhook_id`. Its pending deliveries are not sent.

## SSO connections (OIDC, SAML)

Layers: View settings and Change settings. Docs: https://docs.usepassflow.com/guides/authentication/set-up-sso-connection.

An SSO connection logs people in through a company's own identity provider. It is not a federated login: for a federated login with Google, use "Sign in with Google". These recipes need server v0.206.0 or newer (`project_status` shows the version). An older server has other fields for this: stop and say so.

A connection logs people in to an app only when all four are true:

- `enabled` is `true`, `status` is `verified` and `modes.broker` is `true` on the connection.
- `supports_sso` is `true` on the app. No field ties a connection to one app: each app with `supports_sso` takes every such connection.

Go through the recipes in this order: create, register at the provider, import the metadata (SAML only), verify, turn on SSO in the app, check. Do not put them in one plan: the person works at the provider in between, and you read the answer of `verify` before you turn on SSO.

### Create

- Read with: `connections_read list` (query `tenant_id` to narrow). For one company, find its tenant first.
- Call: `connections_write create` (C).
- Body for OIDC: `{"name": "Acme", "provider": "oidc", "protocol": "oidc", "tenant_id": "<tenant id>", "enabled": true, "modes": {"broker": true}, "issuer": "https://idp.acme.com", "upstream_oidc": {"client_id": "<client id>", "client_secret": "<client secret>"}, "domains": ["acme.com"]}`. The person makes the client at the provider first. In the chat, name `client_secret` and leave the value out (step 4 of `SKILL.md`).
- Body for SAML: `{"name": "Acme", "provider": "saml", "protocol": "saml", "tenant_id": "<tenant id>", "enabled": true, "modes": {"broker": true}, "domains": ["acme.com"]}`. The provider's values come with the metadata. The email is read from the NameID; when the provider sends it in an attribute, name that attribute in `"saml": {"email_attribute": "..."}`.
- `tenant_id`: the company. Left out, the connection serves the whole project, and its name shows on the login page of every app with `supports_sso`. `tenant_id`, `provider` and `protocol` never change later.
- `domains`: the company's email domains, each exact: `acme.com` does not cover `eu.acme.com`. A SAML connection without one passes `verify`, and still nobody can log in through it. A public mail domain such as `gmail.com` is refused.
- `jit.enabled` is true when left out, so first logins create users; send `"jit": {"enabled": false}` when the person does not want that.
- The body is decoded strictly: an unknown field is refused.
- Answer (201): the connection as a draft. A draft logs nobody in.

### Register Passflow at the identity provider

The person does this in the provider's console, with values from the answer or from `connections_read get`. Copy them as they are.

| Value | OIDC | SAML |
|---|---|---|
| `callback_url`: `https://<passflow host>/callback/sso/<connection id>` | Redirect URI | Assertion consumer service (ACS) URL |
| `sp_entity_id` | | SP entity ID |
| `saml_metadata_url` | | SP metadata URL, for a provider that reads it |

Each connection has its own `callback_url`. `/callback/federated/<provider>` is for federated logins only.

### Import SAML metadata

- Say first, for a connection in use: new values, such as a new certificate, put it back to `draft`, and nobody logs in through it until `verify` passes.
- Call: `connections_write import_saml_metadata` (C), `connection_id`. Body: `{"metadata_url": "https://..."}` or `{"metadata_xml": "<xml>"}`, from the provider. A `metadata_url` in the body of `create` only stores the address and imports nothing. From a client that can show Passflow's question, a document over 64 KB, with each `<`, `>` and `&` counted as six bytes, is refused: use `metadata_url`, or the admin panel when there is only a file.
- Check after: `connections_read get` shows `saml.idp_entity_id`, `saml.sso_url` and `saml.idp_certificates`.

### Make a new SP key

- Read with: `connections_read get`. `saml.sp_private_key_set` says whether a key is stored.
- Say first: it replaces a stored key and puts the connection back to `draft`, so nobody logs in through it until `verify` passes. The provider can need the new certificate.
- Call: `connections_write generate_saml_sp_key` (C), `connection_id`. No body.
- Answer: the connection, with the certificate in `saml.sp_certificate`, never the key.
- Check after: `connections_read get` shows the new `saml.sp_certificate`, and `status` `draft`.

### Verify

- Say first: it contacts an OIDC provider, with the stored credentials when there are any; for SAML it only reads `metadata_url`, when there is one. When all checks pass, a draft becomes verified: if it is enabled, people can log in through it in each app with `supports_sso`.
- Call: `connections_write verify`, `connection_id`.
- Answer: `{"ok", "checks": [{"name", "ok", "detail"}], "warnings"}`. `ok` `true`: `status` is now `verified`. Otherwise `detail` of each failed check says why, such as `issuer_mismatch`, `unreachable`, `client_rejected` or `no_usable_key`. An OIDC provider that does not sign with RS256 needs its algorithm in `signing_algs`.
- Warning `no_domains`: a Google connection without `domains` takes every Google organization that the client admits. Tell the person.

### Turn on SSO in an app

- Read with: `apps_read get`.
- Only for the person's own app, where people log in. An OAuth client never has `supports_sso`: its users log in with the login app, so turn SSO on there. Server v0.212.0 or newer refuses it on a client with 400 `error.api.app.client.login_setting`.
- Say first: every connection that is on then works in this app, not only the new one. An app with `supports_sso` and an empty `auth_strategies` takes only SSO.
- Call: `apps_write update` (C*), `app_id`. Body: `{"name": "<current name>", "supports_sso": true}`. Passflow asks.
- Optional `initiate_login_uri`: the app's page that starts a login. The login page of a connection sends people there after the login. Its origin must be the one of an `origins` or `redirect_urls` entry.
- An M2M app never takes SSO.

### Check

The person opens the login page of the connection in a private window and logs in as a test user of the provider: `https://<passflow host>/sso/<connection id>?appid=<app id>`. This is also the address to give the company, because a company's connection has no button on the app's own login page. `login_page` `false` closes the address, not the connection. If the login fails, use `passflow-mcp-activity` ("A company login fails" in its `references/events.md`).

### Change

- Read with: `connections_read get`.
- Say first: a new client ID, client secret, endpoint or SAML setting puts the connection back to `draft`, and nobody logs in through it until `verify` passes again. The issuer is fixed once a verify has passed.
- Call: `connections_write update` (C), `connection_id`. Body: the whole settings, as read, with your change. It replaces the stored settings; a secret left out keeps the stored one. `callback_url`, `sp_entity_id`, `saml_metadata_url`, `saml_logout_url` and `tenant_name` are read-only and ignored.

### Prove an email domain

No action does this. The person opens the connection on the SSO connections page of the admin panel, adds the TXT record shown under Email domains at the company's DNS provider, and chooses Check. The record is `_passflow-sso.<domain>` with the value `passflow-sso-connection=<connection id>`. From then on, while the connection is enabled, only a login through it makes a new account in that domain. The server's host must have turned the check on; otherwise it answers 501 `error.api.connection.domain_check_off`.

### Only SSO

- Read with: `connections_read get`.
- Say first what stops, and that a change that puts the connection back to `draft` then locks those people out until `verify` passes. Read https://docs.usepassflow.com/guides/authentication/sso-only with the person before the first switch.
- Call: `connections_write update` (C), as in Change, with one of these switches `true`:
  - `only_sso_all_users`: this connection becomes the only login of every app. Passwords, passkeys, federated logins and every other connection stop. Only for a connection without `tenant_id`.
  - `only_sso_domains`: people with an email in a proved domain log in only through this connection. It needs at least one proved domain.
- Either switch needs an enabled, verified connection and one login through it since it was last a draft. A connection with `domains` also needs `earlier_accounts`: `merge` links the account a person has at their next SSO login, `deactivate` blocks it then and makes a new one. With `merge` an account whose email is verified keeps its password and passkeys; one whose email is not verified loses its other logins, as in "Let an existing account in". For a proved domain the choice counts while both switches are off too. The person chooses; never choose for them.

### Let an existing account in

Without a choice in `earlier_accounts` that counts (see "Only SSO"), an SSO login does not open an account that has the person's email. If the account's email is verified, the login answers `error.sso.email.taken`. If it is not verified, the person gets a new account beside it.

- Read with: `users_read get`, and `connections_read get`: the email must be in `domains`. Note `email_verified` of the user.
- Say first, when `email_verified` is `false`: the next login through the connection verifies the email and removes every other way in: the password, passkeys, federated logins, phone number and second factors. They do not come back. With `email_verified` `true` the account keeps them.
- Call: `users_write update` (C*), `user_id`, body `{"connection_id": "<connection id>"}`. Passflow asks. The next login through the connection links the account.

### Delete

- Read with: `connections_read get`. `only_sso_all_users` `true`: the delete answers 409 until it is off.
- Call: `connections_write delete` (C), `connection_id`. Its people can no longer log in through it. Their accounts stay.

## Sign in with Google

Layers: View settings and Change settings. Docs: https://docs.usepassflow.com/guides/authentication/social-login/google.

### The Google OAuth client

Google has no API to create or edit OAuth clients. The person makes the client in the Google Cloud console (APIs & Services > Credentials > Create credentials > OAuth client ID > Web application) and enters the values below. `<passflow host>` is the Passflow address of the environment whose sign-in is set up. On Passflow Cloud, each environment has its own address, shown on the project card and the same as the issuer the app uses, and each can have its own custom domain. Once that environment's custom domain is live (the dialog names the environment, for example "Production runs on its domain"), both entries use the custom domain. The client needs a configured OAuth consent screen (Google Auth Platform); while it is in testing, only listed test users can sign in.

| Google field | Value | Passflow address | Custom domain |
|---|---|---|---|
| Authorized JavaScript origins | `https://<passflow host>` | `https://acme-x1y2.passflow.cloud` | `https://auth.acme.com` |
| Authorized redirect URIs | `https://<passflow host>/callback/federated/google` | `https://acme-x1y2.passflow.cloud/callback/federated/google` | `https://auth.acme.com/callback/federated/google` |

The origin is scheme and host only, plus a port if there is one: no path, no trailing slash. Google's account picker on the hosted login needs it, and the picker is on by default: without the origin, Google refuses the picker and the sign-in fails. Enter it on servers v0.194.0 to v0.195.5 too, where the picker is off until an admin turns it on. A person who cannot change the Google client saves `federated_credentials.google.redirect_only: true` instead (server v0.192.0 or newer), or switches "Always use Google's own sign-in page" on in the admin panel. Google shows the client secret once, and may take 5 minutes to a few hours to apply a new client.

### Save the client ID and secret

- Read with: `settings_read get`, and look at `federated_credentials.google`. `key` not empty: tell the person that a Google client is stored already and that every app on the server uses it, and ask which one they want. `redirect_uri` not empty: tell the person its value, because Passflow sends that callback to Google instead. When it ends in `/callback/federated/google` and the credential has no relay keys, the browser also opens the start of the sign-in on that host, at the same address with `/auth/federated/start/google` in place of `/callback/federated/google`. A proxy there passes both paths on to Passflow, with the query string and the cookies unchanged.
- Say first: the save restarts the server, and nobody else should change the settings meanwhile.
- Call: `settings_write update` (C).
- Body: the whole `federated_credentials` section as read, with google `key` set to the client ID and `secret` to the client secret. The section replaces the stored one whole: a body with only `google` deletes every other provider. Other masked values echoed exactly. Google's `managed` must not be `true` (the "Passflow shared app" switch of Passflow Cloud): with it, the save drops your key and secret. In the chat, name `secret` and leave the value out (step 4 of `SKILL.md`).
- Check after: `settings_read get` shows `key`, and `secret` masked.

### Turn Google on for the app

- Read with: `apps_read list` to find the app, then `apps_read get`. If `auth_strategies` already holds `{"type": "fim", "strategy": {"fim_type": "google"}}`, leave it as read: no call is needed.
- Call: `apps_write update` (C*), `app_id`.
- Body: `name` and the whole `auth_strategies` list as read, plus `{"type": "fim", "strategy": {"fim_type": "google"}}`.
- Check after: `apps_read get`.

### Check

The person signs in with Google themselves. `origin_mismatch`: the JavaScript origin is missing, and Google's account picker needs it. Two fixes: add the origin in Google, or go back to Google's own page. For the second, on server v0.192.0 or newer, save the `federated_credentials` section as above with google `redirect_only` set to `true`, or switch "Always use Google's own sign-in page" on in the admin panel; choose it when the person cannot change the Google client. `redirect_uri_mismatch`: the redirect URI is missing, or Google has not applied the client yet.

### Admin panel instead

Use it when nobody should see the secret in a tool call. Federated logins > switch Google on > open it > Key = client ID, Secret = client secret; leave Other and Redirect URI empty > Apply and restart server. On Passflow Cloud, leave the "Passflow shared app" switch off. Then Applications > the app > Auth strategies > Federated on > tick Google > Apply changes.

## Test email and SMS

Layer: Change settings.

- Email: `services_test email`, body `{"to": "<address>"}`. It sends the welcome template to that address through the project's email service.
- SMS: `services_test sms`, body `{"to": "<phone>", "message": "<text>"}`. It sends a real text.
- Use an address or number the person gave for this test. Say first that it sends real traffic.
