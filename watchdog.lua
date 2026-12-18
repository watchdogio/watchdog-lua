local json = require "cjson"
local curl = require "cURL"
local watchdog = {}

function watchdog.payload(site, name, path, props)
    assert(site:find("%S") and name:find("%S") and #name <= 80, "Invalid site or name")
    assert(utf8.len(name) and utf8.len(path), "Invalid UTF-8")
    assert(not (name .. path):find("[%z\1-\31\127]"), "Control character")
    assert(not (name .. path):find("\194[\128-\159]"), "Control character")
    assert(path:sub(1, 1) == "/" and #path <= 1024 and not path:find("[?#]"), "Invalid path")
    if props ~= nil then
        assert(type(props) == "table", "Expected properties table")
        for key, value in pairs(props) do
            assert(type(key) == "string" and type(value) == "string", "Expected strings")
        end
        if next(props) == nil then props = nil end
        assert(#json.encode(props) <= 2048, "Properties too large")
    end
    local event = {name = name, path = path, props = props}
    local body = json.encode({site = site, events = {event}})
    assert(#body <= 32768, "Batch too large")
    return body
end

function watchdog.request(endpoint, site, name, path, props)
    assert(endpoint:match("^https://[^/%s]+") and not endpoint:find("[?#@%c]"), "Invalid endpoint")
    return curl.easy {
        url = endpoint,
        postfields = watchdog.payload(site, name, path, props),
        httpheader = {"Content-Type: text/plain;charset=UTF-8"},
        useragent = "WatchdogLua/1",
        followlocation = false,
        timeout = 10,
        writefunction = function(data) return #data end
    }
end

function watchdog.send(...)
    local handle = watchdog.request(...)
    local ok, result = pcall(function()
        handle:perform()
        return handle:getinfo_response_code()
    end)
    handle:close()
    if not ok then error("Delivery unknown") end
    return result
end

return watchdog
