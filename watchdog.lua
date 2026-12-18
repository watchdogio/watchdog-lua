local json = require "cjson"
local curl = require "cURL"
local watchdog = {}

function watchdog.payload(site, name, path, props)
    assert(utf8.len(site) and not site:find("%c"), "Invalid site")
    assert(site:find("%S") and name:find("%S") and #name <= 80, "Invalid site or name")
    assert(utf8.len(name) and utf8.len(path), "Invalid UTF-8")
    assert(not (name .. path):find("[%z\1-\31\127]"), "Control character")
    assert(not (name .. path):find("\194[\128-\159]"), "Control character")
    assert(path:sub(1, 1) == "/" and #path <= 1024 and not path:find("[?#]"), "Invalid path")
    if props ~= nil then
        assert(type(props) == "table", "Expected properties table")
        for key, value in pairs(props) do
            assert(type(key) == "string" and type(value) == "string", "Expected strings")
            assert(utf8.len(key) and utf8.len(value), "Invalid UTF-8 properties")
        end
        if next(props) == nil then props = nil end
        assert(#json.encode(props) <= 2048, "Properties too large")
    end
    local event = {name = name, path = path, props = props}
    local body = json.encode({site = site, events = {event}})
    assert(#body <= 32768, "Batch too large")
    return body
end

local function check_endpoint(endpoint)
    assert(endpoint:match("^https://[^/%s]+") and not endpoint:find("[?#@%c%s\\]"), "Invalid endpoint")
end

function watchdog.request(endpoint, site, name, path, props)
    check_endpoint(endpoint)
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

local Client = {}
Client.__index = Client

--- Create a tracker for one public site. No request is sent here.
function watchdog.new(endpoint, site)
    check_endpoint(endpoint)
    assert(utf8.len(site) and site:find("%S") and not site:find("%c"), "Invalid site")
    return setmetatable({endpoint = endpoint, site = site}, Client)
end

--- Block until delivery returns a status or nil and an error message.
function Client:track(name, path, props)
    local ok, result = pcall(watchdog.send, self.endpoint, self.site, name, path, props)
    if ok then return result end
    return nil, result
end

function Client:pageview(path)
    return self:track("pageview", path)
end

return watchdog
