UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Zones = UnwrittenChroniclesDev.Zones or {}
UnwrittenChroniclesDev.Zones.MODULE = "UnwrittenChroniclesZoneAdmin"

function UnwrittenChroniclesDev.Zones.request(command, args)
    sendClientCommand(UnwrittenChroniclesDev.Zones.MODULE, command, args or {})
end

function UnwrittenChroniclesDev.Zones.vehicleObserve() UnwrittenChroniclesDev.Zones.request("vehicleMode", { mode = "observe" }) end
function UnwrittenChroniclesDev.Zones.vehicleRebound() UnwrittenChroniclesDev.Zones.request("vehicleMode", { mode = "rebound" }) end

function UnwrittenChroniclesDev.Zones.onServerCommand(module, command, args)
    if module == UnwrittenChroniclesDev.Zones.MODULE and command == "result" then
        print("[UnwrittenChroniclesZoneAdmin] " .. tostring(args and args.text))
    end
end

Events.OnServerCommand.Remove(UnwrittenChroniclesDev.Zones.onServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesDev.Zones.onServerCommand)
