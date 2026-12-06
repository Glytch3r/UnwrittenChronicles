if isClient and isClient() then return end

UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Cage = UnwrittenChroniclesDev.Cage or {}



UnwrittenChroniclesDev.Cage.StoreName = "UnwrittenChroniclesDev_IsCaged"
UnwrittenChroniclesDev.Cage.trait = "UnwrittenChroniclesDev:Caged"

function UnwrittenChroniclesDev.Cage.getStore()
    local store = ModData.getOrCreate("UnwrittenChroniclesDev_IsCaged")
    store.players = store.players or {}
    store.names = store.names or {}
    store.pending = store.pending or {}
    store.pendingNames = store.pendingNames or {}
    store.released = store.released or {}
    return store
end

function UnwrittenChroniclesDev.Cage.isSteamMode()
    return getSteamModeActive and getSteamModeActive() or false
end

function UnwrittenChroniclesDev.Cage.getUsername(pl)
    if not pl or not pl.getUsername then return nil end
    local username = pl:getUsername()
    if not username or tostring(username) == "" then return nil end
    return tostring(username)
end

function UnwrittenChroniclesDev.Cage.getSteamId(pl)
    if not pl or not pl.getSteamID then return nil end
    local steamId = tostring(pl:getSteamID())
    if steamId == "" or steamId == "0" then return nil end
    return steamId
end

function UnwrittenChroniclesDev.Cage.getKey(pl)
    if UnwrittenChroniclesDev.Cage.isSteamMode() then return UnwrittenChroniclesDev.Cage.getSteamId(pl) end
    return UnwrittenChroniclesDev.Cage.getUsername(pl)
end

function UnwrittenChroniclesDev.Cage.getUsernameKey(username)
    if not username or tostring(username) == "" then return nil end
    return string.lower(tostring(username))
end

function UnwrittenChroniclesDev.Cage.setPending(username, isCaged)
    local usernameKey = UnwrittenChroniclesDev.Cage.getUsernameKey(username)
    if not usernameKey then return false end
    local store = UnwrittenChroniclesDev.Cage.getStore()
    if isCaged then
        store.pending[usernameKey] = true
        store.pendingNames[usernameKey] = tostring(username)
        store.released[usernameKey] = nil
    else
        store.pending[usernameKey] = nil
        store.pendingNames[usernameKey] = nil
        store.released[usernameKey] = true
    end
    ModData.transmit("UnwrittenChroniclesDev_IsCaged")
    return true
end

function UnwrittenChroniclesDev.Cage.setStored(key, username, isCaged)
    if not key or tostring(key) == "" then return false end
    key = tostring(key)
    local store = UnwrittenChroniclesDev.Cage.getStore()
    username = username or store.names[key]
    local usernameKey = UnwrittenChroniclesDev.Cage.getUsernameKey(username)
    if isCaged then
        store.players[key] = true
        if username and tostring(username) ~= "" then store.names[key] = tostring(username) end
        if usernameKey then store.released[usernameKey] = nil end
    else
        store.players[key] = nil
        store.names[key] = nil
        if usernameKey then
            store.pending[usernameKey] = nil
            store.pendingNames[usernameKey] = nil
            store.released[usernameKey] = true
        end
    end
    ModData.transmit("UnwrittenChroniclesDev_IsCaged")
    return true
end


function UnwrittenChroniclesDev.Cage.findPlayer(username)
    if not username or username == "" then return nil end
    local usernameKey = UnwrittenChroniclesDev.Cage.getUsernameKey(username)
    local players = getOnlinePlayers and getOnlinePlayers() or nil
    if players then
        for index = 0, players:size() - 1 do
            local pl = players:get(index)
            if pl and UnwrittenChroniclesDev.Cage.getUsernameKey(pl:getUsername()) == usernameKey then return pl end
        end
    end
    local host = getPlayer and getPlayer() or nil
    if host and UnwrittenChroniclesDev.Cage.getUsernameKey(host:getUsername()) == usernameKey then
        return host
    end
    return nil
end

