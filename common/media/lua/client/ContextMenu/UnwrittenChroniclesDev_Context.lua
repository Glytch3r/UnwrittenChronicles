require "UnwrittenChroniclesProductionDiagnostics"
UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Context = UnwrittenChroniclesDev.Context or {}
UnwrittenChroniclesZ = UnwrittenChroniclesZ or {}
UnwrittenChroniclesZ.soundDbg = UnwrittenChroniclesZ.soundDbg or false
UnwrittenChroniclesZ.seeDrunk = UnwrittenChroniclesZ.seeDrunk or false

function UnwrittenChroniclesDev.Context.onOrOff(value)
    return value and "On" or "Off"
end

function UnwrittenChroniclesDev.Context.close(context)
    if context and context.hideAndChildren then
        context:hideAndChildren()
    end
end

function UnwrittenChroniclesDev.Context.runOption(callback, context, pl)
    if callback then
        callback(pl)
    end
    UnwrittenChroniclesDev.Context.close(context)
end

function UnwrittenChroniclesDev.Context.addOption(menu, label, callback, icon, pl)
    local option = menu:addOption(label, callback, UnwrittenChroniclesDev.Context.runOption, menu, pl)
    if option and icon then
        option.iconTexture = getTexture(icon)
    end
    return option
end

--[[
function UnwrittenChroniclesDev.Context.findDiscoSquare(worldobjects)
    if not worldobjects or not DiscoballRemover or not DiscoballRemover.hasDisco then
        return nil
    end
    local sq
    for i = 0, worldobjects:size() - 1 do
        local obj = worldobjects:get(i)
        if obj and obj.getSquare then
            sq = obj:getSquare()
            if sq then break end
        end
    end
    if not sq then return nil end
    if DiscoballRemover.hasDisco(sq) then return sq end
    return nil
end
--]]

function UnwrittenChroniclesDev.Context.seeDrunkHandler()
    if not UnwrittenChroniclesZ.seeDrunk then
        return
    end
    local pl = getPlayer() 
    if not pl then return end
    if not UnwrittenChroniclesRestore.isAdm(pl) then return end
    local drunkStr = UnwrittenChroniclesPlStats.getDrunkStr('unwrittenchronicles_drunk', pl)
    pl:setHaloNote(tostring(drunkStr), 111, 133, 232, 450)
end
if UnwrittenChroniclesZ.seeDrunkHandler then
    Events.OnPlayerUpdate.Remove(UnwrittenChroniclesZ.seeDrunkHandler)
end
UnwrittenChroniclesZ.seeDrunkHandler = UnwrittenChroniclesDev.Context.seeDrunkHandler
Events.OnPlayerUpdate.Remove(UnwrittenChroniclesDev.Context.seeDrunkHandler)
Events.OnPlayerUpdate.Add(UnwrittenChroniclesDev.Context.seeDrunkHandler)

function UnwrittenChroniclesDev.Context.dbgSoundHandler(x, y, z, radius, volume, source)
    if not UnwrittenChroniclesZ.soundDbg then
        return
    end
    local pl = getPlayer()
    if not pl then return end
    if not UnwrittenChroniclesRestore.isAdm(pl) then return end
    local message =
        tostring(source) ..
        "\nx: " ..
            tostring(round(x)) ..
                " y: " ..
                    tostring(round(y)) ..
                        " z: " ..
                            tostring(round(z)) ..
                                "\nradius: " ..
                                    tostring(radius) ..
                                        "\nvolume: " ..
                                            tostring(volume) .. "\ndistance: " .. tostring(round(pl:DistTo(x, y)))
    pl:setHaloNote(message, 111, 133, 232, 900)
    if source and source.getSquare then
        UnwrittenChroniclesZ.addTempMarker(source:getSquare())
    end
end

function UnwrittenChroniclesDev.Context.toggleSound()
    UnwrittenChroniclesZ.soundDbg = not UnwrittenChroniclesZ.soundDbg
end

function UnwrittenChroniclesDev.Context.toggleSeeDrunk()
    UnwrittenChroniclesZ.seeDrunk = not UnwrittenChroniclesZ.seeDrunk
end

function UnwrittenChroniclesDev.Context.setRateOfFireTestMode(mode)
    UnwrittenChroniclesZ.rateOfFireTestMode = mode
end

function UnwrittenChroniclesDev.Context.resetMapVisited()
    if UnwrittenChroniclesZ and UnwrittenChroniclesZ.ClearMap then UnwrittenChroniclesZ.ClearMap() end
end

function UnwrittenChroniclesDev.Context.toggleTrailingLight(pl)
    if UnwrittenChroniclesZ.toggleTrailingLightMode then
        UnwrittenChroniclesZ.toggleTrailingLightMode(pl)
    end
end

function UnwrittenChroniclesDev.Context.toggleShowAdminTag(pl)
    if not pl or not UnwrittenChroniclesRestore or not UnwrittenChroniclesRestore.isAdm or not UnwrittenChroniclesRestore.isAdm(pl) then return end
    if UnwrittenChroniclesZ.toggleShowAdminTag then
        UnwrittenChroniclesZ.toggleShowAdminTag(pl)
    end
end

function UnwrittenChroniclesDev.Context.saveRebound(pl)
    if UnwrittenChroniclesDev.TP then
        UnwrittenChroniclesDev.TP.saveRebound(pl, "Admin Rebound")
    end
end

function UnwrittenChroniclesDev.Context.forceRebound(pl)
    if UnwrittenChroniclesDev.TP then
        UnwrittenChroniclesDev.TP.rebound(pl)
    end
end
 
function UnwrittenChroniclesDev.Context.spawnRangeCard(pl)
    if not pl or not UnwrittenChroniclesDev.Inventory or not UnwrittenChroniclesDev.Inventory.syncAddedItem then
        return
    end
    local inventory = pl:getInventory()
    local item = inventory and inventory:AddItem("UnwrittenChroniclesZ.TheRangeCard")
    UnwrittenChroniclesDev.Inventory.syncAddedItem(inventory, item)
end

