UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Zones = UnwrittenChroniclesDev.Zones or {}
UnwrittenChroniclesDev.Zones.MODULE = "PZZoneHarness"

function UnwrittenChroniclesDev.Zones.request(command, args)
    sendClientCommand(UnwrittenChroniclesDev.Zones.MODULE, command, args or {})
end

function UnwrittenChroniclesDev.Zones.demoHere() UnwrittenChroniclesDev.Zones.request("demoHere") end
function UnwrittenChroniclesDev.Zones.clear() UnwrittenChroniclesDev.Zones.request("clear") end
function UnwrittenChroniclesDev.Zones.status() UnwrittenChroniclesDev.Zones.request("status") end
function UnwrittenChroniclesDev.Zones.vehicleObserve() UnwrittenChroniclesDev.Zones.request("vehicleMode", { mode = "observe" }) end
function UnwrittenChroniclesDev.Zones.vehicleRebound() UnwrittenChroniclesDev.Zones.request("vehicleMode", { mode = "rebound" }) end
function UnwrittenChroniclesDev.Zones.profileNone(username) UnwrittenChroniclesDev.Zones.request("profile", { username = username, profile = "none" }) end
function UnwrittenChroniclesDev.Zones.profilePve(username) UnwrittenChroniclesDev.Zones.request("profile", { username = username, profile = "pve" }) end
function UnwrittenChroniclesDev.Zones.profileRangeStaff(username) UnwrittenChroniclesDev.Zones.request("profile", { username = username, profile = "range_staff" }) end
function UnwrittenChroniclesDev.Zones.profileBoth(username) UnwrittenChroniclesDev.Zones.request("profile", { username = username, profile = "both" }) end

function UnwrittenChroniclesDev.Zones.onServerCommand(module, command, args)
    if module == UnwrittenChroniclesDev.Zones.MODULE and command == "result" then
        print("[PZZoneHarness] " .. tostring(args and args.text))
    end
end

Events.OnServerCommand.Remove(UnwrittenChroniclesDev.Zones.onServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesDev.Zones.onServerCommand)
