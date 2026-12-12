UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Inventory = UnwrittenChroniclesDev.Inventory or {}


UnwrittenChroniclesDev.Inventory.genericProperties = {
    { "getCondition", "setCondition" },
    { "getHaveBeenRepaired", "setHaveBeenRepaired" },
    { "isBroken", "setBroken" },
    { "getTooltip", "setTooltip" },
    { "getKeyId", "setKeyId" },
    { "getWetness", "setWetness" },
    { "getUsedDelta", "setUsedDelta" },
    { "getWeight", "setWeight" },
    { "isCustomWeight", "setCustomWeight" },
}

UnwrittenChroniclesDev.Inventory.foodProperties = {
    { "getAge", "setAge" },
    { "getOffAge", "setOffAge" },
    { "getOffAgeMax", "setOffAgeMax" },
    { "isCooked", "setCooked" },
    { "isBurnt", "setBurnt" },
    { "getCalories", "setCalories" },
    { "getCarbohydrates", "setCarbohydrates" },
    { "getLipids", "setLipids" },
    { "getProteins", "setProteins" },
    { "getHungChange", "setHungChange" },
    { "getBaseHunger", "setBaseHunger" },
    { "getThirstChange", "setThirstChange" },
    { "getUnhappyChange", "setUnhappyChange" },
    { "getBoredomChange", "setBoredomChange" },
    { "getFoodSicknessChange", "setFoodSicknessChange" },
    { "getHeat", "setHeat" },
}

UnwrittenChroniclesDev.Inventory.clothingProperties = {
    { "getBloodLevel", "setBloodLevel" },
    { "getDirtiness", "setDirtiness" },
}


function UnwrittenChroniclesDev.Inventory.copyValue(value, seen)
    if type(value) ~= "table" then return value end
    seen = seen or {}
    if seen[value] then return seen[value] end
    local copy = {}
    seen[value] = copy
    for key, child in pairs(value) do
        copy[UnwrittenChroniclesDev.Inventory.copyValue(key, seen)] = UnwrittenChroniclesDev.Inventory.copyValue(child, seen)
    end
    return copy
end

function UnwrittenChroniclesDev.Inventory.copyProperty(source, target, getter, setter)
    if not source or not target or not source[getter] or not target[setter] then return end
    local ok, value = pcall(source[getter], source)
    if ok and value ~= nil then pcall(target[setter], target, value) end
end

function UnwrittenChroniclesDev.Inventory.copyProperties(source, target, properties)
    for _, pair in ipairs(properties) do
        UnwrittenChroniclesDev.Inventory.copyProperty(source, target, pair[1], pair[2])
    end
end

function UnwrittenChroniclesDev.Inventory.copyModData(source, target)
    if not source or not target or not source.hasModData or not source:hasModData() then return end
    local sourceData = source:getModData()
    local targetData = target:getModData()
    for key, value in pairs(sourceData) do
        targetData[key] = UnwrittenChroniclesDev.Inventory.copyValue(value)
    end
end

function UnwrittenChroniclesDev.Inventory.copyWeapon(source, target)
    UnwrittenChroniclesDev.Inventory.copyProperty(source, target, "getCurrentAmmoCount", "setCurrentAmmoCount")
    UnwrittenChroniclesDev.Inventory.copyProperty(source, target, "isRoundChambered", "setRoundChambered")
    UnwrittenChroniclesDev.Inventory.copyProperty(source, target, "isContainsClip", "setContainsClip")
    if not target.attachWeaponPart or not source.getAllWeaponParts then return end
    local parts = source:getAllWeaponParts()
    if not parts then return end
    for index = 0, parts:size() - 1 do
        local part = parts:get(index)
        if part and part.getFullType then
            local clone = instanceItem(part:getFullType())
            if clone then
                UnwrittenChroniclesDev.Inventory.copyProperties(part, clone, UnwrittenChroniclesDev.Inventory.genericProperties)
                UnwrittenChroniclesDev.Inventory.copyModData(part, clone)
                pcall(target.attachWeaponPart, target, clone)
            end
        end
    end
end

function UnwrittenChroniclesDev.Inventory.copyClothing(source, target)
    UnwrittenChroniclesDev.Inventory.copyProperties(source, target, UnwrittenChroniclesDev.Inventory.clothingProperties)
    if not source.getVisual or not target.getVisual then return end
    local visual = source:getVisual()
    local cloneVisual = target:getVisual()
    if not visual or not cloneVisual then return end
    if visual.getTextureChoice and cloneVisual.setTextureChoice then
        local texture = visual:getTextureChoice()
        if texture then cloneVisual:setTextureChoice(texture) end
    end
    if visual.getTint and cloneVisual.setTint then
        local tint = visual:getTint()
        if tint then cloneVisual:setTint(tint) end
    end
