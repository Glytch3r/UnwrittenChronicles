UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Cage = UnwrittenChroniclesDev.Cage or {}


UnwrittenChroniclesDev.Cage.scoreboardContext = nil
UnwrittenChroniclesDev.Cage.usersListContext = nil
UnwrittenChroniclesDev.Cage.populateScoreboard = nil
UnwrittenChroniclesDev.Cage.hookScoreboard = nil

UnwrittenChroniclesDev.Cage.entries = UnwrittenChroniclesDev.Cage.entries or {}
UnwrittenChroniclesDev.Cage.window = UnwrittenChroniclesDev.Cage.window or nil

function UnwrittenChroniclesDev.Cage.isSteamMode()
    return getSteamModeActive and getSteamModeActive() or false
end

function UnwrittenChroniclesDev.Cage.requestState()
    if sendClientCommand then sendClientCommand("UnwrittenChroniclesDevCage", "list", {}) end
end

function UnwrittenChroniclesDev.Cage.onServerCommand(module, command, args)
    if module ~= "UnwrittenChroniclesDevCage" or command ~= "state" then return end
    UnwrittenChroniclesDev.Cage.entries = args and args.entries or {}
end

function UnwrittenChroniclesDev.Cage.getEntry(username)
    if not username then return nil end
    local usernameKey = string.lower(tostring(username))
    for _, entry in ipairs(UnwrittenChroniclesDev.Cage.entries or {}) do
        if string.lower(tostring(entry.username or "")) == usernameKey then return entry end
    end
    return nil
end

function UnwrittenChroniclesDev.Cage.setLocal(username, key, isCaged)
    local pl = getPlayer and getPlayer() or nil
    if not key and pl and pl.getUsername and pl:getUsername() == username then
        if UnwrittenChroniclesDev.Cage.isSteamMode() then
            key = pl.getSteamID and tostring(pl:getSteamID()) or nil
        else
            key = username
        end
    end
    if not key or tostring(key) == "" or tostring(key) == "0" then return false end
    if UnwrittenChroniclesDev.Cage.set and pl and pl.getUsername and pl:getUsername() == username then
        return UnwrittenChroniclesDev.Cage.set(pl, isCaged == true)
    end
    local store = ModData and ModData.getOrCreate and ModData.getOrCreate("UnwrittenChroniclesDev_IsCaged") or nil
    if not store then return false end
    store.players = store.players or {}
    store.names = store.names or {}
    key = tostring(key)
    if isCaged then
        store.players[key] = true
        store.names[key] = tostring(username or "")
    else
        store.players[key] = nil
        store.names[key] = nil
    end
    if ModData.transmit then ModData.transmit("UnwrittenChroniclesDev_IsCaged") end
    return true
end

function UnwrittenChroniclesDev.Cage.requestSet(username, isCaged)
    if not username or username == "" then return false end
    if isClient and isClient() then
        if not sendClientCommand then return false end
        sendClientCommand("UnwrittenChroniclesDevCage", "set", {
            username = tostring(username),
            isCaged = isCaged == true,
        })
        return true
    end
    return UnwrittenChroniclesDev.Cage.setLocal(username, nil, isCaged == true)
end

function UnwrittenChroniclesDev.Cage.requestToggle(target)
    local username = target and (target.username or (target.getUsername and target:getUsername())) or nil
    if not username or username == "" then return false end
    return UnwrittenChroniclesDev.Cage.requestSet(username, not UnwrittenChroniclesDev.Cage.isTargetCaged(target))
end

function UnwrittenChroniclesDev.Cage.requestLogData(username)
    if not username or username == "" or not sendClientCommand then return false end
    sendClientCommand("UnwrittenChroniclesDevCage", "logData", { username = username })
    return true
end

function UnwrittenChroniclesDev.Cage.requestSteamIdSet(steamId, isCaged)
    UnwrittenChroniclesDev.Cage.requestKeySet(steamId, nil, isCaged)
end

function UnwrittenChroniclesDev.Cage.requestKeySet(key, username, isCaged)
    if not key or key == "" then return false end
    if isClient and isClient() then
        if not sendClientCommand then return false end
        sendClientCommand("UnwrittenChroniclesDevCage", "set", { key = key, username = username, isCaged = isCaged == true })
        return true
    end
    return UnwrittenChroniclesDev.Cage.setLocal(username, key, isCaged == true)
end

function UnwrittenChroniclesDev.Cage.isTargetCaged(targ)
    if not targ then return false end
    local player = targ
    local username = targ.username or (targ.getUsername and targ:getUsername())
    if not player.getCharacterTraits then
        player = username and getPlayerFromUsername and getPlayerFromUsername(username) or nil
    end
    local trait = UnwrittenChroniclesDev.getTrait and UnwrittenChroniclesDev.getTrait("UnwrittenChroniclesDev:Caged") or nil
    -- Native trait packets reach the owner's connection, not observing admins.
    -- Own input restrictions follow that packet; remote menus follow the server list.
    local isLocal = player and (player == (getPlayer and getPlayer() or nil)
        or (player.isLocalPlayer and player:isLocalPlayer()))
    if isLocal and trait and UnwrittenChroniclesDev.hasTrait then return UnwrittenChroniclesDev.hasTrait(player, trait) == true end
    local entry = UnwrittenChroniclesDev.Cage.getEntry(username)
    if entry then return entry.isCaged == true end
    return player and trait and UnwrittenChroniclesDev.hasTrait and UnwrittenChroniclesDev.hasTrait(player, trait) == true or false
end

Events.OnServerCommand.Remove(UnwrittenChroniclesDev.Cage.onServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesDev.Cage.onServerCommand)
Events.OnConnected.Remove(UnwrittenChroniclesDev.Cage.requestState)
Events.OnConnected.Add(UnwrittenChroniclesDev.Cage.requestState)

--[[ 
function UnwrittenChroniclesDev.Cage.addTargetOptions(context, targ)
    if not UnwrittenChroniclesRestore.isAdm() or not context or not targ then return end
    local user = targ.username or (targ.getUsername and targ:getUsername())
    if not user or user == "" then return end
    if UnwrittenChroniclesDev.Cage.isTargetCaged(targ) then
        context:addOption("Remove Caged Trait: " .. tostring(user), nil, UnwrittenChroniclesDev.Cage.requestSet, user, false)
    else
        context:addOption("Add Caged Trait: " .. tostring(user), nil, UnwrittenChroniclesDev.Cage.requestSet, user, true)
    end
    context:addOption("Log Data: " .. tostring(user), nil, UnwrittenChroniclesDev.Cage.requestLogData, user)
end

function UnwrittenChroniclesDev.Cage.getWorldTarget(context)
    if not context or not context.options then return nil end
    for _, option in ipairs(context.options) do
        local target = option.param4
        if target and instanceof(target, "IsoPlayer") then return target end
    end
    return nil
end

function UnwrittenChroniclesDev.Cage.addWorldContext(plNum, context, worldobjects, test)
    if test or not UnwrittenChroniclesRestore.isAdm() then return end
    UnwrittenChroniclesDev.Cage.addTargetOptions(context, UnwrittenChroniclesDev.Cage.getWorldTarget(context))
end
Events.OnFillWorldObjectContextMenu.Remove(UnwrittenChroniclesDev.Cage.addWorldContext)
Events.OnFillWorldObjectContextMenu.Add(UnwrittenChroniclesDev.Cage.addWorldContext)
]]

