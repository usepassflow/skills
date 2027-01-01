# Review checklist

What to look at when the person asks for a review of the settings, apps, webhooks and SSO connections. Each item names the tool and action it is read with, the field, and why it matters. Field names are those of Passflow server v0.141.1, and for SSO those of v0.206.0; a newer server has more.

Every read here needs View settings (`settings:read`) and settings with no errors. A finding is something to raise with the person, not a fault in itself: they may have meant it. Ask when you cannot tell.

## Apps

Read with `apps_read list` (M2M apps left out), then `apps_read get` with `app_id` for detail. Never `apps_read secret`. An entry with `oidc_settings.first_party` `false` is an OAuth client, another company's service that an administrator registered, and not an app of the project.

| Field | Look for | Why |
|---|---|---|
| `active` | `false` on an app the person expects to sign users in | An inactive app signs nobody in. |
| `type`, `pkce_enabled` | `type` `spa` with `pkce_enabled` `false` | An SPA runs in the browser and cannot keep a client secret. It must use PKCE. |
| `redirect_urls` | An `http://` entry on a host other than `localhost`, `127.0.0.1` or `[::1]` | The authorization code travels over plain HTTP. |
| `redirect_urls` | A wildcard entry, `https://*.example.com/...` | Any one-label subdomain of that domain can receive codes. Check that the person controls all of them. The server refuses a wildcard while `pkce_enabled` is `false`. |
| `redirect_urls` | Entries for a host the person does not recognise, or a leftover test or staging host on a production app | Codes can go there. |
| `origins` | A wildcard entry, or a host the person does not recognise | The origins are allowed for CORS and for passkeys. |
| `registration_allowed`, `invite_only_registration` | `registration_allowed` `true` with `invite_only_registration` `false` on an app meant to be invite-only | Anyone can sign up. |
| `token_delivery_method`, `cookie_settings` | `cookie` on an app whose users sign in on Passflow's hosted login, whose `origins` hold no exact origin of its pages, or that has `pkce_enabled` `false` with a federated or connection sign-in that redirects. `cookie_settings.layout` `parent_domain` | The hosted login does not set the app's cookies: such an app needs the JSON body (`json_body`, or empty). A call with a cookie from an origin the app does not list is refused, and a wildcard does not count. Without PKCE those sign-ins are refused. `parent_domain` sends the access token to every host of the domain; `single_host` (the default) and `sub_zone` are narrower. Only `web` and `bff` apps deliver by cookie. |
| `supports_sso` | `false` on an app a company's people should log in to through SSO | No SSO connection works in the app. |
| `supports_sso`, `auth_strategies` | `supports_sso` `true` with an empty `auth_strategies`, and no connection that is `enabled` and `verified` (see SSO connections) | The app takes only SSO, so nobody can log in. |
| `supports_sso` | `true` on an app that only one company should reach | Every connection that is on works in it, so people of the other companies can log in too. |
| `two_factor_settings` | Read with `apps_read two_factor_settings`. A policy weaker than the person expects | Say what it is; let the person judge. |

M2M apps: `apps_read m2m_list`, then `apps_read m2m_get`. Look for M2M apps nobody recognises.

## Webhooks

Read with `webhooks_read list`, `webhooks_read get` with `webhook_id`, and `webhooks_read deliveries` with `webhook_id` (`query.limit`, `query.cursor`). Secrets are not shown; `secret_set` says whether there is one.

| Field | Look for | Why |
|---|---|---|
| `enabled` | `false` on an endpoint the person expects to receive events | Nothing is sent to it. |
| `secret_set` | `false` | The receiver cannot check the signature. |
| `url` | `http://` on a public host | Deliveries travel over plain HTTP. |
| `events`, `apps` | `["*"]` where the receiver needs a few events or one app | It receives more user data than it needs. |
| `previous_secret_expires_at` | Present | A secret was rotated. The old secret still signs until that time. Check the receiver has the new one. |
| `encryption` | `off` on an endpoint that receives profile data | The payload is sent as plain JSON, protected by TLS only. `jwe` encrypts it to the endpoint's public key. |
| deliveries `status`, `attempts`, `last_status_code`, `last_error` | `status` `failed`, or many attempts | The receiver is down or refuses. `last_status_code` and `last_error` (a fixed word) say how. A failed delivery is also logged as a `webhook_delivery_failed` event. |

## SSO connections

Read with `connections_read list` (`query.tenant_id` to narrow), then `connections_read get` with `connection_id`. Secrets are not shown. Federated logins, such as Google, are not here: they are in the settings (`federated_credentials`).

| Field | Look for | Why |
|---|---|---|
| `status` | `draft` | Nobody logs in through a draft. It was never verified, or a change to its client, secret, endpoints or SAML settings put it back. Values: `draft`, `verified`, `importing`, `syncing`, `cutover`. |
| `enabled`, `modes.broker` | `false` on a connection people should log in through | Nobody logs in through it. |
| `domains` | Empty on a SAML connection | Nobody logs in through it. |
| `domains` | A domain of the company that is missing, or one it does not own | With domains listed, a login needs a verified email in one of them, matched exactly. |
| `tenant_id` | Empty on a connection meant for one company | It serves the whole project, and its name shows on the login page of every app with `supports_sso`. |
| `only_sso_all_users` | `true` | It is the only login of every app: a `draft` then locks everybody out. Check that the person means it. |
| `only_sso_domains`, `earlier_accounts` | `true`; `deactivate` | People of the proved domains log in only through it. `deactivate` blocks each earlier account at its owner's next SSO login. Check that the person means it. |
| `saml.idp_certificates` | Certificates that have ended or end soon, with no `saml.metadata_url` | A response signed with another certificate is refused. With `saml.metadata_url` and `saml.certificates_follow_metadata` on, the server reads new certificates by itself. |

## Settings

Read with `settings_read get`. Secrets come back masked: name the field, never copy the value.

| Field | Look for | Why |
|---|---|---|
| `external_services.email_service.type` | `mock` or `none` on a production server | No email reaches users: no magic links, codes, resets or invitations. |
| `external_services.sms_service.type` | `mock` on a production server | No text message reaches users. |
| `user_activity_log.loggers` | Empty or missing | There is no activity log. `user_activity_read` answers 503, and no event records who changed what. The MCP's own calls leave only one server log line each. |
| `user_activity_log.loggers[].retention_days` | Shorter than the person's audit needs | Older entries are deleted. `-1` keeps them, `0` is 90 days. |
| `admin_panel.audit_log_days` | Set | The admin panel and `user_activity_read` show only that many days back. `0` or absent sets no bound. |
| `stats.type` | `none`, or `memory` on a production server | `none` turns the statistics off. `memory` loses them at every restart. |
| `generate_management_key` | `true` on a server whose data outlives the process | It makes a new random management key at every start. |
| `mcp.disabled` | (for the record) | `true` turns the admin MCP off. If you can read it, it is `false`. |

## How to report

Worst first: anything that lets codes, tokens or user data reach the wrong place; then anything that stops users signing in; then lost logs or statistics; then the rest. Each item: what, where (tool, action, id, field), and the fix. The fix is made in the admin panel, or with `passflow-mcp-manage`. `stats.type` and `generate_management_key` change in the settings file only: a save through the admin API drops them without an error.
