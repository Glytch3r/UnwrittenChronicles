----------------------------------------------------------------
-----  ▄▄▄   ▄    ▄   ▄  ▄▄▄▄▄   ▄▄▄   ▄   ▄   ▄▄▄    ▄▄▄  -----
----- █   ▀  █    █▄▄▄█    █    █   ▀  █▄▄▄█  ▀  ▄█  █ ▄▄▀ -----
----- █  ▀█  █      █      █    █   ▄  █   █  ▄   █  █   █ -----
-----  ▀▀▀▀  ▀▀▀▀   ▀      ▀     ▀▀▀   ▀   ▀   ▀▀▀   ▀   ▀ -----
----------------------------------------------------------------
--                                                            --
--   Project Zomboid Modding Commissions                      --
--   https://steamcommunity.com/id/glytch3r/myworkshopfiles   --
--                                                            --
--   ▫ Support  ꞉   https://ko-fi.com/glytch3r                --
--   ▫ Youtube  ꞉   https://www.youtube.com/@glytch3r         --
--   ▫ Github   ꞉   https://github.com/Glytch3r               --
--                                                            --
----------------------------------------------------------------
----- ▄   ▄   ▄▄▄   ▄   ▄   ▄▄▄     ▄      ▄   ▄▄▄▄  ▄▄▄▄  -----
----- █   █  █   ▀  █   █  ▀   █    █      █      █  █▄  █ -----
----- ▄▀▀ █  █▀  ▄  █▀▀▀█  ▄   █    █    █▀▀▀█    █  ▄   █ -----
-----  ▀▀▀    ▀▀▀   ▀   ▀   ▀▀▀   ▀▀▀▀▀  ▀   ▀    ▀   ▀▀▀  -----
----------------------------------------------------------------
UnwrittenChroniclesZ = UnwrittenChroniclesZ or {}
if addVariableToSyncList then addVariableToSyncList("isScareCrow") end
if addVariableToSyncList then addVariableToSyncList("isZedIgnored") end
function UnwrittenChroniclesZ.ZedReactToScareCrow(zed)
    local targ = zed:getTarget()
    if targ then
        if targ:getVariableBoolean('isScareCrow') == true then
            zed:setTarget(nil)
        end
    end
end
Events.OnZombieUpdate.Remove(UnwrittenChroniclesZ.ZedReactToScareCrow)
Events.OnZombieUpdate.Add(UnwrittenChroniclesZ.ZedReactToScareCrow)

function UnwrittenChroniclesZ.isScareCrow(pl)
    if not pl then return false end
    if pl.getOutfitName and pl:getOutfitName() == "ScareCrow" then return true end
    if not pl.getWornItems then return false end
    local worn = pl:getWornItems()
    if not worn then return false end
    for i = 0, worn:size() - 1 do
        local item = worn:get(i):getItem()
        if item and item:getFullType() == "Skin.ScareCrow" then
            return true
        end
    end
    return false
end

function UnwrittenChroniclesZ.updateScareCrow(plNum, pl)
    local localPl = getPlayer()
    if not localPl then return end
    if pl and pl ~= localPl then return end
    pl = localPl
    local isScareCrow = UnwrittenChroniclesZ.isScareCrow(pl)
    if pl:getVariableBoolean("isScareCrow") ~= isScareCrow then
        pl:setVariable("isScareCrow", isScareCrow)
    end
    local md = pl:getModData()
    if md and md.isScareCrow ~= isScareCrow then
        md.isScareCrow = isScareCrow
        if isClient() and pl.transmitModData then pl:transmitModData() end
    end
end
Events.OnCreatePlayer.Remove(UnwrittenChroniclesZ.updateScareCrow)
Events.OnCreatePlayer.Add(UnwrittenChroniclesZ.updateScareCrow)
Events.OnClothingUpdated.Remove(UnwrittenChroniclesZ.updateScareCrow)
Events.OnClothingUpdated.Add(UnwrittenChroniclesZ.updateScareCrow)

