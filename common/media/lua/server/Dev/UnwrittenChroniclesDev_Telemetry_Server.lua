if not isServer() then return end

UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Telemetry = UnwrittenChroniclesDev.Telemetry or {}
UnwrittenChroniclesDev.Telemetry.module = "UnwrittenChroniclesDevTelemetry"
UnwrittenChroniclesDev.Telemetry.cache = UnwrittenChroniclesDev.Telemetry.cache or {}

function UnwrittenChroniclesDev.Telemetry.now()
    return getTimestampMs and getTimestampMs() or getTimestamp() * 1000
end

function UnwrittenChroniclesDev.Telemetry.onClientCommand(module, command, pl, args)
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
        if not UnwrittenChroniclesRestore.isAdm(pl) then return end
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
Events.OnClientCommand.Remove(UnwrittenChroniclesDev.Telemetry.onClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesDev.Telemetry.onClientCommand)