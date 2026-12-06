UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.TargContext = UnwrittenChroniclesDev.TargContext or {}

function UnwrittenChroniclesDev.TargContext.getUsername(target)
    if not target then return nil end
    return target.username or (target.getUsername and target:getUsername()) or nil
end

function UnwrittenChroniclesDev.TargContext.resolveTarget(target)
    local username = UnwrittenChroniclesDev.TargContext.getUsername(target)
    return username and getPlayerFromUsername and getPlayerFromUsername(username) or target
end

function UnwrittenChroniclesDev.TargContext.getSquare(worldobjects)
    if ISWorldObjectContextMenu and ISWorldObjectContextMenu.fetchVars then
        local square = ISWorldObjectContextMenu.fetchVars.clickedSquare
        if square then return square end
    end
    if clickedSquare then return clickedSquare end
    for _, object in ipairs(worldobjects or {}) do
        if object and object.getSquare then
            local square = object:getSquare()
            if square then return square end
        end
    end
    return nil
end

function UnwrittenChroniclesDev.TargContext.getPlayers(square, radius)
    local players = {}
    local seen = {}
    local cell = getCell and getCell() or nil
    if not square or not cell then return players end
    radius = radius or 2
    for dx = -radius, radius do
        for dy = -radius, radius do
            if dx * dx + dy * dy <= radius * radius then
                local nearby = cell:getGridSquare(square:getX() + dx, square:getY() + dy, square:getZ())
                local moving = nearby and nearby:getMovingObjects() or nil
                if moving then
                    for index = 0, moving:size() - 1 do
                        local object = moving:get(index)
                        if object and instanceof(object, "IsoPlayer") and object.getUsername and not seen[object] then
                            seen[object] = true
                            players[#players + 1] = object
                        end
                    end
                end
            end
        end
    end
    table.sort(players, function(left, right)
        return string.lower(tostring(left:getUsername())) < string.lower(tostring(right:getUsername()))
    end)
    return players
end

function UnwrittenChroniclesDev.TargContext.isSuspect(target)
    local role = target and target.getRole and target:getRole() or nil
    return role and role.getName and string.lower(tostring(role:getName())) == "suspect" or false
end

function UnwrittenChroniclesDev.TargContext.getPlayerRoleName()
    local roles = getRoles and getRoles() or nil
    if roles then
        for _, wanted in ipairs({ "player", "user", "none" }) do
            for index = 0, roles:size() - 1 do
                local role = roles:get(index)
                if role and string.lower(tostring(role:getName())) == wanted then return role:getName() end
            end
        end
    end
    return "player"
end

function UnwrittenChroniclesDev.TargContext.toggleSuspect(_, target)
    local username = UnwrittenChroniclesDev.TargContext.getUsername(target)
    if not username or not networkUserAction then return end
    local role = UnwrittenChroniclesDev.TargContext.isSuspect(target) and UnwrittenChroniclesDev.TargContext.getPlayerRoleName() or "Suspect"
    networkUserAction("SetRole", username, role)
end

function UnwrittenChroniclesDev.TargContext.toggleCage(_, target)
    if UnwrittenChroniclesDev.Cage and UnwrittenChroniclesDev.Cage.requestToggle then UnwrittenChroniclesDev.Cage.requestToggle(target) end
end

function UnwrittenChroniclesDev.TargContext.setCage(_, username, isCaged)
    if UnwrittenChroniclesDev.Cage and UnwrittenChroniclesDev.Cage.requestSet then
        UnwrittenChroniclesDev.Cage.requestSet(username, isCaged)
    end
end

function UnwrittenChroniclesDev.TargContext.spectate(_, username)
    if UnwrittenChroniclesZ and UnwrittenChroniclesZ.setSpectate then UnwrittenChroniclesZ.setSpectate(username) end
end

function UnwrittenChroniclesDev.TargContext.setPvE(_, username, enabled)
    local syncer = UnwrittenChroniclesDev.PlayerDataSyncer
    if not username or type(enabled) ~= "boolean" or not syncer or not syncer.requestSet then return end
    syncer.requestSet(username, "UnwrittenChroniclesDev:PvE", enabled)
end

function UnwrittenChroniclesDev.TargContext.openSafehouses(_, localPlayer, username)
    if UnwrittenChroniclesDev.SafehouseAdmin and UnwrittenChroniclesDev.SafehouseAdmin.OpenPanel then
        UnwrittenChroniclesDev.SafehouseAdmin.OpenPanel(localPlayer, username)
    end
end

function UnwrittenChroniclesDev.TargContext.openEconomyAccount(_, username)
    if UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Install and
        (not UnwrittenChroniclesEconomy or not UnwrittenChroniclesEconomy.AdminPanel or not UnwrittenChroniclesEconomy.AdminPanel.OpenPanel) then
        UnwrittenChroniclesPanels.Install()
    end
    if UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.AdminPanel and UnwrittenChroniclesEconomy.AdminPanel.OpenPanel then
        UnwrittenChroniclesEconomy.AdminPanel.OpenPanel(username)
    end
end

function UnwrittenChroniclesDev.TargContext.addPlayerActions(menu, target, localPlayer, includePvE)
    if not menu or not target or not localPlayer then return end
    local username = UnwrittenChroniclesDev.TargContext.getUsername(target)
    if not username then return end
    target = UnwrittenChroniclesDev.TargContext.resolveTarget(target)
    if UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.AdminPanel and UnwrittenChroniclesEconomy.isEnabled and UnwrittenChroniclesEconomy.isEnabled() then
        local economyOption = menu:addOption("Economy Account: " .. username, nil,
            UnwrittenChroniclesDev.TargContext.openEconomyAccount, username)
        economyOption.unwrittenchroniclesManagerKey = "Economy Account"
        economyOption.unwrittenchroniclesManagerLabel = "Economy Account"
    end
    if UnwrittenChroniclesDev.SafehouseAdmin and UnwrittenChroniclesDev.SafehouseAdmin.OpenPanel then
        local safehouseOption = menu:addOption("View Safehouse: " .. username, nil,
            UnwrittenChroniclesDev.TargContext.openSafehouses, localPlayer, username)
        safehouseOption.unwrittenchroniclesManagerKey = "Safehouse Records"
        safehouseOption.unwrittenchroniclesManagerLabel = "View Safehouse"
    end
    local caged = UnwrittenChroniclesDev.Cage and UnwrittenChroniclesDev.Cage.isTargetCaged and UnwrittenChroniclesDev.Cage.isTargetCaged(target) or false
    -- Keep the displayed action fixed even if a state update arrives before the click.
    local cageOption = menu:addOption((caged and "Uncage: " or "Cage: ") .. username, nil,
        UnwrittenChroniclesDev.TargContext.setCage, username, not caged)
    cageOption.unwrittenchroniclesManagerKey = "Cage"
    cageOption.unwrittenchroniclesManagerLabel = "Cage / Uncage"

    local spectateOption
    if UnwrittenChroniclesZ and UnwrittenChroniclesZ.isSpectating and UnwrittenChroniclesZ.isSpectating(localPlayer) then
        spectateOption = menu:addOption("Stop Spectating", nil, UnwrittenChroniclesZ.stopSpectate)
    elseif username ~= localPlayer:getUsername() and UnwrittenChroniclesZ and UnwrittenChroniclesZ.setSpectate then
        spectateOption = menu:addOption("Spectate: " .. username, nil, UnwrittenChroniclesDev.TargContext.spectate, username)
    end
    if spectateOption then
        spectateOption.unwrittenchroniclesManagerKey = "Spectate"
        spectateOption.unwrittenchroniclesManagerLabel = "Spectate / Stop Spectating"
    end

    if includePvE ~= false then
        local syncer = UnwrittenChroniclesDev.PlayerDataSyncer
        local pveOption
        if syncer and syncer.bindPvEMenu then pveOption=syncer.bindPvEMenu(menu,target)
        else pveOption=menu:addOption("PvE status unavailable: "..username);pveOption.notAvailable=true end
        pveOption.unwrittenchroniclesManagerKey = "PvE"
        pveOption.unwrittenchroniclesManagerLabel = "Enable / Disable PvE"
    end

    local suspect = UnwrittenChroniclesDev.TargContext.isSuspect(target)
    local suspectOption = menu:addOption((suspect and "Remove Suspect Role: " or "Assign Suspect Role: ") .. username, nil,
        UnwrittenChroniclesDev.TargContext.toggleSuspect, target)
    suspectOption.unwrittenchroniclesManagerKey = "Suspect Role"
    suspectOption.unwrittenchroniclesManagerLabel = "Assign / Remove Suspect Role"

    if UnwrittenChroniclesDev.Telemetry and UnwrittenChroniclesDev.Telemetry.request then
        local telemetryOption = menu:addOption("Show Telemetry: " .. username, nil,
            UnwrittenChroniclesDev.Telemetry.request, username)
        telemetryOption.unwrittenchroniclesManagerKey = "Telemetry"
        telemetryOption.unwrittenchroniclesManagerLabel = "Show Telemetry"
    end
end
--[[ 
        ISPlayerStatsUI.instance.char:getCharacterTraits():add(trait:getType());
        ISPlayerStatsUI.instance.char:modifyTraitXPBoost(trait:getType(), false);
        SyncXp(ISPlayerStatsUI.instance.char);
        ISPlayerStatsUI.instance:loadTraits();
 ]]
function UnwrittenChroniclesDev.TargContext.addPlayerMenu(context, target, localPlayer)
    local username = target:getUsername()
    local root = context:addOption(username)
    local menu = ISContextMenu:getNew(context)
    context:addSubMenu(root, menu)

    UnwrittenChroniclesDev.TargContext.addPlayerActions(menu, target, localPlayer)
end

function UnwrittenChroniclesDev.TargContext.addWorldContext(plNum, context, worldobjects, test)
    if test or not context or not UnwrittenChroniclesRestore.isAdm() then return end
    local localPlayer = getSpecificPlayer(plNum)
    if not localPlayer then return end
    local square = UnwrittenChroniclesDev.TargContext.getSquare(worldobjects)
    local players = UnwrittenChroniclesDev.TargContext.getPlayers(square, 2)
    if #players == 0 then return end

    local root = context:addOption("Target Player")
    local menu = ISContextMenu:getNew(context)
    context:addSubMenu(root, menu)
    for _, target in ipairs(players) do
        UnwrittenChroniclesDev.TargContext.addPlayerMenu(menu, target, localPlayer)
    end
    if UnwrittenChroniclesRestore.ContextMenuManager then
        UnwrittenChroniclesRestore.ContextMenuManager.registerParent("world", "Target Player", context, root, menu, {dynamicLevels = {[1] = true}})
    end
end

Events.OnFillWorldObjectContextMenu.Remove(UnwrittenChroniclesDev.TargContext.addWorldContext)
Events.OnFillWorldObjectContextMenu.Add(UnwrittenChroniclesDev.TargContext.addWorldContext)
