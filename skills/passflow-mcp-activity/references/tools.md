# The tools of the Passflow admin MCP

How a Passflow project is organised, then the 25 tools of the Passflow admin MCP server and the tools that Passflow Cloud adds. An older server lists fewer tools and actions. Each action of these tools is one admin API route, and `plan_run` runs several of them. A client shows each tool with its own prefix, in Claude Code `mcp__passflow__<tool>`.

This file is the same in every `passflow-mcp-*` skill.

## How a Passflow project is organised

Read this before you propose or create a project, an environment, an app or a tenant.

1. A project is one product with one pool of users. The team, customers, guests and admins of the product are all in the same project.
2. Another project is only for a completely different business. Never propose a second project to separate kinds of users, customers, regions, environments, apps or security levels. Use tenants, roles and apps.
3. An environment (dev, prod) is a copy of the project for testing or for live use. Passflow follows the product: find out which environments the product has and set up only those, their domains included. If you do not know, ask.
4. An app is one front end of the product where people log in, such as web or mobile. A machine-to-machine (M2M) app is an app too, and nobody logs in to it. An OAuth client (a third-party app) is not an app.
5. A tenant is one customer company or team inside the project. A person has one account and can be in several tenants, with different roles in each.
6. The product comes first: configure Passflow to fit it. If no setting can do what the product needs, say so and propose a change to Passflow. Never change the product's structure or weaken its security to fit Passflow.
7. To protect a powerful key, do not split the project. Invite people with the token of the logged-in member who manages the tenant (`POST /user/invite`), not with a management key. This needs a person who logged in through Passflow.

Point 7 also holds when the product's own server sends the invite: it uses the member's token. The member needs a Passflow token and a role that may manage the tenant (`security.management_roles`, by default owner and admin), and only an owner can invite an owner. A login through an SSO connection or a federated login of Passflow gives that token too. It does not help when the member logs in outside Passflow and holds no Passflow token, or when no person starts the invite.

## Arguments

- `action`: what to do. Required when a tool has several actions.
- `project`: the project id. Needed when the connection holds several projects; `projects_list` names them. A self-hosted server has one project, `default`. Passflow Cloud's account tools take their own arguments (see their section).
- Id arguments: each `{name}` in a path is an argument of that name (`user_id`, `tenant_id`, `app_id`, ...). Letters, digits, `_` and `-`, at most 128 characters. `user_id` and `job_id` take letters and digits only, and `index` one to six digits.
- `query`: an object of query parameters. Only the keys the action lists below.
- `body`: the admin API's JSON request body, an object or an array. Only on an action marked with a body.
- `data`: one piece of a file, as standard base64. Only on the `upload_chunk` actions.
- `confirm`: `true` only to repeat a call that answered `error.mcp.confirmation.required`, after the person's next message said yes in the chat (see Confirmation). Their original request is not the yes. Never on a first call.

## Answers

The answer is the admin API's JSON, as text and as structured content. An error answer is a tool error carrying the admin API's `error.id`.

