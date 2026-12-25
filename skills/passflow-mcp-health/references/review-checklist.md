# Review checklist

What to look at when the person asks for a review of the settings, apps, webhooks and sign-in connections. Each item names the tool and action it is read with, the field, and why it matters. Field names are those of Passflow server v0.141.1; a newer server has more.

Every read here needs View settings (`settings:read`) and settings with no errors. A finding is something to raise with the person, not a fault in itself: they may have meant it. Ask when you cannot tell.

## Apps

Read with `apps_read list` (the apps, M2M apps left out), then `apps_read get` with `app_id` for detail. Never `apps_read secret`.

| Field | Look for | Why |
|---|---|---|
| `active` | `false` on an app the person expects to sign users in | An inactive app signs nobody in. |
| `type`, `pkce_enabled` | `type` `spa` with `pkce_enabled` `false` | An SPA runs in the browser and cannot keep a client secret. It must use PKCE. |
| `redirect_urls` | An `http://` entry on a host other than `localhost`, `127.0.0.1` or `[::1]` | The authorization code travels over plain HTTP. |
| `redirect_urls` | A wildcard entry, `https://*.example.com/...` | Any one-label subdomain of that domain can receive codes. Check that the person controls all of them. The server refuses a wildcard while `pkce_enabled` is `false`. |
| `redirect_urls` | Entries for a host the person does not recognise, or a leftover test or staging host on a production app | Codes can go there. |
| `origins` | A wildcard entry, or a host the person does not recognise | The origins are allowed for CORS and for passkeys. |
| `registration_allowed`, `invite_only_registration` | `registration_allowed` `true` with `invite_only_registration` `false` on an app meant to be invite-only | Anyone can sign up. |
| `token_delivery_method`, `cookie_settings` | `cookie` on an app whose users sign in on Passflow's hosted login, whose `origins` hold no exact origin of its pages, or that has `pkce_enabled` `false` with a social or connection sign-in that redirects. `cookie_settings.layout` `parent_domain` | The hosted login does not set the app's cookies: such an app needs the JSON body (`json_body`, or empty). A call with a cookie from an origin the app does not list is refused, and a wildcard does not count. Without PKCE those sign-ins are refused. `parent_domain` sends the access token to every host of the domain; `single_host` (the default) and `sub_zone` are narrower. Only `web` and `bff` apps deliver by cookie. |
| `sign_in_connection_id` | Set, and the connection it names is not `verified` or not `enabled` (see Sign-in connections) | The app's users sign in only through that connection. |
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

## Sign-in connections

Read with `connections_read list` (`query.tenant_id` to narrow), then `connections_read get` with `connection_id`. Secrets are not shown.

| Field | Look for | Why |
|---|---|---|
| `status` | `draft` | A draft has not been verified yet. Values: `draft`, `verified`, `importing`, `syncing`, `cutover`. |
| `enabled` | `false` on a connection an app signs in through (`sign_in_connection_id`) | That app's users cannot sign in through it. |
| `domains` | Domains the person does not own | The connection holds the email addresses of those domains. |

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
