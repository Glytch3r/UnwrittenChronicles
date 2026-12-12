require "ISUI/ISCollapsableWindow"
require "ISUI/ISButton"
require "ISUI/ISPanel"
require "ISUI/ISTickBox"
require "ISUI/ISLabel"

UnwrittenChroniclesAdminHub = UnwrittenChroniclesAdminHub or {}

function UnwrittenChroniclesAdminHub.hasStaffAccess(pl)
    pl = pl or (getPlayer and getPlayer() or nil)
    if not pl then return false end
    if UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) then
        return true
    end
    local role = pl.getRole and pl:getRole() or nil
    if not role then return false end
    local name = role.getName and string.lower(tostring(role:getName())) or ""
    if name == "staff" then return true end
    return role.hasAdminTool ~= nil and role:hasAdminTool() or false
end

function UnwrittenChroniclesAdminHub.canOpen()
    return UnwrittenChroniclesAdminHub.hasStaffAccess(getPlayer())
end

function UnwrittenChroniclesAdminHub.ensureInstalled()
    if UnwrittenChroniclesAdminHub.OpenPanel then return true end
    if not (UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.table) then return false end
    if UnwrittenChroniclesPanels.Install then
        UnwrittenChroniclesPanels.Install()
    elseif UnwrittenChroniclesPanels.InstallEntry then
        for _, entry in ipairs(UnwrittenChroniclesPanels.table) do
            if entry.key == "adminHub" then
                UnwrittenChroniclesPanels.InstallEntry(entry)
                break
            end
        end
    end
    return UnwrittenChroniclesAdminHub.OpenPanel ~= nil
end

