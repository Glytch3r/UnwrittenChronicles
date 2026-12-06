-- B42.20 admin spectate support.  The scoreboard layout remains vanilla;
-- only its player context menu is extended.
UnwrittenChroniclesZ = UnwrittenChroniclesZ or {}
UnwrittenChroniclesZ.Oversight = UnwrittenChroniclesZ.Oversight or {}

local MODULE = "UnwrittenChroniclesZOversight"
local FOLLOW_INTERVAL = 5
local followTicks = 0

if UnwrittenChroniclesZ.Oversight.followPlayer then
    Events.OnPlayerUpdate.Remove(UnwrittenChroniclesZ.Oversight.followPlayer)
end
if UnwrittenChroniclesZ.Oversight.syncHiddenModels then
    Events.OnTick.Remove(UnwrittenChroniclesZ.Oversight.syncHiddenModels)
end
if UnwrittenChroniclesZ.Oversight.requestHideState then
    Events.OnGameStart.Remove(UnwrittenChroniclesZ.Oversight.requestHideState)
end

local function canSpectate(player)
    local role = player and player:getRole()
    return role and role:hasCapability(Capability.TeleportToPlayer)
end

local function getLocalPlayer()
    return getPlayer()
end

function UnwrittenChroniclesZ.isSpectating(player)
    player = player or getLocalPlayer()
    return player ~= nil and player:getModData().UnwrittenChroniclesZSpectateTarget ~= nil
end

function UnwrittenChroniclesZ.getSpectateTargUser(player)
    player = player or getLocalPlayer()
    return player and player:getModData().UnwrittenChroniclesZSpectateTarget or nil
end

function UnwrittenChroniclesZ.getSpectateTarg(player)
    local username = UnwrittenChroniclesZ.getSpectateTargUser(player)
    return username and getPlayerFromUsername(username) or nil
end

function UnwrittenChroniclesZ.setSpectate(target)
    local player = getLocalPlayer()
    if not player then return end

    local username = type(target) == "string" and target or (target and target:getUsername())
    if not username or username == "" or username == player:getUsername() then
        player:getModData().UnwrittenChroniclesZSpectateTarget = nil
        player:getModData().UnwrittenChroniclesZSpectateOffset = nil
        UnwrittenChroniclesZ.setSpectateSkin(player)
        return
    end

    player:getModData().UnwrittenChroniclesZSpectateTarget = username
    player:getModData().UnwrittenChroniclesZSpectateOffset = { x = 0, y = 0, z = 0 }
    UnwrittenChroniclesZ.setSpectateSkin(player)
end

function UnwrittenChroniclesZ.stopSpectate()
    UnwrittenChroniclesZ.setSpectate(nil)
end

function UnwrittenChroniclesZ.getSpectatePoint(player)
    player = player or getLocalPlayer()
    local target = UnwrittenChroniclesZ.getSpectateTarg(player)
    if not target or (target.isDead and target:isDead()) then return nil, nil, nil end
    local offset = player:getModData().UnwrittenChroniclesZSpectateOffset or { x = 0, y = 0, z = 0 }
    return target:getX() + (tonumber(offset.x) or 0), target:getY() + (tonumber(offset.y) or 0), target:getZ() + (tonumber(offset.z) or 0)
end

local function applyHiddenModel(player, hidden)
    if not player then return end
    player:setHideWeaponModel(hidden)
    player:setAlpha(hidden and 0 or 1)
    player:setTargetAlpha(hidden and 0 or 1)
    player:resetModelNextFrame()
end

function UnwrittenChroniclesZ.setSpectateHiddenModel(player, hidden)
    player = player or getLocalPlayer()
    if not player then return end

    hidden = hidden == true
    local modData = player:getModData()
    if modData.UnwrittenChroniclesZHideModel == hidden then return end
    modData.UnwrittenChroniclesZHideModel = hidden
    UnwrittenChroniclesZ.Oversight.hiddenUsers = UnwrittenChroniclesZ.Oversight.hiddenUsers or {}
    UnwrittenChroniclesZ.Oversight.hiddenUsers[player:getUsername()] = hidden
    applyHiddenModel(player, hidden)

    if isClient() then
        sendClientCommand(MODULE, "setHideModel", { hidden = hidden })
    end
end

function UnwrittenChroniclesZ.setSpectateSkin(player)
    player = player or getLocalPlayer()
    if not player then return end

    local spectating = UnwrittenChroniclesZ.isSpectating(player)
    local options = SandboxVars.UnwrittenChroniclesZ or {}
    UnwrittenChroniclesZ.setSpectateHiddenModel(player, spectating and options.HideAvatar == true)

    -- Invisible and ghost mode are separate vanilla admin states.  We leave
    -- them untouched here until their server-authoritative migration is done.
end

