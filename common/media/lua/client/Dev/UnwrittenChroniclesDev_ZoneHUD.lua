UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.ZoneHUD = UnwrittenChroniclesDev.ZoneHUD or {}
UnwrittenChroniclesDev.ZoneHUD.width = 250
UnwrittenChroniclesDev.ZoneHUD.defaultX = 68 + UnwrittenChroniclesDev.ZoneHUD.width
UnwrittenChroniclesDev.ZoneHUD.defaultY = 73

UnwrittenChroniclesDev.ZoneHUD.mapLabels = {
    { key = "MapLabel_Brandenburg", x = 2056, y = 6070 },
    { key = "MapLabel_Ekron", x = 634, y = 9746 },
    { key = "MapLabel_EchoCreek", x = 3589, y = 10952 },
    { key = "MapLabel_Riverside", x = 6450, y = 5430 },
    { key = "MapLabel_FallasLake", x = 7253, y = 8279 },
    { key = "MapLabel_Rosewood", x = 8159, y = 11661 },
    { key = "MapLabel_MarchRidge", x = 10130, y = 12801 },
    { key = "MapLabel_Muldraugh", x = 10754, y = 9926 },
    { key = "MapLabel_WestPoint", x = 11654, y = 6864 },
    { key = "MapLabel_Louisville", x = 13077, y = 2238 },
    { key = "MapLabel_Irvington", x = 2427, y = 14185 },
}

UnwrittenChroniclesDev.ZoneHUD.featureVisuals = {
    isKos = { label = "KoS", texture = "UnwrittenChroniclesZ_Zone_PvP.png" },
    isPvE = { label = "PvE", texture = "UnwrittenChroniclesZ_Zone_NonPvP.png" },
    isBlocked = { label = "Blocked", texture = "UnwrittenChroniclesZ_Zone_Blocked.png" },
    isSafe = { label = "Protected", texture = "UnwrittenChroniclesZ_Zone_Protected.png" },
    isRad = { label = "Radiation", texture = "UnwrittenChroniclesZ_Zone_Rad.png" },
    isHunt = { label = "Hunt", texture = "UnwrittenChroniclesZ_Zone_Hunt.png" },
    isBlaze = { label = "Blaze", texture = "UnwrittenChroniclesZ_Zone_Blaze.png" },
    isFrost = { label = "Frost", texture = "UnwrittenChroniclesZ_Zone_Frost.png" },
    isBomb = { label = "Bomb", texture = "UnwrittenChroniclesZ_Zone_Bomb.png" },
    isMine = { label = "MineField", texture = "UnwrittenChroniclesZ_Zone_MineField.png" },
    isNoCamp = { label = "NoCamp", texture = "UnwrittenChroniclesZ_Zone_NoCamp.png" },
    isNoFire = { label = "NoFire", texture = "UnwrittenChroniclesZ_Zone_NoFire.png" },
    isCage = { label = "Cage", texture = "UnwrittenChroniclesZ_Zone_Cage.png" },
    isParty = { label = "Party", texture = "UnwrittenChroniclesZ_Zone_Party.png" },
    isRally = { label = "Rally", texture = "UnwrittenChroniclesZ_Zone_Rally.png" },
    isSpecial = { label = "Special", texture = "UnwrittenChroniclesZ_Zone_Special.png" },
    isTrade = { label = "Trade", texture = "UnwrittenChroniclesZ_Zone_Trade.png" },
    isSprint = { label = "Sprint", texture = "UnwrittenChroniclesZ_Zone_Sprint.png" },
}

UnwrittenChroniclesDev.ZoneHUD.featureOrder = {
    "isKos", "isBlocked", "isCage", "isSafe", "isPvE", "isRad", "isHunt", "isBlaze", "isFrost", "isBomb", "isMine",
    "isNoCamp", "isNoFire", "isParty", "isRally", "isSpecial", "isTrade", "isSprint",
}

UnwrittenChroniclesDev.ZoneHUD.fonts = {
    Small = { header = UIFont.Medium, text = UIFont.Small, detail = UIFont.Small },
    Medium = { header = UIFont.Large, text = UIFont.Medium, detail = UIFont.Small },
    Large = { header = UIFont.Large, text = UIFont.Large, detail = UIFont.Medium },
    ["Extra Large"] = { header = UIFont.Massive, text = UIFont.Large, detail = UIFont.Medium },
    Massive = { header = UIFont.Massive, text = UIFont.Massive, detail = UIFont.Large },
    Title = { header = UIFont.Title, text = UIFont.Massive, detail = UIFont.Large },
}

function UnwrittenChroniclesDev.ZoneHUD.getSettings(pl)
    local modData = pl:getModData()
    local settings = modData.HUDSettings or modData.UnwrittenChroniclesZHUDSettings or { x = UnwrittenChroniclesDev.ZoneHUD.defaultX, y = UnwrittenChroniclesDev.ZoneHUD.defaultY, fontSize = "Medium" }
    settings.zoneX = tonumber(settings.zoneX) or tonumber(settings.x) or UnwrittenChroniclesDev.ZoneHUD.defaultX
    settings.zoneY = tonumber(settings.zoneY) or tonumber(settings.y) or UnwrittenChroniclesDev.ZoneHUD.defaultY
    settings.hpX = tonumber(settings.hpX) or settings.zoneX
    settings.hpY = tonumber(settings.hpY) or settings.zoneY + 100
    settings.zoneFontSize = UnwrittenChroniclesDev.ZoneHUD.fonts[settings.zoneFontSize] and settings.zoneFontSize or (UnwrittenChroniclesDev.ZoneHUD.fonts[settings.fontSize] and settings.fontSize or "Medium")
    if settings.zoneVisible == nil then settings.zoneVisible = settings.visible ~= false end
    if settings.hpVisible == nil then settings.hpVisible = true end
    if settings.economyVisible == nil then settings.economyVisible = true end
    if settings.economyHudSize == nil then settings.economyHudSize = "Clock" end
    if settings.economyManual == nil then settings.economyManual = false end
    settings.economyX = tonumber(settings.economyX) or 0
    settings.economyY = tonumber(settings.economyY) or 0
    if settings.worldZoneVisuals == nil then settings.worldZoneVisuals = true end
    modData.HUDSettings = settings
    modData.UnwrittenChroniclesZHUDSettings = settings
    return settings
