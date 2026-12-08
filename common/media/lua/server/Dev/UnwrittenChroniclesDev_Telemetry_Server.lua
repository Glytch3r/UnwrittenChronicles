if not isServer() then return end

UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Telemetry = UnwrittenChroniclesDev.Telemetry or {}
UnwrittenChroniclesDev.Telemetry.module = "UnwrittenChroniclesDevTelemetry"
UnwrittenChroniclesDev.Telemetry.cache = UnwrittenChroniclesDev.Telemetry.cache or {}

function UnwrittenChroniclesDev.Telemetry.now()
    if type(getTimestampMs) == "function" then
        local ok, ms = pcall(getTimestampMs)
        if ok then
            local n = tonumber(ms)
            if n then return n end
        end
    end
    if type(getTimestamp) == "function" then
        local ok, sec = pcall(getTimestamp)
        if ok then
            local n = tonumber(sec)
            if n then return n * 1000 end
        end
    end
    return 0
end

local function isAdmSafe(pl)
    local mdl = UnwrittenChroniclesRestore
    if type(mdl) ~= "table" or type(mdl.isAdm) ~= "function" then return false end
    local ok, res = pcall(mdl.isAdm, pl)
    return ok and res == true
end

function UnwrittenChroniclesDev.Telemetry.handleClientCommand(module, command, pl, args)
    if module ~= UnwrittenChroniclesDev.Telemetry.module then return end
    if not pl then return end
    args = type(args) == "table" and args or {}

    if command == "report" then
        local fps = tonumber(args.fps)
        local ping = tonumber(args.ping)
        if not fps or not ping then return end
        fps = math.max(0, math.min(1000, math.floor(fps)))
        ping = math.max(0, math.min(100000, math.floor(ping)))
        UnwrittenChroniclesDev.Telemetry.cache[pl:getUsername()] = { fps = fps, ping = ping, time = UnwrittenChroniclesDev.Telemetry.now() }
        return
    end

    if command == "request" then
        if not isAdmSafe(pl) then return end
        local targetUser = tostring(args.target or "")
        if targetUser == "" or #targetUser > 30 then return end
        local entry = UnwrittenChroniclesDev.Telemetry.cache[targetUser]
        if not entry then
            sendServerCommand(pl, UnwrittenChroniclesDev.Telemetry.module, "show", { user = targetUser, none = true })
            return
        end
        sendServerCommand(pl, UnwrittenChroniclesDev.Telemetry.module, "show", {
            user = targetUser,
            fps = entry.fps,
            ping = entry.ping,
            age = UnwrittenChroniclesDev.Telemetry.now() - entry.time,
        })
    end
end
function UnwrittenChroniclesDev.Telemetry.onClientCommand(module, command, pl, args)
    local ok, err = pcall(UnwrittenChroniclesDev.Telemetry.handleClientCommand, module, command, pl, args)
    if not ok then
        print("[UnwrittenChroniclesDev] Telemetry command error: " .. tostring(err))
    end
end
Events.OnClientCommand.Remove(UnwrittenChroniclesDev.Telemetry.onClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesDev.Telemetry.onClientCommand)