end

function UnwrittenChroniclesDev.Inventory.syncAddedItem(cont, item)
    if not cont or not item then return false end
    if item.SynchSpawn then item:SynchSpawn() end
    sendAddItemToContainer(cont, item)
    triggerEvent("OnContainerUpdate")
    local inv = getPlayer():getInventory() 
    inv:setDrawDirty(true)
    ISInventoryPage.renderDirty = true;
    return true
end

function UnwrittenChroniclesDev.Inventory.spawnItem(fType, cont, qty)
    if not fType then return end
    local pl = getPlayer()
    if not pl then return false end
    local inv = pl:getInventory()
    cont = cont or inv
    local scr = ScriptManager.instance:getItem(fType)
    if not scr then return false end

    qty = qty or 1
    local sq
    if instanceof(cont, "IsoGridSquare") then
        sq = cont
    end

    if isClient and isClient() then
        if not sendClientCommand then return false end
        local args = { fType = fType, qty = qty }
        if sq then
            args.target = "world"
            args.x, args.y, args.z = sq:getX(), sq:getY(), sq:getZ()
        elseif cont == inv then
            args.target = "inventory"
        else
            local contItem = cont.getContainingItem and cont:getContainingItem() or nil
            if not contItem then return false end
            args.target = "container"
            args.containerID = contItem:getID()
        end
        sendClientCommand(pl, "UnwrittenChroniclesDevItemCloner", "spawn", args)
        return true
    end

    for i = 1, qty do
        local inst = instanceItem(fType)
        if sq then
            sq:AddWorldInventoryItem(inst,0,0,0)
        else            
            local item = cont:AddItem(inst)
            UnwrittenChroniclesDev.Inventory.syncAddedItem(cont, item)
        end
    end

    return true
end
--[[ 
local sq = getPlayer():getSquare() 
UnwrittenChroniclesDev.Inventory.spawnItem('Base.Apple', sq,1) 

UnwrittenChroniclesDev.Inventory.spawnItem('Base.Katana') 


]]

function UnwrittenChroniclesDev.Inventory.clone(item, destination)
    if not item or not destination then return nil end
    if type(item) == "string" then
        local added = destination:AddItem(item)
        UnwrittenChroniclesDev.Inventory.syncAddedItem(destination, added)
        return added
    end
    if not instanceof(item, "InventoryItem") then return nil end
    local clone = destination:AddItem(item:getFullType())
    if not clone then return nil end
    clone:setName(item:getDisplayName())
    UnwrittenChroniclesDev.Inventory.copyProperties(item, clone, UnwrittenChroniclesDev.Inventory.genericProperties)
    UnwrittenChroniclesDev.Inventory.copyModData(item, clone)
    if instanceof(item, "HandWeapon") then UnwrittenChroniclesDev.Inventory.copyWeapon(item, clone) end
    if item.getFoodType then UnwrittenChroniclesDev.Inventory.copyProperties(item, clone, UnwrittenChroniclesDev.Inventory.foodProperties) end
    if item.getClothingItem and item:getClothingItem() then UnwrittenChroniclesDev.Inventory.copyClothing(item, clone) end
    if instanceof(item, "InventoryContainer") or (item.getCategory and item:getCategory() == "Container") then
        local sourceItems = item:getInventory():getItems()
        local targetInventory = clone:getInventory()
        for index = 0, sourceItems:size() - 1 do
            UnwrittenChroniclesDev.Inventory.clone(sourceItems:get(index), targetInventory)
        end
    end
    UnwrittenChroniclesDev.Inventory.syncAddedItem(destination, clone)
    return clone
end

function UnwrittenChroniclesDev.Inventory.cloneMultiple(item, count)
    local pl = getPlayer()
    if not pl then return end
    if isClient and isClient() then
        if sendClientCommand and item and item.getID then
            sendClientCommand(pl, "UnwrittenChroniclesDevItemCloner", "clone", { itemID = item:getID(), count = count })
        end
        return
    end
    for index = 1, count or 1 do
        UnwrittenChroniclesDev.Inventory.clone(item, pl:getInventory())
    end
    pl:resetModelNextFrame()
    triggerEvent("OnClothingUpdated", pl)
end

