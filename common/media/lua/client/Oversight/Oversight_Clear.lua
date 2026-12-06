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
require "Dev/Zones/UnwrittenChroniclesDev_ZoneNoFire"

function UnwrittenChroniclesZ.promptSlider(text, min, max, current, callback, target, player, param1, param2)
    local slider = nil
    local valueLabel = nil
    local lastValue = current

    local function onClick(self, button, p1, p2)
        if button.internal == "OK" and slider then
            local val = slider:getCurrentValue()
            if callback then
                callback(target, val, p1, p2)
            end
        end
    end

    local modal = ISModalDialog:new(0, 0, 320, 190, "", false, target, onClick, player, param1, param2)
    modal:initialise()
    modal:addToUIManager()

    function modal:prerender()
        ISModalDialog.prerender(self)

        if slider then
            local v = slider:getCurrentValue()
            if v ~= lastValue then
                lastValue = v
                if valueLabel then
                    valueLabel:setName(text .. ": " .. tostring(v))
                end
            end
        end
    end

    valueLabel = ISLabel:new(20, 40, 20, text .. ": " .. tostring(current), 1, 1, 1, 1, UIFont.Small, true)
    valueLabel:initialise()
    modal:addChild(valueLabel)

    slider = ISSliderPanel:new(20, 80, modal.width - 40, 20, target,
        function() end,
        min, max, current
    )
    
    slider:initialise()
    slider:instantiate()
    modal:addChild(slider)

    return modal
end
--[[ 
UnwrittenChroniclesZ.promptSlider("Enter value:", function(target, value)
    print(value)
end) ]]


function UnwrittenChroniclesZ.closeModal()
    if UnwrittenChroniclesZ.ClearModalInstance then
        UnwrittenChroniclesZ.ClearModalInstance:destroy()
        UnwrittenChroniclesZ.ClearModalInstance = nil
    end
end

function UnwrittenChroniclesZ.popup(title, text, yesFn, yesTitle)
    if UnwrittenChroniclesZ.ClearModalInstance then UnwrittenChroniclesZ.closeModal() end

    local pl = getPlayer()
    if not pl then return end
    local plNum = pl:getPlayerNum()
    
    UnwrittenChroniclesZ.ClearModalInstance = ISModalDialog:new(
        0,
        0,
        300,
        150,
        text or "",
        true,
        nil,
        function(_, button)
            if button == UnwrittenChroniclesZ.ClearModalInstance.yes then
                if yesFn then
                    local pl = getSpecificPlayer(plNum)
                    if pl then yesFn(pl) end
                end
            end
            UnwrittenChroniclesZ.closeModal()
        end,
        plNum
    )

    UnwrittenChroniclesZ.ClearModalInstance.yes = yesTitle and tostring(yesTitle) or getText("UI_Yes")
    UnwrittenChroniclesZ.ClearModalInstance.no  = getText("UI_Cancel")
    UnwrittenChroniclesZ.ClearModalInstance.title = title or ""

    UnwrittenChroniclesZ.ClearModalInstance.onRightMouseUp = function()
        UnwrittenChroniclesZ.closeModal()
    end

    UnwrittenChroniclesZ.ClearModalInstance:initialise()
    UnwrittenChroniclesZ.ClearModalInstance:addToUIManager()
end


-----------------------            ---------------------------
--[[ function luautils.okModal(_text, _centered, _width, _height, _posX, _posY)
    local posX = _posX or 0;
    local posY = _posY or 0;
    local width = _width or 230;
    local height = _height or 120;
    local centered = _centered;
    local txt = _text;
    local core = getCore();

    if centered then
        posX = core:getScreenWidth() * 0.5 - width * 0.5;
        posY = core:getScreenHeight() * 0.5 - height * 0.5;
    end
    
    local modal = ISModalDialog:new(posX, posY, width, height, txt, false, nil, nil);
    modal:initialise();
    modal:addToUIManager();
end ]]
function UnwrittenChroniclesZ.ClearFloorItems(pl)
    pl = pl or getPlayer() 
    if not pl then return end

    local count = 0
    local plNum = pl:getPlayerNum()
    local inv = ISInventoryPage.GetFloorContainer(plNum)
    if inv then
        for i = inv:getItems():size(), 1, -1 do
            local item = inv:getItems():get(i-1)
            if item then
                ISRemoveItemTool.removeItem(item, plNum)
                count = count + 1
            end
        end
    end
    local s = count ~= 1 and 's' or ''
    pl:addLineChatElement("Removed "..tostring(count)..' Item'..s)
    ISInventoryPage.dirtyUI()
    getPlayerLoot(plNum):refreshBackpacks()