-- Resolve the identity key itself; a display username is not an online target override.
function UnwrittenChroniclesDev.Cage.findPlayerByKey(key)
    key = key and tostring(key) or nil
    if not key or key == "" then return nil end
    local usernameKey = key:match("^username:(.+)$")
    local function matches(pl)
        return pl and (UnwrittenChroniclesDev.Cage.getKey(pl) == key
            or UnwrittenChroniclesDev.Cage.getSteamId(pl) == key
            or (usernameKey and UnwrittenChroniclesDev.Cage.getUsernameKey(UnwrittenChroniclesDev.Cage.getUsername(pl)) == usernameKey))
    end
    local players = getOnlinePlayers and getOnlinePlayers() or nil
    if players then
        for index = 0, players:size() - 1 do
            local pl = players:get(index)
            if matches(pl) then return pl end
        end
    end
    local host = getPlayer and getPlayer() or nil
    return matches(host) and host or nil
end

function UnwrittenChroniclesDev.Cage.setByKey(key, username, isCaged)
    if not key or tostring(key) == "" then return false end
    key = tostring(key)
    local target = UnwrittenChroniclesDev.Cage.findPlayerByKey(key)
    if target then return UnwrittenChroniclesDev.Cage.set(target, isCaged == true) end
    local usernameKey = key:match("^username:(.+)$")
    if usernameKey then
        local store = UnwrittenChroniclesDev.Cage.getStore()
        return UnwrittenChroniclesDev.Cage.setPending(store.pendingNames[usernameKey] or usernameKey, isCaged == true)
    end
    return UnwrittenChroniclesDev.Cage.setStored(key, username, isCaged == true)
end

function UnwrittenChroniclesDev.Cage.isCaged(pl)
    local key = UnwrittenChroniclesDev.Cage.getKey(pl)
    local usernameKey = UnwrittenChroniclesDev.Cage.getUsernameKey(UnwrittenChroniclesDev.Cage.getUsername(pl))
    local store = UnwrittenChroniclesDev.Cage.getStore()
    local trait = UnwrittenChroniclesDev.getTrait and UnwrittenChroniclesDev.getTrait(UnwrittenChroniclesDev.Cage.trait) or nil
    return (key and store.players[key] == true) or (usernameKey and store.pending[usernameKey] == true) or (pl and trait and UnwrittenChroniclesDev.hasTrait and UnwrittenChroniclesDev.hasTrait(pl, trait)) or false
end

function UnwrittenChroniclesDev.Cage.setTrait(pl, isCaged)
    if not pl then return end
    local changed = UnwrittenChroniclesDev.setTrait(UnwrittenChroniclesDev.Cage.trait, isCaged, pl)
    if changed and sendSyncPlayerFields then sendSyncPlayerFields(pl, 2) end
    return changed
end

function UnwrittenChroniclesDev.Cage.syncPlayer(pl)
    if not pl then return false end
    local username = UnwrittenChroniclesDev.Cage.getUsername(pl)
    local usernameKey = UnwrittenChroniclesDev.Cage.getUsernameKey(username)
    local key = UnwrittenChroniclesDev.Cage.getKey(pl)
    local store = UnwrittenChroniclesDev.Cage.getStore()
    if usernameKey and store.released[usernameKey] then
        -- An offline release must clear the old trait, assignment and return state too.
        UnwrittenChroniclesDev.Cage.set(pl, false)
        return false
    end
    if usernameKey and key and store.pending[usernameKey] == true then
        -- Consuming a pending cage is not a release request.
        store.pending[usernameKey] = nil
        store.pendingNames[usernameKey] = nil
        UnwrittenChroniclesDev.Cage.setStored(key, username, true)
    end
    if key and store.players[key] == true and not UnwrittenChroniclesDev.hasTrait(pl, UnwrittenChroniclesDev.Cage.trait) then
        UnwrittenChroniclesDev.Cage.setTrait(pl, true)
    end
    return UnwrittenChroniclesDev.Cage.isCaged(pl)
end

