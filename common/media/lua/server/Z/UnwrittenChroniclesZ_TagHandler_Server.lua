UnwrittenChroniclesZ = UnwrittenChroniclesZ or {}
UnwrittenChroniclesZ.TagHandler = UnwrittenChroniclesZ.TagHandler or {}

UnwrittenChroniclesZ.TagHandler.storeName = "UnwrittenChroniclesZ_AdminTagStates"

function UnwrittenChroniclesZ.TagHandler.getStore()
    local store = ModData.getOrCreate(UnwrittenChroniclesZ.TagHandler.storeName)
    store.states = store.states or {}
    return store
end

function UnwrittenChroniclesZ.TagHandler.sendStates(pl)
    sendServerCommand(pl, "UnwrittenChroniclesZTagHandler", "adminTagStates", { states = UnwrittenChroniclesZ.TagHandler.getStore().states })
end

function UnwrittenChroniclesZ.TagHandler.onClientCommand(module, command, pl, args)
    if module ~= "UnwrittenChroniclesZTagHandler" or not pl then return end
    if command == "requestAdminTagState" then
        UnwrittenChroniclesZ.TagHandler.sendStates(pl)
        return
    end
    if command ~= "setAdminTagState" or not UnwrittenChroniclesRestore.isAdm(pl) or not args then return end
    local user = pl:getUsername()
    if not user then return end
    local shown = args.shown == true
    local store = UnwrittenChroniclesZ.TagHandler.getStore()
    store.states[string.lower(tostring(user))] = shown
    ModData.transmit(UnwrittenChroniclesZ.TagHandler.storeName)
    sendServerCommand("UnwrittenChroniclesZTagHandler", "adminTagState", { user = user, shown = shown })
end
Events.OnClientCommand.Remove(UnwrittenChroniclesZ.TagHandler.onClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesZ.TagHandler.onClientCommand)

function UnwrittenChroniclesZ.TagHandler.onInitGlobalModData()
    UnwrittenChroniclesZ.TagHandler.getStore()
end
Events.OnInitGlobalModData.Remove(UnwrittenChroniclesZ.TagHandler.onInitGlobalModData)
Events.OnInitGlobalModData.Add(UnwrittenChroniclesZ.TagHandler.onInitGlobalModData)
