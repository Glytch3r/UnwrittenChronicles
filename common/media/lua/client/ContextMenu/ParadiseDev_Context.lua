require "ParadiseProductionDiagnostics"
ParadiseDev = ParadiseDev or {}
ParadiseDev.Context = ParadiseDev.Context or {}
ParadiseZ = ParadiseZ or {}
ParadiseZ.soundDbg = ParadiseZ.soundDbg or false
ParadiseZ.seeDrunk = ParadiseZ.seeDrunk or false

function ParadiseDev.Context.onOrOff(value)
    return value and "On" or "Off"
end

function ParadiseDev.Context.close(context)
    if context and context.hideAndChildren then
        context:hideAndChildren()
    end
end

function ParadiseDev.Context.runOption(callback, context, pl)
    if callback then
        callback(pl)
    end
    ParadiseDev.Context.close(context)
end

function ParadiseDev.Context.addOption(menu, label, callback, icon, pl)
    local option = menu:addOption(label, callback, ParadiseDev.Context.runOption, menu, pl)
    if option and icon then
        option.iconTexture = getTexture(icon)
    end
    return option
end

--[[
function ParadiseDev.Context.findDiscoSquare(worldobjects)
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

function ParadiseDev.Context.seeDrunkHandler()
    if not ParadiseZ.seeDrunk then
        return
    end
    local pl = getPlayer() 
    if not pl then return end
    if not ParadiseRestore.isAdm(pl) then return end
    local drunkStr = ParadisePlStats.getDrunkStr('paradise_drunk', pl)
    pl:setHaloNote(tostring(drunkStr), 111, 133, 232, 450)
end
if ParadiseZ.seeDrunkHandler then
    Events.OnPlayerUpdate.Remove(ParadiseZ.seeDrunkHandler)
end
ParadiseZ.seeDrunkHandler = ParadiseDev.Context.seeDrunkHandler
Events.OnPlayerUpdate.Remove(ParadiseDev.Context.seeDrunkHandler)
Events.OnPlayerUpdate.Add(ParadiseDev.Context.seeDrunkHandler)

function ParadiseDev.Context.dbgSoundHandler(x, y, z, radius, volume, source)
    if not ParadiseZ.soundDbg then
        return
    end
    local pl = getPlayer()
    if not pl then return end
    if not ParadiseRestore.isAdm(pl) then return end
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
        ParadiseZ.addTempMarker(source:getSquare())
    end
end

function ParadiseDev.Context.toggleSound()
    ParadiseZ.soundDbg = not ParadiseZ.soundDbg
end

function ParadiseDev.Context.toggleSeeDrunk()
    ParadiseZ.seeDrunk = not ParadiseZ.seeDrunk
end

function ParadiseDev.Context.setRateOfFireTestMode(mode)
    ParadiseZ.rateOfFireTestMode = mode
end

function ParadiseDev.Context.resetMapVisited()
    if ParadiseZ and ParadiseZ.ClearMap then ParadiseZ.ClearMap() end
end

function ParadiseDev.Context.toggleTrailingLight(pl)
    if ParadiseZ.toggleTrailingLightMode then
        ParadiseZ.toggleTrailingLightMode(pl)
    end
end

function ParadiseDev.Context.toggleShowAdminTag(pl)
    if not pl or not ParadiseRestore or not ParadiseRestore.isAdm or not ParadiseRestore.isAdm(pl) then return end
    if ParadiseZ.toggleShowAdminTag then
        ParadiseZ.toggleShowAdminTag(pl)
    end
end

function ParadiseDev.Context.saveRebound(pl)
    if ParadiseDev.TP then
        ParadiseDev.TP.saveRebound(pl, "Admin Rebound")
    end
end

function ParadiseDev.Context.forceRebound(pl)
    if ParadiseDev.TP then
        ParadiseDev.TP.rebound(pl)
    end
end
 
function ParadiseDev.Context.spawnRangeCard(pl)
    if not pl or not ParadiseDev.Inventory or not ParadiseDev.Inventory.syncAddedItem then
        return
    end
    local inventory = pl:getInventory()
    local item = inventory and inventory:AddItem("ParadiseZ.TheRangeCard")
    ParadiseDev.Inventory.syncAddedItem(inventory, item)
end

function ParadiseDev.Context.toggleNightVision(pl)
    if pl then
        pl:setWearingNightVisionGoggles(not pl:isWearingNightVisionGoggles())
    end
end

function ParadiseDev.Context.toggleZombieAttacks(pl)
    if not pl or not pl.setZombiesDontAttack or not pl.isZombiesDontAttack then
        return
    end
    pl:setZombiesDontAttack(not (pl:isZombiesDontAttack() == true))
end

function ParadiseDev.Context.clearPlayerInventory(pl)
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

function ParadiseDev.Context.killZeds()
    ParadiseZ.killZeds(nil, nil, nil, ParadiseDev.Context.getClearRadius())
end

function ParadiseDev.Context.countDead()
    ParadiseZ.countDead(nil, nil, nil, ParadiseDev.Context.getClearRadius())
end

function ParadiseDev.Context.countZeds()
    ParadiseZ.countZed(nil, nil, nil, ParadiseDev.Context.getClearRadius())
end

function ParadiseDev.Context.deleteCorpses()
    ParadiseZ.delBodies(nil, nil, nil, ParadiseDev.Context.getClearRadius())
end

function ParadiseDev.Context.deleteZeds()
    ParadiseZ.delZeds(nil, nil, nil, ParadiseDev.Context.getClearRadius())
end

function ParadiseDev.Context.clearFire(sq)
    if not sq then return end
    sq:transmitStopFire()
    sq:stopFire()
end

function ParadiseDev.Context.clearContainer(cont)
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

function ParadiseDev.Context.getCars(cell)
    local cars = {}
    local vehicles = cell and cell:getVehicles() or nil
    if not vehicles then return cars end
    local iterator = vehicles:iterator()
    while iterator:hasNext() do
        cars[#cars + 1] = iterator:next()
    end
    return cars
end

function ParadiseDev.Context.clearBlood(x, y, z, rad)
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

function ParadiseDev.Context.clearUniversal(pl, radius, selected)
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
        ParadiseZ.delZeds(x, y, z, rad)
    end
    if wanted.corpses then ParadiseZ.delBodies(x, y, z, rad) end
    if wanted.floorBlood then ParadiseDev.Context.clearBlood(x, y, z, rad) end
    for dx = -rad, rad do
        for dy = -rad, rad do
            local sq = cell:getGridSquare(x + dx, y + dy, z)
            if sq then
                if wanted.puddle and sq.getPuddlesInGround and sq:getPuddlesInGround() > 0 and sq.setPuddles then
                    sq:setPuddles(0)
                end
                if wanted.fire then
                    ParadiseDev.Context.clearFire(sq)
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
                            ParadiseDev.Context.clearContainer(obj:getContainer())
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
        local cars = ParadiseDev.Context.getCars(cell)
        for _, car in ipairs(cars) do
            if car and math.abs(car:getX() - x) <= rad and math.abs(car:getY() - y) <= rad and math.floor(car:getZ()) == z then
                if ParadiseZ.DespawnCar then
                    ParadiseZ.DespawnCar(pl, car)
                elseif car.permanentlyRemove then
                    car:permanentlyRemove()
                end
            end
        end
    end
end

function ParadiseDev.Context.toggleWorldZoneVisuals(pl)
    if not pl or not ParadiseDev.Zones or not ParadiseDev.Zones.Visualization then return end
    local visualization = ParadiseDev.Zones.Visualization
    visualization.setPlayerEnabled(pl, not visualization.isEnabledForPlayer(pl))
end

ParadiseDev.Context.clearFill = { r = 1, g = 1, b = 0, a = 0.06 }
ParadiseDev.Context.clearBorder = { r = 1, g = 1, b = 0, a = 0.85 }

function ParadiseDev.Context.renderClearArea()
    local panel = ParadiseDev.Context.clearPanel
    if not panel or not panel.highlightEnabled then return end
    local overlay = ParadiseDev.Zones and ParadiseDev.Zones.Visualization
    if not overlay or not overlay.drawWorldArea then return end
    local pl = panel.player or getPlayer()
    local center = pl and pl:getCurrentSquare()
    if not center then return end
    local rad = math.floor(panel.radius or ParadiseDev.Context.getClearRadius())
    local x, y, z = math.floor(center:getX()), math.floor(center:getY()), math.floor(center:getZ())
    overlay.drawWorldArea(pl:getPlayerNum(), x - rad, y - rad, x + rad + 1, y + rad + 1, z,
        ParadiseDev.Context.clearFill, ParadiseDev.Context.clearBorder)
end
Events.OnPreUIDraw.Remove(ParadiseDev.Context.renderClearArea)
Events.OnPreUIDraw.Add(ParadiseDev.Context.renderClearArea)

function ParadiseDev.Context.clearAndSave()
    ParadiseDev.ClearAndSave.openDelayPrompt()
end

function ParadiseDev.Context.getClearRadius()
    return SandboxVars.ParadiseZ and SandboxVars.ParadiseZ.ClearRadius or 15
end

ParadiseDev.Context.ClearPanel = ISCollapsableWindow:derive("ParadiseDev.Context.ClearPanel")
ParadiseDev.Context.clearPanelState = ParadiseDev.Context.clearPanelState or {radius = nil, selected = {}, highlightEnabled = true}
if ParadiseDev.Context.clearPanelState.highlightEnabled == nil then
    ParadiseDev.Context.clearPanelState.highlightEnabled = true
end

function ParadiseDev.Context.ClearPanel:new(pl)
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
    local state = ParadiseDev.Context.clearPanelState
    panel.radius = state.radius or ParadiseDev.Context.getClearRadius()
    panel.highlightEnabled = state.highlightEnabled == true
    panel.moveWithMouse = true
    panel:setTitle("Paradise Clear Panel")
    return panel
end

function ParadiseDev.Context.ClearPanel:createChildren()
    ISCollapsableWindow.createChildren(self)
    local entries = ParadiseDev.Context.clearOptions
    local state = ParadiseDev.Context.clearPanelState
    self.checks = {}
    local title = ISLabel:new(16, 42, 20, "Select what to clear:", 1, 1, 1, 1, UIFont.Medium, true)
    title:initialise()
    title:instantiate()
    self:addChild(title)
    for index, entry in ipairs(entries) do
        local y = 72 + (index - 1) * 30
        local box = ISTickBox:new(16, y, 300, 25, "", self, ParadiseDev.Context.ClearPanel.onToggle)
        box:initialise()
        box:instantiate()
        box:addOption(entry.label)
        box.entry = entry
        box.selected[1] = state.selected[entry.name] == true
        self:addChild(box)
        self.checks[#self.checks + 1] = box
    end
    local radiusY = 72 + #entries * 30 + 8
    local highlight = ISTickBox:new(16, radiusY, 300, 25, "", self, ParadiseDev.Context.ClearPanel.onHighlightToggle)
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
        ISSliderPanel:new(16, radiusY + 24, 260, 20, self, ParadiseDev.Context.ClearPanel.onRadiusChanged)
    self.radiusSlider:initialise()
    self.radiusSlider:instantiate()
    self.radiusSlider:setValues(1, 50, 1, 5, true)
    self.radiusSlider:setCurrentValue(self.radius, true)
    self:addChild(self.radiusSlider)
    local selectAll = ISButton:new(16, radiusY + 58, 130, 28, "Select All", self, ParadiseDev.Context.ClearPanel.onSelectAll)
    selectAll:initialise()
    selectAll:instantiate()
    self:addChild(selectAll)
    local deselectAll = ISButton:new(160, radiusY + 58, 130, 28, "Deselect All", self, ParadiseDev.Context.ClearPanel.onDeselectAll)
    deselectAll:initialise()
    deselectAll:instantiate()
    self:addChild(deselectAll)
    local clear = ISButton:new(16, radiusY + 92, 130, 28, "Clear Selected", self, ParadiseDev.Context.ClearPanel.onClear)
    clear:initialise()
    clear:instantiate()
    self:addChild(clear)
    local close = ISButton:new(160, radiusY + 92, 130, 28, "Close", self, ParadiseDev.Context.ClearPanel.onClose)
    close:initialise()
    close:instantiate()
    self:addChild(close)
    local actionTitle = ISLabel:new(336, 42, 20, "Quick actions:", 1, 1, 1, 1, UIFont.Medium, true)
    actionTitle:initialise()
    actionTitle:instantiate()
    self:addChild(actionTitle)
    for index, entry in ipairs(ParadiseDev.Context.clearActions) do
        local btn = ISButton:new(336, 72 + (index - 1) * 30, 300, 26, entry.label, self, ParadiseDev.Context.ClearPanel.onAction)
        btn:initialise()
        btn:instantiate()
        btn.act = entry.act
        self:addChild(btn)
    end
end

function ParadiseDev.Context.ClearPanel:onAction(button)
    if button.act then
        button.act(self.player or getPlayer())
    end
end

function ParadiseDev.Context.ClearPanel:onToggle(index, selected)
    local box = self.checks and self.checks[index]
    if box and box.entry then
        ParadiseDev.Context.clearPanelState.selected[box.entry.name] = selected == true
    end
end

function ParadiseDev.Context.setAllClearOptions(panel, selected)
    for _, box in ipairs(panel.checks or {}) do
        box:setSelected(1, selected)
        ParadiseDev.Context.clearPanelState.selected[box.entry.name] = selected
    end
end

function ParadiseDev.Context.ClearPanel:onSelectAll()
    ParadiseDev.Context.setAllClearOptions(self, true)
end

function ParadiseDev.Context.ClearPanel:onDeselectAll()
    ParadiseDev.Context.setAllClearOptions(self, false)
end

function ParadiseDev.Context.ClearPanel:onRadiusChanged(value)
    self.radius = math.floor(tonumber(value) or self.radius or 15)
    ParadiseDev.Context.clearPanelState.radius = self.radius
    if self.radiusLabel then
        self.radiusLabel:setName("Radius: " .. tostring(self.radius))
    end
end

function ParadiseDev.Context.ClearPanel:onHighlightToggle()
    self.highlightEnabled = self.highlightBox.selected[1] == true
    ParadiseDev.Context.clearPanelState.highlightEnabled = self.highlightEnabled
end

function ParadiseDev.Context.ClearPanel:onClear()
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
        ParadiseDev.Context.clearPanelState.selected[button.entry.name] = button.selected[1] == true
    end
    ParadiseDev.Context.clearPanelState.radius = self.radius
    ParadiseDev.Context.clearUniversal(self.player or getPlayer(), self.radius, selected)
end

function ParadiseDev.Context.ClearPanel:close()
    self:onClose()
end

function ParadiseDev.Context.ClearPanel:onClose()
    self:removeFromUIManager()
    if ParadiseDev.Context.clearPanel == self then
        ParadiseDev.Context.clearPanel = nil
    end
end

function ParadiseDev.Context.openClearPanel(pl)
    if ParadiseDev.Context.clearPanel then
        ParadiseDev.Context.clearPanel:onClose()
    end
    local panel = ParadiseDev.Context.ClearPanel:new(pl or getPlayer())
    panel:initialise()
    if ParadiseThemes and ParadiseThemes.applyPanel then ParadiseThemes.applyPanel(panel) end
    panel:addToUIManager()
    ParadiseDev.Context.clearPanel = panel
end

ParadiseDev.Context.clearOptions = {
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

ParadiseDev.Context.clearActions = {
    {label = "Clear Vehicle", act = function(pl) ParadiseZ.DespawnCar(pl) end},
    {label = "Clean Character", act = function(pl) ParadiseZ.washChar(pl) end},
    {label = "Clear Map Record", act = function(pl) ParadiseZ.ClearMap(pl) end},
    {label = "Clear WorldMapVisited", act = function(pl) ParadiseDev.Context.resetMapVisited(pl) end},
    {label = "Clear Weather", act = function(pl) ParadiseZ.clearWeather(pl) end},
    {label = "Clear Fog", act = function(pl) ParadiseZ.clearFog(pl) end},
    {label = "Clear Worn Items", act = function(pl) ParadiseZ.ClearWornItems(pl) end},
    {label = "Clear Player Inventory", act = function(pl) ParadiseDev.Context.clearPlayerInventory(pl) end},
    {label = "Clear Traits", act = function(pl) ParadiseZ.ClearTraits(pl) end},
    {label = "Clear Perks", act = function(pl) ParadiseZ.ClearPerks(pl) end},
    {label = "Clear Learned", act = function(pl) ParadiseZ.ClearLearned(pl) end},
    -- {label = "Remove Disco Ball (cursor)", act = function(pl) DiscoballRemover.start(pl) end},
}

function ParadiseDev.Context.context(plNum, context, worldobjects)
    local pl = getSpecificPlayer(plNum)
    if not pl or not pl:isAlive() or not ParadiseRestore.isAdm(pl) then
        return
    end
    local diagnostics = ParadiseProductionDiagnostics.isEnabled()
    local main = context:addOptionOnTop("ParadiseZ")
    main.iconTexture = getTexture("media/ui/Paradise/ContextIcon.png")
    local menu = ISContextMenu:getNew(context)
    context:addSubMenu(main, menu)

    --[[
    local discoSq = ParadiseDev.Context.findDiscoSquare(worldobjects)
    if discoSq then
        local dx, dy, dz = discoSq:getX(), discoSq:getY(), discoSq:getZ()
        local discoOpt = context:addOptionOnTop(
            "Remove Disco Ball",
            function() DiscoballRemover.clean(dx, dy, dz) end,
            ParadiseDev.Context.runOption,
            context,
            pl
        )
        if discoOpt then discoOpt.iconTexture = getTexture("media/ui/Paradise/ContextIcon.png") end
    end
    --]]

    if ParadiseDev.Zones and ParadiseDev.Zones.Visualization then
        local zoneVisuals = menu:addOption(
            (ParadiseDev.Zones.Visualization.isEnabledForPlayer(pl) and "Hide Zone Draw" or "Show Zone Draw"),
            ParadiseDev.Context.toggleWorldZoneVisuals,
            ParadiseDev.Context.runOption,
            menu,
            pl
        )
        zoneVisuals.iconTexture = getTexture("media/ui/Paradise/ZoneContextIcon.png")
    end

    if diagnostics and ParadiseDev.Reincarnate and ParadiseDev.Reincarnate.addTestOptions then
        ParadiseDev.Reincarnate.addTestOptions(menu, pl)
    end

    local panelsRoot = menu:addOptionOnTop("Panels")
    panelsRoot.iconTexture = getTexture("media/ui/Paradise/ContextIcon.png")
    local panelsMenu = ISContextMenu:getNew(context)
    menu:addSubMenu(panelsRoot, panelsMenu)
    if ParadiseEconomy and ParadiseEconomy.addAdminPanelMenu then
        ParadiseEconomy.addAdminPanelMenu(panelsMenu, context)
    end
    if JimsRulesAdmin and JimsRulesAdmin.OpenPanel then
        ParadiseDev.Context.addOption(
            panelsMenu,
            "Server Rules Editor",
            JimsRulesAdmin.OpenPanel,
            "media/ui/Paradise/ContextIcon.png"
        )
    end
    if RecordsPanel and RecordsPanel.OpenPanel then
        ParadiseDev.Context.addOption(
            panelsMenu,
            "Records Panel",
            RecordsPanel.OpenPanel,
            "media/ui/Paradise/ContextIcon.png"
        )
    end
    if ParadiseDev.SafehouseAdmin and ParadiseDev.SafehouseAdmin.OpenPanel then
        ParadiseDev.Context.addOption(
            panelsMenu,
            "Safehouse Records",
            ParadiseDev.SafehouseAdmin.OpenPanel,
            "media/ui/Paradise/ContextIcon.png",
            pl
        )
    end
    if ParadiseDev.Zones and ParadiseDev.Zones.OpenPanel then
        ParadiseDev.Context.addOption(
            panelsMenu,
            "Zone Editor",
            ParadiseDev.Zones.OpenPanel,
            "media/ui/Paradise/ZoneContextIcon.png"
        )
    end
    if ParadiseDev.PlayerDataSyncer and ParadiseDev.PlayerDataSyncer.OpenPanel then
        ParadiseDev.Context.addOption(
            panelsMenu,
            "ParadiseZ Player Data Syncer",
            ParadiseDev.PlayerDataSyncer.OpenPanel,
            "media/ui/Paradise/ContextIcon.png"
        )
    end
    if ParadiseDev.ZedController and ParadiseDev.ZedController.OpenPanel then
        ParadiseDev.Context.addOption(
            panelsMenu,
            "Paradise Zed Control",
            ParadiseDev.ZedController.OpenPanel,
            "media/ui/Paradise/StopZedContextIcon.png"
        )
    end
    if ParadiseDev.Panels then
        if FactionManager and FactionManager.OpenPanel then
            ParadiseDev.Context.addOption(
                panelsMenu,
                "Faction Manager",
                FactionManager.OpenPanel,
                "media/ui/Paradise/ContextIcon.png"
            )
        end
        ParadiseDev.Context.addOption(
            panelsMenu,
            "WaveCaster",
            WaveCasterPanel.OpenPanel,
            "media/ui/Paradise/ContextIcon.png"
        )
        ParadiseDev.Context.addOption(
            panelsMenu,
            "Media Spawner",
            ParadiseDev.Panels.MediaSpawner.OpenPanel,
            "media/ui/Paradise/ContextIcon.png"
        )
        --[[ 
            if ParadiseDev.Tiles and ParadiseDev.Tiles.openBrushTool then ParadiseDev.Context.addOption(panelsMenu, "Brush Tool", ParadiseDev.Tiles.openBrushTool, "media/ui/Paradise/ContextIcon.png") end
            ParadiseDev.Context.addOption(panelsMenu, "Promo Manager", function() 
                ParadisePromo.AdminPanel.OpenPanel()
            end, "media/ui/Paradise/ContextIcon.png")
]]
--[[ 
        ParadiseDev.Context.addOption(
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
            "media/ui/Paradise/ContextIcon.png"
        )
 ]]
    --[[     ParadiseDev.Context.addOption(
            panelsMenu,
            "Users List",
            ParadiseDev.Panels.openUsersList,
            "media/ui/Paradise/ContextIcon.png"
        ) ]]
        ParadiseDev.Context.addOption(
            panelsMenu,
            "Global ModData",
            ParadiseDev.Panels.GlobalModData.OpenPanel,
            "media/ui/Paradise/ContextIcon.png"
        )
        if ParadisePOI and ParadisePOI.OpenPanel then
            ParadiseDev.Context.addOption(
                panelsMenu,
                "POI Manager",
                ParadisePOI.OpenPanel,
                "media/ui/Paradise/ContextIcon.png"
            )
        end
        if diagnostics then
            ParadiseDev.Context.addOption(
                panelsMenu,
                "Mod Active Check",
                ParadiseDev.Panels.ModActiveCheck.OpenPanel,
                "media/ui/Paradise/ContextIcon.png"
            )
        end
        ParadiseDev.Context.addOption(
            panelsMenu,
            "Paradise Playtime Checker",
            ParadiseDev.Panels.PlaytimeCheck.OpenPanel,
            "media/ui/Paradise/ContextIcon.png"
        )

        if diagnostics then
            ParadiseDev.Context.addOption(
                panelsMenu,
                "Lua Reset Tool",
                LuaResetTool.OpenPanel,
                "media/ui/Paradise/ContextIcon.png"
            )
        end

        ParadiseDev.Context.addOption(
            panelsMenu,
            "Close All Paradise Panels",
            function()  ParadisePanels.CloseAdminPanels() end,
            "media/ui/Paradise/ContextIcon.png"
        )

        if diagnostics and getCore():getDebug() then
            ParadiseDev.Context.addOption(
                panelsMenu,
                "AnimMonitor",
                ParadiseDev.Panels.ISAnimDebugMonitor,
                "media/ui/Paradise/ContextIcon.png"
            )
        end
    end
    if ParadiseDev.Zones and ParadiseDev.Zones.TestRemote and ParadiseDev.Zones.TestRemote.OpenPanel then
        ParadiseDev.Context.addOption(
            panelsMenu,
            "Zone Test Control",
            ParadiseDev.Zones.TestRemote.OpenPanel,
            "media/ui/Paradise/ZoneContextIcon.png"
        )
    end
    ParadiseDev.Context.addOption(
        menu,
        "See Drunk: " .. ParadiseDev.Context.onOrOff(ParadiseZ.seeDrunk),
        ParadiseDev.Context.toggleSeeDrunk,
        "media/ui/Paradise/context_seeDrunk.png"
    )

    ParadiseDev.Context.addOption(
        menu,
        "Audio Direction: " .. ParadiseDev.Context.onOrOff(ParadiseZ.soundDbg),
        ParadiseDev.Context.toggleSound,
        "media/ui/Paradise/LightContextIcon.png"
    )
    if ParadiseZ.isTrailingLightMode and ParadiseZ.toggleTrailingLightMode then
        ParadiseDev.Context.addOption(
            menu,
            "Trailing Light: " .. ParadiseDev.Context.onOrOff(ParadiseZ.isTrailingLightMode(pl)),
            ParadiseDev.Context.toggleTrailingLight,
            "media/ui/Paradise/LightContextIcon.png",
            pl
        )
    end
    local adminTagOption =
        ParadiseDev.Context.addOption(
        menu,
        "Modded Admin Tag: " .. ParadiseDev.Context.onOrOff(ParadiseZ.isShowAdminTag(pl)),
        ParadiseDev.Context.toggleShowAdminTag,
        "media/ui/Paradise/AdmTagContextIcon.png",
        pl
    )
    if adminTagOption then
        adminTagOption.checkMark = ParadiseZ.isShowAdminTag(pl)
    end

    if ParadiseDev.TP then
        ParadiseDev.Context.addOption(
            menu,
            "Save Rebound Point",
            ParadiseDev.Context.saveRebound,
            "media/ui/Paradise/ContextIcon.png",
            pl
        )
        if ParadiseDev.TP.getRebound(pl) then
            ParadiseDev.Context.addOption(
                menu,
                "Force Rebound",
                ParadiseDev.Context.forceRebound,
                "media/ui/Paradise/ContextIcon.png",
                pl
            )
        end
    end

    ParadiseDev.Context.addOption(
        menu,
        "GunAmmos",
        function()
            ParadiseDev.Context.reloadGuns()
        end,
        "media/ui/LootableMaps/map_bullets.png",
        pl
    )

    ParadiseDev.Context.addOption(
        menu,
        "Goldgun",
        function()
            sendClientCommand("ParadiseDevSkin", "spawnGoldgun", {})
        end,
        "media/ui/LootableMaps/map_bullets.png",
        pl
    )

    if diagnostics then
        local rateOfFireRoot = menu:addOption("Rate of Fire Test")
        rateOfFireRoot.iconTexture = getTexture("media/ui/LootableMaps/map_bullets.png")
        local rateOfFireMenu = ISContextMenu:getNew(context)
        menu:addSubMenu(rateOfFireRoot, rateOfFireMenu)
        ParadiseDev.Context.addOption(
            rateOfFireMenu,
            "RPS (rounds per sec)",
            ParadiseDev.Context.setRateOfFireTestMode,
            "media/ui/LootableMaps/map_bullets.png",
            "RPS"
        )
        ParadiseDev.Context.addOption(
            rateOfFireMenu,
            "RPM (rounds per min)",
            ParadiseDev.Context.setRateOfFireTestMode,
            "media/ui/LootableMaps/map_bullets.png",
            "RPM"
        )
        ParadiseDev.Context.addOption(
            rateOfFireMenu,
            "Disable",
            ParadiseDev.Context.setRateOfFireTestMode,
            "media/ui/LootableMaps/map_bullets.png",
            "Disable"
        )
    end

    if diagnostics and ParadiseDev.Visual then
        local visualRoot = menu:addOption("Visual Tests")
        visualRoot.iconTexture = getTexture("media/ui/Paradise/ContextIcon.png")
        local visualMenu = ISContextMenu:getNew(context)
        menu:addSubMenu(visualRoot, visualMenu)
        ParadiseDev.Context.addOption(
            visualMenu,
            "Hide Worn Visuals",
            ParadiseDev.Visual.hide,
            "media/ui/Paradise/ContextIcon.png",
            pl
        )
        ParadiseDev.Context.addOption(
            visualMenu,
            "Restore Worn Visuals",
            ParadiseDev.Visual.replace,
            "media/ui/Paradise/ContextIcon.png",
            pl
        )
        ParadiseDev.Context.addOption(
            visualMenu,
            "Test Firearm Model: Handgun03",
            ParadiseDev.Visual.testWeaponSprite,
            "media/ui/LootableMaps/map_bullets.png",
            pl
        )
        ParadiseDev.Context.addOption(
            visualMenu,
            "Restore Firearm Model",
            ParadiseDev.Visual.resetWeaponSprite,
            "media/ui/LootableMaps/map_bullets.png",
            pl
        )
    end

    ParadiseDev.Context.addOption(
        menu,
        "Spawn TheRange Membership Card",
        ParadiseDev.Context.spawnRangeCard,
        "media/textures/TheRange.png",
        pl
    )
    local nvgOption =
        ParadiseDev.Context.addOption(
        menu,
        "NVG",
        ParadiseDev.Context.toggleNightVision,
        "media/ui/Paradise/NVGContextIcon.png",
        pl
    )
    if nvgOption then
        nvgOption.checkMark = pl:isWearingNightVisionGoggles()
    end
    if ParadiseZ.lvlUp then
        ParadiseDev.Context.addOption(menu, "Level Up", ParadiseZ.lvlUp, "media/ui/Paradise/LvlContextIcon.png")
    end
    if ParadiseZ.die then
        ParadiseDev.Context.addOption(menu, "Suicide", ParadiseZ.die, "media/ui/Paradise/RIPContextIcon.png")
    end

    local zombieRoot = menu:addOption("Zombies")
    zombieRoot.iconTexture = getTexture("media/ui/Paradise/StopZedContextIcon.png")
    local zombieMenu = ISContextMenu:getNew(context)
    menu:addSubMenu(zombieRoot, zombieMenu)
    local zombieAttackOption =
        ParadiseDev.Context.addOption(
        zombieMenu,
        "Prevent Zombie Attacks",
        ParadiseDev.Context.toggleZombieAttacks,
        "media/ui/Paradise/StopZedContextIcon.png",
        pl
    )
    if zombieAttackOption then
        zombieAttackOption.checkMark = pl:isZombiesDontAttack() == true
    end
    ParadiseDev.Context.addOption(
        zombieMenu,
        "Kill Zeds",
        ParadiseDev.Context.killZeds,
        "media/ui/LootableMaps/map_cross.png"
    )
    ParadiseDev.Context.addOption(
        zombieMenu,
        "Count Dead",
        ParadiseDev.Context.countDead,
        "media/ui/LootableMaps/map_question.png"
    )
    ParadiseDev.Context.addOption(
        zombieMenu,
        "Count Zeds",
        ParadiseDev.Context.countZeds,
        "media/ui/LootableMaps/map_skull.png"
    )

--[[     local clearRoot = menu:addOptionOnTop("Clear")
    clearRoot.iconTexture = getTexture("media/ui/Paradise/ClearContextIcon.png")
    local clearMenu = ISContextMenu:getNew(context)
    menu:addSubMenu(clearRoot, clearMenu) ]]

    local clearRoot = context:insertOptionAfter("Paradise", "Paradise Clear")
    clearRoot.iconTexture = getTexture("media/ui/Paradise/ClearContextIcon.png")

    local clearMenu = ISContextMenu:getNew(context)
    menu:addSubMenu(clearRoot, clearMenu)


    ParadiseDev.Context.addOption(
        clearMenu,
        "OpenClearPanel",
        ParadiseDev.Context.openClearPanel,
        "media/ui/Paradise/ClearContextIcon.png",
        pl
    )
    ParadiseDev.Context.addOption(
        clearMenu,
        "Clear Vehicle",
        ParadiseZ.DespawnCar,
        "media/ui/Paradise/CarsContextIcon.png",
        pl
    )
    ParadiseDev.Context.addOption(
        clearMenu,
        "Clean Character",
        ParadiseZ.washChar,
        "media/ui/Paradise/WashContextIcon.png"
    )
    ParadiseDev.Context.addOption(
        clearMenu,
        "Clear Map Record",
        ParadiseZ.ClearMap,
        "media/ui/Paradise/MapContextIcon.png"
    )
    ParadiseDev.Context.addOption(
        clearMenu,
        "Clear WorldMapVisited",
        ParadiseDev.Context.resetMapVisited,
        "media/ui/Paradise/MapContextIcon.png"
    )
    ParadiseDev.Context.addOption(
        clearMenu,
        "Clear Weather",
        ParadiseZ.clearWeather,
        "media/ui/Paradise/WeatherContextIcon.png"
    )
    ParadiseDev.Context.addOption(
        clearMenu,
        "Clear Fog",
        ParadiseZ.clearFog,
        "media/ui/Paradise/WeatherContextIcon.png"
    )
    ParadiseDev.Context.addOption(
        clearMenu,
        "Clear Worn Items",
        ParadiseZ.ClearWornItems,
        "media/ui/Paradise/WornItemsContextIcon.png"
    )
    ParadiseDev.Context.addOption(
        clearMenu,
        "Clear Player Inventory",
        ParadiseDev.Context.clearPlayerInventory,
        "media/ui/Paradise/ClearContextIcon.png",
        pl
    )
    ParadiseDev.Context.addOption(
        clearMenu,
        "Clear Traits",
        ParadiseZ.ClearTraits,
        "media/ui/Paradise/TraitsContextIcon.png"
    )
    ParadiseDev.Context.addOption(
        clearMenu,
        "Clear Perks",
        ParadiseZ.ClearPerks,
        "media/ui/Paradise/MemoryContextIcon.png"
    )
    ParadiseDev.Context.addOption(
        clearMenu,
        "Clear Learned",
        ParadiseZ.ClearLearned,
        "media/ui/Paradise/LearnContextIcon.png"
    )
    ParadiseDev.Context.addOption(
        clearMenu,
        "Clear and Save",
        ParadiseDev.Context.clearAndSave,
        "media/ui/Paradise/ClearContextIcon.png"
    )
    if ParadiseRestore.ContextMenuManager then
        ParadiseRestore.ContextMenuManager.registerParent("world", "ParadiseZ", context, main, menu)
        ParadiseRestore.ContextMenuManager.registerParent("world", "Paradise Clear", context, clearRoot, clearMenu)
    end
end


ParadiseZ.dbgSoundHandler = ParadiseDev.Context.dbgSoundHandler
Events.OnWorldSound.Remove(ParadiseDev.Context.dbgSoundHandler)
Events.OnWorldSound.Add(ParadiseDev.Context.dbgSoundHandler)

ParadiseZ.context = ParadiseDev.Context.context
Events.OnFillWorldObjectContextMenu.Remove(ParadiseDev.Context.context)
Events.OnFillWorldObjectContextMenu.Add(ParadiseDev.Context.context)


function ParadiseDev.Context.reloadGuns()
    local pl = getPlayer()
    if not pl or not (isClient and isClient()) then
        return
    end
    sendClientCommand("ParadiseDevSkin", "reloadGuns", {})
end