function UnwrittenChroniclesDev.Cage.getEntries(extraPlayer)
    local entries = {}
    local included = {}
    local includedUsernames = {}
    local store = UnwrittenChroniclesDev.Cage.getStore()
    local function addPlayer(pl)
        local key = UnwrittenChroniclesDev.Cage.getKey(pl)
        if not key or included[key] then return end
        local isCaged = UnwrittenChroniclesDev.Cage.syncPlayer(pl)
        local username = UnwrittenChroniclesDev.Cage.getUsername(pl) or ""
        included[key] = true
        local usernameKey = UnwrittenChroniclesDev.Cage.getUsernameKey(username)
        if usernameKey then includedUsernames[usernameKey] = true end
        entries[#entries + 1] = {
            key = key,
            steamId = UnwrittenChroniclesDev.Cage.getSteamId(pl) or "",
            username = username,
            displayName = pl:getDisplayName() or username,
            isCaged = isCaged,
            online = true,
        }
    end
    local players = getOnlinePlayers and getOnlinePlayers() or nil
    if players then
        for index = 0, players:size() - 1 do
            addPlayer(players:get(index))
        end
    end
    addPlayer(extraPlayer)
    for key, isCaged in pairs(store.players) do
        if isCaged == true and not included[key] then
            entries[#entries + 1] = {
                key = key,
                steamId = UnwrittenChroniclesDev.Cage.isSteamMode() and "" or key,
                username = store.names[key] or (UnwrittenChroniclesDev.Cage.isSteamMode() and key or ""),
                displayName = "",
                isCaged = true,
                online = false,
            }
        end
    end
    for usernameKey, isCaged in pairs(store.pending) do
        if isCaged == true and not includedUsernames[usernameKey] then
            entries[#entries + 1] = {
                key = "username:" .. usernameKey,
                steamId = "",
                username = store.pendingNames[usernameKey] or usernameKey,
                displayName = "",
                isCaged = true,
                online = false,
            }
        end
    end
    table.sort(entries, function(a, b)
        return tostring(a.username or a.key) < tostring(b.username or b.key)
    end)
    return entries
end

function UnwrittenChroniclesDev.Cage.sendState(pl)
    if not pl then return end
    sendServerCommand(pl, "UnwrittenChroniclesDevCage", "state", { entries = UnwrittenChroniclesDev.Cage.getEntries(pl) })
end

function UnwrittenChroniclesDev.Cage.broadcastState()
    local players = getOnlinePlayers and getOnlinePlayers() or nil
    if not players then return end
    local entries = UnwrittenChroniclesDev.Cage.getEntries()
    for index = 0, players:size() - 1 do
        local player = players:get(index)
        if player and UnwrittenChroniclesRestore.isAdm(player) then
            sendServerCommand(player, "UnwrittenChroniclesDevCage", "state", { entries = entries })
        end
    end
end

function UnwrittenChroniclesDev.Cage.set(pl, isCaged, chosenZone)
    local key = UnwrittenChroniclesDev.Cage.getKey(pl)
    if not key then return false, "The target player has no cage identity." end
    local engine = UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Engine or nil
    if isCaged and chosenZone then
        if not engine or not chosenZone.features or not chosenZone.features.isCage then
            return false, "A valid Cage zone is required."
        end
        if engine.cageAssignments[key] then return false, "Player is already assigned to a cage." end
        if not engine.nearestRegion(chosenZone, pl:getX(), pl:getY()) then
            return false, "The Cage zone has no segments."
        end
    end
    local username = UnwrittenChroniclesDev.Cage.getUsername(pl)
    local usernameKey = UnwrittenChroniclesDev.Cage.getUsernameKey(username)
    local store = UnwrittenChroniclesDev.Cage.getStore()
    if isCaged then
        store.players[key] = true
        if username then store.names[key] = username end
    else
        store.players[key] = nil
        store.names[key] = nil
        if usernameKey then
            store.players[usernameKey] = nil
            store.names[usernameKey] = nil
        end
        local steamId = UnwrittenChroniclesDev.Cage.getSteamId(pl)
        if steamId then
            store.players[steamId] = nil
            store.names[steamId] = nil
        end
    end
    if usernameKey then
        store.pending[usernameKey] = nil
        store.pendingNames[usernameKey] = nil
        store.released[usernameKey] = nil
    end
    -- Publish only the completed state, never a temporary offline-release marker.
    ModData.transmit("UnwrittenChroniclesDev_IsCaged")
    UnwrittenChroniclesDev.Cage.setTrait(pl, isCaged)
    if not engine then return true end
    if isCaged then
        engine.captureCageReturn(pl)
        local zone = chosenZone or engine.nearestCageZone(pl)
        if zone then engine.assignCage(pl, zone) end
    else
        if not engine.releaseCage(pl) then
            -- Assignments are transient and may be absent after a server restart.
            pl:getModData().UnwrittenChroniclesDevCageRebound = nil
            engine.syncBoundaryState(pl)
            engine.restoreCageReturn(pl)
        end
    end
    return true