**An answer with `bank_lock_request`** (the admin API's 202) is no error, but the change did not run. Bank lock protects the tenant: two approvers of the tenant must sign the change. Then a waiting time follows, in which the change can still be vetoed, and only after it Passflow makes the change. Until then nothing is changed or created, and no invite is sent. Say so, give the `id` of the request, and do not repeat the call: that makes a second request. Every `tenants_write` action but `create` can answer it, and `invites_write create` and `delete`.

## Layers

Each layer is one OAuth scope. `tools/list` shows only the tools of the layers the connection holds; a call to any other tool answers `error.mcp.layer.missing`. A write layer does not include its read layer.

| Scope | Connect screen | Starts | Tools |
|---|---|---|---|
| `mcp` | (always granted) | on | `projects_list`, `project_status`, `stats_read`, `user_activity_read` |
| `users:read` | View users | on | `users_read`, `tenants_read`, `invites_read`, `user_import_read`, `clients_read` |
| `users:write` | Change users | off | `users_write`, `user_2fa_recovery`, `tenants_write`, `invites_write`, `user_import_write`, `clients_write` |
| `settings:read` | View settings | on | `apps_read`, `settings_read`, `webhooks_read`, `connections_read` |
| `settings:write` | Change settings | off | `apps_write`, `settings_write`, `webhooks_write`, `connections_write`, `services_test` |
| `users:write` or `settings:write` | (no switch of its own) | | `plan_run` |

## Tools

**C**: Passflow asks the person before the action runs (see Confirmation). **C\***: it asks or not, depending on the call. The text under the table of the tool says when. No mark: the action runs at once. **K**: the answer holds a credential. Body "yes" means the action takes `body`.

### projects_list (mcp)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `list` | the connection itself, no project | | | | |

Answers `{projects: [{id, name}], layers, approved_by, approved_at, client: {id, name}, expires_at}`. `expires_at` is absent for a connection that lasts until disconnected.

### project_status (mcp)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `get` | `GET /version`, `/settings/errors` and `/health`, merged | | | | |

Answers `{project, version, settings_errors, storage}`. A part that fails is reported in its own field; the call fails only when all three fail. It answers while the settings are invalid. It cannot report the storage that holds MCP connections: when that one is down, `/mcp` answers 500 before any tool runs.

### stats_read (mcp)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `dashboard` | `GET /stats` | `period`, `app`, `app_id`, `from`, `to` | | | |
| `sso` | `GET /stats/sso` | `period`, `connection_id`, `from`, `to` | | | |
| `receipts` | `GET /stats/receipts` | `period` | | | |

`sso` (server v0.206.0 or newer) counts the logins through each SSO connection. Its `connection_id` is a `query` key, not an argument.

### user_activity_read (mcp)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `list` | `GET /users/{user_id}/logs` | `skip`, `limit` | | | |

### users_read (users:read)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `list` | `GET /users` | `search`, `email`, `skip`, `limit` | | | |
| `search` | `POST /users/search` | | yes | | |
| `token_preview` | `POST /apps/{app_id}/token-claims/preview` | | yes | | |
| `get` | `GET /users/{user_id}` | | | | |
| `sessions` | `GET /users/{user_id}/sessions` | | | | |
| `consents` | `GET /users/{user_id}/consents` | | | | |
| `devices` | `GET /users/{user_id}/active_devices` | | | | |
| `enrollments` | `GET /users/{user_id}/enrollments` | `type` | | | |
| `identities` | `GET /users/{user_id}/identities` | | | | |
| `tenants` | `GET /users/{user_id}/tenant` | | | | |
| `app_data` | `GET /users/{user_id}/app_data` | | | | |
| `additional_data` | `GET /users/{user_id}/additional_data` | | | | |
| `invalidation_status` | `GET /users/{user_id}/invalidation_status` | | | | |

`token_preview` shows, decoded and unsigned, the ID token, the access token and the UserInfo answer an app would give a user: body `{"user_id", "scopes", "resource"}`, where empty `scopes` use the app's `default_scopes` and `resource` is optional. It issues no token. On a server with an activity log, each preview of a known app and user is logged on the user. It does not run the app's sign-in hook, its claims function or the server's claim modules, so claims those add are missing from it.

### users_write (users:write)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `create` | `POST /users` | | yes | | |
| `update` | `PUT /users/{user_id}` | | yes | C* | |
| `block` | `PUT /users/{user_id}/block` | | | | |
| `unblock` | `PUT /users/{user_id}/unblock` | | | | |
| `verify_email` | `PUT /users/{user_id}/verify/email` | | | C | |
| `verify_phone` | `PUT /users/{user_id}/verify/phone` | | | C | |
| `set_app_data` | `PUT /users/{user_id}/app_data` | | yes | | |
| `set_additional_data` | `PUT /users/{user_id}/additional_data` | | yes | | |
| `add_identity` | `POST /users/{user_id}/identities` | | yes | C | |
| `reset_password_token` | `POST /token/reset_password` | | yes | C | K |
| `delete` | `DELETE /users/{user_id}` | | | C | |
| `revoke_sessions` | `DELETE /users/{user_id}/sessions` | | | C | |
| `revoke_session` | `DELETE /users/{user_id}/sessions/{session_id}` | | | C | |
| `invalidate_tokens` | `POST /users/{user_id}/invalidate` | | | C | |
| `revoke_consent` | `DELETE /users/{user_id}/consents/{app_id}` | | | C | |
| `detach_device` | `DELETE /users/{user_id}/devices/{device_id}` | | | C | |
| `disable_enrollment` | `PUT /users/{user_id}/enrollments/{enrollment_id}/disable` | | | C | |

`reset_password_token` sends no email; it answers the token to the caller.

`update` runs without a question when its body holds only plain fields and the connection also has `users:read`. The plain fields are `given_name`, `family_name`, `middle_name`, `nickname`, `picture`, `website`, `gender`, `birthday`, `timezone`, `locale`, `blocked` and `blocked_details`. Any other field asks, an unknown one too, and so does an empty body. So a new password asks, and so do `password_reset_required` and `password_change_forced`; `create` with any of them does not. An older server asks for more of these fields, or for all. `update` ignores a field it does not know, and the answer is still 200.

`block`, and in an `update` `blocked` `true`, a new `password`, or a replaced or removed `email` or `phone_number`, end the user's sessions. The new password and the changed address also make Passflow forget the user's trusted devices. `password_reset_required` or `password_change_forced` `true` refuses the password login until the password is reset or changed.

### user_2fa_recovery (users:write)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `bypass_code` | `POST /users/{user_id}/2fa/recovery/bypass-code` | | yes | C | K |
| `clear` | `POST /users/{user_id}/2fa/recovery/clear` | | yes | C | |
| `reset_link` | `POST /users/{user_id}/2fa/recovery/reset-link` | | yes | C | K |

Needs a connection approved after an AAL2 sign-in (the admin passkey). The administrator's recovery budget applies.

### tenants_read (users:read)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `get` | `GET /tenants/{tenant_id}` | | | | |
| `roles` | `GET /tenants/{tenant_id}/role` | | | | |
| `group` | `GET /tenants/{tenant_id}/group/{group_id}` | | | | |
| `invitations` | `GET /tenants/{tenant_id}/invitations` | `skip`, `limit` | | | |

There is no action that lists all tenants. A user's tenants come from `users_read tenants`.

### tenants_write (users:write)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `create` | `POST /tenants` | | yes | | |
| `update` | `PUT /tenants/{tenant_id}` | | yes | | |
| `create_role` | `POST /tenants/{tenant_id}/role` | | yes | C* | |
| `update_role` | `PUT /tenants/{tenant_id}/role/{role_id}` | | yes | C* | |
| `create_group` | `POST /tenants/{tenant_id}/group` | | yes | | |
| `update_group` | `PUT /tenants/{tenant_id}/group/{group_id}` | | yes | | |
| `add_user` | `POST /tenants/{tenant_id}/group/{group_id}/add` | | yes | C* | |
| `change_role` | `POST /tenants/{tenant_id}/group/{group_id}/change` | | yes | C* | |
| `delete` | `DELETE /tenants/{tenant_id}` | | | C | |
| `delete_role` | `DELETE /tenants/{tenant_id}/role/{role_id}` | | | C | |
| `delete_group` | `DELETE /tenants/{tenant_id}/group/{group_id}` | | | C | |
| `remove_user` | `DELETE /tenants/{tenant_id}/user/{user_id}` | | | C | |
| `remove_roles` | `POST /tenants/{tenant_id}/group/{group_id}/remove_roles` | | yes | C | |

`add_user` asks when `role` is `owner` or `admin`, and `change_role` when `roles` holds one of them, in any group. `change_role` also asks when `roles` is empty or missing, because that takes the user out of the group, and out of the tenant when it was their last group. `create_role` and `update_role` ask when `name` is `owner` or `admin`. The four also ask when the body holds a field that they do not take, or one with a capital letter. Every other call of them runs without a question. Passflow looks at these two names only: another role that `security.management_roles` names, or that has power in the product, does not ask. A login with such a management role can make people `admin` through the product, but not `owner`. Taking `owner` or `admin` away with `change_role` does not ask when the new list holds only other roles. A new name for the role `owner` or `admin` does not ask, unless it is one of these two names. `create_group` does not ask either, and it makes no person whom you name the owner. Always send `"no_owner": true`. On servers before v0.214.0 the call without it can answer 500 and still make the group.

`change_role` sets the user's only roles in the group; an empty list, or a body without `roles`, takes the user out of it. `change_role`, `remove_roles` and `remove_user` end the member's sessions, `update_role` and `delete_role` those of all who hold the role, and `delete_group` and `delete` those of all members.

### invites_read (users:read)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `list` | `GET /invites` | `tenant`, `group`, `skip`, `limit`, `withArchived` | | | |
| `get` | `GET /invites/{invite_id}` | | | | |

Invite tokens are not shown.

### invites_write (users:write)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `create` | `POST /invites` | | yes | C* | K |
| `delete` | `DELETE /invites/{invite_id}` | | | C | |

`app_id` is the project's own app that takes the invite, never an OAuth client. `create` asks when `role` is `owner` or `admin`, in any group, and when the body holds a field that it does not take, or one with a capital letter. Every other call of it runs without a question. An invite that names no role takes the tenant's default role: `user`, else `guest`, else another role, never `owner` or `admin`. That other role can have power in the product. When the tenant has no such role, `create` answers 400 `error.invalid.invite.token.bad.invitee` and makes no invite: name a role. With `send_to_email` the answer holds the link too. An account that signs up with that link holds the invited address as verified, although nobody opened the email, unless another account has already verified that address.

### user_import_read (users:read)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `jobs` | `GET /connections/{connection_id}/jobs` | | | | |
| `job` | `GET /connections/{connection_id}/jobs/{job_id}` | | | | |
| `project_jobs` | `GET /users/import/jobs` | | | | |
| `project_job` | `GET /users/import/jobs/{job_id}` | | | | |

The user import jobs of a sign-in connection, and with `project_` those that import straight into the project. No row content is shown.

### user_import_write (users:write)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `create` | `POST /connections/{connection_id}/import` | | yes | | |
| `reconcile` | `POST /connections/{connection_id}/reconcile` | | yes | | |
| `upload_chunk` | `PUT /connections/{connection_id}/jobs/{job_id}/chunks/{index}` | | `data` | | |
| `start` | `POST /connections/{connection_id}/jobs/{job_id}/start` | | | | |
| `resume` | `POST /connections/{connection_id}/jobs/{job_id}/resume` | | | | |
| `cancel` | `POST /connections/{connection_id}/jobs/{job_id}/cancel` | | | | |
| `project_create` | `POST /users/import` | | yes | | |
| `project_reconcile` | `POST /users/reconcile` | | yes | | |
| `project_upload_chunk` | `PUT /users/import/jobs/{job_id}/chunks/{index}` | | `data` | | |
| `project_start` | `POST /users/import/jobs/{job_id}/start` | | | | |
| `project_resume` | `POST /users/import/jobs/{job_id}/resume` | | | | |
| `project_cancel` | `POST /users/import/jobs/{job_id}/cancel` | | | | |

Imports users from a Passflow JSON Lines file, or checks a file against the users already imported. `create` or `reconcile` declares the file, `upload_chunk` sends it in pieces of 262144 bytes (the last may be shorter), `start` runs the job. Every piece passes through the agent, so this suits a file of a few MiB at most.

An import into a connection needs that connection's import mode on (`connections_write` `update`, `modes.import`); with it off Passflow answers `error.api.migration.import_mode_off`. A `reconcile` needs no import mode and writes no user. The `project_` actions need no connection and no import mode, and the users they import get no sign-in connection.

### clients_read (users:read)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `list` | `GET /clients/{type}` | `search`, `owner_user_id`, `cursor`, `limit` | | | |
| `get` | `GET /clients/{type}/client` | `client_id` (required) | | | |
| `sessions` | `GET /clients/{type}/client/sessions` | `client_id` (required), `cursor`, `limit` | | | |
| `logs` | `GET /clients/{type}/client/logs` | `client_id` (required), `cursor`, `limit` | | | |
| `tokens` | `GET /clients/dcr/initial-access-tokens` | `owner_user_id`, `cursor`, `limit` | | | |

The OAuth clients that no administrator set up. `type` is `dcr` for a client that registered itself, or `cimd` for a client identified by the URL of its client metadata document. `client_id` goes in `query`, not in the path, because a `cimd` client's id is a URL. A client's name and redirect URIs are what the client reported about itself, not proof of who runs it. `tokens` lists the initial access tokens for registration, never their values. The settings that all clients of a type share are on the apps `passflow_profile_dcr` and `passflow_profile_cimd` (`apps_read` `get`).

### clients_write (users:write)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `set_active` | `PATCH /clients/{type}/client` | `client_id` (required) | yes | | |
| `delete` | `DELETE /clients/{type}/client` | `client_id` (required) | | C | |
| `end_sessions` | `DELETE /clients/{type}/client/sessions` | `client_id` (required) | | C | |
| `create_token` | `POST /clients/dcr/initial-access-tokens` | | yes | | K |
| `revoke_token` | `DELETE /clients/dcr/initial-access-tokens/{jti}` | | | C | |

`set_active` takes `{"active": false}` to turn a client off and `{"active": true}` to turn it on. Turning a client off, `end_sessions` and `delete` each end every user's sessions on it. `delete` removes a `dcr` client for good. For a `cimd` client it only forgets a pasted document and does not stop sign-ins: turn that client off instead. `create_token` answers an initial access token once; its optional body holds `label`, `owner_user_id`, `expires_in_seconds` and `max_uses`. `revoke_token` takes the `jti` that `clients_read` `tokens` lists.

### apps_read (settings:read)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `list` | `GET /apps` | `search`, `kind` | | | |
| `get` | `GET /apps/{app_id}` | | | | |
| `secret` | `GET /apps/{app_id}/secret` | | | C | K |
| `m2m_list` | `GET /m2m-apps` | `tenant_id` | | | |
| `m2m_get` | `GET /m2m-apps/{app_id}` | | | | |
| `login_style` | `GET /apps/{app_id}/login_style` | | | | |
| `two_factor_settings` | `GET /apps/{app_id}/2fa-settings` | | | | |
| `token_function` | `GET /apps/{app_id}/token-function` | | | | |
| `token_claim_catalogue` | `GET /token-claims/catalogue` | | | | |

`list` leaves out the M2M apps. It also shows the OAuth clients that an administrator registered: `oidc_settings.first_party` is `false` there, and such an entry is not an app. `kind` (server v0.212.0 or newer) narrows the list: `app` to the project's own apps, `client` to those clients.

`token_function` answers the app's TypeScript function that adds claims to its tokens, and whether it is enabled. `token_claim_catalogue` lists the claims an app's claim lists may name, with the scope that releases each; it answers while the settings are invalid.

### apps_write (settings:write)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `create` | `POST /apps` | | yes | C* | K |
| `update` | `PUT /apps/{app_id}` | | yes | C* | |
| `m2m_update` | `PUT /m2m-apps/{app_id}` | | yes | | |
| `set_login_style` | `PUT /apps/{app_id}/login_style` | | yes | C | |
| `set_two_factor_settings` | `PUT /apps/{app_id}/2fa-settings` | | yes | C | |
| `set_token_function` | `PUT /apps/{app_id}/token-function` | | yes | C | |
| `m2m_create` | `POST /m2m-apps` | | yes | C | K |
| `rotate_secret` | `POST /apps/{app_id}/secret/rotate` | | | C | K |
| `m2m_rotate_secret` | `POST /m2m-apps/{app_id}/rotate-secret` | | | C | K |
| `clear_secret` | `DELETE /apps/{app_id}/secrets/{secret_name}` | | | C | |
| `delete` | `DELETE /apps/{app_id}` | | | C | |
| `m2m_delete` | `DELETE /m2m-apps/{app_id}` | | | C | |

`create` and `update` run without a question when the body holds only plain fields. This rule also holds for an `update` of an OAuth client that an administrator registered, and of `passflow_profile_dcr` and `passflow_profile_cimd`, whose settings every client of that type follows. A client and these two profiles keep no login settings (server v0.212.0 or newer), because people log in to a client with one of the project's own apps. So every `create` or `update` of one clears its `auth_strategies`, `bot_mode` and other login settings. A save that turns on a required second factor, `supports_sso` or a sign-in hook event other than `token_claims` there answers 400 `error.api.app.client.login_setting`, and so do `set_login_style` and `set_two_factor_settings`. Change these on the app where people log in. Plain with any value are `name`, `description` and `bot_mode`, which turns bot protection on or off. `type` is plain only in a `create`: in an `update`, a changed type can end the need for the client secret. The lists `auth_strategies` (the login methods), `redirect_urls` and `origins` are plain when they hold at least one entry: `[]` and `null` ask. In the two address lists, every address must also be local: `http` or `https` on `localhost`, `127.0.0.1` or `[::1]`. A name under `.localhost` and a mobile app's own scheme (`myapp://callback`) ask. Every other field asks, also when its value is `null`. So `active`, `anti_bot`, `login_app_theme`, `login_app_settings`, `screens`, `sign_in_hooks`, `two_factor_settings`, `auth_assurance`, `oidc_settings`, `token_claims` and the registration settings ask. A new app is always on, so leave `active` out of a `create`. In an `update`, send `name` and only the members that change, each list whole: a member you leave out keeps its stored value, and a list you send replaces the stored one. So a list with only local addresses can take the public ones away without a question. A stored public address asks too when you send it back unchanged.

`screens` (server v0.212.0 or newer) says which sign-in, sign-up, reset and invite screens the app shows itself; the hosted login shows the others. `login_app_settings` holds the app's page for magic links, and on an older server those for reset and invite too. Leave both out unless the person wants to change them. `null` takes all of a block's pages away, so say that first. An app's claim lists are the member `token_claims` of `update`, with the lists `id_token` and `access_token` and the switch `access_token_claims_parameter`. `set_token_function` takes `{"source", "enabled"}`, both required; `update` never changes the function. An enabled function that fails gives no tokens, so nobody can log in to that app. `supports_sso` (server v0.206.0 or newer) says whether the app takes logins through the SSO connections, and `initiate_login_uri` is the app's page that starts a login.

### settings_read (settings:read)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `get` | `GET /settings` | | | | |
| `schema` | `GET /settings/schema` | | | | |
| `oidc` | `GET /oidc/settings` | | | | |
| `email_templates` | `GET /email_templates` | `locale`, `app_id` | | | |

`get` answers the settings with secrets masked. While the settings are invalid, everything but `email_templates` still answers.

### settings_write (settings:write)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `update` | `PUT /settings` | | yes | C | |
| `update_oidc` | `PUT /oidc/settings` | | yes | C | |
| `save_email_template` | `POST /email_templates` | | yes | C | |
| `reset_email_template` | `DELETE /email_templates` | `locale`, `app_id`, `template_type` (required) | | C | |

`update` changes only the top-level sections the body carries; every other section stays as stored. `login_app_id` on a resource of the `oidc` section (server v0.212.0 or newer) is the project's own app that people log in with for that resource, whichever OAuth client asks. It decides how they log in, not who may enter. Passflow refuses a save that sets it to anything but one of the project's own apps that is on and is not an M2M app. Left out, it keeps its stored value as long as the resource keeps its `uri`, so send it when you change the `uri`. `""` clears it. `app_screens_off` `true` in the `login_web_app` section makes the hosted login show every screen, also for an app with its own `screens`, and Passflow then refuses a new or changed `screens` block; left out, it keeps its stored value.

### webhooks_read (settings:read)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `list` | `GET /webhooks` | | | | |
| `get` | `GET /webhooks/{webhook_id}` | | | | |
| `event_types` | `GET /webhooks/event_types` | | | | |
| `deliveries` | `GET /webhooks/{webhook_id}/deliveries` | `limit`, `cursor` | | | |

Secrets are not shown.

### webhooks_write (settings:write)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `create` | `POST /webhooks` | | yes | C | K |
| `update` | `PUT /webhooks/{webhook_id}` | | yes | C | |
| `test` | `POST /webhooks/{webhook_id}/test` | | | | |
| `rotate_secret` | `POST /webhooks/{webhook_id}/rotate_secret` | | | C | K |
| `delete` | `DELETE /webhooks/{webhook_id}` | | | C | |

`encryption` `"off"` sends the payload readable: choose it only when the person asks for it. An `update` sends the whole endpoint, so send the stored `encryption` and `encryption_key` again, `"off"` too. Left out, `encryption` becomes `"jwe"`, and the save can fail for a missing key.

### connections_read (settings:read)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `list` | `GET /connections` | `tenant_id` | | | |
| `get` | `GET /connections/{connection_id}` | | | | |

SSO connections (OIDC, SAML): login through a company's own identity provider. Secrets are not shown. An answer also has the values to register at that provider: `callback_url`, and for SAML `sp_entity_id`, `saml_metadata_url` and `saml_logout_url`.

### connections_write (settings:write)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `create` | `POST /connections` | | yes | C | |
| `update` | `PUT /connections/{connection_id}` | | yes | C | |
| `import_saml_metadata` | `POST /connections/{connection_id}/saml/metadata` | | yes | C | |
| `generate_saml_sp_key` | `POST /connections/{connection_id}/saml/sp-key` | | | C | |
| `verify` | `POST /connections/{connection_id}/verify` | | | | |
| `delete` | `DELETE /connections/{connection_id}` | | | C | |

`import_saml_metadata` takes `{"metadata_url"}` or `{"metadata_xml"}` and fills the identity provider's values of a SAML connection. `generate_saml_sp_key` makes Passflow's SP key pair, replacing a stored one, and answers the certificate, never the key. A new key always puts the connection back to `draft`, and the provider can need the new certificate. A SAML connection without `domains` passes `verify`, and still nobody can log in through it. An `update` that leaves out `login_page`, `only_sso_all_users`, `only_sso_domains` or `earlier_accounts` keeps the stored value (server v0.206.0 or newer). No action checks an email domain by DNS: that is in the admin panel.

### services_test (settings:write)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `email` | `POST /services/test/email` | | yes | | |
| `sms` | `POST /services/test/sms` | | yes | | |

`email` sends the welcome template through the project's email service. `sms` sends a real text.

## Passflow Cloud's account tools

On Passflow Cloud a connection to the account has tools of the host too. Your client's tool list says which ones you have and what they take. `organization_projects create` takes no `project`. The other actions of these tools that change something always need it, also when the connection holds one project. Here `project` is the project key, such as `shop-eu`, not `shop-eu/prod`.

| Tool | Action | C |
|---|---|---|
| `organization_projects` | `create` | |
| `organization_projects` | `archive` | C |
| `organization_environments_write` | `create` | |
| `organization_environments_write` | `archive`, `provision` | C |
| `organization_domains_write` | `check` | |
| `organization_domains_write` | `add`, `remove` | C |

`organization_projects create` runs without a question. Read points 1 and 2 above first: a second project is only for a completely different business. Every new project gets the environments prod and dev, so nobody creates them.

**`organization_domains_write add` and `remove` need a yes in the chat before the call.** Both take `environment`, for prod too, and `may_reset_passkeys`, which says that the person was told and agreed. Only `true` is accepted. So tell the person that the environment's sign-in address changes and that the passkeys its users have stop working, and wait for a yes. Only then send `may_reset_passkeys: true`. Passflow's own question still follows. That yes is only for `may_reset_passkeys`: if the call answers `error.mcp.confirmation.required`, show the exact call and wait for a new yes. No other action needs a yes in the chat before its first call. After that error, every action needs one (Confirmation, point 3).

## Credential answers

The 12 actions marked K. The audit records that the answer held a credential, never its value.

| Tool | Action | Field with the credential |
|---|---|---|
| `users_write` | `reset_password_token` | `token` |
| `user_2fa_recovery` | `bypass_code` | `code` |
| `user_2fa_recovery` | `reset_link` | `link` |
| `invites_write` | `create` | `link`, `invitation.token` |
| `clients_write` | `create_token` | `token` |
| `apps_read` | `secret` | `secret` |
| `apps_write` | `create` | `secret` |
| `apps_write` | `rotate_secret` | `secret` |
| `apps_write` | `m2m_create` | `client_secret` |
| `apps_write` | `m2m_rotate_secret` | `client_secret` |
| `webhooks_write` | `create` | `secret` |
| `webhooks_write` | `rotate_secret` | `secret` |

## Plans

`plan_run` runs a list of actions after one question. It is there only on a connection with `users:write` or `settings:write`, and each action still needs its own layer. An older server does not have it.

1. `actions` holds up to 30 entries. Each one is `{"tool": "webhooks_write", "arguments": {"action": "create", "body": {...}}}`: the arguments of a single call, without `project` and `confirm`. An action that takes a `body` needs one here, `{}` too: a single call fills it in, a plan does not. `project` stands once, beside `actions`. At least one action must be one that asks on its own with these arguments, and the plan then asks once, for the whole list. A list in which none asks is refused, and nothing runs: call each action on its own. A `from_action` in an argument that decides whether an action asks counts as asking.
2. A plan can hold actions that delete, remove or replace something. The question marks these with "(deletes)": every route that starts with `DELETE` in the tables above, `users_write set_app_data`, `set_additional_data`, `add_identity` and `invalidate_tokens`, `tenants_write remove_roles`, `change_role` with an empty or missing list, and `connections_write update`. Mark each one in your text too, and say what goes. A `DELETE` takes no `from_action`, so write its ids out. The others take one only in an id argument, never in `body`. No mark does not mean that nothing is lost. An update can also clear what it sends empty or leaves out, and a `change_role` whose list leaves a role out takes that role away: say so in your text.
3. `user_2fa_recovery`, `clients_write` (its `delete` too), `services_test`, `projects_list`, `project_status`, `plan_run` itself and Passflow Cloud's account tools are refused in a plan: call them alone. Also leave out every tool that the client itself would ask about or refuse, in Claude Code one under `ask` or `deny`. The server takes such a tool, but the client sees only `plan_run`, so its own question for that tool would not come.
4. An id argument, or a text in `query` or `body`, can take the new id of something that an earlier step made: `{"from_action": 1, "field": "id"}`. Point 2 limits this for the marked actions. `field` can be a path with dots. The new id stands in `id` after `users_write create`, `apps_write create`, `webhooks_write create`, `connections_write create` and `tenants_write create_group`; in `app.id` after `m2m_create`; in `invitation.id` after `invites_write create`; and in `tenant_id` after `tenants_write create`, with its first group in `groups.0.id`. Every other step and every other path is refused before the question, a secret too. So a plan cannot use the id of a role that it makes: `role` and `roles` take a role's name, so write the name itself. Nor can it start an import job that it creates: use single calls. If the answer has no id at the path, the plan stops there.
5. The server checks every entry first. One wrong entry refuses the whole plan, and nobody is asked. Then the person sees the whole list and has 10 minutes to answer.
6. After the yes the actions run in order, with exactly the values shown. The plan stops at the first error, when bank lock holds a step, when `connections_write verify` answers `"ok": false`, and it starts no step more than 20 seconds after the first one began. The steps left are then `not_run`. A plan that stopped answers a tool error, but its steps marked `done` did run. The answer gives each step a `status`: `done`, `held` (bank lock), `failed` or `not_run`. Nothing is undone.
7. `settings_write update` and `update_oidc` restart the server, so one of them can stand only as the last step, and a plan holds at most one.
8. If no answer arrives, or an error without `steps` after the yes, some steps can have run. Read what exists before you send anything again, and for a user also `user_activity_read list`.
9. A client that cannot show the question gets `error.mcp.confirmation.required`, as for a single call. Show the whole list and end your turn. Only after the person's next message says yes, send the same plan with `confirm: true` beside `actions`. If the error is `error.mcp.confirmation.question.required` instead, `confirm: true` does not help: follow "Errors".

## Confirmation

1. An action marked C runs only after the person's yes, to its own call or to a plan that holds it. `users_write update` (C\*) needs one unless its body holds only plain fields and the connection also has `users:read` (see `users_write`). `apps_write create` and `update` (C\*) need one unless the body holds only plain fields (see `apps_write`). `tenants_write create_role`, `update_role`, `add_user` and `change_role`, and `invites_write create` (C\*) need one when the call names the role `owner` or `admin`, or holds a field that the action does not take, and `change_role` also when its list is empty or missing (see `tenants_write` and `invites_write`). The server checks in this order: layer, action and argument names, project, the id, `query` and `body` checks, confirmation, then the admin call. A call that fails an earlier check is never asked about.
2. A client on MCP protocol `2026-07-28` or later that declared form elicitation gets one yes-or-no question: `Client "<name>" asks to run <tool> <action> in project "<project>".` For an update a second line says: `An update can also clear what it sends empty or leaves out.` Below it stands one field per argument, a password in the body too. A value over 1,900 characters is split into numbered parts. A value that the person changes in a field counts for nothing: the call runs with the arguments you sent. For another value they answer no, and you make a new call. For a plan the question says how many actions run, has the same line when one of them is an update, and says how many of them give the role `owner` or `admin`, read or change a secret, or delete something. It then has one numbered field per action with its arguments, and the title marks such an action. An object that the call names only by its id stands there without its name, and a client can cut a long value. So your text in the chat comes first (step 4 of `passflow-mcp-manage`). A no always stops the call. A `confirm` argument counts for nothing there.
3. Any other client cannot show the question, so the call answers `error.mcp.confirmation.required` (point 4 names the exception) and nothing runs. The answer is the same when the person refused or closed the question. Show the person the exact call in the chat, with a secret value left out and its field named, and end your turn. The person's original request is not the yes. Only after their next message says yes, make the same call once more with `confirm: true`. One yes covers only the actions you showed. Never send it on a first call. Step 4 of `passflow-mcp-manage` has the whole rule.
4. Once a client that can be asked has called any tool on a connection, that connection confirms only by the question, for good. From a client that does not offer the question, a call that asks then answers `error.mcp.confirmation.question.required`, with `confirm: true` or without it.
5. One confirmation covers the same tool, action, project and arguments for one minute. For a plan it covers exactly that list, and the person has 10 minutes to answer. Nothing records that it was used: a repeated app or M2M rotate rotates again. A repeated create makes a second object. A webhook rotate while the previous secret is still valid (24 hours) is refused with `error.api.webhook.rotation_pending`.
6. The question, also the one for a plan, holds at most 64 KB of arguments in total, with each `<`, `>` and `&` counted as six bytes. From a client that can show it, an action that asks is refused with more. `confirm: true` from any other client has no such limit.
7. An older server asks before more actions. The steps are the same: call without `confirm`, and follow `error.mcp.confirmation.required`. `confirm` on an action that does not ask is ignored; an older server refuses it with `error.mcp.argument.invalid`.

## Errors

| Error id | Text | What to do |
|---|---|---|
| `error.mcp.layer.missing` | This connection does not have the %s permission. Connect the client again and turn it on. | Reconnect with that layer on. |
| `error.mcp.confirmation.required` | This action runs only after the person says yes. If the client asks them, they answer there. If the client cannot ask, the person's original request is not the yes: show them every action with its arguments and end your turn. Call again with confirm set to true only after their next message says yes. One yes covers only the actions you showed. | Nothing ran. Follow Confirmation, point 3. |
| `error.mcp.confirmation.question.required` | Nothing was changed. This connection confirms actions only by asking you in the client, and this client did not offer to ask. Reconnect Passflow in your client and try again, or make this change in the admin panel. | Nothing ran. Ask the person to reconnect Passflow in the client, with the same approval: in Claude Code, `/mcp`, `passflow`, Reconnect. Then send the same call again, never with `confirm: true`. |
| `error.mcp.confirmation.too.long` | The arguments of this action are over %d bytes, too long to show for a confirmation. Make this change in the admin panel. | Use the admin panel. A plan that is too long answers `error.mcp.plan.too.long`. |
| `error.mcp.plan.nothing.asks` | None of these actions needs an approval. Call each one on its own. | Nothing ran. Make single calls, without `confirm`. |
| `error.mcp.plan.actions` | A plan takes 1 to %d actions. | Nothing ran and nobody was asked. Split the list. |
| `error.mcp.plan.entry.tool` | Action %d of the plan: a plan runs no tool with the name %s. Check the name, and call a tool that takes no project, project_status or plan_run alone. | Nothing ran and nobody was asked. Fix the name, or call that tool alone. |
| `error.mcp.plan.entry.argument` | Action %d of the plan: the argument %s is invalid. | Nothing ran and nobody was asked. Fix that argument: also a missing `body`, or `project` or `confirm` inside an entry. |
| `error.mcp.plan.entry.layer` | Action %d of the plan: this connection does not have the %s permission. Connect the client again and turn it on. | Nothing ran and nobody was asked. Reconnect with that layer on. |
| `error.mcp.plan.entry.alone` | Action %d of the plan: %s does not run in a plan. Call that action alone. | Nothing ran and nobody was asked. Take the action out of the plan and call it alone. |
| `error.mcp.plan.entry.last` | Action %d of the plan: %s restarts the server. Put it last in the plan, or call it alone. | Nothing ran and nobody was asked. Move the action to the end. A second one of this kind gets its own call. |
| `error.mcp.plan.entry.reference` | Action %d of the plan: a reference takes only the id of what an earlier action made. from_action must be the number of an earlier action that the description of plan_run lists with a new id, and field one of the paths there. | Nothing ran and nobody was asked. See Plans, point 4. |
| `error.mcp.plan.entry.path` | Action %d of the plan: the new ids of %s stand at these paths of its answer: %s. Name one of them in field. | Nothing ran and nobody was asked. Use one of the paths that the text names. |
| `error.mcp.plan.entry.deletes` | Action %d of the plan: %s removes or replaces something. A delete takes no from_action; any other such action takes it only in an id argument. Write every other value out. | Nothing ran and nobody was asked. See Plans, point 2. |
| `error.mcp.plan.too.long` | The arguments of this plan are over %d bytes, too long to show for a confirmation. Split it into several plans. | Nothing ran and nobody was asked. Send smaller plans, each with at least one action that asks, and make the other calls one by one. |
| `error.mcp.plan.reference.empty` | Action %d of the plan did not run: the answer of action %d has no id at %s. | It stands in a step of a plan that ran. The steps before it are done. Read what exists, then send only what is left. |
| `error.mcp.project.required` | This connection has several projects. Name one in the project argument. | Pass `project`. |
| `error.mcp.project.not.allowed` | You cannot connect an agent to one of the chosen projects. | Pick other projects on the connect screen. |
| `error.mcp.project.no.access` | You no longer administer this project, or it no longer exists. | Check `projects_list`; connect again. |
| `error.mcp.argument.invalid` | The argument %s is invalid. | Fix that argument: an id pattern, a query key the action does not take, or `body` on an action without one. An older server answers it for `confirm` on an action that does not ask. |
| `error.mcp.request.invalid` | The connect request is invalid, has expired or was made at another address. Start connecting again from the client. | Start the connect again from the client. |
| `error.mcp.no.project` | There is no project here you can connect an agent to. | The signed-in admin has no project to connect. |
| `error.mcp.lifetime.invalid` | Choose how long the connection lasts: 1 hour, 1 day, 7 days, 30 days or until disconnected. | Pick a lifetime on the connect screen. |

While the settings are invalid, only the reads the config-error gate leaves open answer. Every write is refused with the settings error. An action marked C or C\* can ask the person first and is refused then, so do not call it. Fix the settings in the admin panel. Passflow Cloud's account tools do not depend on these settings.
