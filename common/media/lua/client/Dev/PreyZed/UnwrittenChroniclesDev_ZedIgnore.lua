UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.ZedIgnore = UnwrittenChroniclesDev.ZedIgnore or {}

function UnwrittenChroniclesDev.ZedIgnore.isActive()
    return UnwrittenChroniclesDev.ZedIgnore.active == true
end

function UnwrittenChroniclesDev.ZedIgnore.zedIgnoreUpdateHandler(zed)
    if not zed or not zed:isAlive() then return end
    local pl = getPlayer()
    if not pl then return end
    
    if UnwrittenChroniclesDev.ZedIgnore.active then
        for _, zombie in ipairs(cell:getObjectList()) do
            if isinstance(zombie, "IsoZombie") and zombie:isAlive() then
                local dist = pl:DistTo(zombie)
                if dist * dist <= UnwrittenChroniclesDev.ZedIgnore.range * UnwrittenChroniclesDev.ZedIgnore.range then
                    zombie:setVariable("isPrey", true)
                    zombie:setTarget(nil)
                    zombie:setVariable("bMoving", false)
                    zombie:setVariable("bPathfind", false)
                end
            end
        end
    else
        for _, zombie in ipairs(cell:getObjectList()) do
            if isinstance(zombie, "IsoZombie") and zombie:isAlive() then
                zombie:setVariable("isPrey", false)
                zombie:setTarget(nil)
                zombie:setVariable("bMoving", false)
                zombie:setVariable("bPathfind", false)
            end
        end
    end
end

Events.OnZombieUpdate.Remove(UnwrittenChroniclesDev.ZedIgnore.zedIgnoreUpdateHandler)
Events.OnZombieUpdate.Add(UnwrittenChroniclesDev.ZedIgnore.zedIgnoreUpdateHandler)