end

UnwrittenChroniclesDev.Cage.auditStoreName = "UnwrittenChroniclesDev_PlayerAuditPlaytime"
UnwrittenChroniclesDev.Cage.auditSessions = UnwrittenChroniclesDev.Cage.auditSessions or {}

function UnwrittenChroniclesDev.Cage.getAuditStore()
    local store = ModData.getOrCreate(UnwrittenChroniclesDev.Cage.auditStoreName)
    store.seconds = store.seconds or {}
    store.profiles = store.profiles or {}
    return store
end

function UnwrittenChroniclesDev.Cage.getAuditKey(pl)
    local username = UnwrittenChroniclesDev.Cage.getUsername(pl)
    if not username then return nil end
    if UnwrittenChroniclesDev.Cage.isSteamMode() then
        local steamId = UnwrittenChroniclesDev.Cage.getSteamId(pl)
        if steamId then return "steam:" .. steamId end
    end
    return "username:" .. string.lower(username)
end

function UnwrittenChroniclesDev.Cage.getAuditProfile(pl)
    local username = UnwrittenChroniclesDev.Cage.getUsername(pl)
    local key = UnwrittenChroniclesDev.Cage.getAuditKey(pl)
    if not username or not key then return nil end
    local store = UnwrittenChroniclesDev.Cage.getAuditStore()
    local profile = store.profiles[key]
    if not profile then
        profile = {
            username = username,
            steamId = UnwrittenChroniclesDev.Cage.getSteamId(pl) or "",
            seconds = tonumber(store.seconds[username]) or 0,
        }
        store.profiles[key] = profile
    else
        profile.username = username
        profile.steamId = UnwrittenChroniclesDev.Cage.getSteamId(pl) or profile.steamId or ""
        profile.seconds = tonumber(profile.seconds) or 0
    end
    store.seconds[username] = profile.seconds
    return profile, key
end

function UnwrittenChroniclesDev.Cage.updatePlaytime(pl)
    local profile, key = UnwrittenChroniclesDev.Cage.getAuditProfile(pl)
    if not profile or not key then return 0 end
    local now = getTimestampMs()
    local session = UnwrittenChroniclesDev.Cage.auditSessions[key]
    if not session then
        UnwrittenChroniclesDev.Cage.auditSessions[key] = { last = now }
        return 0
    end
    local elapsed = math.max(0, now - session.last)
    session.last = now
    profile.seconds = (tonumber(profile.seconds) or 0) + elapsed / 1000
    UnwrittenChroniclesDev.Cage.getAuditStore().seconds[profile.username] = profile.seconds
    return profile.seconds
end

function UnwrittenChroniclesDev.Cage.updateAllPlaytime()
    local players = getOnlinePlayers and getOnlinePlayers() or nil
    if not players then return end
    for index = 0, players:size() - 1 do UnwrittenChroniclesDev.Cage.updatePlaytime(players:get(index)) end
end

function UnwrittenChroniclesDev.Cage.findPlaytime(query)
    local value = tostring(query or ""):gsub("^%s*(.-)%s*$", "%1")
    if value == "" or #value > 64 or value:find("[%c]") then return nil, "Enter a username or Steam ID." end
    local store = UnwrittenChroniclesDev.Cage.getAuditStore()
    if value:match("^%d+$") then
        if not UnwrittenChroniclesDev.Cage.isSteamMode() then return nil, "Steam IDs require Steam mode." end
        return store.profiles["steam:" .. value], store.profiles["steam:" .. value] and nil or "No tracked playtime found."
    end
    local usernameKey = string.lower(value)
    local profile = store.profiles["username:" .. usernameKey]
    if profile then return profile end
    for _, entry in pairs(store.profiles) do
        if string.lower(tostring(entry.username or "")) == usernameKey then return entry end
    end
    for username, seconds in pairs(store.seconds) do
        if string.lower(tostring(username)) == usernameKey then
            return { username = username, steamId = "", seconds = tonumber(seconds) or 0 }
        end
    end
    return nil, "No tracked playtime found."
end

