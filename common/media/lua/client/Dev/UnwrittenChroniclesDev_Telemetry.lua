if not isClient() then return end

UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Telemetry = UnwrittenChroniclesDev.Telemetry or {}
UnwrittenChroniclesDev.Telemetry.module = "UnwrittenChroniclesDevTelemetry"

function UnwrittenChroniclesDev.Telemetry.getFPS()
    if type(getAverageFPS) ~= "function" then return 0 end
    local ok, fps = pcall(getAverageFPS)
    if not ok then return 0 end
    fps = tonumber(fps)
    if not fps then return 0 end
    return math.max(0, math.floor(fps))
end

function UnwrittenChroniclesDev.Telemetry.getPing()
    if type(getMPStatus) ~= "function" then return 0 end
    local ok, status = pcall(getMPStatus)
    if not ok or type(status) ~= "table" then return 0 end
    local ping = tonumber(status["lastPing"])
    if not ping then return 0 end
    return math.max(0, math.floor(ping))
end

function UnwrittenChroniclesDev.Telemetry.report()
    if type(sendClientCommand) ~= "function" then return end
    local ok = pcall(sendClientCommand, UnwrittenChroniclesDev.Telemetry.module, "report", {
        fps = UnwrittenChroniclesDev.Telemetry.getFPS(),
        ping = UnwrittenChroniclesDev.Telemetry.getPing(),
    })
    if not ok then return end
end

function UnwrittenChroniclesDev.Telemetry.isDamagingHit(char, targ)
    if type(char) == "userdata" and char.isDoShove then
        local okShove, isShove = pcall(function() return char:isDoShove() end)
        if okShove and isShove then return false end
    end
    local pvp = UnwrittenChroniclesDev.PvP
    if type(pvp) ~= "table" or type(pvp.isEnabled) ~= "function" then
        return true
    end
    local okEnabled, enabled = pcall(pvp.isEnabled)
    if not okEnabled or not enabled then return true end
    if type(pvp.isHitProtected) == "function" then
        local okProt, protected = pcall(pvp.isHitProtected, char, targ)
        if okProt and protected then return false end
    end
    return true
end

function UnwrittenChroniclesDev.Telemetry.handleWeaponHit(char, targ, wpn)
    if type(ol) ~= "function" then return end
    local okOnline, online = pcall(ol)
    if not okOnline or not online then return end
    if not targ then return end
    if type(getPlayer) ~= "function" then return end
    local okPl, pl = pcall(getPlayer)
    if not okPl or not pl or targ ~= pl then return end
    if not char or type(instanceof) ~= "function" then return end
    local okInst, isPl = pcall(instanceof, char, "IsoPlayer")
    if not okInst or not isPl then return end
    if not UnwrittenChroniclesDev.Telemetry.isDamagingHit(char, targ) then return end
    UnwrittenChroniclesDev.Telemetry.report()
end

function UnwrittenChroniclesDev.Telemetry.onWeaponHit(char, targ, wpn)
    local ok, err = pcall(UnwrittenChroniclesDev.Telemetry.handleWeaponHit, char, targ, wpn)
    if not ok then
        print("[UnwrittenChroniclesDev] Telemetry weapon-hit error: " .. tostring(err))
    end
end
Events.OnWeaponHitCharacter.Remove(UnwrittenChroniclesDev.Telemetry.onWeaponHit)
Events.OnWeaponHitCharacter.Add(UnwrittenChroniclesDev.Telemetry.onWeaponHit)

function UnwrittenChroniclesDev.Telemetry.request(username)
    if not username then return end
    if type(ol) ~= "function" then return end
    local okOnline, online = pcall(ol)
    if not okOnline or not online then return end
    if type(sendClientCommand) ~= "function" then return end
    pcall(sendClientCommand, UnwrittenChroniclesDev.Telemetry.module, "request", { target = tostring(username) })
end

function UnwrittenChroniclesDev.Telemetry.handleShowResult(args)
    args = type(args) == "table" and args or {}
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

function UnwrittenChroniclesDev.Telemetry.showResult(args)
    local ok, err = pcall(UnwrittenChroniclesDev.Telemetry.handleShowResult, args)
    if not ok then
        print("[UnwrittenChroniclesDev] Telemetry show error: " .. tostring(err))
    end
end

function UnwrittenChroniclesDev.Telemetry.handleServerCommand(module, command, args)
    if module ~= UnwrittenChroniclesDev.Telemetry.module then return end
    if command == "show" then
        UnwrittenChroniclesDev.Telemetry.showResult(args)
    end
end

function UnwrittenChroniclesDev.Telemetry.onServerCommand(module, command, args)
    local ok, err = pcall(UnwrittenChroniclesDev.Telemetry.handleServerCommand, module, command, args)
    if not ok then
        print("[UnwrittenChroniclesDev] Telemetry server-command error: " .. tostring(err))
    end
end
Events.OnServerCommand.Remove(UnwrittenChroniclesDev.Telemetry.onServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesDev.Telemetry.onServerCommand)