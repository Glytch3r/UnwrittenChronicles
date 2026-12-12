UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.ZedIgnore = UnwrittenChroniclesDev.ZedIgnore or {}

if addVariableToSyncList then addVariableToSyncList("isZedIgnored") end

function UnwrittenChroniclesDev.ZedIgnore.isActive()
    return UnwrittenChroniclesDev.ZedIgnore.active == true
end

function UnwrittenChroniclesDev.ZedIgnore.applyToPlayer(pl, isIgnored)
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

function UnwrittenChroniclesDev.ZedIgnore.setActive(enabled)
    UnwrittenChroniclesDev.ZedIgnore.active = enabled == true
    UnwrittenChroniclesDev.ZedIgnore.applyToPlayer(getPlayer(), UnwrittenChroniclesDev.ZedIgnore.active)
end

function UnwrittenChroniclesDev.ZedIgnore.updateSelf(plNum, pl)
    local localPl = getPlayer()
    if not localPl then return end
    if pl and pl ~= localPl then return end
    UnwrittenChroniclesDev.ZedIgnore.applyToPlayer(localPl, UnwrittenChroniclesDev.ZedIgnore.isActive())
end
Events.OnCreatePlayer.Remove(UnwrittenChroniclesDev.ZedIgnore.updateSelf)
Events.OnCreatePlayer.Add(UnwrittenChroniclesDev.ZedIgnore.updateSelf)

function UnwrittenChroniclesDev.ZedIgnore.syncRemote()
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
Events.OnTick.Remove(UnwrittenChroniclesDev.ZedIgnore.syncRemote)
Events.OnTick.Add(UnwrittenChroniclesDev.ZedIgnore.syncRemote)

function UnwrittenChroniclesDev.ZedIgnore.reactHandler(zed)
    local targ = zed:getTarget()
    if targ and targ:getVariableBoolean("isZedIgnored") == true then
        zed:setTarget(nil)
        zed:setVariable("bMoving", false)
        zed:setVariable("bPathfind", false)
    end
end
Events.OnZombieUpdate.Remove(UnwrittenChroniclesDev.ZedIgnore.reactHandler)
Events.OnZombieUpdate.Add(UnwrittenChroniclesDev.ZedIgnore.reactHandler)