function UnwrittenChroniclesZ.applyToPlayer(pl, isIgnored)
    if not pl then return end
    if pl:getVariableBoolean("isZedIgnored") ~= isIgnored then
        pl:setVariable("isZedIgnored", isIgnored)
    end
    local md = pl:getModData()
    if md and md.isZedIgnored ~= isIgnored then
        md.isZedIgnored = isIgnored
        if isClient() and pl.transmitModData then pl:transmitModData() end
    end
end

function UnwrittenChroniclesZ.setActive(enabled)
    UnwrittenChroniclesZ.active = enabled == true
    UnwrittenChroniclesZ.applyToPlayer(getPlayer(), UnwrittenChroniclesZ.active)
end

function UnwrittenChroniclesZ.updateSelf(plNum, pl)
    local localPl = getPlayer()
    if not localPl then return end
    if pl and pl ~= localPl then return end
    UnwrittenChroniclesZ.applyToPlayer(localPl, UnwrittenChroniclesZ.active == true)
end
Events.OnCreatePlayer.Remove(UnwrittenChroniclesZ.updateSelf)
Events.OnCreatePlayer.Add(UnwrittenChroniclesZ.updateSelf)

function UnwrittenChroniclesZ.syncRemote()
    local pl = getPlayer()
    local players = getOnlinePlayers and getOnlinePlayers() or nil
    if not pl or not players then return end
    for i = 0, players:size() - 1 do
        local targPl = players:get(i)
        if targPl and targPl ~= pl then
            local md = targPl:getModData()
            local isIgnored = md and md.isZedIgnored == true or false
            if targPl:getVariableBoolean("isZedIgnored") ~= isIgnored then
                targPl:setVariable("isZedIgnored", isIgnored)
            end
        end
    end
end
Events.OnTick.Remove(UnwrittenChroniclesZ.syncRemote)
Events.OnTick.Add(UnwrittenChroniclesZ.syncRemote)

if addVariableToSyncList then addVariableToSyncList("isZedIgnored") end

function UnwrittenChroniclesZ.syncScareCrowRemote()
    local pl = getPlayer()
    local players = getOnlinePlayers and getOnlinePlayers() or nil
    if not pl or not players then return end
    for i = 0, players:size() - 1 do
        local targPl = players:get(i)
        if targPl and targPl ~= pl then
            local md = targPl:getModData()
            local isScareCrow = md and md.isScareCrow == true or false
            if targPl:getVariableBoolean("isScareCrow") ~= isScareCrow then
                targPl:setVariable("isScareCrow", isScareCrow)
            end
        end
    end
end
Events.OnTick.Remove(UnwrittenChroniclesZ.syncScareCrowRemote)
Events.OnTick.Add(UnwrittenChroniclesZ.syncScareCrowRemote)

function UnwrittenChroniclesZ.isScareCrowZed(zed)
    return UnwrittenChroniclesZ.isScareCrow(zed)
end

function UnwrittenChroniclesZ.updateScareCrowZed(zed)
    if not zed then return end
    local isScareCrow = UnwrittenChroniclesZ.isScareCrowZed(zed)
    if zed:getVariableBoolean("isScareCrow") ~= isScareCrow then
        zed:setVariable("isScareCrow", isScareCrow)
    end
end
Events.OnZombieUpdate.Remove(UnwrittenChroniclesZ.updateScareCrowZed)
Events.OnZombieUpdate.Add(UnwrittenChroniclesZ.updateScareCrowZed)

function UnwrittenChroniclesZ.clear()
    local pl = getPlayer()
    if not pl then return end
    pl:clearWornItems()
    pl:getInventory():clear()
    pl:resetModel()
    triggerEvent("OnClothingUpdated", pl)
end

function UnwrittenChroniclesZ.wearFit(pl, fType)
    pl = pl or getPlayer()
    if not pl or not fType then return end
    local equip = pl:getInventory():AddItem(fType)
    if not equip then return end
    pl:setWornItem(equip:getBodyLocation(), equip)
    pl:resetModelNextFrame()
    triggerEvent("OnClothingUpdated", pl)
end

function UnwrittenChroniclesZ.crow(bool)
    local pl = getPlayer()
    if not pl then return end
    UnwrittenChroniclesZ.clear()
    if bool ~= false then
        UnwrittenChroniclesZ.wearFit(pl, "Skin.ScareCrow")
    end
    triggerEvent("OnClothingUpdated", pl)
