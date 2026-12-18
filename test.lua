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

local tracker = watchdog.new("https://example.org/insights", "wd_demo")
local status, err = tracker:pageview("/?private")
assert(status == nil and err:match("Invalid path"))
assert(not pcall(watchdog.new, "https://u@example.org", "site"))
assert(not pcall(watchdog.payload, "wd_demo", "Buy", "/", {size=12}))
local original = watchdog.send
watchdog.send = function(_, site, name, path)
    assert(site == "wd_demo" and name == "pageview" and path == "/shop")
    return 202
end
assert(tracker:pageview("/shop") == 202)
watchdog.send = original