end

function UnwrittenChroniclesZ.ClearFloorItems2(pl, rad)
    pl = pl or getPlayer() 
    if not pl then return end

    local itemBuffer = {}
    rad = rad or SandboxVars.UnwrittenChroniclesZ.ClearRadius or 15       

    local cell = pl:getCell()
    local sq = pl:getCurrentSquare()
    if not cell or not sq then return end
    local x, y, z = sq:getX(), sq:getY(), sq:getZ()

    for xDelta = -rad, rad do
        for yDelta = -rad, rad do
            local targetSq = cell:getGridSquare(x + xDelta, y + yDelta, z)
            if targetSq then
                for i = targetSq:getObjects():size()-1, 0, -1 do
                    local obj = targetSq:getObjects():get(i)
                    if instanceof(obj, "IsoWorldInventoryObject") then
                        table.insert(itemBuffer, { it = obj, square = targetSq })
                    end
                end
            end
        end
    end

    for _, itemData in ipairs(itemBuffer) do
        local targetSq = itemData.square
        local item = itemData.it
        targetSq:transmitRemoveItemFromSquare(item)
        item:removeFromWorld()
        item:removeFromSquare()
        item:setSquare(nil)
    end

    getPlayerLoot(pl:getPlayerNum()):refreshBackpacks()
    ISInventoryPage.renderDirty = true
end

function UnwrittenChroniclesZ.StopFire(pl, checkZone)
    pl = pl or getPlayer() 
    if not pl then return end
    local NoFire = UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.NoFire
    if not NoFire then return end
    if checkZone then
        return NoFire.sweepAround(pl)
    end

    local rad = SandboxVars.UnwrittenChroniclesZ.ClearRadius or 15
    local cell = pl:getCell()
    local sq = pl:getCurrentSquare()
    if not cell or not sq then return end
    local x, y, z = sq:getX(), sq:getY(), sq:getZ()

    for xDelta = -rad, rad do
        for yDelta = -rad, rad do
            local targetSq = cell:getGridSquare(x + xDelta, y + yDelta, z)
            if targetSq then
                NoFire.stopSquare(targetSq)
            end
        end
    end
    --pl:addLineChatElement("Stopped Fire")
end
--car*
function UnwrittenChroniclesZ.DespawnCars(pl, rad)
    pl = pl or getPlayer() 
    if not pl then return end
    rad = rad or SandboxVars.UnwrittenChroniclesZ.ClearRadius or 15       

    local cell = pl:getCell()
    local sq = pl:getCurrentSquare()
    if not cell or not sq then return end
    local x, y, z = sq:getX(), sq:getY(), sq:getZ()
    local count = 0

    for xDelta = -rad, rad do
        for yDelta = -rad, rad do
            local targetSq = cell:getOrCreateGridSquare(x + xDelta, y + yDelta, z)
            if targetSq then
                local car = targetSq:getVehicleContainer()
                if car then
                    count = count + 1
                    UnwrittenChroniclesZ.DespawnCar(pl, car)
                end
            end
        end
    end

    local s = count ~= 1 and 's' or ''
    pl:addLineChatElement("Removed "..tostring(count)..' Vehicle'..s)
end

function UnwrittenChroniclesZ.DespawnCar(pl, car)
    pl = pl or getPlayer()
    if not pl then return end

    car = car or UnwrittenChroniclesZ.getCar()
    if not car then
        pl:addLineChatElement("No vehicle found")
        return
    end

    removeVehicle(pl, car)
    car:permanentlyRemove()
    if isClient() then
        sendClientCommand(pl, "vehicle", "remove", { vehicle = car:getId() })
    end
    if VehicleManager and VehicleManager.instance then
        VehicleManager.instance:unregisterVehicle(car)
    end
    --pl:addLineChatElement("Removed Vehicle")
end

