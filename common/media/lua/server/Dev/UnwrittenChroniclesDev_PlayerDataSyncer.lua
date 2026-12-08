-- Multiplayer clients also load server-directory Lua. Trait assignment and
-- native replication must remain on the authoritative server.
if isClient and isClient() then return end
UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.PlayerDataSyncer = UnwrittenChroniclesDev.PlayerDataSyncer or {}
local Syncer = UnwrittenChroniclesDev.PlayerDataSyncer
Syncer.stateRevision = Syncer.stateRevision or 0
Syncer.pveSent = setmetatable({}, {__mode="k"})
Syncer.StoreName = "UnwrittenChroniclesDev_TraitSyncer"
Syncer.Traits = {"UnwrittenChroniclesDev:TheRangeStaff", "UnwrittenChroniclesDev:Caged", "UnwrittenChroniclesDev:InjuredPvP", "UnwrittenChroniclesDev:PvE"}
function Syncer.getStore()
    local store = ModData.getOrCreate(Syncer.StoreName); store.players = store.players or {}; return store
end
function Syncer.findPlayer(username)
    if not username or not getOnlinePlayers then return nil end
    local players = getOnlinePlayers()
    for i = 0, players:size() - 1 do
        if string.lower(tostring(players:get(i):getUsername())) == string.lower(tostring(username)) then return players:get(i) end
    end
    return nil
end
local function pveContext(pl)
    if not pl or not pl.getUsername then return {ready=false,pve=false,reason="No connected character"} end
    local pve = UnwrittenChroniclesDev.hasTrait and UnwrittenChroniclesDev.hasTrait(pl,"UnwrittenChroniclesDev:PvE")==true or false
    return {ready=true,pve=pve,username=tostring(pl:getUsername()),onlineId=pl.getOnlineID and pl:getOnlineID() or nil,
        contextId="pve:"..tostring(pl:getUsername()),pveRevision=0}
end
local function contextSignature(context)
    return tostring(context.contextId)..":"..tostring(context.pve)..":"..tostring(context.onlineId)
end
function Syncer.getStateRecord(pl, record, cageEntry)
    local state = {}
    for _, traitId in ipairs(Syncer.Traits) do
        if traitId == "UnwrittenChroniclesDev:Caged" then
            state[traitId] = cageEntry and cageEntry.isCaged == true or false
        elseif traitId == "UnwrittenChroniclesDev:PvE" then
            local context=pl and pveContext(pl)
            if context and context.ready then state[traitId]=context.pve end
        elseif record and record[traitId] ~= nil then
            state[traitId] = record[traitId] == true
        else
            state[traitId] = UnwrittenChroniclesDev.hasTrait and UnwrittenChroniclesDev.hasTrait(pl, traitId) or false
        end
    end
    return state
