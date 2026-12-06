if getCore():getGameVersion():getMajor() == 41 then return end
require "Dev/Zones/UnwrittenChroniclesDev_ZoneBomb"
UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Zones = UnwrittenChroniclesDev.Zones or {}
UnwrittenChroniclesDev.Zones.Bomb = UnwrittenChroniclesDev.Zones.Bomb or {}

local Bomb = UnwrittenChroniclesDev.Zones.Bomb
Bomb.MODULE = Bomb.MODULE or "PZZoneBomb"

function Bomb.onServerCommand(module, command, args)
    if module ~= Bomb.MODULE or command ~= "blast" then return end
    Bomb.onBlast(args)
end
Events.OnServerCommand.Remove(Bomb.onServerCommand)
Events.OnServerCommand.Add(Bomb.onServerCommand)