function UnwrittenChroniclesDev.Inventory.getItems(items)
    local result = {}
    if instanceof(items, "InventoryItem") then
        result[#result + 1] = items
        return result
    end
    for _, entry in ipairs(items or {}) do
        if instanceof(entry, "InventoryItem") then
            result[#result + 1] = entry
        elseif type(entry) == "table" and entry.items then
            for _, item in ipairs(entry.items) do
                if instanceof(item, "InventoryItem") then result[#result + 1] = item end
            end
        end
    end
    return result
end

function UnwrittenChroniclesDev.Inventory.getTexture(item)
    if item and item.getTexture then
        local texture = item:getTexture()
        if texture then return texture end
    end
    return nil
end

function UnwrittenChroniclesDev.Inventory.isFirearm(item)
    if not item or not item.getScriptItem then return false end
    local scr = item:getScriptItem()
    return scr and scr:isRanged() or false
end

function UnwrittenChroniclesDev.Inventory.reloadGun(item)
    local pl = getPlayer()
    if not pl or not item or not item.getID then return end
    if isClient and isClient() then
        sendClientCommand(pl, "UnwrittenChroniclesDevGunArm", "reload", { itemID = item:getID() })
    end
end

function UnwrittenChroniclesDev.Inventory.armAllGuns(ids)
    local pl = getPlayer()
    if not pl then return end
    if isClient and isClient() then
        sendClientCommand(pl, "UnwrittenChroniclesDevGunArm", "armAll", { itemIDs = ids or {} })
    end
end

function UnwrittenChroniclesDev.Inventory.inventoryContext(plNum, context, items)
    local pl = getSpecificPlayer(plNum)
    if not UnwrittenChroniclesRestore.isAdm(pl) then return end
    local selected = UnwrittenChroniclesDev.Inventory.getItems(items)
    if #selected == 0 then return end
    local guns = {}
    local gunIds = {}
    for _, item in ipairs(selected) do
        if UnwrittenChroniclesDev.Inventory.isFirearm(item) then
            guns[#guns + 1] = item
            gunIds[#gunIds + 1] = item:getID()
        end
    end
    if #guns > 0 then
        if #guns == 1 then
            local opt = context:addOption("Reload to Full", guns[1], UnwrittenChroniclesDev.Inventory.reloadGun)
            opt.iconTexture = UnwrittenChroniclesDev.Inventory.getTexture(guns[1])
        else
            for _, gun in ipairs(guns) do
                local opt = context:addOption("Reload to Full: " .. gun:getDisplayName(), gun, UnwrittenChroniclesDev.Inventory.reloadGun)
                opt.iconTexture = UnwrittenChroniclesDev.Inventory.getTexture(gun)
            end
        end
        local armSelected = context:addOption(#guns > 1 and ("Arm All Selected Guns (" .. #guns .. ")") or "Arm All Guns", nil, function() UnwrittenChroniclesDev.Inventory.armAllGuns(gunIds) end)
        -- armSelected.toolTip = "Reload every selected firearm to full (spawns magazines/ammo, no animation)"
        local armEverything = context:addOption("Arm All Inventory Guns", nil, function() UnwrittenChroniclesDev.Inventory.armAllGuns({}) end)
        -- armEverything.toolTip = "Reload every firearm in your inventory to full (spawns magazines/ammo, no animation)"
    end
    local root = context:addOption("UnwrittenChronicles Item Cloner: ")
    root.iconTexture = getTexture("media/ui/UnwrittenChronicles/cloner.png")
    local submenu = ISContextMenu:getNew(context)
    context:addSubMenu(root, submenu)
    for _, item in ipairs(selected) do
        local name = item:getDisplayName()
        local texture = UnwrittenChroniclesDev.Inventory.getTexture(item)
        local once = submenu:addOption(name, item, UnwrittenChroniclesDev.Inventory.cloneMultiple, 1)
        once.iconTexture = texture
        local five = submenu:addOption(name .. " x5", item, UnwrittenChroniclesDev.Inventory.cloneMultiple, 5)
        five.iconTexture = texture
        local ten = submenu:addOption(name .. " x10", item, UnwrittenChroniclesDev.Inventory.cloneMultiple, 10)
        ten.iconTexture = texture
    end
end

Events.OnFillInventoryObjectContextMenu.Remove(UnwrittenChroniclesDev.Inventory.inventoryContext)
Events.OnFillInventoryObjectContextMenu.Add(UnwrittenChroniclesDev.Inventory.inventoryContext)
