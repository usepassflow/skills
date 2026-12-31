# Status and settings errors

What `project_status` answers, what each settings error means, and where the person fixes it. Facts from Passflow server v0.141.1; a newer server has more.

## The answer of `project_status`

```json
{
  "project": "default",
  "version": { "go": "go1.x", "version": "v0.141.1", "settings_schema_sha256": "..." },
  "settings_errors": {
    "errors": ["..."],
    "field_errors": [{ "field": "user_activity_log.loggers.1.retention_days", "message": "..." }]
  },
  "storage": { "storage": "ok" }
}
```

- `version` comes from `GET /version`. `version.version` is the release. `settings_schema_sha256` names the settings schema of that release.
- `settings_errors` comes from `GET /settings/errors`. It lists the errors the server started with.
- `storage` comes from `GET /health`. It always answers 200.
- A part that failed holds the admin API's error body, or `{"status": <code>}`, in its field. The call is a tool error only when all three parts failed.

## `errors` and `field_errors`

- `errors` is a list of strings, one per start-up error. A settings error shows in full, in the request's language.
- `field_errors` lists the errors that are about one field. `field` is the field's JSON path in the settings, as `settings_read get` shows them, with list indexes as numbers: `storage.login.sql`, `security.refresh_reuse_interval`, `user_activity_log.loggers.1.retention_days`, `migrations.1.sql.type`, `external_services.email_service.mailgun`. The same error is also in `errors`.
- Any start-up error that is not a settings error shows once as `the settings could not be read; see the server log`. So do settings that could not be read at all. Its real text can name a path, a host or an account, so it stays in the server log. Ask the person to read the log.

## While the settings have errors

The server keeps running on settings that loaded but broke a rule, so an administrator can sign in and fix them. Until then:

- These still answer: `projects_list`, `project_status`, `settings_read` `get`, `schema` and `oidc`, and, on a server that has it, `apps_read token_claim_catalogue`.
- Every other read is closed, `settings_read email_templates` included. It answers `error.native.login.config.errors` (HTTP 500). Do not retry it.
- Every write is refused. An action marked C or C\* in `tools.md` can ask the person first and is refused then.
- The admin panel stays open, and so does saving the settings from it. The fix is made there.

## Where to fix a field

Match the first part of `field` (or of the setting an `errors` line names) to the admin panel page. Each path is under the admin panel's address, such as `https://admin.example.com/adminpanel/storages`.

| Field starts with | Admin panel page |
|---|---|
| `storage` | `/adminpanel/storages` |
| `migrations` | `/adminpanel/storages` |
| `external_services.email_service` | `/adminpanel/service-email` |
| `external_services.sms_service` | `/adminpanel/service-sms` |
| `passkey_provider` or `passkey` | `/adminpanel/passkey` |
| `security` | `/adminpanel/security-settings` |
| `admin_panel` | `/adminpanel/admin-panel-access` |
| `user_activity_log` | `/adminpanel/server-settings/activity-log` |
| `key_storage` | `/adminpanel/private-key-storage` |
| `static_storage` | `/adminpanel/static-storage` |
| `email_templates` | `/adminpanel/email-templates-storage` |
| anything else | `/adminpanel/server-settings`, as a form, JSON or YAML |

On a server whose settings come from a file or environment variables, the fix may belong there instead. The person knows how their server is set up; ask.

## Messages you may see

English text. A `%s` is filled in with the field or the value. Match a line by its meaning; the wording around it can carry a prefix such as `auth storage:`.

| Message | Meaning and fix |
|---|---|
| `empty user storage settings`, `empty auth storage settings`, `empty app storage settings`, `empty token storage settings`, `empty invite storage settings`, `empty management key storage settings`, `empty server settings for key storage` | A storage the server needs has no settings. Fill it in on Storages, or point it at the default storage. |
| `<x> storage: empty sql settings` | That storage is set to SQL with no SQL block. Add the connection on Storages. |
| `user activity logger retention_days must be -1 (keep forever), 0 (90 days) or 1 to 3650` | An activity logger's `retention_days` is out of range. Set one of those values. |
| `empty settings for sql user activity logger` | An activity logger of type `sql` has no SQL block. Add it, or remove the logger. |
| `AdminPanelSettings. AuditLogDays must be >= 0` | `admin_panel.audit_log_days` is negative. Set 0 (no bound) or a number of days. |
| `%s: the secret-store reference is malformed.` | A value meant as a secret-store reference is not one. Fix the reference, or enter the value itself. |
| `%s can't hold a secret-store reference on this server.` | That field takes no reference on this server. Enter the value itself. |
| `%s: %s can't be read: %s.` | The server could not read the referenced secret. Check that it exists and that the server may read it. |
| `DATABASE_URL must be a postgres:// or postgresql:// URL with a host` | The `DATABASE_URL` environment variable is wrong. Fix it where the server is deployed, then restart it. |
| `the first start without a settings file needs this server's public address: set PASSFLOW_PUBLIC_URL (for example https://auth.example.com)` | A first start with no settings file. Set `PASSFLOW_PUBLIC_URL` where the server is deployed, then restart it. |
| `the settings could not be read; see the server log` | See above. The server log has the cause. |

Any other line: quote it as it is and point to the page its field belongs to. Do not guess a fix the message does not support.

## The storage answer

- `{"storage": "ok"}`: every storage started.
- `{"storage": "error", "error_id": "error.storage.connection.error", "message": "Internal server error."}`: a storage did not start. The storage's own error stays in the server log, because it can name hosts and accounts. While it is down, the routes that use it answer that error too.
- It does not cover the storage that holds the MCP connections. If that one is down, `/mcp` answers 500 before any tool runs.