function UnwrittenChroniclesZ.DespawnPlants(pl, rad)
    pl = pl or getPlayer() 
    if not pl then return end
    rad = rad or SandboxVars.UnwrittenChroniclesZ.ClearRadius or 15       

    local cell = pl:getCell()
    local sq = pl:getCurrentSquare()
    if not cell or not sq then return end
    local x, y, z = sq:getX(), sq:getY(), sq:getZ()
    local count = 0

    for xx = -rad, rad do
        for yy = -rad, rad do
            local targetSq = cell:getGridSquare(x + xx, y + yy, z)
            if targetSq then
                for i = targetSq:getObjects():size()-1, 0, -1 do
                    local obj = targetSq:getObjects():get(i)
                    if obj then
                        local spr = obj:getSprite()
                        local props = obj:getProperties() or (spr and spr:getProperties())
                        if props and (props:has(IsoFlagType.canBeCut) or props:has(IsoFlagType.canBeRemoved)) then
                            targetSq:transmitRemoveItemFromSquare(obj)
                            count = count + 1
                        else
                            local attached = obj:getAttachedAnimSprite()
                            if attached then
                                for n = attached:size()-1, 0, -1 do
                                    local sprite = attached:get(n)
                                    if sprite and sprite:getParentSprite() and sprite:getParentSprite():getName() and
                                       luautils.stringStarts(sprite:getParentSprite():getName(), "f_wallvines_") then
                                        obj:RemoveAttachedAnim(n)
                                        obj:transmitUpdatedSprite()
                                        count = count + 1
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    pl:addLineChatElement("Removed "..tostring(count)..' grass, bushes, and vines')
end

function UnwrittenChroniclesZ.ClearTrees(pl, rad)
    pl = pl or getPlayer() 
    if not pl then return end

    rad = rad or SandboxVars.UnwrittenChroniclesZ.ClearRadius or 15       
    local count = 0
    local cell = pl:getCell()
    if not cell then return end
    local x, y, z = pl:getX(), pl:getY(), pl:getZ()
    for xDelta = -rad, rad do
        for yDelta = -rad, rad do
            local sq = cell:getOrCreateGridSquare(x + xDelta, y + yDelta, z)
            if sq then
                for i = sq:getObjects():size()-1, 0, -1 do
                    local obj = sq:getObjects():get(i)
                    if instanceof(obj, "IsoTree") then
                        count = count + 1
                        if isClient() then
                            sledgeDestroy(obj)
                            obj:getSquare():transmitRemoveItemFromSquare(obj)
                        else
                            sq:RemoveTileObject(obj)
                            sq:getSpecialObjects():remove(obj)
                            sq:getObjects():remove(obj)
                            obj:getSquare():transmitRemoveItemFromSquare(obj)
                        end
                    end
                end
            end
        end
    end
    local s = count ~= 1 and 's' or ''
    pl:addLineChatElement("Removed "..tostring(count)..' Tree'..s)
end
-----------------------            ---------------------------
-----------------------            ---------------------------
function UnwrittenChroniclesZ.cleanChar()
    local pl = getPlayer()
    if not pl then return end
    pl:getHumanVisual():removeBlood()
    pl:resetModelNextFrame()
    triggerEvent("OnClothingUpdated", pl)
    pl:resetModel()
    local blood = 0
    local inventory = pl:getInventory()
    if inventory and inventory:getItems():size() > 0 then
        local item = inventory:getItems():get(0)
        if item and item:getBloodClothingType() then
            local coveredParts = BloodClothingType.getCoveredParts(item:getBloodClothingType())
            if coveredParts then
                for j = 0, coveredParts:size()-1 do
                    item:setBlood(coveredParts:get(j), blood)
                end
            end
            item:setBloodLevel(blood)
        end
    end

    local soapList = {}
    local soapCount = 3
    for i = 1, soapCount do
        local inventory = pl:getInventory()
        local soapItem = inventory and inventory:AddItem("Base.Soap2")
        if inventory and UnwrittenChroniclesDev.Inventory and UnwrittenChroniclesDev.Inventory.syncAddedItem then
            UnwrittenChroniclesDev.Inventory.syncAddedItem(inventory, soapItem)
        end
        table.insert(soapList, soapItem)
    end
    local sink = IsoThumpable.new(getCell(), pl:getSquare(), nil, "fixtures_sinks_01_0", false, {})
    sink:emptyFluid()
    sink:addFluid(FluidType.Water, 100)
    local action = ISWashYourself:new(pl, sink, soapList)
    action:perform()

    pl:resetModel()
    sendClothing(pl)
end


