UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.PreyZed = UnwrittenChroniclesDev.PreyZed or {}

function UnwrittenChroniclesDev.PreyZed.huntHandler(zed)
    if not zed or not UnwrittenChroniclesDev.PreyZed.isPrey or not UnwrittenChroniclesDev.PreyZed.isPrey(zed) then return end
    local pl = getPlayer()
    if not pl or not zed.getAttackedBy or zed:getAttackedBy() ~= pl then return end
    local sq = zed:getSquare()
    if not sq or not UnwrittenChroniclesDev.PreyZed.isHuntZoneAt(sq:getX(), sq:getY(), sq:getZ()) then return end
    if UnwrittenChroniclesDev.TheRange and UnwrittenChroniclesDev.TheRange.requestPreyReward then UnwrittenChroniclesDev.TheRange.requestPreyReward(zed) end
end

Events.OnZombieDead.Remove(UnwrittenChroniclesDev.PreyZed.huntHandler)
Events.OnZombieDead.Add(UnwrittenChroniclesDev.PreyZed.huntHandler)