function UnwrittenChroniclesDev.Cage.formatDuration(seconds)
    seconds = math.floor(tonumber(seconds) or 0)
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    local remaining = seconds % 60
    return string.format("%dh %dm %ds", hours, minutes, remaining)
end

function UnwrittenChroniclesDev.Cage.writeInventory(writer, container, indent)
    local items = container and container.getItems and container:getItems() or nil
    if not items then return end
    for index = 0, items:size() - 1 do
        local item = items:get(index)
        if item then
            writer:write(indent .. tostring(item:getName()) .. " | " .. tostring(item:getFullType()) .. " | ID " .. tostring(item:getID()) .. "\r\n")
            local nested = item.getInventory and item:getInventory() or nil
            if nested then UnwrittenChroniclesDev.Cage.writeInventory(writer, nested, indent .. "  ") end
        end
    end
end

function UnwrittenChroniclesDev.Cage.writeTraits(writer, pl)
    local traits = pl:getCharacterTraits():getKnownTraits()
    for index = 0, traits:size() - 1 do
        local trait = traits:get(index)
        local definition = CharacterTraitDefinition.getCharacterTraitDefinition(trait)
        writer:write("- " .. tostring(definition and definition:getLabel() or trait) .. "\r\n")
    end
end

function UnwrittenChroniclesDev.Cage.writePerks(writer, pl)
    for index = 0, Perks.getMaxIndex() - 1 do
        local perkType = Perks.fromIndex(index)
        local perk = PerkFactory.getPerk(perkType)
        local level = pl:getPerkLevel(perkType)
        if perk and perk:getParent() ~= Perks.None and level > 0 then
            writer:write("- " .. tostring(perk:getName()) .. ": " .. tostring(level) .. "\r\n")
        end
    end
end

function UnwrittenChroniclesDev.Cage.writeFaction(writer, pl)
    local faction = Faction and Faction.getPlayerFaction and Faction.getPlayerFaction(pl) or nil
    if not faction then
        writer:write("None\r\n")
        return
    end
    writer:write("Name: " .. tostring(faction:getName()) .. "\r\n")
    writer:write("Tag: " .. tostring(faction:getTag()) .. "\r\n")
    writer:write("Owner: " .. tostring(faction:getOwner()) .. "\r\n")
    writer:write("Members: ")
    local members = faction:getPlayers()
    for index = 0, members:size() - 1 do
        if index > 0 then writer:write(", ") end
        writer:write(tostring(members:get(index)))
    end
    writer:write("\r\n")
end

function UnwrittenChroniclesDev.Cage.writePlayerLog(requester, pl)
    local username = UnwrittenChroniclesDev.Cage.getUsername(pl)
    if not username then return false end
    UnwrittenChroniclesDev.Cage.updatePlaytime(pl)
    local safeName = username:gsub("[^%w%-%_]", "_")
    local writer = getFileWriter("UnwrittenChroniclesZ_PlayerLog_" .. safeName .. "_" .. tostring(getTimestampMs()) .. ".txt", true, false)
    if not writer then return false end
    local descriptor = pl:getDescriptor()
    local profession = descriptor and descriptor:getCharacterProfession() or nil
    local role = pl:getRole()
    local store = UnwrittenChroniclesDev.Cage.getAuditStore()
    writer:write("Generated by: " .. tostring(UnwrittenChroniclesDev.Cage.getUsername(requester)) .. "\r\n\r\n")
    writer:write("CHARACTER PROFILE\r\n")
    writer:write("Username: " .. username .. "\r\n")
    writer:write("Display name: " .. tostring(pl:getDisplayName()) .. "\r\n")
    writer:write("Name: " .. tostring(descriptor and descriptor:getForename()) .. " " .. tostring(descriptor and descriptor:getSurname()) .. "\r\n")
    writer:write("Gender: " .. (pl:isFemale() and "Female" or "Male") .. "\r\n")
    writer:write("Age: " .. tostring(pl:getAge()) .. "\r\n")
    writer:write("Profession: " .. tostring(profession and profession:getName()) .. "\r\n")
    writer:write("Role: " .. tostring(role and role:getName()) .. "\r\n")
    writer:write("Character survival time: " .. string.format("%.2f hours", pl:getHoursSurvived()) .. "\r\n")
    writer:write("Server-tracked playtime: " .. UnwrittenChroniclesDev.Cage.formatDuration(store.seconds[username]) .. "\r\n\r\n")
    writer:write("POSITION\r\n")
    writer:write(string.format("X: %.2f Y: %.2f Z: %.2f\r\n\r\n", pl:getX(), pl:getY(), pl:getZ()))
    writer:write("INVENTORY\r\n")
    UnwrittenChroniclesDev.Cage.writeInventory(writer, pl:getInventory(), "- ")
    writer:write("\r\nTRAITS\r\n")
    UnwrittenChroniclesDev.Cage.writeTraits(writer, pl)
    writer:write("\r\nPERKS\r\n")
    UnwrittenChroniclesDev.Cage.writePerks(writer, pl)
    writer:write("\r\nFACTION\r\n")
    UnwrittenChroniclesDev.Cage.writeFaction(writer, pl)
    writer:close()
    return true
