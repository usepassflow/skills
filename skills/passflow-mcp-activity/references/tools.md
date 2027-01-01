# The tools of the Passflow admin MCP

The 24 tools of the Passflow admin MCP server. An older server lists fewer tools and actions. Each action is one admin API route. A client shows each tool with its own prefix, in Claude Code `mcp__passflow__<tool>`.

This file is the same in every `passflow-mcp-*` skill. It holds facts only.

## Arguments

- `action`: what to do. Required when a tool has several actions.
- `project`: the project id. Needed when the connection holds several projects; `projects_list` names them. A self-hosted server has one project, `default`.
- Id arguments: each `{name}` in a path is an argument of that name (`user_id`, `tenant_id`, `app_id`, ...). Letters, digits, `_` and `-`, at most 128 characters. `user_id` and `job_id` take letters and digits only, and `index` one to six digits.
- `query`: an object of query parameters. Only the keys the action lists below.
- `body`: the admin API's JSON request body, an object or an array. Only on an action marked with a body.
- `data`: one piece of a file, as standard base64. Only on the `upload_chunk` actions.
- `confirm`: `true` confirms a confirmed action. Only on a confirmed action; on any other it is an invalid argument.

The answer is the admin API's JSON, as text and as structured content. An error answer is a tool error carrying the admin API's `error.id`.

## Layers

Each layer is one OAuth scope. `tools/list` shows only the tools of the layers the connection holds; a call to any other tool answers `error.mcp.layer.missing`. A write layer does not include its read layer.

| Scope | Connect screen | Starts | Tools |
|---|---|---|---|
| `mcp` | (always granted) | on | `projects_list`, `project_status`, `stats_read`, `user_activity_read` |
| `users:read` | View users | on | `users_read`, `tenants_read`, `invites_read`, `user_import_read`, `clients_read` |
| `users:write` | Change users | off | `users_write`, `user_2fa_recovery`, `tenants_write`, `invites_write`, `user_import_write`, `clients_write` |
| `settings:read` | View settings | on | `apps_read`, `settings_read`, `webhooks_read`, `connections_read` |
| `settings:write` | Change settings | off | `apps_write`, `settings_write`, `webhooks_write`, `connections_write`, `services_test` |

## Tools

**C**: confirmed (runs only when confirmed). **K**: the answer holds a credential. Body "yes" means the action takes `body`.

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
| `create` | `POST /users` | | yes | C | |
| `update` | `PUT /users/{user_id}` | | yes | C | |
| `block` | `PUT /users/{user_id}/block` | | | C | |
| `unblock` | `PUT /users/{user_id}/unblock` | | | C | |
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

`update` runs without a confirmation when its body holds only plain fields and the connection also has `users:read`. The plain fields are `given_name`, `family_name`, `middle_name`, `nickname`, `picture`, `website`, `gender`, `birthday`, `timezone` and `locale`. With any other field in the body it is confirmed. An older server asks for more of these fields, or for all. `update` ignores a field it does not know, and the answer is still 200.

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
| `update` | `PUT /tenants/{tenant_id}` | | yes | C | |
| `create_role` | `POST /tenants/{tenant_id}/role` | | yes | C | |
| `update_role` | `PUT /tenants/{tenant_id}/role/{role_id}` | | yes | C | |
| `create_group` | `POST /tenants/{tenant_id}/group` | | yes | C | |
| `update_group` | `PUT /tenants/{tenant_id}/group/{group_id}` | | yes | C | |
| `add_user` | `POST /tenants/{tenant_id}/group/{group_id}/add` | | yes | C | |
| `change_role` | `POST /tenants/{tenant_id}/group/{group_id}/change` | | yes | C | |
| `delete` | `DELETE /tenants/{tenant_id}` | | | C | |
| `delete_role` | `DELETE /tenants/{tenant_id}/role/{role_id}` | | | C | |
| `delete_group` | `DELETE /tenants/{tenant_id}/group/{group_id}` | | | C | |
| `remove_user` | `DELETE /tenants/{tenant_id}/user/{user_id}` | | | C | |
| `remove_roles` | `POST /tenants/{tenant_id}/group/{group_id}/remove_roles` | | yes | C | |

### invites_read (users:read)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `list` | `GET /invites` | `tenant`, `group`, `skip`, `limit`, `withArchived` | | | |
| `get` | `GET /invites/{invite_id}` | | | | |

Invite tokens are not shown.

