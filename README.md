# Watchdog for Lua

[![GitHub v0.1.1](https://img.shields.io/badge/GitHub-v0.1.1-24292f)](https://github.com/watchdogio/watchdog-lua/releases/tag/v0.1.1)

Send a screen view or custom action using Lua-cURL and lua-cjson.

## Install

[Download the v0.1.1 source](https://github.com/watchdogio/watchdog-lua/archive/refs/tags/v0.1.1.zip) or see [Development](#development) for local setup. For current registry availability, check the [release notes](https://github.com/watchdogio/watchdog-lua/releases/tag/v0.1.1).

Use Lua 5.4 with LuaRocks, libcurl development headers and system CA certificates.

```sh
luarocks --lua-version=5.4 install watchdog-tracker
```

LuaRocks installs `lua-cjson` and `lua-curl`. Native compilation may require a C toolchain and Lua headers.

## Record a view and an action

Use your public site ID and your own [first-party HTTPS endpoint](https://watchdog.io/docs/first-party#wire-contract-for-any-server). Keep the proxy key on the server. Run these calls only after consent.

```lua
local watchdog = require "watchdog.tracker"
local client = watchdog.new("https://example.org/insights", "wd_YOUR_SITE_ID")

local view, view_err = client:pageview("/catalog")
local status, err = client:track("SortChanged", "/catalog", {sort = "price"})
if not status then
    io.stderr:write(err, "\n")
elseif status == 204 then
    print("Event discarded")
end
```

Use the colon syntax for client methods. Pass a table of UTF-8 strings with string keys. Invalid configuration raises an error at construction. Client methods return a status or `nil, message` on validation or delivery errors. The lower-level `watchdog.send(endpoint, site, name, path, props)` raises on failure.

libcurl calls are synchronous and time out after ten seconds. In a game or GUI, run them in a worker with its own Lua state, outside the frame loop.

## What gets counted

Send one `pageview` per visible screen change. A custom action such as `SortChanged` counts separately and does not extend the five-minute online window. Use stable paths like `/catalog` without queries, fragments or customer IDs. Properties are stored in your archive. Leave personal information out.

Names must be nonblank and fit in 80 UTF-8 bytes. Paths start with `/` and fit in 1,024 bytes. Serialized properties have a 2,048-byte limit. The entire request must fit in 32,768 bytes.

| Result | How to handle it |
| --- | --- |
| 202 | Accepted. Check the screen or action in Real-time. |
| 204 | Dropped. Do not retry. |
| 400 or 413 | Check field names, types and UTF-8 sizes. |
| 403 or 404 | Check your site ID, proxy route, key and origin policy. |
| Other status or transport failure | Delivery is uncertain. Replaying the event can double count it. |

Requests describe the device making the call. Native apps usually omit `Origin`. For strict websites, use a separate app site with relaxed origins. Never fabricate an origin. For server-side forwarding, follow the [proxy rules](https://watchdog.io/docs/first-party) to preserve visitor attribution. See the [collection guide](https://watchdog.io/docs/native-apps) for the wire format.

## Development

Run `lua5.4 test.lua` with both dependencies installed. Check the rockspec with `luarocks --lua-version=5.4 lint *.rockspec`.

## License

[MIT](https://github.com/watchdogio/watchdog-lua/blob/v0.1.1/LICENSE) · Copyright 2026 Watchdog.io