end

function UnwrittenChroniclesDev.Cage.onClientCommand(module, command, pl, args)
    if module == "UnwrittenChroniclesDevPlaytime" then
        if command ~= "check" or not UnwrittenChroniclesRestore.isAdm(pl) then return end
        UnwrittenChroniclesDev.Cage.updateAllPlaytime()
        local profile, reason = UnwrittenChroniclesDev.Cage.findPlaytime(args and args.query)
        sendServerCommand(pl, module, "result", {
            username = profile and profile.username or "",
            steamId = profile and profile.steamId or "",
            seconds = profile and profile.seconds or 0,
            error = reason,
        })
        return
    end
    if module ~= "UnwrittenChroniclesDevCage" or not UnwrittenChroniclesRestore.isAdm(pl) then return end
    if command == "list" then
        UnwrittenChroniclesDev.Cage.sendState(pl)
        return
    end
    if command == "chatSet" then
        local username = args and args.username or UnwrittenChroniclesDev.Cage.getUsername(pl)
        local target = UnwrittenChroniclesDev.Cage.findPlayer(username)
        if not target and UnwrittenChroniclesDev.Cage.getUsername(pl) == username then target = pl end
        local isCaged = args and args.isCaged
        if isCaged == nil then
            if target then
                isCaged = not UnwrittenChroniclesDev.Cage.isCaged(target)
            else
                isCaged = not UnwrittenChroniclesDev.Cage.getStore().pending[UnwrittenChroniclesDev.Cage.getUsernameKey(username)]
            end
        end
        if target then
            UnwrittenChroniclesDev.Cage.set(target, isCaged)
        else
            UnwrittenChroniclesDev.Cage.setPending(username, isCaged)
        end
        UnwrittenChroniclesDev.Cage.broadcastState()
        return
    end
    if command == "logData" then
        local target = UnwrittenChroniclesDev.Cage.findPlayer(args and args.username or nil)
        if target then UnwrittenChroniclesDev.Cage.writePlayerLog(pl, target) end
        return
    end
    if command ~= "set" then return end
    if args and args.key then
        UnwrittenChroniclesDev.Cage.setByKey(args.key, args.username, args.isCaged == true)
        UnwrittenChroniclesDev.Cage.broadcastState()
        return
    end
    if args and args.steamId then
        UnwrittenChroniclesDev.Cage.setByKey(args.steamId, args.username, args.isCaged == true)
        UnwrittenChroniclesDev.Cage.broadcastState()
        return
    end
    local username = args and args.username or nil
    local target = UnwrittenChroniclesDev.Cage.findPlayer(username)
    if not target and UnwrittenChroniclesDev.Cage.getUsername(pl) == username then target = pl end
    if target then
        UnwrittenChroniclesDev.Cage.set(target, args.isCaged == true)
    elseif username and username ~= "" then
        UnwrittenChroniclesDev.Cage.setPending(username, args.isCaged == true)
    end
    UnwrittenChroniclesDev.Cage.broadcastState()
end

function UnwrittenChroniclesDev.Cage.onInitGlobalModData()
    UnwrittenChroniclesDev.Cage.getStore()
end