end
function Syncer.getStateEntries()
    local entries = {}
    local seen = {}
    local store = Syncer.getStore()
    local cageEntries = UnwrittenChroniclesDev.Cage and UnwrittenChroniclesDev.Cage.getEntries and UnwrittenChroniclesDev.Cage.getEntries() or {}
    local cages = {}
    for _, entry in ipairs(cageEntries) do
        if entry.username then cages[string.lower(tostring(entry.username))] = entry end
    end
    local pls = getOnlinePlayers and getOnlinePlayers() or nil
    if pls then
        for i = 0, pls:size() - 1 do
            local pl = pls:get(i)
            local user = pl and pl.getUsername and tostring(pl:getUsername()) or nil
            if user then
                entries[#entries + 1] = {username = user, traits = Syncer.getStateRecord(pl, store.players[user], cages[string.lower(user)]), context=pveContext(pl)}
                seen[string.lower(user)] = true
            end
        end
    end
    for user, record in pairs(store.players) do
        if not seen[string.lower(tostring(user))] then
            local traits = {}
            for traitId, enabled in pairs(record) do if traitId~="UnwrittenChroniclesDev:PvE" then traits[traitId] = enabled end end
            local cageEntry = cages[string.lower(tostring(user))]
            traits["UnwrittenChroniclesDev:Caged"] = cageEntry and cageEntry.isCaged == true or false
            entries[#entries + 1] = {username = user, traits = traits}
            seen[string.lower(tostring(user))] = true
        end
    end
    for _, entry in ipairs(cageEntries) do
        local user = entry.username
        if user and not seen[string.lower(tostring(user))] then
            entries[#entries + 1] = {username = user, traits = Syncer.getStateRecord(nil, nil, entry)}
            seen[string.lower(tostring(user))] = true
        end
    end
    return entries
end
function Syncer.sendState(player,requestId)
    sendServerCommand(player, "UnwrittenChroniclesDevPlayerDataSyncer", "state", {
        entries=Syncer.getStateEntries(),
        revision=Syncer.stateRevision,requestId=requestId,
    })
end
function Syncer.sendAdminStates(requester)
    -- A push invalidates observations. Only a correlated fresh request may
    -- supply an actionable body/profile token to an administrator's UI.
    local players=getOnlinePlayers and getOnlinePlayers()
    if players then for i=0,players:size()-1 do
        local player=players:get(i)
        if UnwrittenChroniclesRestore.isAdm(player) then
            sendServerCommand(player,"UnwrittenChroniclesDevPlayerDataSyncer","invalidate",{revision=Syncer.stateRevision})
        end
    end end
end
Syncer.ownerRequests=setmetatable({}, {__mode="k"})
function Syncer.sendOwner(player,requestId)
    local context=pveContext(player)
    if not context.ready then return end
    local token=requestId or Syncer.ownerRequests[player]
    if not token then return end
    sendServerCommand(player,"UnwrittenChroniclesDevPlayerDataSyncer","pve",{context=context,requestId=token,revision=Syncer.stateRevision})
end

function Syncer.getStoredRecord(username)
    local players = Syncer.getStore().players
    local found, key
    for name, record in pairs(players) do
        if string.lower(tostring(name)) == string.lower(tostring(username)) then
            -- Do not guess if old data contains conflicting account spellings.
            if found then return nil, nil, true end
            found, key = record, name
        end
    end
    return found, key, false
end
function Syncer.applyOnline(username, traitId, enabled, exactTarget)
    local target = exactTarget or Syncer.findPlayer(username)
    if not target then return true end
    if traitId == "UnwrittenChroniclesDev:Caged" and UnwrittenChroniclesDev.Cage and UnwrittenChroniclesDev.Cage.set then
        UnwrittenChroniclesDev.Cage.set(target, enabled)
        return
    end
    if not target:getCharacterTraits() or not UnwrittenChroniclesDev.hasTrait then return false end
    if traitId == "UnwrittenChroniclesDev:PvE" then
        -- This status trait has no XP boosts. Resolve its registered B42 type
        -- directly; neither display-label lookup nor the admin SyncXp path is needed.
        local trait = UnwrittenChroniclesDev.getTrait and UnwrittenChroniclesDev.getTrait(traitId)
        if not trait then return false end
        if target:hasTrait(trait) ~= enabled then
            if enabled then target:getCharacterTraits():add(trait)
            else target:getCharacterTraits():remove(trait) end
        end
    elseif UnwrittenChroniclesDev.hasTrait(target, traitId) ~= enabled then
        if not UnwrittenChroniclesDev.setTrait then return false end
        UnwrittenChroniclesDev.setTrait(traitId, enabled, target)
    end
    if UnwrittenChroniclesDev.hasTrait(target, traitId) ~= enabled then return false end
    if sendSyncPlayerFields then sendSyncPlayerFields(target, 2) end
    if traitId == "UnwrittenChroniclesDev:PvE" then
        Syncer.stateRevision = Syncer.stateRevision + 1
        local context=pveContext(target)
        Syncer.pveSent[target]=contextSignature(context)
        Syncer.sendOwner(target)
    end
    if traitId == "UnwrittenChroniclesDev:PvE" and UnwrittenChroniclesDev.PvEPolicy and UnwrittenChroniclesDev.PvEPolicy.refreshPlayer then
        UnwrittenChroniclesDev.PvEPolicy.refreshPlayer(target)
    end
    return true
end
function Syncer.onClientCommand(module, command, player, args)
    if module ~= "UnwrittenChroniclesDevPlayerDataSyncer" then return end
    if command=="owner" then
        -- The transport supplies player. Never accept an account or body from
        -- this request; its bounded nonce only correlates the owner's reply.
        if type(args)=="table" and type(args.requestId)=="string" and #args.requestId<=96 then
            local now=getTimestampMs();local previous=Syncer.ownerRequests[player]
            local last=Syncer.ownerRequestTime and Syncer.ownerRequestTime[player]
            if last and now>=last and now-last<500 then return end
            Syncer.ownerRequestTime=Syncer.ownerRequestTime or setmetatable({}, {__mode="k"})
            Syncer.ownerRequestTime[player]=now;Syncer.ownerRequests[player]=args.requestId
            Syncer.sendOwner(player,args.requestId)
        end
        return
    end
    if not UnwrittenChroniclesRestore.isAdm(player) then return end
    local store = Syncer.getStore()
    if command == "list" then
        if type(args)=="table" and type(args.requestId)=="string" and #args.requestId<=96 then Syncer.sendState(player,args.requestId) end
        return
    end
    if command ~= "set" or type(args) ~= "table" or not args.username or not args.trait then return end
    local allowed = false; for _, traitId in ipairs(Syncer.Traits) do if traitId == args.trait then allowed = true; break end end
    if not allowed then return end
    if type(args.username) ~= "string" or args.username == "" or #args.username > 128
        or args.username:find("[%c]") or type(args.enabled) ~= "boolean" then return end
    if args.trait=="UnwrittenChroniclesDev:PvE" then
        local target=Syncer.findPlayer(args.username)
        if target then
            local expected=args.context
            if type(expected)=="table" then
                local actual=pveContext(target)
                if tostring(expected.contextId)~=tostring(actual.contextId) or expected.onlineId~=actual.onlineId then
                    sendServerCommand(player,"UnwrittenChroniclesDevPlayerDataSyncer","error",{message="Target changed; refresh before applying."})
                    Syncer.sendAdminStates(player)
                    return
                end
            end
        elseif type(args.context)=="table" and args.context.onlineId~=nil then
            sendServerCommand(player,"UnwrittenChroniclesDevPlayerDataSyncer","error",{message="Target changed; refresh before applying."})
            Syncer.sendAdminStates(player)
            return
        end
        if not Syncer.applyOnline(args.username,args.trait,args.enabled,target) then
            sendServerCommand(player,"UnwrittenChroniclesDevPlayerDataSyncer","error",{message="Trait change was not applied; refresh and retry."})
            Syncer.sendAdminStates(player)
            return
        end
        local record,recordKey,ambiguous=Syncer.getStoredRecord(args.username)
        if ambiguous then
            sendServerCommand(player,"UnwrittenChroniclesDevPlayerDataSyncer","error",{message="Conflicting stored usernames; review trait assignments."})
            Syncer.sendAdminStates(player)
            return
        end
        record=record or {}
        if recordKey and recordKey~=args.username then store.players[recordKey]=nil end
        store.players[args.username]=record
        record[args.trait]=args.enabled
        if not target then Syncer.stateRevision=Syncer.stateRevision+1 end
        ModData.transmit(Syncer.StoreName)
        sendServerCommand(player,"UnwrittenChroniclesDevPlayerDataSyncer","result",{message="PvE "..(args.enabled and "enabled" or "disabled").." for "..args.username.."."})
        Syncer.sendAdminStates(player)
        return
    end
    if args.trait == "UnwrittenChroniclesDev:Caged" then
        local cage = UnwrittenChroniclesDev.Cage
        if not cage or not cage.onClientCommand or not cage.getEntries then return end
        local request = {username = tostring(args.username), isCaged = args.enabled == true}
        for _, entry in ipairs(cage.getEntries()) do
            if string.lower(tostring(entry.username or "")) == string.lower(request.username) then
                request.key = entry.key
                break
            end
        end
        cage.onClientCommand("UnwrittenChroniclesDevCage", "set", player, request)
        Syncer.sendState(player)
        return
    end
    local target = Syncer.findPlayer(args.username)
    local username = target and tostring(target:getUsername()) or args.username
    local record, recordKey, ambiguous = Syncer.getStoredRecord(username)
    if ambiguous then
        sendServerCommand(player, "UnwrittenChroniclesDevPlayerDataSyncer", "error", {message="Conflicting stored usernames; review trait assignments."})
        return
    end
    if not Syncer.applyOnline(username, args.trait, args.enabled) then
        sendServerCommand(player, "UnwrittenChroniclesDevPlayerDataSyncer", "error", {message="Trait change was not applied; refresh and retry."})
        return
    end
    record = record or {}
    if recordKey and recordKey ~= username then store.players[recordKey] = nil end
    store.players[username] = record
    record[args.trait] = args.enabled
    if not target then Syncer.stateRevision = Syncer.stateRevision + 1 end
    ModData.transmit(Syncer.StoreName); Syncer.sendAdminStates(player)
end
Syncer.playerSync = setmetatable({}, {__mode="k"})
function Syncer.onPlayerUpdate(player)
    if not player or not player.getUsername then return end
    local now = getTimestampMs and getTimestampMs() or 0
    local last = Syncer.playerSync[player]
    if last and now >= last and now - last < 1000 then return end
    Syncer.playerSync[player] = now
    if player.isDead and player:isDead() then return end
    if not UnwrittenChroniclesDev.hasTrait then return end
    local context=pveContext(player)
    if Syncer.pveSent[player]~=contextSignature(context) then
        Syncer.pveSent[player]=contextSignature(context)
        Syncer.sendOwner(player)
    end
end
-- Dedicated-server remote players do not emit OnPlayerUpdate. Reconcile the
-- authoritative online roster from the server tick instead, once per second.
if Syncer.reconcileOnline then Events.OnTick.Remove(Syncer.reconcileOnline) end
Syncer.lastSweep = nil
function Syncer.reconcileOnline()
    local now = getTimestampMs()
    if Syncer.lastSweep and now >= Syncer.lastSweep and now - Syncer.lastSweep < 1000 then return end
    Syncer.lastSweep = now
    UnwrittenChroniclesRestore.forEachActivePlayer(Syncer.onPlayerUpdate)
end
function Syncer.onInitGlobalModData() Syncer.getStore() end
Events.OnInitGlobalModData.Remove(Syncer.onInitGlobalModData)
Events.OnInitGlobalModData.Add(Syncer.onInitGlobalModData)
Events.OnClientCommand.Remove(Syncer.onClientCommand)
Events.OnClientCommand.Add(Syncer.onClientCommand)
Events.OnPlayerUpdate.Remove(Syncer.onPlayerUpdate)
Events.OnTick.Remove(Syncer.reconcileOnline)
Events.OnTick.Add(Syncer.reconcileOnline)
