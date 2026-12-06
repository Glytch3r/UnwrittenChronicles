UnwrittenChroniclesEconomy = UnwrittenChroniclesEconomy or {}
UnwrittenChroniclesEconomy.ItemData = UnwrittenChroniclesEconomy.ItemData or {}

UnwrittenChroniclesEconomy.ItemData.genericProperties = {
    { "condition", "getCondition", "setCondition" },
    { "conditionMax", "getConditionMax", nil },
    { "haveBeenRepaired", "getHaveBeenRepaired", "setHaveBeenRepaired" },
    { "broken", "isBroken", "setBroken" },
    { "tooltip", "getTooltip", "setTooltip" },
    { "wetness", "getWetness", "setWetness" },
    { "usedDelta", "getUsedDelta", "setUsedDelta" },
    { "keyId", "getKeyId", "setKeyId" },
    { "bloodLevel", "getBloodLevel", "setBloodLevel" },
    { "dirtyness", "getDirtiness", "setDirtiness" },
}

UnwrittenChroniclesEconomy.ItemData.foodProperties = {
    { "cooked", "isCooked", "setCooked" },
    { "rotten", "isRotten", "setRotten" },
    { "burnt", "isBurnt", "setBurnt" },
    { "age", "getAge", "setAge" },
    { "offAge", "getOffAge", "setOffAge" },
    { "offAgeMax", "getOffAgeMax", "setOffAgeMax" },
    { "hungerChange", "getHungChange", "setHungChange" },
    { "baseHunger", "getBaseHunger", "setBaseHunger" },
    { "thirstChange", "getThirstChangeUnmodified", "setThirstChange" },
    { "poisonDetectionLevel", "getPoisonDetectionLevel", "setPoisonDetectionLevel" },
    { "poisonPower", "getPoisonPower", "setPoisonPower" },
    { "carbohydrates", "getCarbohydrates", "setCarbohydrates" },
    { "lipids", "getLipids", "setLipids" },
    { "proteins", "getProteins", "setProteins" },
    { "calories", "getCalories", "setCalories" },
    { "taintedWater", "isTainted", "setTainted" },
    { "actualWeight", "getActualWeight", "setActualWeight" },
    { "weight", "getWeight", "setWeight" },
    { "customWeight", "isCustomWeight", "setCustomWeight" },
    { "heat", "getHeat", "setHeat" },
    { "freezingTime", "getFreezingTime", "setFreezingTime" },
    { "frozen", "isFrozen", "setFrozen" },
    { "boredomChange", "getBoredomChangeUnmodified", "setBoredomChange" },
    { "unhappyChange", "getUnhappyChangeUnmodified", "setUnhappyChange" },
    { "foodSickness", "getFoodSicknessChange", "setFoodSicknessChange" },
}

function UnwrittenChroniclesEconomy.ItemData.call(obj, method)
    if not obj or not obj[method] then return nil end
    local ok, value = pcall(obj[method], obj)
    return ok and value or nil
end

function UnwrittenChroniclesEconomy.ItemData.copyValue(value, seen)
    local valueType = type(value)
    if valueType == "string" or valueType == "number" or valueType == "boolean" or value == nil then return value end
    if valueType ~= "table" then return nil end
    seen = seen or {}
    if seen[value] then return nil end
    seen[value] = true
    local copy = {}
    for key, child in pairs(value) do
        local copiedKey = UnwrittenChroniclesEconomy.ItemData.copyValue(key, seen)
        local copiedValue = UnwrittenChroniclesEconomy.ItemData.copyValue(child, seen)
        if copiedKey ~= nil and copiedValue ~= nil then copy[copiedKey] = copiedValue end
    end
    seen[value] = nil
    return copy
end

function UnwrittenChroniclesEconomy.ItemData.readProperties(item, data, properties)
    for _, prop in ipairs(properties) do
        local value = UnwrittenChroniclesEconomy.ItemData.call(item, prop[2])
        if value ~= nil then data[prop[1]] = value end
    end
