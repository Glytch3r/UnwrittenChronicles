UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Zones = UnwrittenChroniclesDev.Zones or {}
UnwrittenChroniclesDev.Zones.Radiation = UnwrittenChroniclesDev.Zones.Radiation or {}
UnwrittenChroniclesDev.Zones.Radiation.lastDamageAt = UnwrittenChroniclesDev.Zones.Radiation.lastDamageAt or 0
UnwrittenChroniclesDev.Zones.Radiation.lastDecayAt = UnwrittenChroniclesDev.Zones.Radiation.lastDecayAt or 0
UnwrittenChroniclesDev.Zones.Radiation.trail = UnwrittenChroniclesDev.Zones.Radiation.trail or {}

function UnwrittenChroniclesDev.Zones.Radiation.getOptions()
    return SandboxVars and SandboxVars.UnwrittenChroniclesZ or {}
end

function UnwrittenChroniclesDev.Zones.Radiation.isRadZone(pl)
    local border = UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Border
    local zone = border and border.getZoneFor and border.getZoneFor(pl) or nil
    return zone and zone.features and zone.features.isRad == true or false
end

function UnwrittenChroniclesDev.Zones.Radiation.isPvE(pl)
    return UnwrittenChroniclesDev.hasTrait and UnwrittenChroniclesDev.hasTrait(pl, "UnwrittenChroniclesDev:PvE") or false
end

function UnwrittenChroniclesDev.Zones.Radiation.getRadSuitDamageMult(pl)
    local items = pl and pl:getWornItems() or nil
    if not items then return 1 end
    local hasSuit = false
    local hasHole = false
    for i = 0, items:size() - 1 do
        local item = items:getItemByIndex(i)
        local md = item and item:getModData() or nil
        if md and md.isRadSuit ~= nil then
            hasSuit = true
            local vis = item:getVisual()
            if vis and vis:getHolesNumber() > 0 then hasHole = true end
        end
    end
    if not hasSuit then return 1 end
    if hasHole then return 0.5 end
    return 0
end

function UnwrittenChroniclesDev.Zones.Radiation.canDamage(pl)
    if not pl or not pl:isAlive() or not UnwrittenChroniclesDev.Zones.Radiation.isRadZone(pl) then return false end
    local opt = UnwrittenChroniclesDev.Zones.Radiation.getOptions()
    if opt.RadZonePvpOnly == true and UnwrittenChroniclesDev.Zones.Radiation.isPvE(pl) then return false end
    return UnwrittenChroniclesDev.Zones.Radiation.getRadSuitDamageMult(pl) > 0
end

function UnwrittenChroniclesDev.Zones.Radiation.clearFloor(entry)
    if entry and entry.flr then entry.flr:setHighlighted(false, false) end
end

function UnwrittenChroniclesDev.Zones.Radiation.refreshTrail()
    local count = #UnwrittenChroniclesDev.Zones.Radiation.trail
    for i, entry in ipairs(UnwrittenChroniclesDev.Zones.Radiation.trail) do
        local alpha = (count - i + 1) / 4
        entry.flr:setHighlightColor(0, entry.green, 0, alpha)
        entry.flr:setHighlighted(true, false)
    end
end

