if not isClient() then return end

UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Telemetry = UnwrittenChroniclesDev.Telemetry or {}
UnwrittenChroniclesDev.Telemetry.module = "UnwrittenChroniclesDevTelemetry"

function UnwrittenChroniclesDev.Telemetry.getFPS()
    local fps = getAverageFPS and tonumber(getAverageFPS()) or 0
    return math.max(0, math.floor(fps or 0))
end

function UnwrittenChroniclesDev.Telemetry.getPing()
    local status = getMPStatus and getMPStatus() or nil
    local ping = status and tonumber(status["lastPing"]) or 0
    return math.max(0, math.floor(ping or 0))
end

function UnwrittenChroniclesDev.Telemetry.report()
    sendClientCommand(UnwrittenChroniclesDev.Telemetry.module, "report", {
        fps = UnwrittenChroniclesDev.Telemetry.getFPS(),
        ping = UnwrittenChroniclesDev.Telemetry.getPing(),
    })
end

function UnwrittenChroniclesDev.Telemetry.isDamagingHit(char, targ)
    if char.isDoShove and char:isDoShove() then return false end
    if not UnwrittenChroniclesDev.PvP or not UnwrittenChroniclesDev.PvP.isEnabled or not UnwrittenChroniclesDev.PvP.isEnabled() then
        return true
    end
    if UnwrittenChroniclesDev.PvP.isHitProtected and UnwrittenChroniclesDev.PvP.isHitProtected(char, targ) then return false end
    return true
end

function UnwrittenChroniclesDev.Telemetry.onWeaponHit(char, targ, wpn)
    if not ol() then return end
    if not targ or targ ~= getPlayer() then return end
    if not char or not instanceof(char, "IsoPlayer") then return end
    if not UnwrittenChroniclesDev.Telemetry.isDamagingHit(char, targ) then return end
    UnwrittenChroniclesDev.Telemetry.report()
end
Events.OnWeaponHitCharacter.Remove(UnwrittenChroniclesDev.Telemetry.onWeaponHit)
Events.OnWeaponHitCharacter.Add(UnwrittenChroniclesDev.Telemetry.onWeaponHit)

function UnwrittenChroniclesDev.Telemetry.request(username)
    if not username or not ol() then return end
    sendClientCommand(UnwrittenChroniclesDev.Telemetry.module, "request", { target = tostring(username) })
end

function UnwrittenChroniclesDev.Telemetry.showResult(args)
    args = args or {}
    local user = tostring(args.user or "?")
    if args.none then
        if ISAlert.instance then
            ISAlert.instance.servermsg = "No telemetry yet for " .. user .. " (updates when hit by PvP)"
            ISAlert.instance.servermsgTimer = 5000
        end
        return
    end
    local fps = math.floor(tonumber(args.fps) or 0)
    local ping = math.floor(tonumber(args.ping) or 0)
    local text = user .. " - FPS: " .. fps .. ", Ping: " .. ping .. " ms"
    local age = tonumber(args.age)
    if age and age > 0 then
        text = text .. " (" .. math.floor(age / 1000) .. "s ago)"
    end
    if ISAlert.instance then
        ISAlert.instance.servermsg = text
        ISAlert.instance.servermsgTimer = 5000
    end
    print("[UnwrittenChroniclesDev] Telemetry " .. text)
end

function UnwrittenChroniclesDev.Telemetry.onServerCommand(module, command, args)
    if module ~= UnwrittenChroniclesDev.Telemetry.module then return end
    if command == "show" then
        UnwrittenChroniclesDev.Telemetry.showResult(args)
    end
end
Events.OnServerCommand.Remove(UnwrittenChroniclesDev.Telemetry.onServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesDev.Telemetry.onServerCommand)