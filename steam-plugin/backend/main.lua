local millennium = require("millennium")
local utils = require("utils")
local logger = require("logger")

-- Steam runs plugins inside its runtime container, which has no gdbus: use the system's, with the
-- system's own loader and libraries (visible there under /run/host).
local GDBUS = "gdbus"
local host = io.open("/run/host/usr/bin/gdbus", "r")
if host then
    host:close()
    GDBUS = "/run/host/lib64/ld-linux-x86-64.so.2 --library-path /run/host/usr/lib/x86_64-linux-gnu /run/host/usr/bin/gdbus"
end

-- "percent,pending": percent -1 = nothing is downloading. Sent as a taskbar launcher signal,
-- which the Plasma taskbar and the Plasmatile widget already listen to.
function report(state)
    local percent, pending = tostring(state):match("^(%-?%d+),(%d+)$")
    if not percent then return "bad" end
    percent, pending = tonumber(percent), tonumber(pending)
    local props = string.format(
        "{'progress': <double %.2f>, 'progress-visible': <%s>, 'count': <int64 %d>, 'count-visible': <%s>}",
        math.max(0, math.min(100, percent)) / 100, tostring(percent >= 0), pending, tostring(pending > 0))
    local output, status = utils.exec("unset LD_LIBRARY_PATH LD_PRELOAD; " .. GDBUS .. " emit --session"
        .. " --object-path /com/canonical/unity/launcherentry/plasmatile_steam"
        .. " --signal com.canonical.Unity.LauncherEntry.Update application://steam.desktop \"" .. props .. "\" 2>&1")
    if status ~= 0 then logger:error("gdbus failed: " .. tostring(output)) end
    return "ok"
end

return {
    on_load = function() millennium.ready() end,
    on_unload = function() report("-1,0") end
}