end

function UnwrittenChroniclesZ.dead(plZed)
    local pl = getPlayer()
    if not pl or plZed ~= pl then return end
    if pl:getVariableBoolean("isScareCrow") ~= true and pl:getModData()["isScareCrow"] ~= true then return end
    pl:clearWornItems()
    pl:getInventory():clear()
    if pl.setSkeleton then pl:setSkeleton(true) end
end
Events.OnPlayerDeath.Remove(UnwrittenChroniclesZ.dead)
Events.OnPlayerDeath.Add(UnwrittenChroniclesZ.dead)

function UnwrittenChroniclesZ.getWalkType(zed)
	return tostring(zed:getVariableString("zombieWalkType"))
end
function UnwrittenChroniclesZ.getWalkNum(zed)
	local walk = UnwrittenChroniclesZ.getWalkType(zed)
	return tonumber(walk:match("%d+"))
end

function UnwrittenChroniclesZ.moveToXYZ(zed, x, y, z)
    if not zed or not x or not y or not z then return end
    local pl = getPlayer()
    if not pl then return end
    
    local sq = getCell():getOrCreateGridSquare(x, y, z)
    if not sq then return end
    if zed:getSquare() ~= sq then
        zed:pathToLocation(sq:getX(), sq:getY(), sq:getZ())
    end
    if sq:getZ() == zed:getSquare():getZ() then
        zed:setVariable("bPathfind", true)
        zed:setVariable("bMoving", false)
    end
end

function UnwrittenChroniclesZ.findzedID(int)
	local zombies = getCell():getObjectList()
	for i=zombies:size(),1,-1 do
		local zed = zombies:get(i-1)
		if instanceof(zed, "IsoZombie") then
			local zedID=zed:getOnlineID()
			if zedID and zedID == int then return zed end
		end
	end
	return nil
end
function UnwrittenChroniclesZ.getTypeFromOutfit(zed)
    if not zed then return 1 end
    local outfit = zed:getOutfitName()
    if not outfit then return 1 end
    
    local hash = 0
    for i = 1, #outfit do
        hash = (hash + string.byte(outfit, i) * i) % 2147483647
    end

    return (hash % 5) + 1
end

function UnwrittenChroniclesZ.setSprinter(zed)
    if not zed then return end
    local sprintStr = "sprint"..tostring(UnwrittenChroniclesZ.getTypeFromOutfit(zed))
    zed:setWalkType(tostring(sprintStr))
    zed:setVariable("isSprintZone", true);
--[[     zed:makeInactive(true)
    zed:makeInactive(false)      ]]   
end

--[[ 
    setImmortalTutorialZombie Link icon
    dressInRandomOutfit Link icon
    setUseless Link icon
    ddRandomBloodDirtHolesEtc()
    setKnifeDeath Link icon
    setTurnAlertedValues
    setNoTeeth 
    getPlayer():kill
    cantBite 
    setTurnAlertedValues(int soundX,
    int soundY)
    setJawStabAttach 
    addAggro(IsoMovingObject other,
    float damage)
    setOnlyJawStab 
    spottedNew Link icon
    setForceEatingAnimation 
    setAlwaysKnockedDown 
    setWalkType Link icon
    setCanWalk 
    setCanCrawlUnderVehicle 
    setSitAgainstWall 
    setSkeleton 
    makeInactive 
    setTurnDelta
    setBecomeCrawler(boolean)
 ]]



function UnwrittenChroniclesZ.isSprinter(zed)
	if not zed then return end
	local walk = zed:getVariableString("zombieWalkType")
	if walk then
		if walk:contains('sprint') or luautils.stringStarts(walk, "sprint") then
			return true
		end
	end
	return false
end

function UnwrittenChroniclesZ.isSprintZoneFromSquare(sq)
    if not sq then return false end
    if not UnwrittenChroniclesDev or not UnwrittenChroniclesDev.Zones or not UnwrittenChroniclesDev.Zones.Border or not UnwrittenChroniclesDev.Zones.Border.getAuthorityAt then return false end
    local zone = UnwrittenChroniclesDev.Zones.Border.getAuthorityAt(sq:getX(), sq:getY(), sq:getZ(), 0)
    return zone and zone.features and zone.features.isSprint == true or false
