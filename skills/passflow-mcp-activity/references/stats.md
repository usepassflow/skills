# Statistics

What `stats_read` answers and how to read it. Facts from Passflow server v0.141.1; `stats_read sso` from v0.206.0. All times are UTC.

## `stats_read dashboard`

`GET /stats`. Query keys:

| Key | Value | Default |
|---|---|---|
| `period` | `hour`, `day`, `week` or `month`: the size of each point | `day` |
| `from`, `to` | RFC 3339 times, such as `2026-12-01T00:00:00Z`; both bounds included | `to` is now. `from` is 48 hours back for `hour`, 30 days for `day`, 26 weeks for `week`, 12 months for `month` |
| `app` (or `app_id`) | One app's id | The project-wide series |

A `from` or `to` that is not RFC 3339 answers 400.

The answer:

```json
{
  "scope": "",
  "app_id": "",
  "grain": "day",
  "from": "2026-11-28T00:00:00Z",
  "to": "2026-12-05T00:00:00Z",
  "auth_sessions":   [{ "Bucket": "2026-12-01", "Count": 12 }],
  "active_users":    [{ "Bucket": "2026-12-01", "Count": 9 }],
  "token_refreshes": [{ "Bucket": "2026-12-01", "Count": 40 }],
  "registrations":   [{ "Bucket": "2026-12-01", "Count": 2 }],
  "api_calls":   { "auth": [...], "user": [...], "admin": [...], "public": [...] },
  "failed_auth": { "bad_credentials": [...], "mfa_failed": [...] }
}
```

Each point is `{Bucket, Count}`, with capital letters as the server sends them. `Bucket` names the slot: `2026-12-01T14` (hour), `2026-12-01` (day), `2026-W49` (ISO week), `2026-12` (month).

| Series | Counts |
|---|---|
| `auth_sessions` | Sign-ins: each completed sign-in once. |
| `active_users` | Distinct users who did something while signed in (a sign-in, a token refresh, a step-up, a password change, a profile or app data change) in each slot. The sign-in that created an account does not count; the user counts from their next one. The admin panel's own user never counts. |
| `token_refreshes` | Sessions that renewed their tokens. |
| `registrations` | New accounts. |
| `api_calls` | Requests, per route group: `auth`, `user`, `admin`, `public`. |
| `failed_auth` | Failed sign-ins, password changes and resets, token refreshes and passkey sign-ins, per reason: `bad_credentials`, `mfa_failed`, `passkey_failed`, `federated_failed`, `sso_failed` (v0.206.0), `rate_limited`, `expired`, `email_domain_not_allowed`, `other`. |

### Reading it right

- **"How many users signed in this week"** asks for distinct users. Read `active_users` with `period` `week`, and give the point for that ISO week. Do not add up daily `active_users`: a user active on three days would count three times.
- **"How many sign-ins"** asks for sign-ins. Add up `auth_sessions` over the slots in the window.
- **One app**: pass `app`. Without it you read the project-wide series.
- **Partial slots**: the first and last slot can be cut by `from` and `to`, and the current slot is still running. Say so.
- **How far back**: points are kept for 7 days at `hour`, 90 days at `day`, one year at `week` and two years at `month`. Older slots are gone: pick a larger `period` to look further back.

## `stats_read sso`

`GET /stats/sso`, server v0.206.0 or newer. The logins through each SSO connection. `query.period`, `from` and `to` work as on the dashboard; `query.connection_id` picks one connection. There is no `app`.

```json
{
  "period": "day",
  "from": "2026-11-28T00:00:00Z",
  "to": "2026-12-05T00:00:00Z",
  "connections": [
    {
      "connection_id": "...",
      "logins":        [{ "bucket": "2026-12-01", "count": 12 }],
      "failed_logins": [{ "bucket": "2026-12-01", "count": 1 }],
      "active_users":  [{ "bucket": "2026-12-01", "count": 9 }],
      "last_login_at": "2026-12-04T09:12:00Z"
    }
  ]
}
```

- Points are `bucket` and `count` here, in lower case. The connection with the most logins comes first.
- `active_users` is empty with `period` `hour`. `last_login_at` is the last login whatever the window, and is left out when there is none.
- `failed_logins` counts every reason together, and only failures that name an app. A SAML response that failed its checks, or a callback without a started login, may be missing here: the server log has it.

## `stats_read receipts`

`GET /stats/receipts`. `query.period` is optional and picks one month, `YYYY-MM`; any other form answers 400.

The answer is `{receipts: [...]}`, oldest first, by period, then revision. Each receipt:

| Field | Meaning |
|---|---|
| `receipt_id` | The receipt's id. |
| `period` | The month, `YYYY-MM`. |
| `revision` | A month has one record per revision. The highest revision is the current figure. A closed month recomputed to a different figure gets the next revision; the earlier one stays on record. |
| `period_closed` | `false` while the month is still running; its figure still changes. |
| `method_version` | The counting method's version. |
| `active_users`, `humans`, `agents` | The month's distinct active users, split into people and agents. Method version 1 marks no user as an agent: `agents` is 0 and `humans` equals `active_users`. |
| `computed_at` | When the figure was computed, RFC 3339. |
| `ids_sha256` | The SHA-256 of the month's sorted user ids, one per line, no trailing newline. The customer can recompute it from their own data. |

## When it does not answer

- **`stats_read sso` answers 404 or 501.** 404 `error.api.connection.not_found`: no connection has that `connection_id`. 501: the server's storage holds no connections.
- **503 with `api.internal_server_error`.** Statistics are off on this server: `stats.type` is `none`, or its storage is not set up. Say so; there is nothing to read.
- **`error.native.login.config.errors`.** The settings have errors and this read is closed until they are fixed. Use `passflow-mcp-health`.
- **400.** A `from`, `to` or receipts `period` in the wrong form.

## How to state a window

Always give the window with the number: "9 distinct active users in ISO week 2026-W49 (30 November to 6 December 2026, UTC), project-wide." If the window was cut, or the slot is still running, say that too.