function UnwrittenChroniclesZ.doSpectateTP(player)
    player = player or getLocalPlayer()
    if not player or not UnwrittenChroniclesZ.isSpectating(player) then return end
    if not UnwrittenChroniclesDev or not UnwrittenChroniclesRestore.isAdm or not UnwrittenChroniclesRestore.isAdm(player) then
        UnwrittenChroniclesZ.stopSpectate()
        if ISMiniScoreboardUI and ISMiniScoreboardUI.instance then
            ISMiniScoreboardUI.instance:close()
        end
        return
    end
    if player:getVehicle() then
        UnwrittenChroniclesZ.stopSpectate()
        return
    end

    local username = UnwrittenChroniclesZ.getSpectateTargUser(player)
    if not username then return end

    local target = UnwrittenChroniclesZ.getSpectateTarg(player)
    if not target or (target.isDead and target:isDead()) then
        UnwrittenChroniclesZ.stopSpectate()
        return
    end

    followTicks = followTicks + 1
    if followTicks % FOLLOW_INTERVAL ~= 0 then return end

    if isClient() then
        local offset = player:getModData().UnwrittenChroniclesZSpectateOffset or { x = 0, y = 0, z = 0 }
        sendClientCommand(MODULE, "follow", { username = username, x = offset.x, y = offset.y, z = offset.z })
        return
    end

    local x, y, z = UnwrittenChroniclesZ.getSpectatePoint(player)
    if x and UnwrittenChroniclesDev and UnwrittenChroniclesDev.TP then
        UnwrittenChroniclesDev.TP.applyTeleport(player, x, y, z)
    else
        UnwrittenChroniclesZ.stopSpectate()
    end
end

UnwrittenChroniclesZ.Oversight.followPlayer = UnwrittenChroniclesZ.doSpectateTP
Events.OnPlayerUpdate.Remove(UnwrittenChroniclesZ.Oversight.followPlayer)
Events.OnPlayerUpdate.Add(UnwrittenChroniclesZ.Oversight.followPlayer)

UnwrittenChroniclesZ.Oversight.hiddenUsers = UnwrittenChroniclesZ.Oversight.hiddenUsers or {}
UnwrittenChroniclesZ.Oversight.hiddenTick = UnwrittenChroniclesZ.Oversight.hiddenTick or 0
UnwrittenChroniclesZ.Oversight.syncHiddenModels = function()
    UnwrittenChroniclesZ.Oversight.hiddenTick = UnwrittenChroniclesZ.Oversight.hiddenTick + 1
    if UnwrittenChroniclesZ.Oversight.hiddenTick % 30 ~= 0 then return end

    for username, hidden in pairs(UnwrittenChroniclesZ.Oversight.hiddenUsers) do
        local player = getPlayerFromUsername(username)
        if player then applyHiddenModel(player, hidden) end
    end
end
Events.OnTick.Remove(UnwrittenChroniclesZ.Oversight.syncHiddenModels)
Events.OnTick.Add(UnwrittenChroniclesZ.Oversight.syncHiddenModels)

UnwrittenChroniclesZ.Oversight.requestHideState = function()
    if isClient() then
        sendClientCommand(MODULE, "requestHideState", {})
    end
end
Events.OnGameStart.Remove(UnwrittenChroniclesZ.Oversight.requestHideState)
Events.OnGameStart.Add(UnwrittenChroniclesZ.Oversight.requestHideState)

function UnwrittenChroniclesZ.Oversight.onServerCommand(module, command, args)
    if module ~= MODULE then return end

    if command == "teleport" then
        local player = getLocalPlayer()
        if player and UnwrittenChroniclesZ.isSpectating(player) and args then
            if UnwrittenChroniclesDev and UnwrittenChroniclesDev.TP then UnwrittenChroniclesDev.TP.applyTeleport(player, args.x, args.y, args.z) end
        end
    elseif command == "hideModel" and args then
        UnwrittenChroniclesZ.Oversight.hiddenUsers[args.username] = args.hidden == true
        applyHiddenModel(getPlayerFromUsername(args.username), args.hidden == true)
    elseif command == "hideState" and args and args.entries then
        for _, entry in ipairs(args.entries) do
            UnwrittenChroniclesZ.Oversight.hiddenUsers[entry.username] = entry.hidden == true
            applyHiddenModel(getPlayerFromUsername(entry.username), entry.hidden == true)
        end
    end
end
Events.OnServerCommand.Remove(UnwrittenChroniclesZ.Oversight.onServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesZ.Oversight.onServerCommand)

function UnwrittenChroniclesZ.Oversight.addScoreboardOptions(scoreboard, player, x, y)
    if not scoreboard or not player or not canSpectate(scoreboard.admin) then return end
    if player.username == scoreboard.admin:getUsername() then return end
    local context = ISContextMenu.get(scoreboard.admin:getPlayerNum(), x + scoreboard:getAbsoluteX(), y + scoreboard:getAbsoluteY())
    if context then
        context:addOption("Spectate: " .. player.username, nil, function()
            UnwrittenChroniclesZ.setSpectate(player.username)
        end)
        if UnwrittenChroniclesZ.isSpectating(scoreboard.admin) then
            context:addOption("Stop Spectating", nil, UnwrittenChroniclesZ.stopSpectate)
        end
    end
end
