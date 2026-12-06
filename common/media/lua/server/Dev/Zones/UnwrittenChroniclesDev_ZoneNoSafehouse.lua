require "Dev/Zones/UnwrittenChroniclesDev_ZoneNoSafehouse"
UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Zones = UnwrittenChroniclesDev.Zones or {}

function UnwrittenChroniclesDev.Zones.NoSafe.onSafehousesChanged()
    local NoSafe = UnwrittenChroniclesDev.Zones.NoSafe
    if not NoSafe.authorityActive() or NoSafe.sweeping then return end
    local engine = UnwrittenChroniclesDev.Zones.Engine
    if not engine then return end
    NoSafe.lastSweep.zoneRevision = nil
    NoSafe.runSweep("safehouse change", engine, true)
end
Events.OnSafehousesChanged.Remove(UnwrittenChroniclesDev.Zones.NoSafe.onSafehousesChanged)
Events.OnSafehousesChanged.Add(UnwrittenChroniclesDev.Zones.NoSafe.onSafehousesChanged)

if UnwrittenChroniclesDev.Zones.Engine.save ~= UnwrittenChroniclesDev.Zones.NoSafe.wrappedSave then
    UnwrittenChroniclesDev.Zones.NoSafe.engineSaveHook = UnwrittenChroniclesDev.Zones.Engine.save
    function UnwrittenChroniclesDev.Zones.Engine.save()
        UnwrittenChroniclesDev.Zones.NoSafe.engineSaveHook()
        UnwrittenChroniclesDev.Zones.NoSafe.sweepOnZoneEdit()
    end
    UnwrittenChroniclesDev.Zones.NoSafe.wrappedSave = UnwrittenChroniclesDev.Zones.Engine.save
end