function UnwrittenChroniclesDev.Context.toggleNightVision(pl)
    if pl then
        pl:setWearingNightVisionGoggles(not pl:isWearingNightVisionGoggles())
    end
end

function UnwrittenChroniclesDev.Context.toggleZombieAttacks(pl)
    if not pl or not pl.setZombiesDontAttack or not pl.isZombiesDontAttack then
        return
    end
    pl:setZombiesDontAttack(not (pl:isZombiesDontAttack() == true))
end

function UnwrittenChroniclesDev.Context.clearPlayerInventory(pl)
    pl = pl or getPlayer()
    if not pl then
        return
    end
    local inventory = pl:getInventory()
    if inventory then
        inventory:removeAllItems()
        pl:clearWornItems()
        pl:resetModelNextFrame()
        ISInventoryPage.dirtyUI()
        getPlayerLoot(pl:getPlayerNum()):refreshBackpacks()
    end
end

function UnwrittenChroniclesDev.Context.killZeds()
    UnwrittenChroniclesZ.killZeds(nil, nil, nil, UnwrittenChroniclesDev.Context.getClearRadius())
end

function UnwrittenChroniclesDev.Context.countDead()
    UnwrittenChroniclesZ.countDead(nil, nil, nil, UnwrittenChroniclesDev.Context.getClearRadius())
end

function UnwrittenChroniclesDev.Context.countZeds()
    UnwrittenChroniclesZ.countZed(nil, nil, nil, UnwrittenChroniclesDev.Context.getClearRadius())
end

function UnwrittenChroniclesDev.Context.deleteCorpses()
    UnwrittenChroniclesZ.delBodies(nil, nil, nil, UnwrittenChroniclesDev.Context.getClearRadius())
end

function UnwrittenChroniclesDev.Context.deleteZeds()
    UnwrittenChroniclesZ.delZeds(nil, nil, nil, UnwrittenChroniclesDev.Context.getClearRadius())
end

function UnwrittenChroniclesDev.Context.clearFire(sq)
    if not sq then return end
    sq:transmitStopFire()
    sq:stopFire()
end

function UnwrittenChroniclesDev.Context.clearContainer(cont)
    if not cont then return end
    local items = cont:getItems()
    for i = items:size() - 1, 0, -1 do
        local item = items:get(i)
        cont:DoRemoveItem(item)
        if isClient() then
            sendRemoveItemFromContainer(cont, item)
        end
    end
end