### invites_write (users:write)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `create` | `POST /invites` | | yes | C | K |
| `delete` | `DELETE /invites/{invite_id}` | | | C | |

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
| `start` | `POST /connections/{connection_id}/jobs/{job_id}/start` | | | C | |
| `resume` | `POST /connections/{connection_id}/jobs/{job_id}/resume` | | | C | |
| `cancel` | `POST /connections/{connection_id}/jobs/{job_id}/cancel` | | | | |
| `project_create` | `POST /users/import` | | yes | | |
| `project_reconcile` | `POST /users/reconcile` | | yes | | |
| `project_upload_chunk` | `PUT /users/import/jobs/{job_id}/chunks/{index}` | | `data` | | |
| `project_start` | `POST /users/import/jobs/{job_id}/start` | | | C | |
| `project_resume` | `POST /users/import/jobs/{job_id}/resume` | | | C | |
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
| `set_active` | `PATCH /clients/{type}/client` | `client_id` (required) | yes | C | |
| `delete` | `DELETE /clients/{type}/client` | `client_id` (required) | | C | |
| `end_sessions` | `DELETE /clients/{type}/client/sessions` | `client_id` (required) | | C | |
| `create_token` | `POST /clients/dcr/initial-access-tokens` | | yes | C | K |
| `revoke_token` | `DELETE /clients/dcr/initial-access-tokens/{jti}` | | | C | |

`set_active` takes `{"active": false}` to turn a client off and `{"active": true}` to turn it on. Turning a client off, `end_sessions` and `delete` each end every user's sessions on it. `delete` removes a `dcr` client for good. For a `cimd` client it only forgets a pasted document and does not stop sign-ins: turn that client off instead. `create_token` answers an initial access token once; its optional body holds `label`, `owner_user_id`, `expires_in_seconds` and `max_uses`. `revoke_token` takes the `jti` that `clients_read` `tokens` lists.

### apps_read (settings:read)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `list` | `GET /apps` | `search` | | | |
| `get` | `GET /apps/{app_id}` | | | | |
| `secret` | `GET /apps/{app_id}/secret` | | | C | K |
| `m2m_list` | `GET /m2m-apps` | `tenant_id` | | | |
| `m2m_get` | `GET /m2m-apps/{app_id}` | | | | |
| `login_style` | `GET /apps/{app_id}/login_style` | | | | |
| `two_factor_settings` | `GET /apps/{app_id}/2fa-settings` | | | | |
| `token_function` | `GET /apps/{app_id}/token-function` | | | | |
| `token_claim_catalogue` | `GET /token-claims/catalogue` | | | | |

`secret` is the one read that is confirmed: it answers a credential. `token_function` answers the app's TypeScript function that adds claims to its tokens, and whether it is enabled. `token_claim_catalogue` lists the claims an app's claim lists may name, with the scope that releases each; it answers while the settings are invalid.

### apps_write (settings:write)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `create` | `POST /apps` | | yes | C | K |
| `update` | `PUT /apps/{app_id}` | | yes | C | |
| `m2m_update` | `PUT /m2m-apps/{app_id}` | | yes | C | |
| `set_login_style` | `PUT /apps/{app_id}/login_style` | | yes | C | |
| `set_two_factor_settings` | `PUT /apps/{app_id}/2fa-settings` | | yes | C | |
| `set_token_function` | `PUT /apps/{app_id}/token-function` | | yes | C | |
| `m2m_create` | `POST /m2m-apps` | | yes | C | K |
| `rotate_secret` | `POST /apps/{app_id}/secret/rotate` | | | C | K |
| `m2m_rotate_secret` | `POST /m2m-apps/{app_id}/rotate-secret` | | | C | K |
| `clear_secret` | `DELETE /apps/{app_id}/secrets/{secret_name}` | | | C | |
| `delete` | `DELETE /apps/{app_id}` | | | C | |
| `m2m_delete` | `DELETE /m2m-apps/{app_id}` | | | C | |

`screens` (server v0.212.0 or newer) says which sign-in, sign-up, reset and invite screens the app shows itself; the hosted login shows the others. `login_app_settings` holds the app's page for magic links, and on an older server those for reset and invite too. Leave both out unless the person wants to change them. `null` takes all of a block's pages away, so say that first. An app's claim lists are the member `token_claims` of `update`, with the lists `id_token` and `access_token` and the switch `access_token_claims_parameter`. `set_token_function` takes `{"source", "enabled"}`, both required; `update` never changes the function. `supports_sso` (server v0.206.0 or newer) says whether the app takes logins through the SSO connections, and `initiate_login_uri` is the app's page that starts a login.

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

`update` changes only the top-level sections the body carries; every other section stays as stored.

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
| `verify` | `POST /connections/{connection_id}/verify` | | | C | |
| `delete` | `DELETE /connections/{connection_id}` | | | C | |

