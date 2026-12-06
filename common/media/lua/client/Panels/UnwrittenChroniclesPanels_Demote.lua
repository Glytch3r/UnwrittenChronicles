UnwrittenChroniclesPanels = UnwrittenChroniclesPanels or {}
UnwrittenChroniclesPanels.table = UnwrittenChroniclesPanels.table or {}
UnwrittenChroniclesPanels.Demote = UnwrittenChroniclesPanels.Demote or {}

UnwrittenChroniclesPanels.Demote.ADM_MODULE = "UnwrittenChroniclesZ_access"
UnwrittenChroniclesPanels.Demote.ADM_LOST_COMMAND = "accessLost"

function UnwrittenChroniclesPanels.Demote.doDemote(pl)
    pl = pl or getPlayer()
    if not pl then return end
    UnwrittenChroniclesPanels.CloseAdminPanels()
end

function UnwrittenChroniclesPanels.Demote.onServerCommand(module, command, args)
    if module ~= UnwrittenChroniclesPanels.Demote.ADM_MODULE or command ~= UnwrittenChroniclesPanels.Demote.ADM_LOST_COMMAND then return end
    UnwrittenChroniclesPanels.Demote.doDemote(getPlayer())
end
Events.OnServerCommand.Remove(UnwrittenChroniclesPanels.Demote.onServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesPanels.Demote.onServerCommand)
