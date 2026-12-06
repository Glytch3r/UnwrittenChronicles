UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Zones = UnwrittenChroniclesDev.Zones or {}

function UnwrittenChroniclesDev.Zones.probe()
    sendClientCommand(UnwrittenChroniclesDev.Zones.MODULE, "probe", {})
end