`import_saml_metadata` takes `{"metadata_url"}` or `{"metadata_xml"}` and fills the identity provider's values of a SAML connection. `generate_saml_sp_key` makes Passflow's SP key pair and answers the certificate, never the key. An `update` that leaves out `login_page`, `only_sso_all_users`, `only_sso_domains` or `earlier_accounts` keeps the stored value (server v0.206.0 or newer). No action checks an email domain by DNS: that is in the admin panel.

### services_test (settings:write)

| Action | Route | Query | Body | C | K |
|---|---|---|---|---|---|
| `email` | `POST /services/test/email` | | yes | | |
| `sms` | `POST /services/test/sms` | | yes | C | |

`email` sends the welcome template through the project's email service. `sms` sends a real text.

## Credential answers

The 12 actions marked K. The audit records that the answer held a credential, never its value.

| Tool | Action | Field with the credential |
|---|---|---|
| `users_write` | `reset_password_token` | `token` |
| `user_2fa_recovery` | `bypass_code` | `code` |
| `user_2fa_recovery` | `reset_link` | `link` |
| `invites_write` | `create` | `link` |
| `clients_write` | `create_token` | `token` |
| `apps_read` | `secret` | `secret` |
| `apps_write` | `create` | `secret` |
| `apps_write` | `rotate_secret` | `secret` |
| `apps_write` | `m2m_create` | `client_secret` |
| `apps_write` | `m2m_rotate_secret` | `client_secret` |
| `webhooks_write` | `create` | `secret` |
| `webhooks_write` | `rotate_secret` | `secret` |

## Confirmation

1. An action marked C runs only when confirmed. The one exception is `users_write update` with only plain fields (see `users_write`). The server checks in this order: layer, action and argument names, project, the id, `query` and `body` checks, confirmation, then the admin call. A call that fails an earlier check is never asked about.
2. A client on MCP protocol `2026-07-28` or later that declared form elicitation gets one yes-or-no question: "Client "<name>" asks to run <tool> <action> in project "<project>" with these arguments: ...". A `confirm` argument counts for nothing there.
3. Any other client passes `confirm: true` in the arguments. Once a client that can be asked has called any tool on a connection, that connection confirms only by the question, for good: `confirm: true` then answers `error.mcp.confirmation.question.required`.
4. One confirmation covers the same tool, action, project and arguments for one minute. Nothing records that it was used: a repeated create makes a second object, and a repeated app or M2M rotate rotates again. A webhook rotate while the previous secret is still valid (24 hours) is refused with `error.api.webhook.rotation_pending`.
5. Arguments over 64 KB cannot be shown whole, so the action is refused.

## Errors

| Error id | Text | What to do |
|---|---|---|
| `error.mcp.layer.missing` | This connection does not have the %s permission. Connect the client again and turn it on. | Reconnect with that layer on. |
| `error.mcp.confirmation.required` | This action needs a confirmation. Confirm it when the client asks or, if the client cannot ask, call it again with confirm set to true. | Confirm the exact call, then call it again. |
| `error.mcp.confirmation.question.required` | This connection confirms actions only by asking you in the client, and this client did not offer to ask. Use the client you connected with, or make this change in the admin panel. | Use a client that asks, connect again from this client, or use the admin panel. |
| `error.mcp.confirmation.too.long` | The arguments of this action are over %d bytes, too long to show for a confirmation. Make this change in the admin panel. | Use the admin panel. |
| `error.mcp.project.required` | This connection has several projects. Name one in the project argument. | Pass `project`. |
| `error.mcp.project.not.allowed` | You cannot connect an agent to one of the chosen projects. | Pick other projects on the connect screen. |
| `error.mcp.project.no.access` | You no longer administer this project, or it no longer exists. | Check `projects_list`; connect again. |
| `error.mcp.argument.invalid` | The argument %s is invalid. | Fix that argument: an id pattern, a query key the action does not take, `body` on an action without one, or `confirm` on an action that is not confirmed. |
| `error.mcp.request.invalid` | The connect request is invalid, has expired or was made at another address. Start connecting again from the client. | Start the connect again from the client. |
| `error.mcp.no.project` | There is no project here you can connect an agent to. | The signed-in admin has no project to connect. |
| `error.mcp.lifetime.invalid` | Choose how long the connection lasts: 1 hour, 1 day, 7 days, 30 days or until disconnected. | Pick a lifetime on the connect screen. |

While the settings are invalid, only the reads the config-error gate leaves open answer. Every write is refused with the settings error, after its confirmation. Fix the settings in the admin panel.