end

local ticks = 0
function UnwrittenChroniclesZ.sprinterHandler(zed)
    ticks = ticks + 1
    if ticks % 60 == 0 then
        if zed and zed:isAlive() then
            local sq = zed:getSquare() 
            if not sq then return end
            if UnwrittenChroniclesZ.isSprintZoneFromSquare(sq) and not UnwrittenChroniclesZ.isSprinter(zed) then
                UnwrittenChroniclesZ.setSprinter(zed)
            end        
        end
    end
end
Events.OnZombieUpdate.Remove(UnwrittenChroniclesZ.sprinterHandler)
Events.OnZombieUpdate.Add(UnwrittenChroniclesZ.sprinterHandler)

function UnwrittenChroniclesZ.setActive(enabled)
    UnwrittenChroniclesZ.active = enabled == true
    UnwrittenChroniclesZ.applyToPlayer(getPlayer(), UnwrittenChroniclesZ.active)
end

function UnwrittenChroniclesZ.applyToPlayer(pl, isIgnored)
    if not pl then return end
    if pl:getVariableBoolean("isZedIgnored") ~= isIgnored then
        pl:setVariable("isZedIgnored", isIgnored)
    end
    local md = pl:getModData()
    if md and md.isZedIgnored ~= isIgnored then
        md.isZedIgnored = isIgnored
        if isClient() and pl.transmitModData then pl:transmitModData() end
    end
end

function UnwrittenChroniclesZ.updateSelf(plNum, pl)
    local localPl = getPlayer()
    if not localPl then return end
    if pl and pl ~= localPl then return end
    UnwrittenChroniclesZ.applyToPlayer(localPl, UnwrittenChroniclesZ.active == true)
end
Events.OnCreatePlayer.Remove(UnwrittenChroniclesZ.updateSelf)
Events.OnCreatePlayer.Add(UnwrittenChroniclesZ.updateSelf)

function UnwrittenChroniclesZ.syncRemote()
    local pl = getPlayer()
    local players = getOnlinePlayers and getOnlinePlayers() or nil
    if not pl or not players then return end
    for i = 0, players:size() - 1 do
        local targPl = players:get(i)
        if targPl and targPl ~= pl then
            local md = targPl:getModData()
            local isIgnored = md and md.isZedIgnored == true or false
            if targPl:getVariableBoolean("isZedIgnored") ~= isIgnored then
                targPl:setVariable("isZedIgnored", isIgnored)
            end
        end
    end
end
Events.OnTick.Remove(UnwrittenChroniclesZ.syncRemote)
Events.OnTick.Add(UnwrittenChroniclesZ.syncRemote)

if addVariableToSyncList then addVariableToSyncList("isZedIgnored") end

--[[ 
    setImmortalTutorialZombie Link icon
    dressInRandomOutfit Link icon
    setUseless Link icon
    ddRandomBloodDirtHolesEtc()
    setKnifeDeath Link icon
    addAggro(IsoMovingObject other,
    float damage)
    setOnlyJawStab 
    spottedNew Link icon
    setForceEatingAnimation 
    setAlwaysKnockedDown 
    setWalkType Link icon
    setCanWalk 
    setCanCrawlUnderVehicle 
    setSitAgainstWall 
    setSkeleton 
    makeInactive 
    setTurnDelta
    setBecomeCrawler(boolean)
 ]]

function UnwrittenChroniclesZ.ignoreZedHandler(zed)
    local targ = zed:getTarget()
    if targ and targ:getVariableBoolean("isZedIgnored") == true then
        zed:setTarget(nil)
        zed:setVariable("bMoving", false)
        zed:setVariable("bPathfind", false)
    end
end
Events.OnZombieUpdate.Remove(UnwrittenChroniclesZ.ignoreZedHandler)
Events.OnZombieUpdate.Add(UnwrittenChroniclesZ.ignoreZedHandler)
