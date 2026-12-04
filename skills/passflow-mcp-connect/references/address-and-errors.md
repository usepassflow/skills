# Address and errors

How to find the admin MCP's address, how to check it, and what each error means.

## The address

The address is the admin panel's origin, plus any path prefix, plus `/mcp`. Take it from the URL the person signs in to the admin panel at: drop `/adminpanel` and everything after it, add `/mcp`.

| Install | Admin panel URL | MCP address |
|---|---|---|
| Self-hosted, one host | `https://auth.example.com/adminpanel` | `https://auth.example.com/mcp` |
| Self-hosted, separate admin host | `https://admin.example.com/adminpanel` | `https://admin.example.com/mcp` |
| AWS install | `https://admin.<domain>/adminpanel` | `https://admin.<domain>/mcp` |
| Behind a stage or base path | `https://x.example.com/prod/adminpanel` | `https://x.example.com/prod/mcp` |
| Local | `http://localhost:8765/adminpanel` | `http://localhost:8765/mcp` |
| Passflow Cloud | the address the panel is on | that origin plus `/mcp` |

**Never build the address from the issuer.** The access token's audience, the connection's stored address and the address the client calls must all be the same. The server answers each request with the address of the trusted host it was called on, and an unknown host gets the issuer's address. A client that connected at the issuer while the admin panel lives on another host gets 401 `invalid_token` at `/mcp`, and `invalid_target` from the token endpoint.

## Discovery URLs

With `<base>` the origin plus any prefix (`https://admin.example.com`, or `https://x.example.com/prod`):

| What | URL |
|---|---|
| MCP endpoint | `<base>/mcp` |
| Protected resource metadata | `<base>/.well-known/oauth-protected-resource/mcp` |
| Authorization server metadata | `<base>/.well-known/oauth-authorization-server/admin/mcp/oauth`, `<base>/admin/mcp/oauth/.well-known/oauth-authorization-server`, `<base>/admin/mcp/oauth/.well-known/openid-configuration` |
| OAuth endpoints | `<base>/admin/mcp/oauth/authorize`, `/token`, `/register` |
| Connect screen | `<base>/adminpanel/mcp/connect` |
| Connected agents | `<base>/adminpanel/connected-agents` |

## The two checks

Both are read-only.

```sh
curl -si https://admin.example.com/mcp
```

Expect `HTTP/1.1 401` and a header like:

```text
WWW-Authenticate: Bearer resource_metadata="https://admin.example.com/.well-known/oauth-protected-resource/mcp", scope="mcp"
```

```sh
curl -s https://admin.example.com/.well-known/oauth-protected-resource/mcp
```

Expect JSON whose `resource` is exactly the address, `https://admin.example.com/mcp`. Another value means the client would connect at another address than the one it calls: use the address `resource` names only if it is the admin panel's host, and otherwise ask the person which host the admin panel is on.

| Answer | Meaning |
|---|---|
| 401 with `WWW-Authenticate: Bearer resource_metadata=...` | The MCP is on at this address. Go on. |
| 404 | The MCP is off, or this is not the admin address. Read the start-up line. |
| 403 | A browser `Origin` header that is not a trusted admin origin. `curl` sends none; a browser-based client does. |
| 500 before any tool | The storage that holds MCP connections is down. Read the server log. |
| Connection refused, TLS error | The host is wrong or unreachable from this machine. |

## The start-up line

The server decides once, at start, whether the admin MCP exists, and logs one line:

```text
admin MCP: on at https://auth.example.com/mcp
admin MCP: off, <reason>
```

The `on` line shows the issuer's address. The admin address can be another host, and it is the one to use.

When it is off, none of `/mcp`, the metadata, the OAuth endpoints or the connect screen's API is mounted, so `/mcp` answers 404. Each reason and its fix (restart the server after the fix):

| Reason | Fix |
|---|---|
| `mcp.disabled is set` | Someone turned it off in the settings. Remove `mcp.disabled`, or set it to false. |
| `the admin panel is off` | Set `admin_panel.enabled: true`. The admin MCP needs the admin API. |
| `the storage keeps no MCP connections` | The storage is MongoDB, `none` or a managed storage. The admin MCP needs SQL (SQLite or PostgreSQL) or DynamoDB. |
| `there is no token service` | The server could not build its token service. Read the lines before it in the log. |
| `neither the issuer nor general.host is an http or https address` | Set `general.issuer` or `general.host` to an `http://` or `https://` URL. |
| any other text | The MCP server refused its options; the text names why. |

## Errors while connecting

| Where | Error | Cause | Fix |
|---|---|---|---|
| `/mcp` | 401 `invalid_token` on every call | The client connected at another address (often one built from the issuer), the connection ended, or it was disconnected | Check the address; remove the server from the client and add it again with the admin address, then approve again |
| Token endpoint | `invalid_target` | Same as above: the address asked for is not the one the connection was approved for | Same |
| `/mcp` | 403 | A browser `Origin` that is not a trusted admin origin (`admin_panel.origins` or `general.host`) | Use a client that is not a browser page, or add the origin |
| Register | 429 `invalid_request`, "too many registration requests, try again later" | More than 30 client registrations in an hour from one address | Wait for the `Retry-After` seconds |
| Register | 503 `temporarily_unavailable` | The rate-limit store cannot answer | Try again later; check the storage |
| Browser | "This connection link is invalid or has expired. Start the connection again from the agent." | The connect request expired or is broken, or the client's registration no longer holds: 90 days after it registered, or after a signing-key change | Start again from the client; if it repeats, remove the server and add it again so the client registers again |
| Connect screen | `error.mcp.request.invalid` | The connect request is invalid, expired, or was made at another address | Start connecting again from the client |
| Connect screen | `error.mcp.no.project` | The signed-in admin has no project to connect | Sign in as an admin of the project |
| Connect screen | `error.mcp.project.not.allowed` | One of the chosen projects cannot be connected | Choose other projects |
| Connect screen | `error.mcp.lifetime.invalid` | No valid lifetime was chosen | Choose 1 hour, 1 day, 7 days, 30 days or Until disconnected |
| Admin panel | "This server does not offer agent connections." | The server is older than v0.141.1, or its admin MCP is off | Upgrade the server, or read the start-up line |

A registered client whose registration no longer holds does not end its existing connections: they keep working until their own end.

## AWS: a public admin host

On an AWS install with `AdminAccess: public`, the load balancer hides `/admin` from the public host. A stack updated with the template of server v0.141.1 or newer hides `/mcp` and its metadata there too. A stack upgraded by image only keeps its old load-balancer rules and serves `/mcp` publicly; every tool still needs a bearer token. To hide it, update the stack.
