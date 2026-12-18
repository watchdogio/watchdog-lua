local watchdog = require "watchdog"
local json = require "cjson"
local body = json.decode(watchdog.payload("wd_demo", "Buy", "/shop", {size = "S"}))
assert(body.site == "wd_demo" and body.events[1].props.size == "S")
assert(not pcall(watchdog.payload, "wd_demo", ("é"):rep(41), "/"))
assert(not pcall(watchdog.payload, "wd_demo", "Buy", "/?x"))
assert(not pcall(watchdog.request, "http://example.org", "wd_demo", "Buy", "/"))
local handle = watchdog.request("https://example.org/insights", "wd_demo", "Buy", "/")
assert(handle:getinfo_response_code() == 0)
handle:close()