function UnwrittenChroniclesAdminHub.getEntries()
    local list = {}
    local function add(label, open)
        list[#list + 1] = { label = label, open = open }
    end

    if UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.isEnabled and UnwrittenChroniclesEconomy.isEnabled() then
        if UnwrittenChroniclesEconomy.OpenPanel then
            add("Finance", function() UnwrittenChroniclesEconomy.OpenPanel() end)
        end
        if UnwrittenChroniclesEconomy.AccountBrowser and UnwrittenChroniclesEconomy.AccountBrowser.OpenPanel then
            add("Economy Accounts Browser", function() UnwrittenChroniclesEconomy.AccountBrowser.OpenPanel() end)
        end
        if UnwrittenChroniclesEconomy.AdminPanel and UnwrittenChroniclesEconomy.AdminPanel.OpenPanel then
            add("Economy Admin", function() UnwrittenChroniclesEconomy.AdminPanel.OpenPanel() end)
        end
        if UnwrittenChroniclesEconomy.TablesPanel and UnwrittenChroniclesEconomy.TablesPanel.OpenPanel then
            add("Economy Data", function() UnwrittenChroniclesEconomy.TablesPanel.OpenPanel() end)
        end
        if UnwrittenChroniclesEconomy.MartPanel and UnwrittenChroniclesEconomy.MartPanel.OpenPanel then
            add("Tradeshop", function() UnwrittenChroniclesEconomy.MartPanel.OpenPanel() end)
        end
        if UnwrittenChroniclesEconomy.TradeManagementPanel and UnwrittenChroniclesEconomy.TradeManagementPanel.OpenPanel
            and UnwrittenChroniclesEconomy.canManageTradeZones and UnwrittenChroniclesEconomy.canManageTradeZones() then
            add("Trade Management", function() UnwrittenChroniclesEconomy.TradeManagementPanel.OpenPanel() end)
        end
    end
    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.PlayerCleanup and UnwrittenChroniclesDev.PlayerCleanup.OpenPanel then
        add("Player Cleanup", function() UnwrittenChroniclesDev.PlayerCleanup.OpenPanel() end)
    end

    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.Context and UnwrittenChroniclesDev.Context.OpenPanel then
        add("Clear Panel", function() UnwrittenChroniclesDev.Context.OpenPanel() end)
    end
    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.ClearAndSave and UnwrittenChroniclesDev.ClearAndSave.openDelayPrompt then
        add("Clear and Save", function() UnwrittenChroniclesDev.ClearAndSave.openDelayPrompt() end)
    end
    if UnwrittenChroniclesNotesAuditPanel and UnwrittenChroniclesNotesAuditPanel.OpenPanel then
        add("Notes Admin", function() UnwrittenChroniclesNotesAuditPanel.OpenPanel() end)
    end
    if UnwrittenChroniclesMail and UnwrittenChroniclesMail.AdminPanel and UnwrittenChroniclesMail.AdminPanel.OpenPanel then
        add("Mail", function() UnwrittenChroniclesMail.AdminPanel.OpenPanel() end)
    end
    if UnwrittenChroniclesWhips and UnwrittenChroniclesWhips.AdminPanel and UnwrittenChroniclesWhips.AdminPanel.Open then
        add("Whips", function() UnwrittenChroniclesWhips.AdminPanel.Open() end)
    elseif UnwrittenChroniclesWhips and UnwrittenChroniclesWhips.AdminPanel and UnwrittenChroniclesWhips.AdminPanel.OpenPanel then
        add("Whips", function() UnwrittenChroniclesWhips.AdminPanel.OpenPanel() end)
    end
    if UnwrittenChroniclesPromo and UnwrittenChroniclesPromo.AdminPanel and UnwrittenChroniclesPromo.AdminPanel.OpenPanel then
        add("Promo Codes", function() UnwrittenChroniclesPromo.AdminPanel.OpenPanel() end)
    end
    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.Builder and UnwrittenChroniclesDev.Builder.OpenPanel then
        add("UI Builder", function() UnwrittenChroniclesDev.Builder.OpenPanel() end)
    end


    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.SafehouseAdmin and UnwrittenChroniclesDev.SafehouseAdmin.OpenPanel then
        add("Safehouse Records", function() UnwrittenChroniclesDev.SafehouseAdmin.OpenPanel(getPlayer()) end)
    end
    if UCRulesAdmin and UCRulesAdmin.OpenPanel then
        add("Server Rules", function() UCRulesAdmin.OpenPanel() end)
    end
    if UnwrittenChroniclesThemes and UnwrittenChroniclesThemes.Admin and UnwrittenChroniclesThemes.Admin.OpenPanel then
        add("Theme Editor", function() UnwrittenChroniclesThemes.Admin.OpenPanel() end)
    end
    if FactionManager and FactionManager.OpenPanel then
        add("Factions", function() FactionManager.OpenPanel() end)
    end
    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.OpenPanel then
        add("Zone Editor", function() UnwrittenChroniclesDev.Zones.OpenPanel() end)
    end
    if UnwrittenChroniclesSpecialEventsOrganizer and UnwrittenChroniclesSpecialEventsOrganizer.OpenPanel then
        add("Special Events", function() UnwrittenChroniclesSpecialEventsOrganizer.OpenPanel() end)
    end
    if UnwrittenChroniclesPOI and UnwrittenChroniclesPOI.OpenPanel then
        add("POI Manager", function() UnwrittenChroniclesPOI.OpenPanel() end)
    end
    if UnwrittenChroniclesPOIBuilder and UnwrittenChroniclesPOIBuilder.OpenPanel then
        add("POI Builder", function() UnwrittenChroniclesPOIBuilder.OpenPanel() end)
    end
    if WaveCasterPanel and WaveCasterPanel.OpenPanel then
        add("WaveCaster", function() WaveCasterPanel.OpenPanel() end)
    end
    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.ZedController and UnwrittenChroniclesDev.ZedController.OpenPanel then
        add("Zed Control", function() UnwrittenChroniclesDev.ZedController.OpenPanel() end)
    end
    if UnwrittenChroniclesZTrailingLights and UnwrittenChroniclesZTrailingLights.OpenPanel then
        add("Trailing Lights", function() UnwrittenChroniclesZTrailingLights.OpenPanel() end)
    end
    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.PlayerDataSyncer and UnwrittenChroniclesDev.PlayerDataSyncer.OpenPanel then
        add("Player Data Syncer", function() UnwrittenChroniclesDev.PlayerDataSyncer.OpenPanel() end)
    end
    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.Panels and UnwrittenChroniclesDev.Panels.MediaSpawner and UnwrittenChroniclesDev.Panels.MediaSpawner.OpenPanel then
        add("Media Spawner", function() UnwrittenChroniclesDev.Panels.MediaSpawner.OpenPanel() end)
    end
    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.Panels and UnwrittenChroniclesDev.Panels.GlobalModData and UnwrittenChroniclesDev.Panels.GlobalModData.OpenPanel then
        add("Global ModData", function() UnwrittenChroniclesDev.Panels.GlobalModData.OpenPanel() end)
    end
    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.Panels and UnwrittenChroniclesDev.Panels.PlaytimeCheck and UnwrittenChroniclesDev.Panels.PlaytimeCheck.OpenPanel then
        add("Playtime", function() UnwrittenChroniclesDev.Panels.PlaytimeCheck.OpenPanel() end)
    end
    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.Sniffer and UnwrittenChroniclesDev.Sniffer.startPick then
        add("Sniffer", function() UnwrittenChroniclesDev.Sniffer.startPick() end)
    end
    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.ScriptDB and UnwrittenChroniclesDev.ScriptDB.OpenPanel then
        add("Script DB", function() UnwrittenChroniclesDev.ScriptDB.OpenPanel() end)
    end
    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.Scoreboard and UnwrittenChroniclesDev.Scoreboard.OpenPanel then
        add("Scoreboard", function() UnwrittenChroniclesDev.Scoreboard.OpenPanel() end)
    end
    if UnwrittenChroniclesProductionDiagnostics and UnwrittenChroniclesProductionDiagnostics.isEnabled and UnwrittenChroniclesProductionDiagnostics.isEnabled() then
        if UnwrittenChroniclesDev and UnwrittenChroniclesDev.Panels and UnwrittenChroniclesDev.Panels.ModActiveCheck and UnwrittenChroniclesDev.Panels.ModActiveCheck.OpenPanel then
            add("Mod Check", function() UnwrittenChroniclesDev.Panels.ModActiveCheck.OpenPanel() end)
        end
        if LuaResetTool and LuaResetTool.OpenPanel then
            add("Lua Reset", function() LuaResetTool.OpenPanel() end)
        end
    end
    if UnwrittenChroniclesManual and UnwrittenChroniclesManual.OpenPanel then
        add("Manual", function() UnwrittenChroniclesManual.OpenPanel("admin") end)
    end
    if UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.CloseAdminPanels then
        add("Close All Panels", function() UnwrittenChroniclesPanels.CloseAdminPanels() end)
    end

    return list
end

function UnwrittenChroniclesAdminHub.getSize()
    local rows = math.ceil(#UnwrittenChroniclesAdminHub.getEntries() / 2)
    return 560, rows * 36 + 74 + 138
end

function UnwrittenChroniclesAdminHub.runEntry(entry)
    if not entry or not entry.open then return end
    entry.open()
end

UnwrittenChroniclesAdminHub.Panel = ISCollapsableWindow:derive("UnwrittenChroniclesAdminHub.Panel")

function UnwrittenChroniclesAdminHub.Panel:createChildren()
    ISCollapsableWindow.createChildren(self)

    local entries = UnwrittenChroniclesAdminHub.getEntries()
    local top = self:titleBarHeight() + 10
    local gap = 8
    local rowH = 28
    local rowGap = 6
    local columns = 2
    local contentW = self.width - 24
    local colW = math.floor((contentW - gap * (columns - 1)) / columns)

    for index, entry in ipairs(entries) do
        local col = (index - 1) % columns
        local row = math.floor((index - 1) / columns)
        local button = ISButton:new(12 + col * (colW + gap), top + row * (rowH + rowGap), colW, rowH, entry.label, self, UnwrittenChroniclesAdminHub.Panel.onEntry)
        button.hubEntry = entry
        button:initialise()
        button:instantiate()
        if UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.styleButton then UnwrittenChroniclesEconomy.styleButton(button) end
        self:addChild(button)
    end

    local rows = math.ceil(#entries / columns)
    self:addGlobalSwitches(top + rows * (rowH + rowGap) + 6)
end

function UnwrittenChroniclesAdminHub.Panel:onEntry(button)
    UnwrittenChroniclesAdminHub.runEntry(button and button.hubEntry)
end

function UnwrittenChroniclesAdminHub.Panel:onGlobalPowerChanged(option, enabled)
    local brand = UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.Brand
    if not brand or not brand.setGlobalPower then return end
    local ok, err = brand.setGlobalPower(enabled == true)
    if not ok then
        self:setStatus("Global power: " .. tostring(err or "failed"))
        if self.globalPower then self.globalPower.selected[1] = not (enabled == true) end
        return
    end
    self:setStatus(enabled and "Global power: ON" or "Global power: OFF")
    if isClient and isClient() then
        sendClientCommand("UnwrittenChroniclesRestore", "reParams", {})
    end
end

function UnwrittenChroniclesAdminHub.Panel:onGlobalWaterChanged(option, enabled)
    local brand = UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.Brand
    if not brand or not brand.setGlobalWater then return end
    local ok, err = brand.setGlobalWater(enabled == true)
    if not ok then
        self:setStatus("Global water: " .. tostring(err or "failed"))
        if self.globalWater then self.globalWater.selected[1] = not (enabled == true) end
        return
    end
    self:setStatus(enabled and "Global water: ON" or "Global water: OFF")
    if isClient and isClient() then
        sendClientCommand("UnwrittenChroniclesRestore", "reParams", {})
    end
end

function UnwrittenChroniclesAdminHub.Panel:onImmortalChanged(option, enabled)
    local imm = UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.Immortality
    if not imm or not imm.requestSelfToggle then
        self:setStatus("Immortal: module unavailable")
        return
    end
    local pl = getPlayer and getPlayer() or nil
    if not pl then
        self:setStatus("Immortal: no player")
        return
    end
    local current = imm.getSelfState and imm.getSelfState() or false
    if (enabled == true) == current then return end
    imm.requestSelfToggle()
    self:setStatus(enabled and "Immortal: ON" or "Immortal: OFF")
end

function UnwrittenChroniclesAdminHub.Panel:onZedIgnoreChanged(option, enabled)
    local pl = getPlayer and getPlayer() or nil
    if not pl then
        self:setStatus("Zed ignore: no player")
        return
    end
    local cell = getCell()
    if not cell then
        self:setStatus("Zed ignore: no cell")
        return
    end
    local zedList = cell:getObjectList()
    local count = 0
    for i = 0, zedList:size() - 1 do
        local zed = zedList:get(i)
        if instanceof(zed, "IsoZombie") and zed:isAlive() then
            local dist = pl:DistTo(zed)
            if dist <= 30 then
                zed:setVariable("isPrey", enabled == true)
                if enabled == true then
                    if zed.setTarget then zed:setTarget(nil) end
                    if zed.setVariable then
                        zed:setVariable("bMoving", false)
                        zed:setVariable("bPathfind", false)
                    end
                end
                count = count + 1
            end
        end
    end
    self:setStatus(enabled and ("Zed ignore: ON (" .. count .. " zeds idling)") or "Zed ignore: OFF")
end

function UnwrittenChroniclesAdminHub.Panel:setStatus(text)
    if not self.statusLabel then return end
    self.statusLabel:setName(tostring(text or ""))
end

function UnwrittenChroniclesAdminHub.Panel:addGlobalSwitches(topY)
    local brand = UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.Brand
    if not brand then return end
    local y = topY
    self.globalPower = ISTickBox:new(12, y, self.width - 24, 22, "", self, UnwrittenChroniclesAdminHub.Panel.onGlobalPowerChanged)
    self.globalPower:initialise()
    self.globalPower:instantiate()
    self.globalPower:addOption("Global Power On/Off")
    self.globalPower.selected[1] = brand.getGlobalPower and brand.getGlobalPower() == 2147483647
    self:addChild(self.globalPower)
    y = y + 26
    self.globalWater = ISTickBox:new(12, y, self.width - 24, 22, "", self, UnwrittenChroniclesAdminHub.Panel.onGlobalWaterChanged)
    self.globalWater:initialise()
    self.globalWater:instantiate()
    self.globalWater:addOption("Global Water On/Off")
    self.globalWater.selected[1] = brand.getGlobalWater and brand.getGlobalWater() == 2147483647
    self:addChild(self.globalWater)
    y = y + 26

    local pl = getPlayer and getPlayer() or nil

    self.immortal = ISTickBox:new(12, y, self.width - 24, 22, "", self, UnwrittenChroniclesAdminHub.Panel.onImmortalChanged)
    self.immortal:initialise()
    self.immortal:instantiate()
    self.immortal:addOption("Immortal (Self)")
    local imm = UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.Immortality
    self.immortal.selected[1] = imm and imm.getSelfState and imm.getSelfState() == true
    self:addChild(self.immortal)
    y = y + 26

    self.zedIgnore = ISTickBox:new(12, y, self.width - 24, 22, "", self, UnwrittenChroniclesAdminHub.Panel.onZedIgnoreChanged)
    self.zedIgnore:initialise()
    self.zedIgnore:instantiate()
    self.zedIgnore:addOption("Zombie Ignore (Self)")
    self.zedIgnore.selected[1] = false
    self:addChild(self.zedIgnore)
    y = y + 26

    self.statusLabel = ISLabel:new(12, y, 18, "", 1, 1, 1, 1, UIFont.Small, true)
    self.statusLabel:initialise()
    self.statusLabel:instantiate()
    self:addChild(self.statusLabel)
end

function UnwrittenChroniclesAdminHub.Panel:close()
    UnwrittenChroniclesAdminHub.ClosePanel()
end

function UnwrittenChroniclesAdminHub.Panel:new(x, y, width, height)
    local panel = ISCollapsableWindow:new(x, y, width, height)
    setmetatable(panel, self)
    self.__index = self
    panel.title = "UnwrittenChronicles Admin Hub"
    panel.resizable = false
    panel.minimumWidth = 360
    panel.minimumHeight = 200
    if UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.styleWindow then UnwrittenChroniclesEconomy.styleWindow(panel) end
    return panel
end