function UnwrittenChroniclesDev.Cage.onPlayerUpdate(pl)
    if not pl then return end
    UnwrittenChroniclesDev.Cage.updatePlaytime(pl)
    local now = getGameTime():getWorldAgeHours()
    local key = UnwrittenChroniclesDev.Cage.getKey(pl) or UnwrittenChroniclesDev.Cage.getUsername(pl)
    if not key then return end
    UnwrittenChroniclesDev.Cage.traitSyncTimes = UnwrittenChroniclesDev.Cage.traitSyncTimes or {}
    if UnwrittenChroniclesDev.Cage.traitSyncTimes[key] and now - UnwrittenChroniclesDev.Cage.traitSyncTimes[key] < 0.0001 then return end
    UnwrittenChroniclesDev.Cage.traitSyncTimes[key] = now
    UnwrittenChroniclesDev.Cage.syncPlayer(pl)
end

function UnwrittenChroniclesDev.Cage.onTick()
    local now = getTimestampMs()
    if UnwrittenChroniclesDev.Cage.tickAt and now >= UnwrittenChroniclesDev.Cage.tickAt and now - UnwrittenChroniclesDev.Cage.tickAt < 250 then return end
    UnwrittenChroniclesDev.Cage.tickAt = now
    UnwrittenChroniclesRestore.forEachActivePlayer(UnwrittenChroniclesDev.Cage.onPlayerUpdate)
end

Events.OnInitGlobalModData.Remove(UnwrittenChroniclesDev.Cage.onInitGlobalModData)
Events.OnInitGlobalModData.Add(UnwrittenChroniclesDev.Cage.onInitGlobalModData)
Events.OnClientCommand.Remove(UnwrittenChroniclesDev.Cage.onClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesDev.Cage.onClientCommand)
Events.OnTick.Remove(UnwrittenChroniclesDev.Cage.onTick)
Events.OnTick.Add(UnwrittenChroniclesDev.Cage.onTick)
Events.EveryOneMinute.Remove(UnwrittenChroniclesDev.Cage.updateAllPlaytime)
Events.EveryOneMinute.Add(UnwrittenChroniclesDev.Cage.updateAllPlaytime)

UnwrittenChroniclesDev.GlobalModData = UnwrittenChroniclesDev.GlobalModData or {}
UnwrittenChroniclesDev.GlobalModData.module = "UnwrittenChroniclesDevGlobalModData"

function UnwrittenChroniclesDev.GlobalModData.resolveParent(data, path)
    if type(path) ~= "table" or #path == 0 then return data, nil end
    local target = data
    for index = 1, #path - 1 do
        target = target[path[index]]
        if type(target) ~= "table" then return nil, nil end
    end
    return target, path[#path]
end

function UnwrittenChroniclesDev.GlobalModData.sync(pl, name, removed)
    if removed then
        sendServerCommand(pl, UnwrittenChroniclesDev.GlobalModData.module, "removed", { name = name })
        return
    end
    ModData.transmit(name)
    sendServerCommand(pl, UnwrittenChroniclesDev.GlobalModData.module, "updated", { name = name })
end

function UnwrittenChroniclesDev.GlobalModData.onClientCommand(module, command, pl, args)
    if module ~= UnwrittenChroniclesDev.GlobalModData.module or not pl or not UnwrittenChroniclesRestore.isAdm(pl) then return end
    local name = args and tostring(args.name or "") or ""
    if name == "" then return end
    if name == "UnwrittenChroniclesDev_GlobalNotes" then
        if UnwrittenChroniclesNotesAudit then UnwrittenChroniclesNotesAudit.rejectGeneric(pl, command)
        else print("[UnwrittenChroniclesNotesAudit] global-note editor request refused: audit unavailable") end
        return
    end
    if command == "addTable" then
        ModData.getOrCreate(name)
        UnwrittenChroniclesDev.GlobalModData.sync(pl, name)
        return
    end
    if command == "deleteTable" then
        ModData.remove(name)
        UnwrittenChroniclesDev.GlobalModData.sync(pl, name, true)
        return
    end
    local data = ModData.get(name)
    if not data then return end
    local target, key = UnwrittenChroniclesDev.GlobalModData.resolveParent(data, args.path)
    if not target then target, key = data, args.key end
    if key == nil or tostring(key) == "" then return end
    if command == "setValue" then
        target[key] = args.value
    elseif command == "deleteValue" then
        target[key] = nil
    else
        return
    end
    UnwrittenChroniclesDev.GlobalModData.sync(pl, name)
end

Events.OnClientCommand.Remove(UnwrittenChroniclesDev.GlobalModData.onClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesDev.GlobalModData.onClientCommand)