end

function UnwrittenChroniclesEconomy.ItemData.readWeapon(item, data)
    data.ammoCount = UnwrittenChroniclesEconomy.ItemData.call(item, "getCurrentAmmoCount")
    data.roundChambered = UnwrittenChroniclesEconomy.ItemData.call(item, "isRoundChambered")
    data.containsClip = UnwrittenChroniclesEconomy.ItemData.call(item, "isContainsClip")
    data.fireMode = UnwrittenChroniclesEconomy.ItemData.call(item, "getFireMode")
    data.weaponParts = {}
    local parts = UnwrittenChroniclesEconomy.ItemData.call(item, "getAllWeaponParts")
    if not parts or not parts.size then return end
    for int = 0, parts:size() - 1 do
        local part = parts:get(int)
        local partData = UnwrittenChroniclesEconomy.ItemData.toData(part, true)
        if partData then data.weaponParts[#data.weaponParts + 1] = partData end
    end
end

function UnwrittenChroniclesEconomy.ItemData.readClothing(item, data)
    local coveredParts = UnwrittenChroniclesEconomy.ItemData.call(item, "getCoveredParts")
    local visual = UnwrittenChroniclesEconomy.ItemData.call(item, "getVisual")
    if not coveredParts or not visual then return end
    data.visualTexture = UnwrittenChroniclesEconomy.ItemData.call(visual, "getTextureChoice")
    local tint = UnwrittenChroniclesEconomy.ItemData.call(visual, "getTint")
    if tint then
        local r = UnwrittenChroniclesEconomy.ItemData.call(tint, "getRedFloat")
        local g = UnwrittenChroniclesEconomy.ItemData.call(tint, "getGreenFloat")
        local b = UnwrittenChroniclesEconomy.ItemData.call(tint, "getBlueFloat")
        if r and g and b then data.visualTint = { r = r, g = g, b = b } end
    end
    data.clothingParts = {}
    for int = 0, coveredParts:size() - 1 do
        local bp = coveredParts:get(int)
        local entry = { part = tostring(bp) }
        local okHole, hole = pcall(visual.getHole, visual, bp)
        if okHole then entry.hole = hole end
        local patch
        local okPatch, patchValue = pcall(item.getPatchType, item, bp)
        if okPatch then patch = patchValue end
        if patch then
            entry.patch = {
                tailorLvl = tonumber(patch.tailorLvl) or 0,
                fabricType = UnwrittenChroniclesEconomy.ItemData.call(patch, "getFabricType") or tonumber(patch.fabricType) or 0,
                hasHole = patch.hasHole == true,
            }
        end
        data.clothingParts[#data.clothingParts + 1] = entry
    end
end

function UnwrittenChroniclesEconomy.ItemData.toData(item, nested)
    if not item or not item.getFullType then return nil end
    local data = {
        fullType = item:getFullType(),
        name = UnwrittenChroniclesEconomy.ItemData.call(item, "getName"),
        customName = UnwrittenChroniclesEconomy.ItemData.call(item, "isCustomName") == true,
        category = UnwrittenChroniclesEconomy.ItemData.call(item, "getCategory"),
        modData = item.hasModData and item:hasModData() and UnwrittenChroniclesEconomy.ItemData.copyValue(item:getModData()) or nil,
        containedItems = {},
    }
    UnwrittenChroniclesEconomy.ItemData.readProperties(item, data, UnwrittenChroniclesEconomy.ItemData.genericProperties)
    if item.getCurrentAmmoCount or item.getAllWeaponParts then UnwrittenChroniclesEconomy.ItemData.readWeapon(item, data) end
    if item.getFoodType then UnwrittenChroniclesEconomy.ItemData.readProperties(item, data, UnwrittenChroniclesEconomy.ItemData.foodProperties) end
    if item.getClothingItem and UnwrittenChroniclesEconomy.ItemData.call(item, "getClothingItem") then UnwrittenChroniclesEconomy.ItemData.readClothing(item, data) end
    local inv = UnwrittenChroniclesEconomy.ItemData.call(item, "getInventory")
    if inv and inv.getItems then
        local items = inv:getItems()
        for int = 0, items:size() - 1 do
            local child = UnwrittenChroniclesEconomy.ItemData.toData(items:get(int), true)
            if child then data.containedItems[#data.containedItems + 1] = child end
        end
    end
    data.isContainer = #data.containedItems > 0 or inv ~= nil
    return data
end

function UnwrittenChroniclesEconomy.ItemData.set(item, setter, value)
    if value == nil or not item or not setter or not item[setter] then return end
    pcall(item[setter], item, value)
end

function UnwrittenChroniclesEconomy.ItemData.applyProperties(item, data, properties)
    for _, prop in ipairs(properties) do UnwrittenChroniclesEconomy.ItemData.set(item, prop[3], data[prop[1]]) end
end

function UnwrittenChroniclesEconomy.ItemData.applyWeapon(item, data)
    UnwrittenChroniclesEconomy.ItemData.set(item, "setCurrentAmmoCount", data.ammoCount)
    UnwrittenChroniclesEconomy.ItemData.set(item, "setRoundChambered", data.roundChambered)
    UnwrittenChroniclesEconomy.ItemData.set(item, "setContainsClip", data.containsClip)
    UnwrittenChroniclesEconomy.ItemData.set(item, "setFireMode", data.fireMode)
    if not item.attachWeaponPart then return end
    for _, partData in ipairs(data.weaponParts or {}) do
        local part = UnwrittenChroniclesEconomy.ItemData.makeItem(partData)
        if part then pcall(item.attachWeaponPart, item, part) end
    end
end

function UnwrittenChroniclesEconomy.ItemData.applyClothing(item, data)
    if not data.clothingParts or not BloodBodyPartType or not BloodBodyPartType.FromString then return end
    local visual = UnwrittenChroniclesEconomy.ItemData.call(item, "getVisual")
    if not visual then return end
    UnwrittenChroniclesEconomy.ItemData.set(visual, "setTextureChoice", data.visualTexture)
    if data.visualTint and ImmutableColor and ImmutableColor.new and visual.setTint then
        local okTint, tint = pcall(ImmutableColor.new, data.visualTint.r, data.visualTint.g, data.visualTint.b, 1)
        if okTint and tint then pcall(visual.setTint, visual, tint) end
    end
    for _, entry in ipairs(data.clothingParts) do
        local bp = BloodBodyPartType.FromString(entry.part)
        if bp then
            if tonumber(entry.hole) and tonumber(entry.hole) > 0 and visual.setHole then pcall(visual.setHole, visual, bp) end
            if entry.patch and item.addPatchForSync then
                pcall(item.addPatchForSync, item, bp:index(), entry.patch.tailorLvl, entry.patch.fabricType, entry.patch.hasHole)
                if entry.patch.fabricType == 1 and visual.setBasicPatch then pcall(visual.setBasicPatch, visual, bp)
                elseif entry.patch.fabricType == 2 and visual.setDenimPatch then pcall(visual.setDenimPatch, visual, bp)
                elseif entry.patch.fabricType == 3 and visual.setLeatherPatch then pcall(visual.setLeatherPatch, visual, bp) end
            end
        end
    end
    if item.synchWithVisual then pcall(item.synchWithVisual, item) end
end

function UnwrittenChroniclesEconomy.ItemData.apply(item, data)
    if not item or type(data) ~= "table" then return false end
    if data.customName and data.name and item.setName then item:setName(data.name) end
    UnwrittenChroniclesEconomy.ItemData.applyProperties(item, data, UnwrittenChroniclesEconomy.ItemData.genericProperties)
    UnwrittenChroniclesEconomy.ItemData.applyProperties(item, data, UnwrittenChroniclesEconomy.ItemData.foodProperties)
    if data.modData and item.getModData then
        local md = item:getModData()
        for key, value in pairs(data.modData) do md[key] = UnwrittenChroniclesEconomy.ItemData.copyValue(value) end
    end
    UnwrittenChroniclesEconomy.ItemData.applyWeapon(item, data)
    UnwrittenChroniclesEconomy.ItemData.applyClothing(item, data)
    return true
end

function UnwrittenChroniclesEconomy.ItemData.cloneItem(data)
    if type(data) ~= "table" or not data.fullType then return nil end
    local item = instanceItem(data.fullType)
    if not item then return nil end
    UnwrittenChroniclesEconomy.ItemData.apply(item, data)
    local inv = UnwrittenChroniclesEconomy.ItemData.call(item, "getInventory")
    if inv then
        for _, childData in ipairs(data.containedItems or {}) do
            local child = UnwrittenChroniclesEconomy.ItemData.cloneItem(childData)
            if child then inv:AddItem(child) end
        end
    end
    return item
end

function UnwrittenChroniclesEconomy.ItemData.makeItem(data)
    return UnwrittenChroniclesEconomy.ItemData.cloneItem(data)
end

function UnwrittenChroniclesEconomy.ItemData.getSummary(data)
    if type(data) ~= "table" then return "" end
    local parts = {}
    if data.condition ~= nil then
        local condition = "Condition " .. tostring(data.condition)
        if data.conditionMax then condition = condition .. "/" .. tostring(data.conditionMax) end
        parts[#parts + 1] = condition
    end
    if data.ammoCount ~= nil then parts[#parts + 1] = "Ammo " .. tostring(data.ammoCount) end
    if data.usedDelta ~= nil then parts[#parts + 1] = "Remaining " .. tostring(math.floor((tonumber(data.usedDelta) or 0) * 100)) .. "%" end
    if data.age ~= nil then parts[#parts + 1] = "Age " .. string.format("%.1f", tonumber(data.age) or 0) end
    if data.hungerChange ~= nil then parts[#parts + 1] = "Hunger " .. tostring(math.floor((tonumber(data.hungerChange) or 0) * 100)) end
    if data.thirstChange ~= nil then parts[#parts + 1] = "Thirst " .. tostring(math.floor((tonumber(data.thirstChange) or 0) * 100)) end
    if data.calories ~= nil then parts[#parts + 1] = "Calories " .. tostring(math.floor(tonumber(data.calories) or 0)) end
    if data.cooked then parts[#parts + 1] = "Cooked" end
    if data.rotten then parts[#parts + 1] = "Rotten" end
    if data.burnt then parts[#parts + 1] = "Burnt" end
    if data.frozen then parts[#parts + 1] = "Frozen" end
    if data.broken then parts[#parts + 1] = "Broken" end
    local weaponPartCount = 0
    for _ in pairs(data.weaponParts or {}) do weaponPartCount = weaponPartCount + 1 end
    if weaponPartCount > 0 then parts[#parts + 1] = tostring(weaponPartCount) .. " attachments" end
    if #(data.containedItems or {}) > 0 then parts[#parts + 1] = tostring(#data.containedItems) .. " contained" end
    return table.concat(parts, " | ")
end

function UnwrittenChroniclesEconomy.ItemData.isPerishable(item, depth)
    if not item or (depth or 0) > 3 then return false end
    local offAgeMax = UnwrittenChroniclesEconomy.ItemData.call(item, "getOffAgeMax")
    if tonumber(offAgeMax) and offAgeMax < 1000000000 then return true end
    local inv = UnwrittenChroniclesEconomy.ItemData.call(item, "getInventory")
    if inv and inv.getItems then
        local items = inv:getItems()
        for int = 0, items:size() - 1 do
            if UnwrittenChroniclesEconomy.ItemData.isPerishable(items:get(int), (depth or 0) + 1) then return true end
        end
    end
    return false
end
