UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}

function UnwrittenChroniclesRestore.onSandboxSyncCommand(module, command, sender, args)
    if module ~= "UnwrittenChroniclesRestore" or command ~= "reParams" then return end
    local targUser = sender:getUsername();
    sendServerCommand("UnwrittenChroniclesRestore", "reParams", {targUser = targUser})
end
Events.OnClientCommand.Remove(UnwrittenChroniclesRestore.onSandboxSyncCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesRestore.onSandboxSyncCommand)
