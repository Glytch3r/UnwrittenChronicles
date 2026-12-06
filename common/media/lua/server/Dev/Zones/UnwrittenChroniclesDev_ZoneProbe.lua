UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Zones = UnwrittenChroniclesDev.Zones or {}
UnwrittenChroniclesDev.Zones.Probe = UnwrittenChroniclesDev.Zones.Probe or {}



UnwrittenChroniclesDev.Zones.Probe.module = "PZZoneHarness"

function UnwrittenChroniclesDev.Zones.Probe.reply(pl, text)
    sendServerCommand(pl, UnwrittenChroniclesDev.Zones.Probe.module, "result", { text = text })
end

function UnwrittenChroniclesDev.Zones.Probe.onClientCommand(module, command, pl, args)
    if module ~= UnwrittenChroniclesDev.Zones.Probe.module or command ~= "probe" then return end
    if not pl or not UnwrittenChroniclesRestore.isAdm(pl) then return end

    if not UnwrittenChroniclesDev.Zones.Engine then
        UnwrittenChroniclesDev.Zones.Probe.reply(pl, "PROBE: engine missing")
        return
    end

    local username = pl:getUsername()
    local x, y, z = pl:getX(), pl:getY(), pl:getZ()
    local zone = UnwrittenChroniclesDev.Zones.Engine.getAuthority(x, y, z)
    local profile = UnwrittenChroniclesDev.Zones.Engine.getProfile(pl)
    local movement = UnwrittenChroniclesDev.Zones.Engine.moveProbe and UnwrittenChroniclesDev.Zones.Engine.moveProbe[username]
    local tags = profile.tags or {}

    UnwrittenChroniclesDev.Zones.Probe.reply(pl,
        "PROBE serverPos=" .. math.floor(x) .. "," .. math.floor(y) .. "," .. tostring(z) ..
        " authority=" .. tostring(zone and zone.id or "none") ..
        " pve=" .. tostring(tags.pve == true) ..
        " range_staff=" .. tostring(tags.range_staff == true) ..
        " adminBypass=" .. tostring(zone and zone.policy.adminBypass ~= false) ..
        " moveEvents=" .. tostring(movement and movement.count or 0) ..
        " lastMove=" .. tostring(movement and (math.floor(movement.x) .. "," .. math.floor(movement.y)) or "none")
    )
end

Events.OnClientCommand.Remove(UnwrittenChroniclesDev.Zones.Probe.onClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesDev.Zones.Probe.onClientCommand)