function UnwrittenChroniclesZ.washChar()
    local pl = getPlayer() 
    if not pl or not pl:isAlive() then return end

    local vis = pl:getHumanVisual()
    local iVis = pl:getItemVisuals()
    local bVis = vis:getBodyVisuals()

    vis:removeBlood()
    vis:randomDirt() 
    for i = 0, BloodBodyPartType.MAX:index() - 1 do
        local part = BloodBodyPartType.FromIndex(i)
        vis:setBlood(part, 0)
        vis:setDirt(part, 0)
    end

    for i = 0, iVis:size() - 1 do
        local item = iVis:get(i)
        if item then
            for j = 0, BloodBodyPartType.MAX:index() - 1 do
                local part = BloodBodyPartType.FromIndex(j)
                item:setBlood(part, 0)
                item:setDirt(part, 0)
                if item:getHole(part) ~= 0 then item:removeHole(j) end
            end
        end
    end

    for j = bVis:size() - 1, 0, -1 do
        local item = bVis:get(j)
        if item then
            local fType = item:getItemType()
            if luautils.stringStarts(fType, "Base.ZedDmg_") or 
               luautils.stringStarts(fType, "Base.Wound_") or 
               luautils.stringStarts(fType, "Base.Bandage_") then
                vis:removeBodyVisualFromItemType(fType)
            end
        end
    end

    pl:resetModelNextFrame()
    pl:resetModel()
end

--[[ 
function UnwrittenChroniclesZ.clearWeather()
    if isClient() then
        getClimateManager():transmitStopWeather();
    else
        getClimateManager():stopWeatherAndThunder();
        local wp = getClimateManager():getWeatherPeriod();
        if wp then
            wp:stop();
        end
    end


    local clim = getClimateManager()
    local w = clim:getWeatherPeriod();
    if w:isRunning() then
        clim:stopWeatherAndThunder();
    end
    clim:setEnabledSimulation(false);

    local var = clim:getClimateFloat(5)
    var:setEnableOverride(true)
    var:setOverride(0, 1)
    var:setEnableOverride(false)


    local fogFloat = clim:getClimateFloat(ClimateManager.FLOAT_FOG_INTENSITY);
    if fogFloat then
        fogFloat:setEnableAdmin(true);
        fogFloat:setAdminValue(0);
        --fogFloat:setEnableAdmin(false);
    end

    local cloudFloat = clim:getClimateFloat(ClimateManager.FLOAT_CLOUD_INTENSITY);
    if cloudFloat then
        cloudFloat:setEnableAdmin(true);
        cloudFloat:setAdminValue(0);
       -- cloudFloat:setEnableAdmin(false);
    end

    local fx = getCell():getWeatherFX();
    if fx then
        fx:setFogIntensity(0);
        fx:setCloudIntensity(0);
        fx:setPrecipitationIntensity(0);
        fx:setWindIntensity(0);
    end

end
 ]]

function UnwrittenChroniclesZ.clearWeather()
    if isClient() then
        getClimateManager():transmitStopWeather()
    else
        getClimateManager():stopWeatherAndThunder()
    end
    local pl = getPlayer() 
    if pl then pl:addLineChatElement("Stopped Weather") end
end

function UnwrittenChroniclesZ.clearFog()
    local clim = getClimateManager();
    --[[     
    local w = clim:getWeatherPeriod();
    if w:isRunning() then
        clim:stopWeatherAndThunder();
    end ]]


    local var = clim:getClimateFloat(5);
    var:setEnableOverride(true);
    var:setOverride(0, 1);
end

function UnwrittenChroniclesZ.ClearMap()
    local pl = getPlayer()
    if not pl then return end
    WorldMapVisited.getInstance():forget()
    if isClient() and sendClientCommand then
        sendClientCommand(pl, "map", "forget", {})
    end
    pl:addLineChatElement("Map Records Deleted")
end

function UnwrittenChroniclesZ.ClearModData()
    local pl = getPlayer() 
    if pl then
        local modData = pl:getModData()
        for k in pairs(modData) do
            modData[k] = nil
        end
    end
end
function UnwrittenChroniclesZ.ClearLearned()
    local pl = getPlayer() 
    if not pl then return end
    pl:getKnownRecipes():clear()
    sendPlayerExtraInfo(pl)
    pl:addLineChatElement("All Learned Recipes Removed")
end

