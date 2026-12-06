UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.PreyZed = UnwrittenChroniclesDev.PreyZed or {}

if UnwrittenChroniclesDev.PreyZed.skinHandler then Events.OnZombieUpdate.Remove(UnwrittenChroniclesDev.PreyZed.skinHandler) end

UnwrittenChroniclesDev.PreyZed.skinTicks = UnwrittenChroniclesDev.PreyZed.skinTicks or 0
UnwrittenChroniclesDev.PreyZed.skinInterval = 60
UnwrittenChroniclesDev.PreyZed.SkinList_F = {
    F_ZedBody01_level1 = "FemaleBody01",
    F_ZedBody01_level2 = "FemaleBody02",
    F_ZedBody01_level3 = "FemaleBody03",
    F_ZedBody01 = "FemaleBody04",
    F_ZedBody02_level1 = "FemaleBody05",
    F_ZedBody02_level2 = "FemaleBody01",
    F_ZedBody02_level3 = "FemaleBody02",
    F_ZedBody02 = "FemaleBody03",
    F_ZedBody03_level1 = "FemaleBody04",
    F_ZedBody03_level2 = "FemaleBody05",
    F_ZedBody03_level3 = "FemaleBody01",
    F_ZedBody03 = "FemaleBody02",
    F_ZedBody04_level1 = "FemaleBody03",
    F_ZedBody04_level2 = "FemaleBody04",
    F_ZedBody04_level3 = "FemaleBody05",
    F_ZedBody04 = "FemaleBody01",
}
UnwrittenChroniclesDev.PreyZed.SkinList_M = {
    M_ZedBody01_level1 = "MaleBody01",
    M_ZedBody01_level2 = "MaleBody01a",
    M_ZedBody01_level3 = "MaleBody02",
    M_ZedBody01 = "MaleBody02a",
    M_ZedBody02_level1 = "MaleBody03",
    M_ZedBody02_level2 = "MaleBody03a",
    M_ZedBody02_level3 = "MaleBody04",
    M_ZedBody02 = "MaleBody04a",
    M_ZedBody03_level1 = "MaleBody05",
    M_ZedBody03_level2 = "MaleBody05a",
    M_ZedBody03_level3 = "MaleBody01",
    M_ZedBody03 = "MaleBody01a",
    M_ZedBody04_level1 = "MaleBody02",
    M_ZedBody04_level2 = "MaleBody02a",
    M_ZedBody04_level3 = "MaleBody03",
    M_ZedBody04 = "MaleBody03a",
}

function UnwrittenChroniclesDev.PreyZed.isPrey(zed)
    if not zed then return false end
    if zed.getOutfitName and zed:getOutfitName() == "PreyZed" then return true end
    return zed.getModData and zed:getModData().UnwrittenChroniclesDevPreyZed == true or false
end

function UnwrittenChroniclesDev.PreyZed.isHuntZoneAt(x, y, z)
    if not UnwrittenChroniclesDev.Zones or not UnwrittenChroniclesDev.Zones.Border or not UnwrittenChroniclesDev.Zones.Border.getAuthorityAt then return false end
    local zone = UnwrittenChroniclesDev.Zones.Border.getAuthorityAt(x, y, z, 0)
    return zone and zone.features and zone.features.isHunt == true or false
end

function UnwrittenChroniclesDev.PreyZed.clearVisual(zed)
    if not zed or not zed.getHumanVisual then return end
    local visual = zed:getHumanVisual()
    if not visual then return end
    if zed.clearAttachedItems then zed:clearAttachedItems() end
    if visual.removeBlood then visual:removeBlood() end
    if BloodBodyPartType and BloodBodyPartType.MAX then
        for index = 0, BloodBodyPartType.MAX:index() - 1 do
            local part = BloodBodyPartType.FromIndex(index)
            if visual.setBlood then visual:setBlood(part, 0) end
            if visual.setDirt then visual:setDirt(part, 0) end
        end
    end
    local itemVisuals = zed.getItemVisuals and zed:getItemVisuals() or nil
    if itemVisuals and BloodBodyPartType and BloodBodyPartType.MAX then
        for index = 0, itemVisuals:size() - 1 do
            local item = itemVisuals:get(index)
            if item then
                for partIndex = 0, BloodBodyPartType.MAX:index() - 1 do
                    local part = BloodBodyPartType.FromIndex(partIndex)
                    if item.setBlood then item:setBlood(part, 0) end
                    if item.setDirt then item:setDirt(part, 0) end
                end
                if item.setInventoryItem then item:setInventoryItem(nil) end
            end
        end
    end
end

function UnwrittenChroniclesDev.PreyZed.applyAnimation(zed)
    if zed and zed.setVariable then zed:setVariable("isPrey", true) end
end

function UnwrittenChroniclesDev.PreyZed.setSkin(zed)
    if not zed then return end
    if zed.dressInPersistentOutfit then zed:dressInPersistentOutfit("PreyZed") end
    UnwrittenChroniclesDev.PreyZed.applyAnimation(zed)
    if zed.getModData then zed:getModData().UnwrittenChroniclesDevPreyZed = true end
    UnwrittenChroniclesDev.PreyZed.clearVisual(zed)
    local visual = zed.getHumanVisual and zed:getHumanVisual() or nil
    if visual and visual.getSkinTexture and visual.setSkinTextureName then
        local current = visual:getSkinTexture()
        local skin = zed:isFemale() and UnwrittenChroniclesDev.PreyZed.SkinList_F[current] or UnwrittenChroniclesDev.PreyZed.SkinList_M[current]
        if skin then visual:setSkinTextureName(skin) end
    end
    if zed.resetModel then zed:resetModel() end
end

function UnwrittenChroniclesDev.PreyZed.skinHandler(zed, prey)
    UnwrittenChroniclesDev.PreyZed.skinTicks = UnwrittenChroniclesDev.PreyZed.skinTicks + 1
    if not zed then return end
    if zed.isReanimatedPlayer and zed:isReanimatedPlayer() then return end
    if prey == nil then prey = UnwrittenChroniclesDev.PreyZed.isPrey(zed) end
    if prey then UnwrittenChroniclesDev.PreyZed.applyAnimation(zed) end
    if UnwrittenChroniclesDev.PreyZed.skinTicks % UnwrittenChroniclesDev.PreyZed.skinInterval ~= 0 then return end
    local sq = zed:getSquare()
    if not sq or not UnwrittenChroniclesDev.PreyZed.isHuntZoneAt(sq:getX(), sq:getY(), sq:getZ()) then return end
    if not prey then UnwrittenChroniclesDev.PreyZed.setSkin(zed) end
end

-- The behavior module dispatches skin work after behavior in the same update.