function UnwrittenChroniclesDev.Zones.Radiation.addTrailFloor(pl)
    local sq = pl and pl:getSquare() or nil
    local flr = sq and sq:getFloor() or nil
    if not flr then return end
    local key = tostring(sq:getX()) .. ":" .. tostring(sq:getY()) .. ":" .. tostring(sq:getZ())
    local trail = UnwrittenChroniclesDev.Zones.Radiation.trail
    if trail[#trail] and trail[#trail].key == key then return end
    for i = #trail, 1, -1 do
        if trail[i].key == key then table.remove(trail, i) end
    end
    trail[#trail + 1] = { key = key, flr = flr, green = ZombRand(55, 101) / 100 }
    while #trail > 3 do UnwrittenChroniclesDev.Zones.Radiation.clearFloor(table.remove(trail, 1)) end
    UnwrittenChroniclesDev.Zones.Radiation.refreshTrail()
end

function UnwrittenChroniclesDev.Zones.Radiation.decayTrail(now)
    if #UnwrittenChroniclesDev.Zones.Radiation.trail == 0 or now - UnwrittenChroniclesDev.Zones.Radiation.lastDecayAt < 1000 then return end
    UnwrittenChroniclesDev.Zones.Radiation.lastDecayAt = now
    UnwrittenChroniclesDev.Zones.Radiation.clearFloor(table.remove(UnwrittenChroniclesDev.Zones.Radiation.trail, 1))
    UnwrittenChroniclesDev.Zones.Radiation.refreshTrail()
end

function UnwrittenChroniclesDev.Zones.Radiation.applyDamage(pl, dmg)
    local opt = UnwrittenChroniclesDev.Zones.Radiation.getOptions()
    if opt.RadToModHp == true then
        local md = pl:getModData()
        md.LifePoints = math.max(0, (tonumber(md.LifePoints) or 100) - dmg)
        return
    end
    pl:getBodyDamage():ReduceGeneralHealth(dmg)
end

function UnwrittenChroniclesDev.Zones.Radiation.tick(pl, now)
    now = tonumber(now) or getTimestampMs()
    local opt = UnwrittenChroniclesDev.Zones.Radiation.getOptions()
    if not UnwrittenChroniclesDev.Zones.Radiation.canDamage(pl) then
        UnwrittenChroniclesDev.Zones.Radiation.lastDamageAt = now
        UnwrittenChroniclesDev.Zones.Radiation.decayTrail(now)
        return
    end
    if opt.RadGlowIndicator ~= false then
        UnwrittenChroniclesDev.Zones.Radiation.addTrailFloor(pl)
    else
        while #UnwrittenChroniclesDev.Zones.Radiation.trail > 0 do UnwrittenChroniclesDev.Zones.Radiation.clearFloor(table.remove(UnwrittenChroniclesDev.Zones.Radiation.trail)) end
    end
    if now - UnwrittenChroniclesDev.Zones.Radiation.lastDamageAt < 1000 then return end
    UnwrittenChroniclesDev.Zones.Radiation.lastDamageAt = now
    local dmg = math.max(0, tonumber(opt.RadDamageMultiplier) or 1) * UnwrittenChroniclesDev.Zones.Radiation.getRadSuitDamageMult(pl)
    if dmg > 0 then UnwrittenChroniclesDev.Zones.Radiation.applyDamage(pl, dmg) end
end

function UnwrittenChroniclesDev.Zones.Radiation.getSuitList()
    local opt = UnwrittenChroniclesDev.Zones.Radiation.getOptions()
    local str = tostring(opt.RadSuitList or "TheyKnew.MysteriousHazm;Base.HazmatSuit;Base.Hat_NBCmask")
    local tab = {}
    for itemType in str:gmatch("[^;]+") do tab[#tab + 1] = itemType end
    return tab
end

function UnwrittenChroniclesDev.Zones.Radiation.applyRadSuitParams()
    for _, itemType in ipairs(UnwrittenChroniclesDev.Zones.Radiation.getSuitList()) do
        local item = ScriptManager.instance:getItem(itemType)
        if item then item:DoParam("isRadSuit = TRUE") end
    end
end
Events.OnCreatePlayer.Remove(UnwrittenChroniclesDev.Zones.Radiation.applyRadSuitParams)
Events.OnCreatePlayer.Add(UnwrittenChroniclesDev.Zones.Radiation.applyRadSuitParams)
if not Events.OnSandboxModified then LuaEventManager.AddEvent("OnSandboxModified") end
Events.OnSandboxModified.Remove(UnwrittenChroniclesDev.Zones.Radiation.applyRadSuitParams)
Events.OnSandboxModified.Add(UnwrittenChroniclesDev.Zones.Radiation.applyRadSuitParams)

function UnwrittenChroniclesDev.Zones.Radiation.onPlayerUpdate(pl)
    if pl ~= getPlayer() then return end
    UnwrittenChroniclesDev.Zones.Radiation.tick(pl, getTimestampMs())
end
Events.OnPlayerUpdate.Remove(UnwrittenChroniclesDev.Zones.Radiation.onPlayerUpdate)
Events.OnPlayerUpdate.Add(UnwrittenChroniclesDev.Zones.Radiation.onPlayerUpdate)