function UnwrittenChroniclesDev.Context.getCars(cell)
    local cars = {}
    local vehicles = cell and cell:getVehicles() or nil
    if not vehicles then return cars end
    local iterator = vehicles:iterator()
    while iterator:hasNext() do
        cars[#cars + 1] = iterator:next()
    end
    return cars
end

function UnwrittenChroniclesDev.Context.clearBlood(x, y, z, rad)
    if isClient() then
        sendClientCommand("WaveCaster", "ClearBlood", {x = x, y = y, z = z, radius = rad})
        return
    end
    local cell = getCell()
    for sx = x - rad, x + rad do
        for sy = y - rad, y + rad do
            local sq = cell:getGridSquare(sx, sy, z)
            if sq then sq:removeBlood(false, false) end
        end
    end
end

function UnwrittenChroniclesDev.Context.clearUniversal(pl, radius, selected)
    if not pl or not selected then
        return
    end
    local cell, center = pl:getCell(), pl:getCurrentSquare()
    if not cell or not center then
        return
    end
    local wanted = {}
    for _, name in ipairs(selected) do
        wanted[name] = true
    end
    local x, y, z, rad = math.floor(center:getX()), math.floor(center:getY()), math.floor(center:getZ()), math.floor(radius or 15)
    if wanted.animals then
        local animals = cell:getObjectListForLua()
        local foundAnimal = false
        if animals then
            for i = animals:size(), 1, -1 do
                local animal = animals:get(i - 1)
                if instanceof(animal, "IsoAnimal") and math.abs(animal:getX() - x) <= rad and math.abs(animal:getY() - y) <= rad and math.floor(animal:getZ()) == z then
                    foundAnimal = true
                    if not isClient() then animal:remove() end
                end
            end
        end
        if foundAnimal and isClient() and DebugContextMenu and DebugContextMenu.OnRemoveAllAnimalsClient then
            DebugContextMenu.OnRemoveAllAnimalsClient()
        end
    end
    if wanted.zombies then
        UnwrittenChroniclesZ.delZeds(x, y, z, rad)
    end
    if wanted.corpses then UnwrittenChroniclesZ.delBodies(x, y, z, rad) end
    if wanted.floorBlood then UnwrittenChroniclesDev.Context.clearBlood(x, y, z, rad) end
    for dx = -rad, rad do
        for dy = -rad, rad do
            local sq = cell:getGridSquare(x + dx, y + dy, z)
            if sq then
                if wanted.puddle and sq.getPuddlesInGround and sq:getPuddlesInGround() > 0 and sq.setPuddles then
                    sq:setPuddles(0)
                end
                if wanted.fire then
                    UnwrittenChroniclesDev.Context.clearFire(sq)
                end
                local objects = sq:getObjects()
                if objects then
                    for i = objects:size() - 1, 0, -1 do
                        local obj = objects:get(i)
                        local remove = false
                        local isFloor = obj == sq:getFloor()
                        if wanted.floorItems and instanceof(obj, "IsoWorldInventoryObject") then
                            remove = true
                        end
                        if wanted.trees and instanceof(obj, "IsoTree") then
                            remove = true
                        end
                        if wanted.animals and instanceof(obj, "IsoAnimal") then
                            remove = true
                        end
                        if wanted.plants and not instanceof(obj, "IsoTree") then
                            local sprite, props = obj:getSprite(), obj:getProperties()
                            if props and (props:has(IsoFlagType.canBeCut) or props:has(IsoFlagType.canBeRemoved)) then
                                remove = true
                            end
                        end
                        if
                            wanted.worldobjects and not isFloor and
                                not instanceof(obj, "IsoTree") and
                                not instanceof(obj, "IsoZombie") and
                                not instanceof(obj, "IsoDeadBody") and
                                not instanceof(obj, "IsoAnimal") and
                                not instanceof(obj, "IsoWorldInventoryObject") and
                                not instanceof(obj, "IsoFire")
                         then
                            remove = true
                        end
                        if wanted.containerItems and obj.getContainer then
                            UnwrittenChroniclesDev.Context.clearContainer(obj:getContainer())
                        end
                        if remove then
                            -- if DiscoballRemover and (DiscoballRemover.isBall(obj) or DiscoballRemover.isHelper(obj)) then
                            --     DiscoballRemover.removeObject(sq, obj)
                            -- else
                            sq:transmitRemoveItemFromSquare(obj)
                            -- end
                        end
                    end
                end
            end
        end
    end
    if wanted.cars and cell.getVehicles then
        local cars = UnwrittenChroniclesDev.Context.getCars(cell)
        for _, car in ipairs(cars) do
            if car and math.abs(car:getX() - x) <= rad and math.abs(car:getY() - y) <= rad and math.floor(car:getZ()) == z then
                if UnwrittenChroniclesZ.DespawnCar then
                    UnwrittenChroniclesZ.DespawnCar(pl, car)
                elseif car.permanentlyRemove then
                    car:permanentlyRemove()
                end
            end
        end
    end
end

function UnwrittenChroniclesDev.Context.toggleWorldZoneVisuals(pl)
    if not pl or not UnwrittenChroniclesDev.Zones or not UnwrittenChroniclesDev.Zones.Visualization then return end
    local visualization = UnwrittenChroniclesDev.Zones.Visualization
    visualization.setPlayerEnabled(pl, not visualization.isEnabledForPlayer(pl))
end

UnwrittenChroniclesDev.Context.clearFill = { r = 1, g = 1, b = 0, a = 0.06 }
UnwrittenChroniclesDev.Context.clearBorder = { r = 1, g = 1, b = 0, a = 0.85 }

function UnwrittenChroniclesDev.Context.renderClearArea()
    local panel = UnwrittenChroniclesDev.Context.clearPanel
    if not panel or not panel.highlightEnabled then return end
    local overlay = UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Visualization
    if not overlay or not overlay.drawWorldArea then return end
    local pl = panel.player or getPlayer()
    local center = pl and pl:getCurrentSquare()
    if not center then return end
    local rad = math.floor(panel.radius or UnwrittenChroniclesDev.Context.getClearRadius())
    local x, y, z = math.floor(center:getX()), math.floor(center:getY()), math.floor(center:getZ())
    overlay.drawWorldArea(pl:getPlayerNum(), x - rad, y - rad, x + rad + 1, y + rad + 1, z,
        UnwrittenChroniclesDev.Context.clearFill, UnwrittenChroniclesDev.Context.clearBorder)
end
Events.OnPreUIDraw.Remove(UnwrittenChroniclesDev.Context.renderClearArea)
Events.OnPreUIDraw.Add(UnwrittenChroniclesDev.Context.renderClearArea)

function UnwrittenChroniclesDev.Context.clearAndSave()
    UnwrittenChroniclesDev.ClearAndSave.openDelayPrompt()
end

function UnwrittenChroniclesDev.Context.getClearRadius()
    return SandboxVars.UnwrittenChroniclesZ and SandboxVars.UnwrittenChroniclesZ.ClearRadius or 15
end

UnwrittenChroniclesDev.Context.ClearPanel = ISCollapsableWindow:derive("UnwrittenChroniclesDev.Context.ClearPanel")
UnwrittenChroniclesDev.Context.clearPanelState = UnwrittenChroniclesDev.Context.clearPanelState or {radius = nil, selected = {}, highlightEnabled = true}
if UnwrittenChroniclesDev.Context.clearPanelState.highlightEnabled == nil then
    UnwrittenChroniclesDev.Context.clearPanelState.highlightEnabled = true
end

function UnwrittenChroniclesDev.Context.ClearPanel:new(pl)
    local width, height = 660, 595
    local panel =
        ISCollapsableWindow:new(
        (getCore():getScreenWidth() - width) / 2,
        (getCore():getScreenHeight() - height) / 2,
        width,
        height
    )
    setmetatable(panel, self)
    self.__index = self
    panel.player = pl or getPlayer()
    local state = UnwrittenChroniclesDev.Context.clearPanelState
    panel.radius = state.radius or UnwrittenChroniclesDev.Context.getClearRadius()
    panel.highlightEnabled = state.highlightEnabled == true
    panel.moveWithMouse = true
    panel:setTitle("UnwrittenChronicles Clear Panel")
    return panel
end

function UnwrittenChroniclesDev.Context.ClearPanel:createChildren()
    ISCollapsableWindow.createChildren(self)
    local entries = UnwrittenChroniclesDev.Context.clearOptions
    local state = UnwrittenChroniclesDev.Context.clearPanelState
    self.checks = {}
    local title = ISLabel:new(16, 42, 20, "Select what to clear:", 1, 1, 1, 1, UIFont.Medium, true)
    title:initialise()
    title:instantiate()
    self:addChild(title)
    for index, entry in ipairs(entries) do
        local y = 72 + (index - 1) * 30
        local box = ISTickBox:new(16, y, 300, 25, "", self, UnwrittenChroniclesDev.Context.ClearPanel.onToggle)
        box:initialise()
        box:instantiate()
        box:addOption(entry.label)
        box.entry = entry
        box.selected[1] = state.selected[entry.name] == true
        self:addChild(box)
        self.checks[#self.checks + 1] = box
    end
    local radiusY = 72 + #entries * 30 + 8
    local highlight = ISTickBox:new(16, radiusY, 300, 25, "", self, UnwrittenChroniclesDev.Context.ClearPanel.onHighlightToggle)
    highlight:initialise()
    highlight:instantiate()
    highlight:addOption("Highlight Radius")
    highlight.selected[1] = self.highlightEnabled
    self:addChild(highlight)
    self.highlightBox = highlight
    radiusY = radiusY + 30
    self.radiusLabel = ISLabel:new(16, radiusY, 20, "Radius: " .. tostring(self.radius), 1, 1, 1, 1, UIFont.Small, true)
    self.radiusLabel:initialise()
    self.radiusLabel:instantiate()
    self:addChild(self.radiusLabel)
    self.radiusSlider =
        ISSliderPanel:new(16, radiusY + 24, 260, 20, self, UnwrittenChroniclesDev.Context.ClearPanel.onRadiusChanged)
    self.radiusSlider:initialise()
    self.radiusSlider:instantiate()
    self.radiusSlider:setValues(1, 50, 1, 5, true)
    self.radiusSlider:setCurrentValue(self.radius, true)
    self:addChild(self.radiusSlider)
    local selectAll = ISButton:new(16, radiusY + 58, 130, 28, "Select All", self, UnwrittenChroniclesDev.Context.ClearPanel.onSelectAll)
    selectAll:initialise()
    selectAll:instantiate()
    self:addChild(selectAll)
    local deselectAll = ISButton:new(160, radiusY + 58, 130, 28, "Deselect All", self, UnwrittenChroniclesDev.Context.ClearPanel.onDeselectAll)
    deselectAll:initialise()
    deselectAll:instantiate()
    self:addChild(deselectAll)
    local clear = ISButton:new(16, radiusY + 92, 130, 28, "Clear Selected", self, UnwrittenChroniclesDev.Context.ClearPanel.onClear)
    clear:initialise()
    clear:instantiate()
    self:addChild(clear)
    local close = ISButton:new(160, radiusY + 92, 130, 28, "Close", self, UnwrittenChroniclesDev.Context.ClearPanel.onClose)
    close:initialise()
    close:instantiate()
    self:addChild(close)
    local actionTitle = ISLabel:new(336, 42, 20, "Quick actions:", 1, 1, 1, 1, UIFont.Medium, true)
    actionTitle:initialise()
    actionTitle:instantiate()
    self:addChild(actionTitle)
    for index, entry in ipairs(UnwrittenChroniclesDev.Context.clearActions) do
        local btn = ISButton:new(336, 72 + (index - 1) * 30, 300, 26, entry.label, self, UnwrittenChroniclesDev.Context.ClearPanel.onAction)
        btn:initialise()
        btn:instantiate()
        btn.act = entry.act
        self:addChild(btn)
    end
end

function UnwrittenChroniclesDev.Context.ClearPanel:onAction(button)
    if button.act then
        button.act(self.player or getPlayer())
    end
end

function UnwrittenChroniclesDev.Context.ClearPanel:onToggle(index, selected)
    local box = self.checks and self.checks[index]
    if box and box.entry then
        UnwrittenChroniclesDev.Context.clearPanelState.selected[box.entry.name] = selected == true
    end
end

function UnwrittenChroniclesDev.Context.setAllClearOptions(panel, selected)
    for _, box in ipairs(panel.checks or {}) do
        box:setSelected(1, selected)
        UnwrittenChroniclesDev.Context.clearPanelState.selected[box.entry.name] = selected
    end
end

function UnwrittenChroniclesDev.Context.ClearPanel:onSelectAll()
    UnwrittenChroniclesDev.Context.setAllClearOptions(self, true)
end

function UnwrittenChroniclesDev.Context.ClearPanel:onDeselectAll()
    UnwrittenChroniclesDev.Context.setAllClearOptions(self, false)
end

function UnwrittenChroniclesDev.Context.ClearPanel:onRadiusChanged(value)
    self.radius = math.floor(tonumber(value) or self.radius or 15)
    UnwrittenChroniclesDev.Context.clearPanelState.radius = self.radius
    if self.radiusLabel then
        self.radiusLabel:setName("Radius: " .. tostring(self.radius))
    end
end

function UnwrittenChroniclesDev.Context.ClearPanel:onHighlightToggle()
    self.highlightEnabled = self.highlightBox.selected[1] == true
    UnwrittenChroniclesDev.Context.clearPanelState.highlightEnabled = self.highlightEnabled
end

function UnwrittenChroniclesDev.Context.ClearPanel:onClear()
    local selected = {}
    for _, button in ipairs(self.checks or {}) do
        if button.selected[1] == true then
            selected[#selected + 1] = button.entry.name
        end
    end
    if #selected == 0 then
        return
    end
    for _, button in ipairs(self.checks or {}) do
        UnwrittenChroniclesDev.Context.clearPanelState.selected[button.entry.name] = button.selected[1] == true
    end
    UnwrittenChroniclesDev.Context.clearPanelState.radius = self.radius
    UnwrittenChroniclesDev.Context.clearUniversal(self.player or getPlayer(), self.radius, selected)
end

function UnwrittenChroniclesDev.Context.ClearPanel:close()
    self:onClose()
end

function UnwrittenChroniclesDev.Context.ClearPanel:onClose()
    self:removeFromUIManager()
    if UnwrittenChroniclesDev.Context.clearPanel == self then
        UnwrittenChroniclesDev.Context.clearPanel = nil
    end
end

function UnwrittenChroniclesDev.Context.openClearPanel(pl)
    if UnwrittenChroniclesDev.Context.clearPanel then
        UnwrittenChroniclesDev.Context.clearPanel:onClose()
    end
    local panel = UnwrittenChroniclesDev.Context.ClearPanel:new(pl or getPlayer())
    panel:initialise()
    if UnwrittenChroniclesThemes and UnwrittenChroniclesThemes.applyPanel then UnwrittenChroniclesThemes.applyPanel(panel) end
    panel:addToUIManager()
    UnwrittenChroniclesDev.Context.clearPanel = panel
end

UnwrittenChroniclesDev.Context.clearOptions = {
    {label = "Floor Items", name = "floorItems"},
    {label = "Trees", name = "trees"},
    {label = "Plants", name = "plants"},
    {label = "Cars", name = "cars"},
    {label = "Corpses", name = "corpses"},
    {label = "Floor Blood", name = "floorBlood"},
    {label = "Zombies", name = "zombies"},
    {label = "Animals", name = "animals"},
    {label = "Fire", name = "fire"},
    {label = "Worldobjects", name = "worldobjects"},
    {label = "Puddle", name = "puddle"},
    {label = "Container Items", name = "containerItems"}
}

UnwrittenChroniclesDev.Context.clearActions = {
    {label = "Clear Vehicle", act = function(pl) UnwrittenChroniclesZ.DespawnCar(pl) end},
    {label = "Clean Character", act = function(pl) UnwrittenChroniclesZ.washChar(pl) end},
    {label = "Clear Map Record", act = function(pl) UnwrittenChroniclesZ.ClearMap(pl) end},
    {label = "Clear WorldMapVisited", act = function(pl) UnwrittenChroniclesDev.Context.resetMapVisited(pl) end},
    {label = "Clear Weather", act = function(pl) UnwrittenChroniclesZ.clearWeather(pl) end},
    {label = "Clear Fog", act = function(pl) UnwrittenChroniclesZ.clearFog(pl) end},
    {label = "Clear Worn Items", act = function(pl) UnwrittenChroniclesZ.ClearWornItems(pl) end},
    {label = "Clear Player Inventory", act = function(pl) UnwrittenChroniclesDev.Context.clearPlayerInventory(pl) end},
    {label = "Clear Traits", act = function(pl) UnwrittenChroniclesZ.ClearTraits(pl) end},
    {label = "Clear Perks", act = function(pl) UnwrittenChroniclesZ.ClearPerks(pl) end},
    {label = "Clear Learned", act = function(pl) UnwrittenChroniclesZ.ClearLearned(pl) end},
    -- {label = "Remove Disco Ball (cursor)", act = function(pl) DiscoballRemover.start(pl) end},
}

function UnwrittenChroniclesDev.Context.context(plNum, context, worldobjects)
    local pl = getSpecificPlayer(plNum)
    if not pl or not pl:isAlive() or not UnwrittenChroniclesRestore.isAdm(pl) then
        return
    end
    local diagnostics = UnwrittenChroniclesProductionDiagnostics.isEnabled()
    local main = context:addOptionOnTop("UnwrittenChroniclesZ")
    main.iconTexture = getTexture("media/ui/UnwrittenChronicles/ContextIcon.png")
    local menu = ISContextMenu:getNew(context)
    context:addSubMenu(main, menu)

    --[[
    local discoSq = UnwrittenChroniclesDev.Context.findDiscoSquare(worldobjects)
    if discoSq then
        local dx, dy, dz = discoSq:getX(), discoSq:getY(), discoSq:getZ()
        local discoOpt = context:addOptionOnTop(
            "Remove Disco Ball",
            function() DiscoballRemover.clean(dx, dy, dz) end,
            UnwrittenChroniclesDev.Context.runOption,
            context,
            pl
        )
        if discoOpt then discoOpt.iconTexture = getTexture("media/ui/UnwrittenChronicles/ContextIcon.png") end
    end
    --]]

    if UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Visualization then
        local zoneVisuals = menu:addOption(
            (UnwrittenChroniclesDev.Zones.Visualization.isEnabledForPlayer(pl) and "Hide Zone Draw" or "Show Zone Draw"),
            UnwrittenChroniclesDev.Context.toggleWorldZoneVisuals,
            UnwrittenChroniclesDev.Context.runOption,
            menu,
            pl
        )
        zoneVisuals.iconTexture = getTexture("media/ui/UnwrittenChronicles/ZoneContextIcon.png")
    end

    if diagnostics and UnwrittenChroniclesDev.Reincarnate and UnwrittenChroniclesDev.Reincarnate.addTestOptions then
        UnwrittenChroniclesDev.Reincarnate.addTestOptions(menu, pl)
    end

    local panelsRoot = menu:addOptionOnTop("Panels")
    panelsRoot.iconTexture = getTexture("media/ui/UnwrittenChronicles/ContextIcon.png")
    local panelsMenu = ISContextMenu:getNew(context)
    menu:addSubMenu(panelsRoot, panelsMenu)
    if UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.addAdminPanelMenu then
        UnwrittenChroniclesEconomy.addAdminPanelMenu(panelsMenu, context)
    end
    if JimsRulesAdmin and JimsRulesAdmin.OpenPanel then
        UnwrittenChroniclesDev.Context.addOption(
            panelsMenu,
            "Server Rules Editor",
            JimsRulesAdmin.OpenPanel,
            "media/ui/UnwrittenChronicles/ContextIcon.png"
        )
    end
    if RecordsPanel and RecordsPanel.OpenPanel then
        UnwrittenChroniclesDev.Context.addOption(
            panelsMenu,
            "Records Panel",
            RecordsPanel.OpenPanel,
            "media/ui/UnwrittenChronicles/ContextIcon.png"
        )
    end
    if UnwrittenChroniclesDev.SafehouseAdmin and UnwrittenChroniclesDev.SafehouseAdmin.OpenPanel then
        UnwrittenChroniclesDev.Context.addOption(
            panelsMenu,
            "Safehouse Records",
            UnwrittenChroniclesDev.SafehouseAdmin.OpenPanel,
            "media/ui/UnwrittenChronicles/ContextIcon.png",
            pl
        )
    end
    if UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.OpenPanel then
        UnwrittenChroniclesDev.Context.addOption(
            panelsMenu,
            "Zone Editor",
            UnwrittenChroniclesDev.Zones.OpenPanel,
            "media/ui/UnwrittenChronicles/ZoneContextIcon.png"
        )
    end
    if UnwrittenChroniclesDev.PlayerDataSyncer and UnwrittenChroniclesDev.PlayerDataSyncer.OpenPanel then
        UnwrittenChroniclesDev.Context.addOption(
            panelsMenu,
            "UnwrittenChroniclesZ Player Data Syncer",
            UnwrittenChroniclesDev.PlayerDataSyncer.OpenPanel,
            "media/ui/UnwrittenChronicles/ContextIcon.png"
        )
    end
    if UnwrittenChroniclesDev.ZedController and UnwrittenChroniclesDev.ZedController.OpenPanel then
        UnwrittenChroniclesDev.Context.addOption(
            panelsMenu,
            "UnwrittenChronicles Zed Control",
            UnwrittenChroniclesDev.ZedController.OpenPanel,
            "media/ui/UnwrittenChronicles/StopZedContextIcon.png"
        )
    end
    if UnwrittenChroniclesDev.Panels then
        if FactionManager and FactionManager.OpenPanel then
            UnwrittenChroniclesDev.Context.addOption(
                panelsMenu,
                "Faction Manager",
                FactionManager.OpenPanel,
                "media/ui/UnwrittenChronicles/ContextIcon.png"
            )
        end
        UnwrittenChroniclesDev.Context.addOption(
            panelsMenu,
            "WaveCaster",
            WaveCasterPanel.OpenPanel,
            "media/ui/UnwrittenChronicles/ContextIcon.png"
        )
        UnwrittenChroniclesDev.Context.addOption(
            panelsMenu,
            "Media Spawner",
            UnwrittenChroniclesDev.Panels.MediaSpawner.OpenPanel,
            "media/ui/UnwrittenChronicles/ContextIcon.png"
        )
        --[[ 
            if UnwrittenChroniclesDev.Tiles and UnwrittenChroniclesDev.Tiles.openBrushTool then UnwrittenChroniclesDev.Context.addOption(panelsMenu, "Brush Tool", UnwrittenChroniclesDev.Tiles.openBrushTool, "media/ui/UnwrittenChronicles/ContextIcon.png") end
            UnwrittenChroniclesDev.Context.addOption(panelsMenu, "Promo Manager", function() 
                UnwrittenChroniclesPromo.AdminPanel.OpenPanel()
            end, "media/ui/UnwrittenChronicles/ContextIcon.png")
]]
--[[ 
        UnwrittenChroniclesDev.Context.addOption(
            panelsMenu,
            "Mini Scoreboard",
            function()
                if ISMiniScoreboardUI.instance then
                    ISMiniScoreboardUI.instance:close()
                end
                local ui = ISMiniScoreboardUI:new(50, 50, 300, 300, getPlayer())
                ui:initialise()
                ui:addToUIManager()
            end,
            "media/ui/UnwrittenChronicles/ContextIcon.png"
        )
 ]]
    --[[     UnwrittenChroniclesDev.Context.addOption(
            panelsMenu,
            "Users List",
            UnwrittenChroniclesDev.Panels.openUsersList,
            "media/ui/UnwrittenChronicles/ContextIcon.png"
        ) ]]
        UnwrittenChroniclesDev.Context.addOption(
            panelsMenu,
            "Global ModData",
            UnwrittenChroniclesDev.Panels.GlobalModData.OpenPanel,
            "media/ui/UnwrittenChronicles/ContextIcon.png"
        )
        if UnwrittenChroniclesPOI and UnwrittenChroniclesPOI.OpenPanel then
            UnwrittenChroniclesDev.Context.addOption(
                panelsMenu,
                "POI Manager",
                UnwrittenChroniclesPOI.OpenPanel,
                "media/ui/UnwrittenChronicles/ContextIcon.png"
            )
        end
        if diagnostics then
            UnwrittenChroniclesDev.Context.addOption(
                panelsMenu,
                "Mod Active Check",
                UnwrittenChroniclesDev.Panels.ModActiveCheck.OpenPanel,
                "media/ui/UnwrittenChronicles/ContextIcon.png"
            )
        end
        UnwrittenChroniclesDev.Context.addOption(
            panelsMenu,
            "UnwrittenChronicles Playtime Checker",
            UnwrittenChroniclesDev.Panels.PlaytimeCheck.OpenPanel,
            "media/ui/UnwrittenChronicles/ContextIcon.png"
        )

        if diagnostics then
            UnwrittenChroniclesDev.Context.addOption(
                panelsMenu,
                "Lua Reset Tool",
                LuaResetTool.OpenPanel,
                "media/ui/UnwrittenChronicles/ContextIcon.png"
            )
        end

        UnwrittenChroniclesDev.Context.addOption(
            panelsMenu,
            "Close All UnwrittenChronicles Panels",
            function()  UnwrittenChroniclesPanels.CloseAdminPanels() end,
            "media/ui/UnwrittenChronicles/ContextIcon.png"
        )

        if diagnostics and getCore():getDebug() then
            UnwrittenChroniclesDev.Context.addOption(
                panelsMenu,
                "AnimMonitor",
                UnwrittenChroniclesDev.Panels.ISAnimDebugMonitor,
                "media/ui/UnwrittenChronicles/ContextIcon.png"
            )
        end
    end
    if UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.TestRemote and UnwrittenChroniclesDev.Zones.TestRemote.OpenPanel then
        UnwrittenChroniclesDev.Context.addOption(
            panelsMenu,
            "Zone Test Control",
            UnwrittenChroniclesDev.Zones.TestRemote.OpenPanel,
            "media/ui/UnwrittenChronicles/ZoneContextIcon.png"
        )
    end
    UnwrittenChroniclesDev.Context.addOption(
        menu,
        "See Drunk: " .. UnwrittenChroniclesDev.Context.onOrOff(UnwrittenChroniclesZ.seeDrunk),
        UnwrittenChroniclesDev.Context.toggleSeeDrunk,
        "media/ui/UnwrittenChronicles/context_seeDrunk.png"
    )

    UnwrittenChroniclesDev.Context.addOption(
        menu,
        "Audio Direction: " .. UnwrittenChroniclesDev.Context.onOrOff(UnwrittenChroniclesZ.soundDbg),
        UnwrittenChroniclesDev.Context.toggleSound,
        "media/ui/UnwrittenChronicles/LightContextIcon.png"
    )
    if UnwrittenChroniclesZ.isTrailingLightMode and UnwrittenChroniclesZ.toggleTrailingLightMode then
        UnwrittenChroniclesDev.Context.addOption(
            menu,
            "Trailing Light: " .. UnwrittenChroniclesDev.Context.onOrOff(UnwrittenChroniclesZ.isTrailingLightMode(pl)),
            UnwrittenChroniclesDev.Context.toggleTrailingLight,
            "media/ui/UnwrittenChronicles/LightContextIcon.png",
            pl
        )
    end
    local adminTagOption =
        UnwrittenChroniclesDev.Context.addOption(
        menu,
        "Modded Admin Tag: " .. UnwrittenChroniclesDev.Context.onOrOff(UnwrittenChroniclesZ.isShowAdminTag(pl)),
        UnwrittenChroniclesDev.Context.toggleShowAdminTag,
        "media/ui/UnwrittenChronicles/AdmTagContextIcon.png",
        pl
    )
    if adminTagOption then
        adminTagOption.checkMark = UnwrittenChroniclesZ.isShowAdminTag(pl)
    end

    if UnwrittenChroniclesDev.TP then
        UnwrittenChroniclesDev.Context.addOption(
            menu,
            "Save Rebound Point",
            UnwrittenChroniclesDev.Context.saveRebound,
            "media/ui/UnwrittenChronicles/ContextIcon.png",
            pl
        )
        if UnwrittenChroniclesDev.TP.getRebound(pl) then
            UnwrittenChroniclesDev.Context.addOption(
                menu,
                "Force Rebound",
                UnwrittenChroniclesDev.Context.forceRebound,
                "media/ui/UnwrittenChronicles/ContextIcon.png",
                pl
            )
        end
    end

    UnwrittenChroniclesDev.Context.addOption(
        menu,
        "GunAmmos",
        function()
            UnwrittenChroniclesDev.Context.reloadGuns()
        end,
        "media/ui/LootableMaps/map_bullets.png",
        pl
    )

    UnwrittenChroniclesDev.Context.addOption(
        menu,
        "Goldgun",
        function()
            sendClientCommand("UnwrittenChroniclesDevSkin", "spawnGoldgun", {})
        end,
        "media/ui/LootableMaps/map_bullets.png",
        pl
    )

    if diagnostics then
        local rateOfFireRoot = menu:addOption("Rate of Fire Test")
        rateOfFireRoot.iconTexture = getTexture("media/ui/LootableMaps/map_bullets.png")
        local rateOfFireMenu = ISContextMenu:getNew(context)
        menu:addSubMenu(rateOfFireRoot, rateOfFireMenu)
        UnwrittenChroniclesDev.Context.addOption(
            rateOfFireMenu,
            "RPS (rounds per sec)",
            UnwrittenChroniclesDev.Context.setRateOfFireTestMode,
            "media/ui/LootableMaps/map_bullets.png",
            "RPS"
        )
        UnwrittenChroniclesDev.Context.addOption(
            rateOfFireMenu,
            "RPM (rounds per min)",
            UnwrittenChroniclesDev.Context.setRateOfFireTestMode,
            "media/ui/LootableMaps/map_bullets.png",
            "RPM"
        )
        UnwrittenChroniclesDev.Context.addOption(
            rateOfFireMenu,
            "Disable",
            UnwrittenChroniclesDev.Context.setRateOfFireTestMode,
            "media/ui/LootableMaps/map_bullets.png",
            "Disable"
        )
    end

    if diagnostics and UnwrittenChroniclesDev.Visual then
        local visualRoot = menu:addOption("Visual Tests")
        visualRoot.iconTexture = getTexture("media/ui/UnwrittenChronicles/ContextIcon.png")
        local visualMenu = ISContextMenu:getNew(context)
        menu:addSubMenu(visualRoot, visualMenu)
        UnwrittenChroniclesDev.Context.addOption(
            visualMenu,
            "Hide Worn Visuals",
            UnwrittenChroniclesDev.Visual.hide,
            "media/ui/UnwrittenChronicles/ContextIcon.png",
            pl
        )
        UnwrittenChroniclesDev.Context.addOption(
            visualMenu,
            "Restore Worn Visuals",
            UnwrittenChroniclesDev.Visual.replace,
            "media/ui/UnwrittenChronicles/ContextIcon.png",
            pl
        )
        UnwrittenChroniclesDev.Context.addOption(
            visualMenu,
            "Test Firearm Model: Handgun03",
            UnwrittenChroniclesDev.Visual.testWeaponSprite,
            "media/ui/LootableMaps/map_bullets.png",
            pl
        )
        UnwrittenChroniclesDev.Context.addOption(
            visualMenu,
            "Restore Firearm Model",
            UnwrittenChroniclesDev.Visual.resetWeaponSprite,
            "media/ui/LootableMaps/map_bullets.png",
            pl
        )
    end

    UnwrittenChroniclesDev.Context.addOption(
        menu,
        "Spawn TheRange Membership Card",
        UnwrittenChroniclesDev.Context.spawnRangeCard,
        "media/textures/TheRange.png",
        pl
    )
    local nvgOption =
        UnwrittenChroniclesDev.Context.addOption(
        menu,
        "NVG",
        UnwrittenChroniclesDev.Context.toggleNightVision,
        "media/ui/UnwrittenChronicles/NVGContextIcon.png",
        pl
    )
    if nvgOption then
        nvgOption.checkMark = pl:isWearingNightVisionGoggles()
    end
    if UnwrittenChroniclesZ.lvlUp then
        UnwrittenChroniclesDev.Context.addOption(menu, "Level Up", UnwrittenChroniclesZ.lvlUp, "media/ui/UnwrittenChronicles/LvlContextIcon.png")
    end
    if UnwrittenChroniclesZ.die then
        UnwrittenChroniclesDev.Context.addOption(menu, "Suicide", UnwrittenChroniclesZ.die, "media/ui/UnwrittenChronicles/RIPContextIcon.png")
    end

    local zombieRoot = menu:addOption("Zombies")
    zombieRoot.iconTexture = getTexture("media/ui/UnwrittenChronicles/StopZedContextIcon.png")
    local zombieMenu = ISContextMenu:getNew(context)
    menu:addSubMenu(zombieRoot, zombieMenu)
    local zombieAttackOption =
        UnwrittenChroniclesDev.Context.addOption(
        zombieMenu,
        "Prevent Zombie Attacks",
        UnwrittenChroniclesDev.Context.toggleZombieAttacks,
        "media/ui/UnwrittenChronicles/StopZedContextIcon.png",
        pl
    )
    if zombieAttackOption then
        zombieAttackOption.checkMark = pl:isZombiesDontAttack() == true
    end
    UnwrittenChroniclesDev.Context.addOption(
        zombieMenu,
        "Kill Zeds",
        UnwrittenChroniclesDev.Context.killZeds,
        "media/ui/LootableMaps/map_cross.png"
    )
    UnwrittenChroniclesDev.Context.addOption(
        zombieMenu,
        "Count Dead",
        UnwrittenChroniclesDev.Context.countDead,
        "media/ui/LootableMaps/map_question.png"
    )
    UnwrittenChroniclesDev.Context.addOption(
        zombieMenu,
        "Count Zeds",
        UnwrittenChroniclesDev.Context.countZeds,
        "media/ui/LootableMaps/map_skull.png"
    )

--[[     local clearRoot = menu:addOptionOnTop("Clear")
    clearRoot.iconTexture = getTexture("media/ui/UnwrittenChronicles/ClearContextIcon.png")
    local clearMenu = ISContextMenu:getNew(context)
    menu:addSubMenu(clearRoot, clearMenu) ]]

    local clearRoot = context:insertOptionAfter("UnwrittenChronicles", "UnwrittenChronicles Clear")
    clearRoot.iconTexture = getTexture("media/ui/UnwrittenChronicles/ClearContextIcon.png")

    local clearMenu = ISContextMenu:getNew(context)
    menu:addSubMenu(clearRoot, clearMenu)


    UnwrittenChroniclesDev.Context.addOption(
        clearMenu,
        "OpenClearPanel",
        UnwrittenChroniclesDev.Context.openClearPanel,
        "media/ui/UnwrittenChronicles/ClearContextIcon.png",
        pl
    )
    UnwrittenChroniclesDev.Context.addOption(
        clearMenu,
        "Clear Vehicle",
        UnwrittenChroniclesZ.DespawnCar,
        "media/ui/UnwrittenChronicles/CarsContextIcon.png",
        pl
    )
    UnwrittenChroniclesDev.Context.addOption(
        clearMenu,
        "Clean Character",
        UnwrittenChroniclesZ.washChar,
        "media/ui/UnwrittenChronicles/WashContextIcon.png"
    )
    UnwrittenChroniclesDev.Context.addOption(
        clearMenu,
        "Clear Map Record",
        UnwrittenChroniclesZ.ClearMap,
        "media/ui/UnwrittenChronicles/MapContextIcon.png"
    )
    UnwrittenChroniclesDev.Context.addOption(
        clearMenu,
        "Clear WorldMapVisited",
        UnwrittenChroniclesDev.Context.resetMapVisited,
        "media/ui/UnwrittenChronicles/MapContextIcon.png"
    )
    UnwrittenChroniclesDev.Context.addOption(
        clearMenu,
        "Clear Weather",
        UnwrittenChroniclesZ.clearWeather,
        "media/ui/UnwrittenChronicles/WeatherContextIcon.png"
    )
    UnwrittenChroniclesDev.Context.addOption(
        clearMenu,
        "Clear Fog",
        UnwrittenChroniclesZ.clearFog,
        "media/ui/UnwrittenChronicles/WeatherContextIcon.png"
    )
    UnwrittenChroniclesDev.Context.addOption(
        clearMenu,
        "Clear Worn Items",
        UnwrittenChroniclesZ.ClearWornItems,
        "media/ui/UnwrittenChronicles/WornItemsContextIcon.png"
    )
    UnwrittenChroniclesDev.Context.addOption(
        clearMenu,
        "Clear Player Inventory",
        UnwrittenChroniclesDev.Context.clearPlayerInventory,
        "media/ui/UnwrittenChronicles/ClearContextIcon.png",
        pl
    )
    UnwrittenChroniclesDev.Context.addOption(
        clearMenu,
        "Clear Traits",
        UnwrittenChroniclesZ.ClearTraits,
        "media/ui/UnwrittenChronicles/TraitsContextIcon.png"
    )
    UnwrittenChroniclesDev.Context.addOption(
        clearMenu,
        "Clear Perks",
        UnwrittenChroniclesZ.ClearPerks,
        "media/ui/UnwrittenChronicles/MemoryContextIcon.png"
    )
    UnwrittenChroniclesDev.Context.addOption(
        clearMenu,
        "Clear Learned",
        UnwrittenChroniclesZ.ClearLearned,
        "media/ui/UnwrittenChronicles/LearnContextIcon.png"
    )
    UnwrittenChroniclesDev.Context.addOption(
        clearMenu,
        "Clear and Save",
        UnwrittenChroniclesDev.Context.clearAndSave,
        "media/ui/UnwrittenChronicles/ClearContextIcon.png"
    )
    if UnwrittenChroniclesRestore.ContextMenuManager then
        UnwrittenChroniclesRestore.ContextMenuManager.registerParent("world", "UnwrittenChroniclesZ", context, main, menu)
        UnwrittenChroniclesRestore.ContextMenuManager.registerParent("world", "UnwrittenChronicles Clear", context, clearRoot, clearMenu)
    end
end


UnwrittenChroniclesZ.dbgSoundHandler = UnwrittenChroniclesDev.Context.dbgSoundHandler
Events.OnWorldSound.Remove(UnwrittenChroniclesDev.Context.dbgSoundHandler)
Events.OnWorldSound.Add(UnwrittenChroniclesDev.Context.dbgSoundHandler)

UnwrittenChroniclesZ.context = UnwrittenChroniclesDev.Context.context
Events.OnFillWorldObjectContextMenu.Remove(UnwrittenChroniclesDev.Context.context)
Events.OnFillWorldObjectContextMenu.Add(UnwrittenChroniclesDev.Context.context)


function UnwrittenChroniclesDev.Context.reloadGuns()
    local pl = getPlayer()
    if not pl or not (isClient and isClient()) then
        return
    end
    sendClientCommand("UnwrittenChroniclesDevSkin", "reloadGuns", {})
end
