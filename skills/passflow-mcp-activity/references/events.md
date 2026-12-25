# Activity log events

What `user_activity_read list` answers and what its events mean. Event names and data keys are those of Passflow server v0.141.1; those added in v0.167.0 say so, and `token_function_failed` came in v0.182.0. A newer server may log names that are not here: report those as they are.

## The answer

```json
{
  "logs": [
    {
      "id": "...",
      "user_id": "...",
      "email": "...",
      "phone": "...",
      "device_id": "...",
      "event": "blocked",
      "data": { "actor_id": "...", "block_reason": "...", "app_id": "...", "remote_addr": "...", "origin": "...", "agent": "...", "request_path": "..." },
      "created_at": "2026-12-01T10:00:00Z",
      "source": "mcp"
    }
  ],
  "next_page_skip": "...",
  "limit": 20,
  "total": 42,
  "window_days": 90
}
```

- `limit`: 20 by default, at most 50.
- `next_page_skip`: pass it as `query.skip` to read the next page.
- `total`: how many entries the user has in the window.
- `window_days`: how many days back the log reads, from `admin_panel.audit_log_days`. `0` means no bound. The logger's own `retention_days` (90 days by default) deletes older entries anyway.
- On SQL storage the entries come newest first. Sort by `created_at` before you explain them.

## Sources

`source` is the surface the request came through.

| Source | Meaning |
|---|---|
| `user` | The user themselves, or a sign-up before the account had a token. |
| `admin` | The admin panel. |
| `management_api` | A management API key. |
| `mcp` | An admin MCP tool call. |
| `unknown` | An internal action with no actor, such as a webhook delivery that failed. |

## Data keys

The server adds these to every entry: `app_id` (the app of the request), `remote_addr`, `origin`, `agent` and `request_path`. Secrets are removed before an entry is stored. Other keys depend on the event:

| Key | On | Meaning |
|---|---|---|
| `actor_id` | Account events (`created`, `delete`, `blocked`, `unblocked`, `email_change`, `profile_update`, ...) | Who made the change. With `source` `admin`: the admin's user id. `management_api`: the key id, or `management_static_key`. `mcp`: the id of the admin the connection acts for. `user`: the user's own id. |
| `lifecycle_reason` | Account events | Why, when it was not the actor's choice. `registration_rollback`: the server deleted an account whose sign-up failed after it was created. |
| `block_reason`, `blocked_by_name`, `blocked_by_id` | `blocked`, `unblocked` | The admin's note and who blocked. |
| `reason` | Sign-in failures | One of `bad_credentials`, `mfa_failed`, `passkey_failed`, `federated_failed`, `rate_limited`, `expired`, `email_domain_not_allowed`, `other`. `sign_in_hook_failed` has `unavailable` or `claims`, `token_function_failed` has `compile`, `timeout`, `error`, `answer` or `unavailable`, and `anti_bot_failed` has `failed`. |
| `error`, `failed_event` | Failures | The error, and the event that failed. |
| `session_id`, `session_app_id` | `session_revoked`; `session_id` also on `step_up_success` | The session that ended or stepped up, and its app. |
| `count`, `scope` | `sessions_revoked` | How many sessions ended, and which: `all`, `others`, `app` or `connection` (an identity provider's logout). |
| `recovery_action`, `email_sent`, `actor_credential`, `risk_signal` | `mfa_recovery` | What the recovery did (`reset_link`, `clear` or `bypass_code`), whether the user was emailed, the credential that authorised it, and `minor` or `high`. |
| `bypass_code` | A sign-in | The second factor was a bypass code. |
| `acr` | A sign-in, `token_refresh_success` and `step_up_success`, from v0.167.0 | The sign-in level, `"1"` to `"3"`; an older entry can show `"0"` (NIST AAL: `"1"` one factor, `"2"` two factors or a user-verified passkey, `"3"` a device-bound key). Of the tokens issued, or of the session after a step-up. Older entries have none. |
| `amr` | The same | An array of the methods proved: IANA codes (`pwd`, `otp`, `sms`, `mfa`, `hwk`, `swk`, `pop`, `user`, `mca`, `rba`, ...) and Passflow's own `psk` (a passkey), `email` (proof over email) and `fed` (a social or enterprise sign-in). |
| `limit`, `retry_after` | `rate_limited` | The limiter's name, and the seconds to wait. |
| `connection_id` | A sign-in | The enterprise sign-in connection it came through. |
| `device_id` | Device events | The device. |
| `endpoint_id`, `delivery_id`, `event_type`, `attempts`, `last_status_code`, `last_error` | `webhook_delivery_failed` | The webhook delivery about this user that will not be sent again. |

`data` can hold an IP address, a user agent and a device id. Quote only the values the person needs.

## Events

### Signed in

`login_success`, `login_or_registration_success`, `passkey_authentication_complete_success`, `federated_callback_success`. A sign-in that created the account in the same flow carries `new_registration: true`. From v0.167.0 each carries `acr` and `amr`. `token_refresh_success`: a session renewed its tokens; from v0.167.0 it carries `acr` and `amr` too.

### Stepped up

`step_up_success` (v0.167.0): a signed-in session proved another factor and its level went up. `acr` and `amr` are the session's whole level after the step-up, `session_id` the session. Not a sign-in, but it marks the user active.

### Sign-in stopped half-way

- `two_factor_required`: the first factor passed and the second is pending. Not a sign-in yet.
- `email_verification_required`: a password sign-in of an account whose email is not verified got a code step instead of tokens.
- `login_passwordless_start`: a passwordless sign-in started.

### Sign-in failed

- `login_failure`, `login_or_registration_failure`: read `data.reason` and `data.error`.
- `passkey_authentication_start_failed`, `passkey_authentication_complete_failed`: a passkey sign-in failed.
- `federated_login_start_failure`, `federated_callback_failure`: a social or enterprise sign-in failed.
- `token_refresh_failure`: a session could not renew its tokens.
- `rate_limited`: a limiter refused the request.
- `anti_bot_failed`: the anti-bot check failed.
- `sign_in_hook_denied`: the app's sign-in hook refused the user. `sign_in_hook_failed`: the hook gave no usable answer, and the sign-in was refused. `reason` `unavailable`: the call failed. `reason` `claims`: the claims it answered were refused, for example claims not split into `id_token` and `access_token`, or a reserved claim name.
- `claims_provider_failed`: a module's claims were left out of the tokens. The sign-in itself went on.
- `token_function_failed`: the app's function that adds claims to its tokens failed, and the sign-in got no tokens.
- A token preview in the admin panel that runs the hook or the function logs the same two failure events on the user, with no sign-in behind them. Ask whether someone ran a preview before you report a failed sign-in.

### Registration

`registration_success`, `registration_failure`, `passkey_registration_complete_success`. `registration_pending`: a sign-up waits for its email code; no account exists yet. `registration_rollback`: an account was deleted because a step after its creation failed. `tenant_registration_join_success`, `tenant_registration_join_failure`, `tenant_auto_join_success`, `tenant_auto_join_failure`: joining a tenant at sign-up.

### Password

`password_reset`, `password_reset_success`, `password_reset_failure`, `password_change`, `password_change_success`, `password_change_failure`.

### Second factor and devices

- `mfa_enrolled`, `mfa_disabled`: a second factor was added or removed.
- `mfa_recovery`: an admin, a management key or an MCP client recovered the user's second factor.
- `mfa_method_divergence`: a challenge switched away from its suggested method.
- `device_decision`: a sign-in's device skipped the second factor or raised a risk signal.
- `device_key_enrolled`, `device_trust_reset` (a device key was presented as a copy), `device_trust_revoked` (an admin took the trust away).
- `push_approval_enrolled`, `push_approval_removed`, `push_approval_approved`, `push_approval_denied`, `push_send_failed`.

### Sessions

`logout`. `session_revoked`: one session ended. `sessions_revoked`: several ended at once (`count`, `scope`).

### The account

`created` (the account exists; with `source` `user` it signed itself up), `profile_update`, `email_change`, `blocked`, `unblocked`, `delete`. Each carries `actor_id`.

### Webhooks

`webhook_delivery_failed`: a webhook delivery about this user failed for good. `source` is `unknown`.

### The MCP's own records

`mcp_tool_call` and `mcp_connection` are logged with no user, so `user_activity_read` never returns them. They reach the server's activity-log destinations and webhooks, and the server writes one log line per call. What a user's log shows is the effect of a call: a user blocked through the MCP has a `blocked` event with `source` `mcp`.

## Session levels

From v0.167.0 `users_read sessions` answers, per session, `acr` and `amr`: the session's level and methods now, its sign-in raised by every step-up still fresh. `base_acr` is the level the sign-in itself reached. `acr` above `base_acr`: a step-up raised it. All three are absent when the session's app could not be read.

## Why can't X sign in

1. `users_read get`: `blocked`, `email_verified`, `password_reset_required`, `password_change_forced`.
2. Read the log back to the time of the attempts.
3. The last `blocked` with no later `unblocked`: blocked. Name `actor_id`, `source` and `block_reason`.
4. `login_failure`: its `reason`. `bad_credentials`: the password or code was wrong. `rate_limited`: too many attempts; wait. `mfa_failed`: the second factor failed. `expired`: what the sign-in used had expired. `email_domain_not_allowed`: the app's registration policy refused the address.
5. `two_factor_required` with no sign-in after it: they stop at the second factor.
6. `email_verification_required`: the code step for an unverified email.
7. `anti_bot_failed`, `sign_in_hook_denied`: the app's own checks refused them. `sign_in_hook_failed`, `token_function_failed`: the app's hook or claims function gave no usable answer, which can stop every user of the app.
8. No event in that time: their attempts did not reach this server, or they used another account.

## Who changed X

List the account events in time order, each with `created_at`, `event`, `source` and `actor_id`. Do not say who the person behind an `actor_id` is unless the data says so: give the id and let the person look it up.