function UnwrittenChroniclesZ.ClearTraits()
    local pl = getPlayer() 
    if not pl then return end
    for i = TraitFactory.getTraits():size()-1, 0, -1 do
        local trait = TraitFactory.getTraits():get(i)
        local tType = trait:getType()
        if tType and pl:hasTrait(tType) then
            UnwrittenChroniclesDev.setTrait(tostring(tType), false, pl)
        end
    end
    pl:addLineChatElement("All Traits Removed")
    sendPlayerExtraInfo(pl)
end

function UnwrittenChroniclesZ.ClearPerks()
    local pl = getPlayer() 
    if not pl then return end
    for i = 0, Perks.getMaxIndex() - 1 do
        local perkType = Perks.fromIndex(i)
        if perkType and perkType ~= Perks.None then
            pl:setPerkLevelDebug(perkType, 0)
            pl:getXp():setXPToLevel(perkType, 0)
        end
    end
    pl:addLineChatElement("All Experience set to 0")
    SyncXp(pl)
    sendPlayerExtraInfo(pl)
end

function UnwrittenChroniclesZ.ClearWornItems()
    local pl = getPlayer() 
    if not pl then return end
    local plNum = pl:getPlayerNum() 
    pl:clearWornItems()
    pl:resetModelNextFrame()
    ISInventoryPage.dirtyUI()
    getPlayerLoot(plNum):refreshBackpacks()
end


function UnwrittenChroniclesZ.lvlUp()
    local pl = getPlayer()
    if not pl then return end
    for i = 0, Perks.getMaxIndex() - 1 do
        local perkType = Perks.fromIndex(i)
        if perkType and perkType ~= Perks.None then
            pl:setPerkLevelDebug(perkType, 10)
            pl:getXp():setXPToLevel(perkType, 10)
        end
    end
    local traits = CharacterTraitDefinition.getTraits()
    for i = 0, traits:size() - 1 do
        local trait = traits:get(i)
        local tType = trait and trait:getType() or nil
        if tType and trait:getCost() >= 1 then
            if not pl:hasTrait(tType) then
                UnwrittenChroniclesDev.setTrait(tostring(tType), true, pl)
            end
        elseif tType and pl:hasTrait(tType) then
            UnwrittenChroniclesDev.setTrait(tostring(tType), false, pl)
        end
    end
    SyncXp(pl)
    pl:addLineChatElement("Level Up!")    
    getSoundManager():playUISound("GainExperienceLevel")
end
-----------------------            ---------------------------
--[[ 
function UnwrittenChroniclesZ.clearPrompt(title, text, yesFn, yesTitle, min, max, current)
    if UnwrittenChroniclesZ.ClearModalInstance then UnwrittenChroniclesZ.closeModal() end

    local pl = getPlayer()
    if not pl then return end
    local plNum = pl:getPlayerNum()

    local slider = nil
    local valueLabel = nil
    local value = current or min or 0

    local function updateLabel(v)
        value = v
        if valueLabel then
            valueLabel:setName(text .. ": " .. tostring(v))
        end
    end

    local function onApply()
        if yesFn then
            local p = getSpecificPlayer(plNum)
            if p then
                yesFn(p, value)
            end
        end
    end

    local modal = ISPanelJoypad:new(0, 0, 340, 160)
    modal:initialise()
    modal:addToUIManager()

    function modal:prerender()
        self:drawRect(0, 0, self.width, self.height, 0.85, 0, 0, 0)
        self:drawRectBorder(0, 0, self.width, self.height, 1, 0.4, 0.4, 0.4)
        self:drawText(title or "", 10, 10, 1, 1, 1, 1, UIFont.Small)
    end

    valueLabel = ISLabel:new(10, 40, 20, text .. ": " .. tostring(value), 1, 1, 1, 1, UIFont.Small, true)
    valueLabel:initialise()
    modal:addChild(valueLabel)

    slider = ISSliderPanel:new(10, 70, 320, 20, nil,
        function(_, v)
            updateLabel(v)
        end,
        min or 0,
        max or 100,
        current or 0
    )

    slider:initialise()
    slider:instantiate()
    slider.changeOnDrag = true
    modal:addChild(slider)

    local okBtn = ISButton:new(120, 110, 100, 25, yesTitle or "OK", modal, function()
        onApply()
        UnwrittenChroniclesZ.closeModal()
        modal:removeFromUIManager()
    end)

    okBtn:initialise()
    okBtn:instantiate()
    modal:addChild(okBtn)

    UnwrittenChroniclesZ.ClearModalInstance = modal
    return modal
end ]]
