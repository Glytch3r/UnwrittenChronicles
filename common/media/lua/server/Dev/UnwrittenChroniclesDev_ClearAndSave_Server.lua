UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.ClearAndSave = UnwrittenChroniclesDev.ClearAndSave or {}
UnwrittenChroniclesDev.ClearAndSave.module = "ClearAndSave"

function UnwrittenChroniclesDev.ClearAndSave.relay(module, command, sender, args)
    if module ~= UnwrittenChroniclesDev.ClearAndSave.module or command ~= UnwrittenChroniclesDev.ClearAndSave.module then return end
    args = args or {}
    sendServerCommand(
        UnwrittenChroniclesDev.ClearAndSave.module,
        UnwrittenChroniclesDev.ClearAndSave.module,
        {senderName = args.senderName or sender:getUsername(), delay = args.delay or 60}
    )
end

Events.OnClientCommand.Remove(UnwrittenChroniclesDev.ClearAndSave.relay)
Events.OnClientCommand.Add(UnwrittenChroniclesDev.ClearAndSave.relay)