end

function UnwrittenChroniclesDev.ZoneHUD.saveSettings(pl, settings)
    pl:getModData().HUDSettings = settings
    pl:getModData().UnwrittenChroniclesZHUDSettings = settings
    if pl.transmitModData then pl:transmitModData() end
end

function UnwrittenChroniclesDev.ZoneHUD.getCurrentZone(pl)
    local border = UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Border
    return border and border.getZoneFor and border.getZoneFor(pl) or nil
end

function UnwrittenChroniclesDev.ZoneHUD.getMapLabel(pl)
    local nearest, distance
    for _, label in ipairs(UnwrittenChroniclesDev.ZoneHUD.mapLabels) do
        local dx, dy = pl:getX() - label.x, pl:getY() - label.y
        local candidate = dx * dx + dy * dy
        if not distance or candidate < distance then
            nearest, distance = label, candidate
        end
    end
    if nearest and distance <= 6250000 then return getText(nearest.key) end
    return nil
end

function UnwrittenChroniclesDev.ZoneHUD.getZoneIcons(zone)
    local icons = {}
    for _, key in ipairs(UnwrittenChroniclesDev.ZoneHUD.featureOrder) do
        local visual = UnwrittenChroniclesDev.ZoneHUD.featureVisuals[key]
        if zone and zone.features and zone.features[key] then
            icons[#icons + 1] = { label = visual.label, texture = getTexture("media/textures/zone/" .. visual.texture) }
        end
    end
    return icons
end

function UnwrittenChroniclesDev.ZoneHUD.getStatusIcons(pl)
    local icons = {}
    if UnwrittenChroniclesDev.hasTrait and UnwrittenChroniclesDev.hasTrait(pl, "InjuredPvP") then
        icons[#icons + 1] = getTexture("media/ui/Traits/trait_InjuredPvP.png")
    end
    if UnwrittenChroniclesDev.hasTrait and UnwrittenChroniclesDev.hasTrait(pl, "UnwrittenChroniclesDev:Caged") then
        icons[#icons + 1] = getTexture("media/ui/Traits/trait_Caged.png")
    end
    return icons
end

function UnwrittenChroniclesDev.ZoneHUD.getReboundText(pl)
    pl = pl or getPlayer()
    if not pl then return end
    if not getCore():getDebug() then return "" end
    local point = UnwrittenChroniclesDev.TP and UnwrittenChroniclesDev.TP.getRebound and UnwrittenChroniclesDev.TP.getRebound(pl)
    if not point then return "" end
    return "REBOUND:\n" .. tostring(math.floor(point.x + 0.5)) .. ", " .. tostring(math.floor(point.y + 0.5)) .. ", " .. tostring(point.z)
end

function UnwrittenChroniclesDev.ZoneHUD.draw()
    if not isIngameState() then
        if UnwrittenChroniclesDev.LifeBar and UnwrittenChroniclesDev.LifeBar.hide then UnwrittenChroniclesDev.LifeBar.hide() end
        if UnwrittenChroniclesDev.Scoreboard and UnwrittenChroniclesDev.Scoreboard.hideHUD then UnwrittenChroniclesDev.Scoreboard.hideHUD() end
        return
    end
    local pl = getPlayer()
    if not pl or not pl:isAlive() then
        if UnwrittenChroniclesDev.LifeBar and UnwrittenChroniclesDev.LifeBar.hide then UnwrittenChroniclesDev.LifeBar.hide() end
        if UnwrittenChroniclesDev.Scoreboard and UnwrittenChroniclesDev.Scoreboard.hideHUD then UnwrittenChroniclesDev.Scoreboard.hideHUD() end
        return
    end

    local settings = UnwrittenChroniclesDev.ZoneHUD.getSettings(pl)
    if not settings.zoneVisible then
        if UnwrittenChroniclesDev.LifeBar and UnwrittenChroniclesDev.LifeBar.hide then UnwrittenChroniclesDev.LifeBar.hide() end
    end
    local zone = UnwrittenChroniclesDev.ZoneHUD.getCurrentZone(pl)
    local baseX, baseY = settings.zoneX, settings.zoneY
    local fonts = UnwrittenChroniclesDev.ZoneHUD.fonts[settings.zoneFontSize]
    local zoneName = zone and tostring(zone.name or zone.id) or "Outside"
    local mapLabel = UnwrittenChroniclesDev.ZoneHUD.getMapLabel(pl)
    local header = (mapLabel and mapLabel .. "\n" or "") .. zoneName .. "\nX: " .. tostring(math.floor(pl:getX() + 0.5)) .. "    Y: " .. tostring(math.floor(pl:getY() + 0.5)) .. "    Z: " .. tostring(math.floor(pl:getZ() + 0.5))
    local allowed = not zone or zone.allowed ~= false
    local alpha = zone and 0.8 or (UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) and 1 or 0.4)
    local zoneColor = UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.MapText and UnwrittenChroniclesDev.Zones.MapText.getZoneColor and
        UnwrittenChroniclesDev.Zones.MapText.getZoneColor(zone) or { r = 1.0, g = 0.9, b = 0.1 }
    local r, g, b = zoneColor.r, zoneColor.g, zoneColor.b
    if settings.zoneVisible then getTextManager():DrawString(fonts.header, baseX, baseY, header, r, g, b, alpha) end

    if not settings.zoneVisible then
        if UnwrittenChroniclesDev.LifeBar and UnwrittenChroniclesDev.LifeBar.placeInZoneHUD then
            UnwrittenChroniclesDev.LifeBar.placeInZoneHUD(pl, settings.hpX, settings.hpY, settings.hpVisible)
        end
        if UnwrittenChroniclesDev.Scoreboard and UnwrittenChroniclesDev.Scoreboard.hideHUD then UnwrittenChroniclesDev.Scoreboard.hideHUD() end
        return
    end
    local headerHeight = getTextManager():getFontHeight(fonts.header)
    local currentY = baseY + headerHeight * (mapLabel and 3 or 2)
    local iconY = currentY
    local icons = UnwrittenChroniclesDev.ZoneHUD.getZoneIcons(zone)
    if #icons == 0 then
        local outside = getTexture("media/textures/zone/UnwrittenChroniclesZ_Zone_Outside.png")
        if outside then UIManager.DrawTexture(outside, baseX, currentY, 24, 24, 0.8) end
        getTextManager():DrawString(fonts.text, baseX + 48, currentY, "Outside", 1, 1, 1, alpha)
        currentY = currentY + math.max(26, getTextManager():getFontHeight(fonts.text) + 4)
    else
        for _, icon in ipairs(icons) do
            if icon.texture then UIManager.DrawTexture(icon.texture, baseX, currentY, 24, 24, 0.8) end
            getTextManager():DrawString(fonts.text, baseX + 48, currentY, icon.label, 1, 1, 1, alpha)
            currentY = currentY + math.max(26, getTextManager():getFontHeight(fonts.text) + 4)
        end
    end

    local statusX = baseX + 162
    for _, texture in ipairs(UnwrittenChroniclesDev.ZoneHUD.getStatusIcons(pl)) do
        if texture then UIManager.DrawTexture(texture, statusX, iconY, 24, 24, 1) end
        statusX = statusX + 26
    end

    if zone and zone.restricted then
        local restriction = tostring(zone.deniedReason or "Restricted zone")
        local label = allowed and "RESTRICTION: " or "ACCESS DENIED: "
        getTextManager():DrawString(fonts.detail, baseX, currentY + 8, label .. restriction, 1, 0.35, 0.35, alpha)
        currentY = currentY + getTextManager():getFontHeight(fonts.detail) + 10
    end
    local rebound = UnwrittenChroniclesDev.ZoneHUD.getReboundText(pl)
    if rebound ~= "" then
        getTextManager():DrawString(fonts.detail, baseX, currentY + 8, rebound, 1, 1, 1, alpha)
        currentY = currentY + getTextManager():getFontHeight(fonts.detail) * 2 + 10
    end
    if UnwrittenChroniclesDev.Scoreboard and UnwrittenChroniclesDev.Scoreboard.placeInHUD then
        UnwrittenChroniclesDev.Scoreboard.placeInHUD(pl, baseX, currentY + 8)
    end
    if UnwrittenChroniclesDev.LifeBar and UnwrittenChroniclesDev.LifeBar.placeInZoneHUD then
        UnwrittenChroniclesDev.LifeBar.placeInZoneHUD(pl, settings.hpX, settings.hpY, settings.hpVisible)
    end
end

UnwrittenChroniclesDev.ZoneHUD.SettingsPanel = ISPanel:derive("UnwrittenChroniclesDev.ZoneHUD.SettingsPanel")

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:new(pl)
    local width, height = 360, 560
    local panel = ISPanel:new((getCore():getScreenWidth() - width) / 2, (getCore():getScreenHeight() - height) / 2, width, height)
    setmetatable(panel, self)
    self.__index = self
    panel.player = pl
    panel.moveWithMouse = true
    panel.backgroundColor = { r = 0, g = 0, b = 0, a = 0.85 }
    panel.borderColor = { r = 0.5, g = 0.5, b = 0.5, a = 1 }
    return panel
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:updatePosition(axis, value)
    local settings = UnwrittenChroniclesDev.ZoneHUD.getSettings(self.player)
    settings[axis] = math.floor(value)
    UnwrittenChroniclesDev.ZoneHUD.saveSettings(self.player, settings)
    local labels = {
        zoneX = { control = "xValue", title = "X" },
        zoneY = { control = "yValue", title = "Y" },
        hpX = { control = "hpXValue", title = "HP X" },
        hpY = { control = "hpYValue", title = "HP Y" },
    }
    local label = labels[axis]
    if label and self[label.control] then
        self[label.control]:setName(label.title .. ": " .. tostring(settings[axis]))
    end
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:onXChanged(value)
    self:updatePosition("zoneX", value)
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:onYChanged(value)
    self:updatePosition("zoneY", value)
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:onHPXChanged(value)
    self:updatePosition("hpX", value)
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:onHPYChanged(value)
    self:updatePosition("hpY", value)
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:ensureEconomyManual(settings)
    if settings.economyManual then return end
    local hud = UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.hud
    if hud then
        settings.economyX = hud:getX()
        settings.economyY = hud:getY()
    elseif UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.resolveHUDPos then
        settings.economyX, settings.economyY = UnwrittenChroniclesEconomy.resolveHUDPos(UnwrittenChroniclesEconomy.hudFullWidth, 46)
    end
    settings.economyManual = true
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:onEconomyXChanged(value)
    local settings = UnwrittenChroniclesDev.ZoneHUD.getSettings(self.player)
    self:ensureEconomyManual(settings)
    settings.economyX = math.floor(value)
    UnwrittenChroniclesDev.ZoneHUD.saveSettings(self.player, settings)
    if self.economyXValue then self.economyXValue:setName("Money X: " .. tostring(settings.economyX)) end
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:onEconomyYChanged(value)
    local settings = UnwrittenChroniclesDev.ZoneHUD.getSettings(self.player)
    self:ensureEconomyManual(settings)
    settings.economyY = math.floor(value)
    UnwrittenChroniclesDev.ZoneHUD.saveSettings(self.player, settings)
    if self.economyYValue then self.economyYValue:setName("Money Y: " .. tostring(settings.economyY)) end
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:onFontSizeChanged(combo)
    local settings = UnwrittenChroniclesDev.ZoneHUD.getSettings(self.player)
    settings.zoneFontSize = combo:getSelectedData()
    UnwrittenChroniclesDev.ZoneHUD.saveSettings(self.player, settings)
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:onZoneVisibleChanged(option, enabled)
    local settings = UnwrittenChroniclesDev.ZoneHUD.getSettings(self.player)
    settings.zoneVisible = enabled
    UnwrittenChroniclesDev.ZoneHUD.saveSettings(self.player, settings)
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:onHPVisibleChanged(option, enabled)
    local settings = UnwrittenChroniclesDev.ZoneHUD.getSettings(self.player)
    settings.hpVisible = enabled
    UnwrittenChroniclesDev.ZoneHUD.saveSettings(self.player, settings)
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:onEconomyVisibleChanged(option, enabled)
    local settings = UnwrittenChroniclesDev.ZoneHUD.getSettings(self.player)
    settings.economyVisible = enabled
    UnwrittenChroniclesDev.ZoneHUD.saveSettings(self.player, settings)
    if UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.hud then UnwrittenChroniclesEconomy.hud:setVisible(enabled) end
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:onEconomyHudSizeChanged(combo)
    local settings = UnwrittenChroniclesDev.ZoneHUD.getSettings(self.player)
    settings.economyHudSize = combo:getSelectedData()
    UnwrittenChroniclesDev.ZoneHUD.saveSettings(self.player, settings)
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:onWorldZoneVisualsChanged(option, enabled)
    if UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Visualization and UnwrittenChroniclesDev.Zones.Visualization.setPlayerEnabled then
        UnwrittenChroniclesDev.Zones.Visualization.setPlayerEnabled(self.player, enabled)
    end
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:setStatus(text)
    if not self.statusLabel then return end
    self.statusLabel:setName(tostring(text or ""))
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:onReset()
    local settings = UnwrittenChroniclesDev.ZoneHUD.getSettings(self.player)
    settings.zoneX, settings.zoneY, settings.zoneFontSize, settings.zoneVisible = UnwrittenChroniclesDev.ZoneHUD.defaultX, UnwrittenChroniclesDev.ZoneHUD.defaultY, "Medium", true
    settings.hpX, settings.hpY, settings.hpVisible = settings.zoneX, settings.zoneY + 100, true
    settings.economyVisible = true
    settings.economyCollapsed = false
    settings.economyHudSize = "Clock"
    settings.economyManual = false
    settings.worldZoneVisuals = true
    UnwrittenChroniclesDev.ZoneHUD.saveSettings(self.player, settings)
    if UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.hud then UnwrittenChroniclesEconomy.hud:setVisible(true) end
    if UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Visualization and UnwrittenChroniclesDev.Zones.Visualization.setPlayerEnabled and
        UnwrittenChroniclesRestore.isAdm(self.player) then
        UnwrittenChroniclesDev.Zones.Visualization.setPlayerEnabled(self.player, true)
    end
    self.xSlider:setCurrentValue(settings.zoneX, true)
    self.ySlider:setCurrentValue(settings.zoneY, true)
    self.hpXSlider:setCurrentValue(settings.hpX, true)
    self.hpYSlider:setCurrentValue(settings.hpY, true)
    self.xValue:setName("X: " .. tostring(settings.zoneX))
    self.yValue:setName("Y: " .. tostring(settings.zoneY))
    self.hpXValue:setName("HP X: " .. tostring(settings.hpX))
    self.hpYValue:setName("HP Y: " .. tostring(settings.hpY))
    self.fontSize:setSelectedData(settings.zoneFontSize)
    self.zoneVisible.selected[1] = true
    self.hpVisible.selected[1] = true
    if self.economyVisible then self.economyVisible.selected[1] = true end
    if self.economyHudSize then self.economyHudSize:setSelectedData("Clock") end
    if self.economyXSlider and self.economyYSlider then
        local ex, ey = UnwrittenChroniclesEconomy.resolveHUDPos(UnwrittenChroniclesEconomy.hudFullWidth, 46)
        settings.economyX, settings.economyY = ex, ey
        self.economyXSlider:setCurrentValue(ex, true)
        self.economyYSlider:setCurrentValue(ey, true)
        if self.economyXValue then self.economyXValue:setName("Money X: " .. tostring(ex)) end
        if self.economyYValue then self.economyYValue:setName("Money Y: " .. tostring(ey)) end
    end
    if self.worldZoneVisuals then self.worldZoneVisuals.selected[1] = true end
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:onClose()
    self:removeFromUIManager()
    UnwrittenChroniclesDev.ZoneHUD.settingsPanel = nil
end

function UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:createChildren()
    ISPanel.createChildren(self)
    local settings = UnwrittenChroniclesDev.ZoneHUD.getSettings(self.player)
    local maxX = math.max(0, getCore():getScreenWidth() - 1)
    local maxY = math.max(0, getCore():getScreenHeight() - 1)
    self.title = ISLabel:new(12, 12, 20, "Zone HUD Settings", 1, 1, 1, 1, UIFont.Medium, true)
    self.title:initialise()
    self.title:instantiate()
    self:addChild(self.title)
    self.xValue = ISLabel:new(12, 53, 20, "X: " .. tostring(settings.zoneX), 1, 1, 1, 1, UIFont.Small, true)
    self.xValue:initialise()
    self.xValue:instantiate()
    self:addChild(self.xValue)
    self.xSlider = ISSliderPanel:new(55, 48, self.width - 67, 20, self, UnwrittenChroniclesDev.ZoneHUD.SettingsPanel.onXChanged)
    self.xSlider:initialise()
    self.xSlider:instantiate()
    self.xSlider:setValues(0, maxX, 1, 25, true)
    self.xSlider:setCurrentValue(settings.zoneX, true)
    self:addChild(self.xSlider)
    self.yValue = ISLabel:new(12, 93, 20, "Y: " .. tostring(settings.zoneY), 1, 1, 1, 1, UIFont.Small, true)
    self.yValue:initialise()
    self.yValue:instantiate()
    self:addChild(self.yValue)
    self.ySlider = ISSliderPanel:new(55, 88, self.width - 67, 20, self, UnwrittenChroniclesDev.ZoneHUD.SettingsPanel.onYChanged)
    self.ySlider:initialise()
    self.ySlider:instantiate()
    self.ySlider:setValues(0, maxY, 1, 25, true)
    self.ySlider:setCurrentValue(settings.zoneY, true)
    self:addChild(self.ySlider)
    self.hpXValue = ISLabel:new(12, 133, 20, "HP X: " .. tostring(settings.hpX), 1, 1, 1, 1, UIFont.Small, true)
    self.hpXValue:initialise()
    self.hpXValue:instantiate()
    self:addChild(self.hpXValue)
    self.hpXSlider = ISSliderPanel:new(65, 128, self.width - 77, 20, self, UnwrittenChroniclesDev.ZoneHUD.SettingsPanel.onHPXChanged)
    self.hpXSlider:initialise()
    self.hpXSlider:instantiate()
    self.hpXSlider:setValues(0, maxX, 1, 25, true)
    self.hpXSlider:setCurrentValue(settings.hpX, true)
    self:addChild(self.hpXSlider)
    self.hpYValue = ISLabel:new(12, 173, 20, "HP Y: " .. tostring(settings.hpY), 1, 1, 1, 1, UIFont.Small, true)
    self.hpYValue:initialise()
    self.hpYValue:instantiate()
    self:addChild(self.hpYValue)
    self.hpYSlider = ISSliderPanel:new(65, 168, self.width - 77, 20, self, UnwrittenChroniclesDev.ZoneHUD.SettingsPanel.onHPYChanged)
    self.hpYSlider:initialise()
    self.hpYSlider:instantiate()
    self.hpYSlider:setValues(0, maxY, 1, 25, true)
    self.hpYSlider:setCurrentValue(settings.hpY, true)
    self:addChild(self.hpYSlider)
    self.fontSizeLabel = ISLabel:new(12, 210, 20, "Zone font size", 1, 1, 1, 1, UIFont.Small, true)
    self.fontSizeLabel:initialise()
    self.fontSizeLabel:instantiate()
    self:addChild(self.fontSizeLabel)
    self.fontSize = ISComboBox:new(125, 205, 150, 24, self, UnwrittenChroniclesDev.ZoneHUD.SettingsPanel.onFontSizeChanged)
    self.fontSize:initialise()
    self.fontSize:instantiate()
    self.fontSize:addOptionWithData("Small", "Small")
    self.fontSize:addOptionWithData("Medium", "Medium")
    self.fontSize:addOptionWithData("Large", "Large")
    self.fontSize:addOptionWithData("Extra Large", "Extra Large")
    self.fontSize:addOptionWithData("Massive", "Massive")
    self.fontSize:addOptionWithData("Title", "Title")
    self.fontSize:setSelectedData(settings.zoneFontSize)
    self:addChild(self.fontSize)
    self.zoneVisible = ISTickBox:new(12, 240, self.width - 24, 22, "", self, UnwrittenChroniclesDev.ZoneHUD.SettingsPanel.onZoneVisibleChanged)
    self.zoneVisible:initialise()
    self.zoneVisible:instantiate()
    self.zoneVisible:addOption("Show Zone Info")
    self.zoneVisible.selected[1] = settings.zoneVisible
    self:addChild(self.zoneVisible)
    self.hpVisible = ISTickBox:new(12, 265, self.width - 24, 22, "", self, UnwrittenChroniclesDev.ZoneHUD.SettingsPanel.onHPVisibleChanged)
    self.hpVisible:initialise()
    self.hpVisible:instantiate()
    self.hpVisible:addOption("Show HP Bar")
    self.hpVisible.selected[1] = settings.hpVisible
    self:addChild(self.hpVisible)
    if UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.isEnabled and UnwrittenChroniclesEconomy.isEnabled() then
        self.economyVisible = ISTickBox:new(12, 290, self.width - 24, 22, "", self, UnwrittenChroniclesDev.ZoneHUD.SettingsPanel.onEconomyVisibleChanged)
        self.economyVisible:initialise()
        self.economyVisible:instantiate()
        self.economyVisible:addOption("Show Money On Screen")
        self.economyVisible.selected[1] = settings.economyVisible
        self:addChild(self.economyVisible)
        self.economyHudSizeLabel = ISLabel:new(12, 318, 20, "Money HUD size", 1, 1, 1, 1, UIFont.Small, true)
        self.economyHudSizeLabel:initialise()
        self.economyHudSizeLabel:instantiate()
        self:addChild(self.economyHudSizeLabel)
        self.economyHudSize = ISComboBox:new(125, 315, 150, 24, self, UnwrittenChroniclesDev.ZoneHUD.SettingsPanel.onEconomyHudSizeChanged)
        self.economyHudSize:initialise()
        self.economyHudSize:instantiate()
        self.economyHudSize:addOptionWithData("Match Clock", "Clock")
        self.economyHudSize:addOptionWithData("Small", "Small")
        self.economyHudSize:addOptionWithData("Medium", "Medium")
        self.economyHudSize:addOptionWithData("Large", "Large")
        self.economyHudSize:addOptionWithData("Extra Large", "Extra Large")
        self.economyHudSize:setSelectedData(settings.economyHudSize)
        self:addChild(self.economyHudSize)
        local ex, ey
        if settings.economyManual then
            ex, ey = settings.economyX, settings.economyY
        elseif UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.resolveHUDPos then
            ex, ey = UnwrittenChroniclesEconomy.resolveHUDPos(UnwrittenChroniclesEconomy.hudFullWidth, 46)
        else
            ex, ey = settings.economyX, settings.economyY
        end
        self.economyXValue = ISLabel:new(12, 348, 20, "Money X: " .. tostring(ex), 1, 1, 1, 1, UIFont.Small, true)
        self.economyXValue:initialise()
        self.economyXValue:instantiate()
        self:addChild(self.economyXValue)
        self.economyXSlider = ISSliderPanel:new(80, 343, self.width - 92, 20, self, UnwrittenChroniclesDev.ZoneHUD.SettingsPanel.onEconomyXChanged)
        self.economyXSlider:initialise()
        self.economyXSlider:instantiate()
        self.economyXSlider:setValues(0, maxX, 1, 25, true)
        self.economyXSlider:setCurrentValue(ex, true)
        self:addChild(self.economyXSlider)
        self.economyYValue = ISLabel:new(12, 388, 20, "Money Y: " .. tostring(ey), 1, 1, 1, 1, UIFont.Small, true)
        self.economyYValue:initialise()
        self.economyYValue:instantiate()
        self:addChild(self.economyYValue)
        self.economyYSlider = ISSliderPanel:new(80, 383, self.width - 92, 20, self, UnwrittenChroniclesDev.ZoneHUD.SettingsPanel.onEconomyYChanged)
        self.economyYSlider:initialise()
        self.economyYSlider:instantiate()
        self.economyYSlider:setValues(0, maxY, 1, 25, true)
        self.economyYSlider:setCurrentValue(ey, true)
        self:addChild(self.economyYSlider)
    end
    if UnwrittenChroniclesRestore.isAdm(self.player) then
        self.worldZoneVisuals = ISTickBox:new(12, 415, self.width - 24, 22, "", self, UnwrittenChroniclesDev.ZoneHUD.SettingsPanel.onWorldZoneVisualsChanged)
        self.worldZoneVisuals:initialise()
        self.worldZoneVisuals:instantiate()
        self.worldZoneVisuals:addOption("Show World Zone Visuals")
        self.worldZoneVisuals.selected[1] = UnwrittenChroniclesDev.Zones.Visualization.isEnabledForPlayer(self.player)
        self:addChild(self.worldZoneVisuals)
    end
    self.statusLabel = ISLabel:new(12, 482, 18, "", 1, 1, 1, 1, UIFont.Small, true)
    self.statusLabel:initialise()
    self.statusLabel:instantiate()
    self:addChild(self.statusLabel)
    self.resetButton = ISButton:new(12, 500, 120, 26, "Reset", self, UnwrittenChroniclesDev.ZoneHUD.SettingsPanel.onReset)
    self.resetButton:initialise()
    self.resetButton:instantiate()
    self:addChild(self.resetButton)
    self.closeButton = ISButton:new(self.width - 132, 500, 120, 26, "Close", self, UnwrittenChroniclesDev.ZoneHUD.SettingsPanel.onClose)
    self.closeButton:initialise()
    self.closeButton:instantiate()
    self:addChild(self.closeButton)
end

function UnwrittenChroniclesDev.ZoneHUD.openSettings(pl)
    pl = pl or getPlayer()
    if not pl then return end
    if UnwrittenChroniclesDev.ZoneHUD.settingsPanel then UnwrittenChroniclesDev.ZoneHUD.settingsPanel:onClose() end
    local panel = UnwrittenChroniclesDev.ZoneHUD.SettingsPanel:new(pl)
    panel:initialise()
    panel:addToUIManager()
    UnwrittenChroniclesDev.ZoneHUD.settingsPanel = panel
end

function UnwrittenChroniclesDev.ZoneHUD.onUserPanelOption(self, button, x, y)
    if button.internal == "UNWRITTENCHRONICLESDEV_ZONEHUD_SETTINGS" then
        UnwrittenChroniclesDev.ZoneHUD.openSettings(self.player)
        return
    end
    if button.internal == "UNWRITTENCHRONICLES_ECONOMY_ACCOUNT" then
        if UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Install and not (UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.OpenPanel) then UnwrittenChroniclesPanels.Install() end
        if UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.OpenPanel then UnwrittenChroniclesEconomy.OpenPanel() end
        return
    end
    if button.internal == "UNWRITTENCHRONICLES_PROMO_REDEEM" then
        UnwrittenChroniclesPromo.PlayerPanel.OpenPanel()
        return
    end
    if button.internal == "UNWRITTENCHRONICLES_MAIL" then
        if UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Install and not (UnwrittenChroniclesMail and UnwrittenChroniclesMail.PlayerPanel and UnwrittenChroniclesMail.PlayerPanel.OpenPanel) then UnwrittenChroniclesPanels.Install() end
        if UnwrittenChroniclesMail and UnwrittenChroniclesMail.PlayerPanel and UnwrittenChroniclesMail.PlayerPanel.OpenPanel then UnwrittenChroniclesMail.PlayerPanel.OpenPanel() end
        return
    end
    if button.internal == "UNWRITTENCHRONICLES_THEMES" then
        if UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Install and not (UnwrittenChroniclesThemes and UnwrittenChroniclesThemes.OpenPanel) then UnwrittenChroniclesPanels.Install() end
        if UnwrittenChroniclesThemes and UnwrittenChroniclesThemes.OpenPanel then UnwrittenChroniclesThemes.OpenPanel() end
        return
    end
    if button.internal == "UNWRITTENCHRONICLES_MANUAL" then
        if UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Install and not (UnwrittenChroniclesManual and UnwrittenChroniclesManual.OpenPanel) then UnwrittenChroniclesPanels.Install() end
        if UnwrittenChroniclesManual and UnwrittenChroniclesManual.OpenPanel then UnwrittenChroniclesManual.OpenPanel("player") end
        return
    end
    if button.internal == "UNWRITTENCHRONICLES_SQUAD" then
        if UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Install and not (SquadManager and SquadManager.Panel and SquadManager.Panel.OpenPanel) then UnwrittenChroniclesPanels.Install() end
        if SquadManager and SquadManager.Panel and SquadManager.Panel.OpenPanel then SquadManager.Panel.OpenPanel() end
    end
end

function UnwrittenChroniclesDev.ZoneHUD.onUserPanelMoneyHUDChanged(self, option, enabled)
    local pl = self.player or getPlayer()
    if not pl then return end
    local settings = UnwrittenChroniclesDev.ZoneHUD.getSettings(pl)
    settings.economyVisible = enabled
    UnwrittenChroniclesDev.ZoneHUD.saveSettings(pl, settings)
    if UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.hud then UnwrittenChroniclesEconomy.hud:setVisible(enabled) end
end

function UnwrittenChroniclesDev.ZoneHUD.layoutUserPanel()
    local self = ISUserPanelUI.instance
    if not self or self._UnwrittenChroniclesDevZoneHUDLayoutApplied then return end
    local close = self.cancel
    if not close then return end

    self._UnwrittenChroniclesDevZoneHUDLayoutApplied = true
    local bottom = close.y
    for _, child in pairs(self:getChildren()) do
        if child ~= close then
            bottom = math.max(bottom, child:getBottom())
        end
    end
    local hasBetterSafehouse = UnwrittenChroniclesZ and UnwrittenChroniclesZ.isModActive and UnwrittenChroniclesZ.isModActive("BetterSafehouse")
    local buttonWidth = math.max(close.width, hasBetterSafehouse and 400 or close.width)
    local settings = UnwrittenChroniclesDev.ZoneHUD.getSettings(self.player or getPlayer())
    self:setWidth(math.max(self:getWidth(), close.x * 2 + buttonWidth))
    self.zoneHUDSettings = ISButton:new(close.x, bottom + 10, buttonWidth, close.height, "Zone HUD Settings", self, UnwrittenChroniclesDev.ZoneHUD.onUserPanelOption)
        self.zoneHUDSettings.internal = "UNWRITTENCHRONICLESDEV_ZONEHUD_SETTINGS"
        self.zoneHUDSettings:initialise()
        self.zoneHUDSettings:instantiate()
        self.zoneHUDSettings.borderColor = self.buttonBorderColor
        self.zoneHUDSettings.borderColor = self.buttonBorderColor

        self.zoneHUDSettings.backgroundColor.a = 0.7;
        self.zoneHUDSettings.backgroundColor.b = 0.5;

    self:addChild(self.zoneHUDSettings)
    local economyAnchor = self.zoneHUDSettings
    if UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.isEnabled and UnwrittenChroniclesEconomy.isEnabled() then
        self.moneyHUDVisible = ISTickBox:new(close.x, self.zoneHUDSettings:getBottom() + 10, buttonWidth, close.height, "", self, UnwrittenChroniclesDev.ZoneHUD.onUserPanelMoneyHUDChanged)
            self.moneyHUDVisible:initialise()
            self.moneyHUDVisible:instantiate()
            self.moneyHUDVisible:addOption("Show Money On Screen")
            self.moneyHUDVisible.selected[1] = settings.economyVisible
        self:addChild(self.moneyHUDVisible)
        self.economyAccount = ISButton:new(close.x, self.moneyHUDVisible:getBottom() + 10, buttonWidth, close.height, "Economy Account", self, UnwrittenChroniclesDev.ZoneHUD.onUserPanelOption)
            self.economyAccount.internal = "UNWRITTENCHRONICLES_ECONOMY_ACCOUNT"
            self.economyAccount:initialise()
            self.economyAccount:instantiate()
            self.economyAccount.borderColor = self.buttonBorderColor
            self.economyAccount.backgroundColor.a = 0.7;
            self.economyAccount.backgroundColor.b = 0.5;
        self:addChild(self.economyAccount)
        economyAnchor = self.economyAccount
    end
    self.promoRedeem = ISButton:new(close.x, economyAnchor:getBottom() + 10, buttonWidth, close.height, "Redeem Code", self, UnwrittenChroniclesDev.ZoneHUD.onUserPanelOption)
        self.promoRedeem.internal = "UNWRITTENCHRONICLES_PROMO_REDEEM"
        self.promoRedeem:initialise()
        self.promoRedeem:instantiate()
        self.promoRedeem.borderColor = self.buttonBorderColor
        self.promoRedeem.backgroundColor.a = 0.7;
        self.promoRedeem.backgroundColor.b = 0.5;
    self:addChild(self.promoRedeem)
    local mailAnchor = self.promoRedeem
    if UnwrittenChroniclesMail and UnwrittenChroniclesMail.installAlertIcon then
        self.mailButton = ISButton:new(close.x, self.promoRedeem:getBottom() + 10, buttonWidth, close.height, "Mail", self, UnwrittenChroniclesDev.ZoneHUD.onUserPanelOption)
            self.mailButton.internal = "UNWRITTENCHRONICLES_MAIL"
            self.mailButton:initialise()
            self.mailButton:instantiate()
            self.mailButton.borderColor = self.buttonBorderColor
            self.mailButton.backgroundColor.a = 0.7;
            self.mailButton.backgroundColor.b = 0.5;
        self:addChild(self.mailButton)
        UnwrittenChroniclesMail.installAlertIcon(self.mailButton)
        mailAnchor = self.mailButton
    end
    self.themesButton = ISButton:new(close.x, mailAnchor:getBottom() + 10, buttonWidth, close.height, "Themes", self, UnwrittenChroniclesDev.ZoneHUD.onUserPanelOption)
        self.themesButton.internal = "UNWRITTENCHRONICLES_THEMES"
        self.themesButton:initialise()
        self.themesButton:instantiate()
        self.themesButton.borderColor = self.buttonBorderColor
        self.themesButton.backgroundColor.a = 0.7;
        self.themesButton.backgroundColor.b = 0.5;
    self:addChild(self.themesButton)
    self.manualButton = ISButton:new(close.x, self.themesButton:getBottom() + 10, buttonWidth, close.height, "Manual", self, UnwrittenChroniclesDev.ZoneHUD.onUserPanelOption)
        self.manualButton.internal = "UNWRITTENCHRONICLES_MANUAL"
        self.manualButton:initialise()
        self.manualButton:instantiate()
        self.manualButton.borderColor = self.buttonBorderColor
        self.manualButton.backgroundColor.a = 0.7;
        self.manualButton.backgroundColor.b = 0.5;
    self:addChild(self.manualButton)
    local layoutAnchor = self.manualButton
    if SquadManager and SquadManager.Panel and SquadManager.Panel.canOpen and SquadManager.Panel.canOpen() then
        self.squadButton = ISButton:new(close.x, self.manualButton:getBottom() + 10, buttonWidth, close.height, "Squad", self, UnwrittenChroniclesDev.ZoneHUD.onUserPanelOption)
            self.squadButton.internal = "UNWRITTENCHRONICLES_SQUAD"
            self.squadButton:initialise()
            self.squadButton:instantiate()
            self.squadButton.borderColor = self.buttonBorderColor
            self.squadButton.backgroundColor.a = 0.7;
            self.squadButton.backgroundColor.b = 0.5;
        self:addChild(self.squadButton)
        layoutAnchor = self.squadButton
    end
    close:setWidth(buttonWidth)
    close:setY(layoutAnchor:getBottom() + 10)
    self:setHeight(math.max(close.y + close.height + 11, hasBetterSafehouse and 460 or 0))
end

function UnwrittenChroniclesDev.ZoneHUD.onGameStart()
    if isClient() then sendClientCommand("PZZoneEngine", "requestBoundaryState", {}) end
end

Events.OnPostUIDraw.Remove(UnwrittenChroniclesDev.ZoneHUD.draw)
Events.OnPostUIDraw.Add(UnwrittenChroniclesDev.ZoneHUD.draw)
Events.OnPostUIDraw.Remove(UnwrittenChroniclesDev.ZoneHUD.layoutUserPanel)
Events.OnPostUIDraw.Add(UnwrittenChroniclesDev.ZoneHUD.layoutUserPanel)
Events.OnGameStart.Remove(UnwrittenChroniclesDev.ZoneHUD.onGameStart)
Events.OnGameStart.Add(UnwrittenChroniclesDev.ZoneHUD.onGameStart)
