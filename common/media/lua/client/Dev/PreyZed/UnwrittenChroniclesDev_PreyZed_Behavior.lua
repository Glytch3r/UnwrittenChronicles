UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.PreyZed = UnwrittenChroniclesDev.PreyZed or {}

-- Remove the old function references before replacement during a Lua reload.
if UnwrittenChroniclesDev.PreyZed.behaviorHandler then Events.OnZombieUpdate.Remove(UnwrittenChroniclesDev.PreyZed.behaviorHandler) end
if UnwrittenChroniclesDev.PreyZed.skinHandler then Events.OnZombieUpdate.Remove(UnwrittenChroniclesDev.PreyZed.skinHandler) end
if UnwrittenChroniclesDev.PreyZed.zombieUpdateHandler then Events.OnZombieUpdate.Remove(UnwrittenChroniclesDev.PreyZed.zombieUpdateHandler) end

UnwrittenChroniclesDev.PreyZed.fleeRange = 20
UnwrittenChroniclesDev.PreyZed.fleeDistance = 15
UnwrittenChroniclesDev.PreyZed.fleeCooldown = 3

function UnwrittenChroniclesDev.PreyZed.getGameSeconds()
    return math.floor(getGameTime():getWorldAgeHours() * 3600)
end

function UnwrittenChroniclesDev.PreyZed.isWalkable(sq)
    if not sq or sq:isSolid() or sq:isSolidTrans() then return false end
    return not (IsoFlagType and sq:has(IsoFlagType.water))
end

function UnwrittenChroniclesDev.PreyZed.moveAway(zed, pl)
    if not zed or not pl then return end
    local zedX = math.floor(zed:getX())
    local zedY = math.floor(zed:getY())
    local zedZ = math.floor(zed:getZ())
    local dx = zedX - pl:getX()
    local dy = zedY - pl:getY()
    local length = math.sqrt(dx * dx + dy * dy)
    if length <= 0 then return end
    dx = dx / length
    dy = dy / length
    for index = 1, 10 do
        local scatter = math.floor(UnwrittenChroniclesDev.PreyZed.fleeDistance * 0.3)
        local x = math.floor(zedX + dx * UnwrittenChroniclesDev.PreyZed.fleeDistance + ZombRand(-scatter, scatter + 1))
        local y = math.floor(zedY + dy * UnwrittenChroniclesDev.PreyZed.fleeDistance + ZombRand(-scatter, scatter + 1))
        local sq = getCell():getGridSquare(x, y, zedZ)
        if UnwrittenChroniclesDev.PreyZed.isWalkable(sq) then
            if zed.setTarget then zed:setTarget(nil) end
            if zed.pathToLocation then zed:pathToLocation(x, y, zedZ) end
            if zed.setVariable then
                zed:setVariable("bPathfind", true)
                zed:setVariable("bMoving", false)
            end
            return
        end
    end
end

function UnwrittenChroniclesDev.PreyZed.behaviorHandler(zed, prey)
    if prey == nil then prey = UnwrittenChroniclesDev.PreyZed.isPrey and UnwrittenChroniclesDev.PreyZed.isPrey(zed) end
    if not prey then return end
    local pl = getPlayer()
    if not pl or pl:isInvisible() then return end
    local dx = zed:getX() - pl:getX()
    local dy = zed:getY() - pl:getY()
    if dx * dx + dy * dy > UnwrittenChroniclesDev.PreyZed.fleeRange * UnwrittenChroniclesDev.PreyZed.fleeRange then return end
    local modData = zed:getModData()
    local now = UnwrittenChroniclesDev.PreyZed.getGameSeconds()
    if tonumber(modData.UnwrittenChroniclesDevPreyNextMove) and modData.UnwrittenChroniclesDevPreyNextMove > now then return end
    modData.UnwrittenChroniclesDevPreyNextMove = now + UnwrittenChroniclesDev.PreyZed.fleeCooldown
    UnwrittenChroniclesDev.PreyZed.moveAway(zed, pl)
end

function UnwrittenChroniclesDev.PreyZed.zombieUpdateHandler(zed)
    -- The normal file loader ran behavior before skin. Share only this update's
    -- fresh classification; death/reward checks and direct callers stay fresh.
    local prey = UnwrittenChroniclesDev.PreyZed.isPrey and UnwrittenChroniclesDev.PreyZed.isPrey(zed) or false
    if prey then
        -- Native events used to protect the two callbacks separately. A prey
        -- behavior failure must not prevent its skin update or consume cadence.
        local ok, err = pcall(UnwrittenChroniclesDev.PreyZed.behaviorHandler, zed, true)
        if not ok then
            if UnwrittenChroniclesDev.PreyZed.skinHandler then
                local skinOk, skinErr = pcall(UnwrittenChroniclesDev.PreyZed.skinHandler, zed, prey)
                if not skinOk then error(tostring(err) .. "\n" .. tostring(skinErr)) end
            end
            error(err)
        end
    end
    if UnwrittenChroniclesDev.PreyZed.skinHandler then UnwrittenChroniclesDev.PreyZed.skinHandler(zed, prey) end
end

Events.OnZombieUpdate.Remove(UnwrittenChroniclesDev.PreyZed.zombieUpdateHandler)
Events.OnZombieUpdate.Add(UnwrittenChroniclesDev.PreyZed.zombieUpdateHandler)
