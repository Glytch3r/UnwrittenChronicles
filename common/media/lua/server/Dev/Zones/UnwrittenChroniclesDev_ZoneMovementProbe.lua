require "UnwrittenChroniclesProductionDiagnostics"
UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Zones = UnwrittenChroniclesDev.Zones or {}
UnwrittenChroniclesDev.Zones.MovementProbe = UnwrittenChroniclesDev.Zones.MovementProbe or {}
UnwrittenChroniclesDev.Zones.Engine.moveProbe = UnwrittenChroniclesDev.Zones.Engine.moveProbe or {}

if UnwrittenChroniclesDev.Zones.MovementProbe.onPlayerMove then
    Events.OnPlayerMove.Remove(UnwrittenChroniclesDev.Zones.MovementProbe.onPlayerMove)
end

function UnwrittenChroniclesDev.Zones.MovementProbe.onPlayerMove(pl)
    if not UnwrittenChroniclesProductionDiagnostics.isEnabled() or not pl then return end
    local username = pl:getUsername()
    UnwrittenChroniclesDev.Zones.Engine.moveProbe[username] = {
        count = (UnwrittenChroniclesDev.Zones.Engine.moveProbe[username] and UnwrittenChroniclesDev.Zones.Engine.moveProbe[username].count or 0) + 1,
        x = pl:getX(),
        y = pl:getY(),
        z = pl:getZ(),
    }
end

UnwrittenChroniclesDev.Zones.MovementProbe.moveWatch = UnwrittenChroniclesDev.Zones.MovementProbe.moveWatch or {}

function UnwrittenChroniclesDev.Zones.MovementProbe.onTick()
    if isClient and isClient() and not (isServer and isServer()) then return end
    if not UnwrittenChroniclesProductionDiagnostics.isEnabled() then return end
    local now = getTimestampMs()
    if UnwrittenChroniclesDev.Zones.MovementProbe.tickAt and now >= UnwrittenChroniclesDev.Zones.MovementProbe.tickAt
        and now - UnwrittenChroniclesDev.Zones.MovementProbe.tickAt < 250 then return end
    UnwrittenChroniclesDev.Zones.MovementProbe.tickAt = now
    UnwrittenChroniclesRestore.forEachMovedPlayer(UnwrittenChroniclesDev.Zones.MovementProbe.moveWatch,
        UnwrittenChroniclesDev.Zones.MovementProbe.onPlayerMove)
end
Events.OnTick.Remove(UnwrittenChroniclesDev.Zones.MovementProbe.onTick)
Events.OnTick.Add(UnwrittenChroniclesDev.Zones.MovementProbe.onTick)

-- Sandbox settings are available by server start; no movement hook by default.
if UnwrittenChroniclesDev.Zones.MovementProbe.configure then
    Events.OnServerStarted.Remove(UnwrittenChroniclesDev.Zones.MovementProbe.configure)
end
function UnwrittenChroniclesDev.Zones.MovementProbe.configure()
    Events.OnPlayerMove.Remove(UnwrittenChroniclesDev.Zones.MovementProbe.onPlayerMove)
    UnwrittenChroniclesDev.Zones.MovementProbe.moveWatch = {}
    UnwrittenChroniclesDev.Zones.MovementProbe.tickAt = nil
end
Events.OnServerStarted.Remove(UnwrittenChroniclesDev.Zones.MovementProbe.configure)
Events.OnServerStarted.Add(UnwrittenChroniclesDev.Zones.MovementProbe.configure)
