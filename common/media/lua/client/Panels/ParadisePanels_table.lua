ParadisePanels = ParadisePanels or {}
ParadisePromo = ParadisePromo or {}
ParadisePromo.AdminPanel = ParadisePromo.AdminPanel or {}
ParadisePromo.PlayerPanel = ParadisePromo.PlayerPanel or {}
ParadiseZTrailingLights = ParadiseZTrailingLights or {}
JimsRulesAdmin = JimsRulesAdmin or {}
RecordsPanel = RecordsPanel or {}
ParadiseEconomy = ParadiseEconomy or {}
ParadiseAdminHub = ParadiseAdminHub or {}
ParadiseDev = ParadiseDev or {}
ParadiseDev.SafehouseAdmin = ParadiseDev.SafehouseAdmin or {}
ParadiseDev.PlayerCleanup = ParadiseDev.PlayerCleanup or {}
ParadiseManual = ParadiseManual or {}
ParadiseMail = ParadiseMail or {}
ParadiseMail.AdminPanel = ParadiseMail.AdminPanel or {}
ParadiseMail.PlayerPanel = ParadiseMail.PlayerPanel or {}
ParadiseWhips = ParadiseWhips or {}
ParadiseWhips.AdminPanel = ParadiseWhips.AdminPanel or {}
ParadiseNotesAuditPanel = ParadiseNotesAuditPanel or {}
ParadisePOIBuilder = ParadisePOIBuilder or {}
SquadManager = SquadManager or {}
SquadManager.Panel = SquadManager.Panel or {}
ParadiseSpecialEventsPanel = ParadiseSpecialEventsPanel or {}
ParadiseSpecialEventsOrganizer = ParadiseSpecialEventsOrganizer or {}

local function initialise(panel, instantiate)
    if not panel then return nil end
    if panel.minimumWidth and panel.minimumWidth > 0 and (panel.width or 0) < panel.minimumWidth then
        panel:setWidth(panel.minimumWidth)
    end
    if panel.minimumHeight and panel.minimumHeight > 0 and (panel.height or 0) < panel.minimumHeight then
        panel:setHeight(panel.minimumHeight)
    end
    panel:initialise()
    if instantiate and panel.instantiate then panel:instantiate() end
    return panel
end

ParadisePanels.table = {
    {
        key = "adminHub",
        isAdmOnly = true,
        getModule = function() return ParadiseAdminHub end,
        getInstance = function() return ParadiseAdminHub.instance end,
        setInstance = function(instance) ParadiseAdminHub.instance = instance end,
        create = function()
            if not ParadiseAdminHub.canOpen() then return nil end
            local width, height = ParadiseAdminHub.getSize()
            width = math.min(width, getCore():getScreenWidth() - 40)
            height = math.min(height, getCore():getScreenHeight() - 40)
            return initialise(ParadiseAdminHub.Panel:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width,
                height
            ))
        end,
    },
    {
        key = "economy",
        isAdmOnly = false,
        getModule = function() return ParadiseEconomy end,
        getInstance = function() return ParadiseEconomy.instance end,
        setInstance = function(instance) ParadiseEconomy.instance = instance end,
        create = function()
            if not ParadiseEconomy.isEnabled() then return nil end
            local width, height = math.min(1000, getCore():getScreenWidth() - 40), math.min(700, getCore():getScreenHeight() - 40)
            return initialise(ParadiseEconomy.Panel:new((getCore():getScreenWidth() - width) / 2, (getCore():getScreenHeight() - height) / 2, width, height))
        end,
        onOpen = function() ParadiseEconomy.send("requestState") end,
    },
    {
        key = "economyAccount",
        isAdmOnly = false,
        getModule = function() return ParadiseEconomy.AccountPanel end,
        getInstance = function() return ParadiseEconomy.accountPanel end,
        setInstance = function(instance) ParadiseEconomy.accountPanel = instance end,
        create = function(account)
            if not ParadiseEconomy.isEnabled() then return nil end
            local width, height = math.min(720, getCore():getScreenWidth() - 40), math.min(520, getCore():getScreenHeight() - 40)
            return initialise(ParadiseEconomy.AccountPanel:new((getCore():getScreenWidth() - width) / 2, (getCore():getScreenHeight() - height) / 2, width, height, account))
        end,
        onOpen = function(panel, account)
            panel:setAccount(account)
            ParadiseEconomy.send("requestState")
        end,
    },
    {
        key = "economyAccountBrowser",
        isAdmOnly = true,
        getModule = function() return ParadiseEconomy.AccountBrowser end,
        getInstance = function() return ParadiseEconomy.accountBrowser end,
        setInstance = function(instance) ParadiseEconomy.accountBrowser = instance end,
        create = function()
            if not ParadiseEconomy.isEnabled() or not ParadiseEconomy.canManageEconomy() then return nil end
            local width, height = math.min(960, getCore():getScreenWidth() - 40), math.min(640, getCore():getScreenHeight() - 40)
            return initialise(ParadiseEconomy.AccountBrowser:new((getCore():getScreenWidth() - width) / 2, (getCore():getScreenHeight() - height) / 2, width, height))
        end,
        onOpen = function() ParadiseEconomy.send("requestState") end,
    },
    {
        key = "paradiseMart",
        isAdmOnly = false,
        getModule = function() return ParadiseEconomy.MartPanel end,
        getInstance = function() return ParadiseEconomy.martInstance end,
        setInstance = function(instance) ParadiseEconomy.martInstance = instance end,
        create = function()
            if not ParadiseEconomy.isEnabled() then return nil end
            local width, height = math.min(1040, getCore():getScreenWidth() - 40), math.min(700, getCore():getScreenHeight() - 40)
            return initialise(ParadiseEconomy.MartPanel:new((getCore():getScreenWidth() - width) / 2, (getCore():getScreenHeight() - height) / 2, width, height))
        end,
        onOpen = function(panel, scope)
            panel:setScope(scope)
            ParadiseEconomy.send("requestState")
        end,
    },
    {
        key = "tradeManagement",
        isAdmOnly = false,
        getModule = function() return ParadiseEconomy.TradeManagementPanel end,
        getInstance = function() return ParadiseEconomy.tradeManagementInstance end,
        setInstance = function(instance) ParadiseEconomy.tradeManagementInstance = instance end,
        create = function()
            if not ParadiseEconomy.isEnabled() or not ParadiseEconomy.canManageTradeZones() then return nil end
            local width, height = math.min(1360, getCore():getScreenWidth() - 40), math.min(740, getCore():getScreenHeight() - 40)
            return initialise(ParadiseEconomy.TradeManagementPanel:new(
                (getCore():getScreenWidth() - width) / 2, (getCore():getScreenHeight() - height) / 2, width, height))
        end,
        onOpen = function(panel, scope)
            panel:setScope(scope)
            ParadiseEconomy.send("requestState")
        end,
    },
    {
        key = "economyAdmin",
        isAdmOnly = true,
        getModule = function() return ParadiseEconomy.AdminPanel end,
        getInstance = function() return ParadiseEconomy.adminInstance end,
        setInstance = function(instance) ParadiseEconomy.adminInstance = instance end,
        create = function(targetUser)
            if not ParadiseEconomy.isEnabled() or not ParadiseEconomy.canManageEconomy() then return nil end
            local width, height = math.min(1020, getCore():getScreenWidth() - 40), math.min(700, getCore():getScreenHeight() - 40)
            return initialise(ParadiseEconomy.AdminPanel:new((getCore():getScreenWidth() - width) / 2, (getCore():getScreenHeight() - height) / 2, width, height, targetUser))
        end,
        onOpen = function(panel, targetUser)
            panel:setTargetUsername(targetUser)
            ParadiseEconomy.send("requestState")
        end,
    },
    {
        key = "economyTables",
        isAdmOnly = true,
        getModule = function() return ParadiseEconomy.TablesPanel end,
        getInstance = function() return ParadiseEconomy.tablesPanel end,
        setInstance = function(instance) ParadiseEconomy.tablesPanel = instance end,
        create = function()
            if not ParadiseEconomy.isEnabled() or not ParadiseEconomy.canManageEconomy() then return nil end
            local width, height = math.min(1000, getCore():getScreenWidth() - 40), math.min(680, getCore():getScreenHeight() - 40)
            return initialise(ParadiseEconomy.TablesPanel:new((getCore():getScreenWidth() - width) / 2, (getCore():getScreenHeight() - height) / 2, width, height))
        end,
        onOpen = function() ParadiseEconomy.send("requestState") end,
    },
    {
        key = "economyLedger",
        isAdmOnly = true,
        getModule = function() return ParadiseEconomy.LedgerPanel end,
        getInstance = function() return ParadiseEconomy.ledgerPanel end,
        setInstance = function(instance) ParadiseEconomy.ledgerPanel = instance end,
        create = function()
            if not ParadiseEconomy.isEnabled() or not ParadiseEconomy.canManageEconomy() then return nil end
            local width, height = math.min(1000, getCore():getScreenWidth() - 40), math.min(700, getCore():getScreenHeight() - 40)
            return initialise(ParadiseEconomy.LedgerPanel:new((getCore():getScreenWidth() - width) / 2,
                (getCore():getScreenHeight() - height) / 2, width, height))
        end,
        onOpen = function(panel) panel:requestDays() end,
    },
    {
        key = "safehouseAdmin",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.SafehouseAdmin end,
        getInstance = function() return ParadiseDev and ParadiseDev.SafehouseAdmin and ParadiseDev.SafehouseAdmin.instance end,
        setInstance = function(instance) ParadiseDev.SafehouseAdmin.instance = instance end,
        create = function(pl)
            pl = pl or getPlayer()
            local width = math.min(1000, getCore():getScreenWidth() - 40)
            local height = math.min(620, getCore():getScreenHeight() - 40)
            return initialise(ParadiseDev.SafehouseAdmin.Panel:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width,
                height,
                pl
            ))
        end,
        onOpen = function(panel, pl, targetUser)
            panel.pl = pl or getPlayer()
            if panel.searchEntry and not targetUser then panel.searchEntry:setText("") end
            panel:refresh(targetUser)
        end,
    },
    {
        key = "contextMenuManager",
        isAdmOnly = true,
        getModule = function() return ParadiseRestore and ParadiseRestore.ContextMenuManager end,
        getInstance = function() return ParadiseRestore and ParadiseRestore.ContextMenuManager and ParadiseRestore.ContextMenuManager.instance end,
        setInstance = function(instance) ParadiseRestore.ContextMenuManager.instance = instance end,
        create = function()
            local width = math.min(900, getCore():getScreenWidth() - 40)
            local height = math.min(620, getCore():getScreenHeight() - 40)
            return initialise(ParadiseRestore.ContextMenuManager.Panel:new(
                math.floor((getCore():getScreenWidth() - width) / 2),
                math.floor((getCore():getScreenHeight() - height) / 2),
                width,
                height
            ))
        end,
        onOpen = function(panel) panel:refresh() end,
    },
    {
        key = "recordsPanel",
        isAdmOnly = true,
        getModule = function() return RecordsPanel end,
        getInstance = function() return RecordsPanel.instance end,
        setInstance = function(instance) RecordsPanel.instance = instance end,
        create = function()
            local width = math.min(1300, getCore():getScreenWidth() - 40)
            local height = math.min(700, getCore():getScreenHeight() - 40)
            return initialise(RecordsPanel.Panel:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width,
                height
            ))
        end,
        onOpen = function() RecordsPanel.requestDates() end,
    },
    {
        key = "jimsRulesAdmin",
        isAdmOnly = true,
        getModule = function() return JimsRulesAdmin end,
        getInstance = function() return JimsRulesAdmin.instance end,
        setInstance = function(instance) JimsRulesAdmin.instance = instance end,
        create = function()
            local width = math.min(900, getCore():getScreenWidth() - 40)
            local height = math.min(700, getCore():getScreenHeight() - 40)
            return initialise(JimsRulesAdmin.Panel:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width,
                height
            ))
        end,
        onOpen = function() JimsRulesAdmin.requestRules() end,
    },
    {
        key = "trailingLights",
        isAdmOnly = true,
        getModule = function() return ParadiseZTrailingLights end,
        getInstance = function() return ParadiseZTrailingLights.instance end,
        setInstance = function(instance) ParadiseZTrailingLights.instance = instance end,
        create = function(plNum)
            plNum = plNum or 0
            local width = 276
            local height = 392
            local x = math.max(20, math.floor((getCore():getScreenWidth() - width) / 2))
            local y = math.max(20, math.floor((getCore():getScreenHeight() - height) / 2))
            return initialise(ParadiseZTrailingLightsWindow:new(x, y, width, height, plNum))
        end,
        onOpen = function(panel)
            ParadiseZTrailingLights.windows[panel.playerNum] = panel
            panel:syncFromState()
        end,
        onClose = function(panel)
            ParadiseZTrailingLights.windows[panel.playerNum] = nil
            if panel.colorPicker then
                panel.colorPicker:removeSelf()
                panel.colorPicker = nil
            end
        end,
    },
    {
        key = "clearPanel",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.Context end,
        getInstance = function() return ParadiseDev and ParadiseDev.Context and ParadiseDev.Context.clearPanel end,
        setInstance = function(instance) ParadiseDev.Context.clearPanel = instance end,
        create = function(pl)
            return initialise(ParadiseDev.Context.ClearPanel:new(pl or getPlayer()))
        end,
    },
    {
        key = "uiInspector",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.UI end,
        getInstance = function() return ParadiseDev and ParadiseDev.UI and ParadiseDev.UI.instance end,
        setInstance = function(instance) ParadiseDev.UI.instance = instance end,
        create = function()
            local bounds = ParadiseDev.UI.getPanelBounds(
                getCore():getScreenWidth(),
                getCore():getScreenHeight()
            )
            return initialise(ParadiseDev.UI.Panel:new(
                bounds.x,
                bounds.y,
                bounds.width,
                bounds.height
            ))
        end,
        onOpen = function(panel) panel:refresh() end,
    },
    {
        key = "factionManager",
        isAdmOnly = true,
        getModule = function() return FactionManager end,
        getInstance = function() return FactionManager and FactionManager.instance end,
        setInstance = function(instance) FactionManager.instance = instance end,
        create = function()
            local width = math.min(1120, getCore():getScreenWidth() - 40)
            local height = math.min(720, getCore():getScreenHeight() - 40)
            local panel = FactionManager.Panel:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width,
                height
            )
            return initialise(panel)
        end,
        onOpen = function() FactionManager.requestState() end,
    },
    {
        key = "dataCheck",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.DataCheck end,
        getInstance = function() return ParadiseDev and ParadiseDev.DataCheck and ParadiseDev.DataCheck.window end,
        setInstance = function(instance) ParadiseDev.DataCheck.window = instance end,
        create = function()
            return initialise(ParadiseDev.DataCheck.Panel:new(60, 60, 1250, 620))
        end,
        onOpen = function(panel, obj, name)
            local index = ParadiseDev.DataCheck.add(obj, name) or 1
            panel:refresh(index)
        end,
    },
    {
        key = "dataSniffer",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.Sniffer end,
        getInstance = function() return ParadiseDev and ParadiseDev.Sniffer and ParadiseDev.Sniffer.window end,
        setInstance = function(instance) ParadiseDev.Sniffer.window = instance end,
        create = function()
            local width = math.min(1360, getCore():getScreenWidth() - 40)
            local height = math.min(720, getCore():getScreenHeight() - 40)
            return initialise(ParadiseDev.Sniffer.Panel:new(
                math.max(20, math.floor((getCore():getScreenWidth() - width) / 2)),
                math.max(20, math.floor((getCore():getScreenHeight() - height) / 2)),
                width,
                height
            ))
        end,
        onOpen = function(panel, square)
            if square then
                panel:scanSquare(square)
            elseif not panel.square then
                panel:refresh()
            end
        end,
        onClose = function()
            if ParadiseDev and ParadiseDev.Sniffer then
                if ParadiseDev.Sniffer.cancelPick then
                    ParadiseDev.Sniffer.cancelPick()
                end
                if ParadiseDev.Sniffer.clearMarker then
                    ParadiseDev.Sniffer.clearMarker()
                end
            end
        end,
    },
    {
        key = "scriptDB",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.ScriptDB end,
        getInstance = function() return ParadiseDev and ParadiseDev.ScriptDB and ParadiseDev.ScriptDB.window end,
        setInstance = function(instance) ParadiseDev.ScriptDB.window = instance end,
        create = function()
            local width = math.min(1250, getCore():getScreenWidth() - 40)
            local height = math.min(720, getCore():getScreenHeight() - 40)
            return initialise(ParadiseDev.ScriptDB.Panel:new(
                math.max(20, math.floor((getCore():getScreenWidth() - width) / 2)),
                math.max(20, math.floor((getCore():getScreenHeight() - height) / 2)),
                width,
                height
            ))
        end,
        onOpen = function(panel) panel:refresh() end,
    },
    {
        key = "globalModData",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.Panels and ParadiseDev.Panels.GlobalModData end,
        getInstance = function() return ParadiseDev and ParadiseDev.Panels and ParadiseDev.Panels.globalModData end,
        setInstance = function(instance) ParadiseDev.Panels.globalModData = instance end,
        create = function()
            return initialise(ParadiseDev.Panels.GlobalModData:new(100, 100, 900, 600, "ParadiseZ Global ModData"), true)
        end,
        onOpen = function(panel) panel:populateList() end,
    },
    {
        key = "mediaSpawner",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.Panels and ParadiseDev.Panels.MediaSpawner end,
        getInstance = function() return ParadiseDev and ParadiseDev.Panels and ParadiseDev.Panels.mediaSpawner end,
        setInstance = function(instance) ParadiseDev.Panels.mediaSpawner = instance end,
        create = function()
            return initialise(ParadiseDev.Panels.MediaSpawner:new(250, 180, 620, 500))
        end,
        onOpen = function(panel)
            panel:populateCategories()
            panel:populateList()
        end,
    },
    {
        key = "modActiveCheck",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.Panels and ParadiseDev.Panels.ModActiveCheck end,
        getInstance = function() return ParadiseDev and ParadiseDev.Panels and ParadiseDev.Panels.modActiveCheck end,
        setInstance = function(instance) ParadiseDev.Panels.modActiveCheck = instance end,
        create = function()
            return initialise(ParadiseDev.Panels.ModActiveCheck:new(250, 180, 360, 150))
        end,
    },
    {
        key = "playtimeCheck",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.Panels and ParadiseDev.Panels.PlaytimeCheck end,
        getInstance = function() return ParadiseDev and ParadiseDev.Panels and ParadiseDev.Panels.playtimeCheck end,
        setInstance = function(instance) ParadiseDev.Panels.playtimeCheck = instance end,
        create = function()
            return initialise(ParadiseDev.Panels.PlaytimeCheck:new(250, 180, 400, 180))
        end,
    },
    {
        key = "playerDataSyncer",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.PlayerDataSyncer end,
        getInstance = function() return ParadiseDev and ParadiseDev.PlayerDataSyncer and ParadiseDev.PlayerDataSyncer.window end,
        setInstance = function(instance) ParadiseDev.PlayerDataSyncer.window = instance end,
        create = function()
            return initialise(ParadiseDev.PlayerDataSyncer.Panel:new(220, 180, 700, 420))
        end,
        onOpen = function() ParadiseDev.PlayerDataSyncer.requestState() end,
    },
    {
        key = "zedController",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.ZedController end,
        getInstance = function() return ParadiseDev and ParadiseDev.ZedController and ParadiseDev.ZedController.instance end,
        setInstance = function(instance) ParadiseDev.ZedController.instance = instance end,
        create = function(pl)
            local module = ParadiseDev.ZedController
            pl = pl or getPlayer()
            if not pl or not module.isAdmin(pl) then return nil end
            local core = getCore()
            local width = math.min(920, math.max(360, core:getScreenWidth() - 16))
            local height = math.min(650, math.max(280, core:getScreenHeight() - 16))
            local panel = module.Panel:new(
                math.max(8, math.floor((core:getScreenWidth() - width) / 2)),
                math.max(8, math.floor((core:getScreenHeight() - height) / 2)),
                width, height, pl)
            initialise(panel)
            return panel
        end,
        onOpen = function(panel)
            local resize = ParadiseDev.ZedController.Panel.resizeWindow
            if panel.resizeWidget then panel.resizeWidget.resizeFunction = resize end
            if panel.resizeWidget2 then panel.resizeWidget2.resizeFunction = resize end
        end,
        onClose = function(panel)
            panel:clearCursor()
            panel:clearSelection()
        end,
    },
    {
        key = "zones",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.Zones end,
        getInstance = function() return ParadiseDev and ParadiseDev.Zones and ParadiseDev.Zones.window end,
        setInstance = function(instance) ParadiseDev.Zones.window = instance end,
        create = function()
            local core = getCore()
            local width = math.min(1200, math.max(900, core:getScreenWidth() - 20))
            local height = math.min(568, math.max(480, core:getScreenHeight() - 60))
            local x = math.max(0, (getCore():getScreenWidth() - width) / 2 - 180)
            local y = math.max(0, (getCore():getScreenHeight() - height) / 2)
            return initialise(ParadiseDev.Zones.Panel:new(x, y, width, height))
        end,
        onOpen = function() ParadiseDev.Zones.send("requestAdminState") end,
        onClose = function()
            if ParadiseDev.Zones.Editor and ParadiseDev.Zones.Editor.ClosePanel then
                ParadiseDev.Zones.Editor.ClosePanel()
            end
        end,
    },
    {
        key = "zonesEditor",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.Zones and ParadiseDev.Zones.Editor end,
        getInstance = function() return ParadiseDev and ParadiseDev.Zones and ParadiseDev.Zones.editorWindow end,
        setInstance = function(instance) ParadiseDev.Zones.editorWindow = instance end,
        create = function(zoneId, parent)
            if not zoneId then return nil end
            local core = getCore()
            local width = math.min(950, math.max(860, core:getScreenWidth() - 20))
            local height = math.min(520, math.max(480, core:getScreenHeight() - 60))
            local x = math.max(0, math.min(core:getScreenWidth() - width, (getCore():getScreenWidth() - width) / 2 + 220))
            local y = math.max(0, (getCore():getScreenHeight() - height) / 2)
            return initialise(ParadiseDev.Zones.Editor:new(x, y, width, height, zoneId, parent))
        end,
        onOpen = function(panel, zoneId, parent)
            if zoneId then panel.zoneId = zoneId end
            if panel.parentWindow and panel.parentWindow ~= parent and panel.parentWindow.childEditor == panel then
                panel.parentWindow.childEditor = nil
            end
            panel.parentWindow = parent
            if parent then parent.childEditor = panel end
            local zone = ParadiseDev.Zones.zoneById(panel.zoneId)
            if zone and panel.loadZone then panel:loadZone(zone) end
        end,
        onClose = function(panel)
            if panel.parentWindow and panel.parentWindow.childEditor == panel then
                panel.parentWindow.childEditor = nil
            end
        end,
    },
    {
        key = "zonesTestRemote",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.Zones and ParadiseDev.Zones.TestRemote end,
        getInstance = function() return ParadiseDev and ParadiseDev.Zones and ParadiseDev.Zones.testWindow end,
        setInstance = function(instance) ParadiseDev.Zones.testWindow = instance end,
        create = function()
            local core = getCore()
            local width = math.min(560, math.max(520, core:getScreenWidth() - 20))
            local height = math.min(410, math.max(390, core:getScreenHeight() - 60))
            local x = math.max(0, math.min(core:getScreenWidth() - width, (getCore():getScreenWidth() - width) / 2 + 260))
            local y = math.max(0, (getCore():getScreenHeight() - height) / 2)
            return initialise(ParadiseDev.Zones.TestRemote:new(x, y, width, height))
        end,
        onOpen = function() ParadiseDev.Zones.send("requestAdminState") end,
    },
    {
        key = "poi",
        isAdmOnly = true,
        getModule = function() return ParadisePOI end,
        getInstance = function() return ParadisePOI and ParadisePOI.instance end,
        setInstance = function(instance) ParadisePOI.instance = instance end,
        create = function()
            local width, height = 960, 430
            local x = (getCore():getScreenWidth() - width) / 2
            local y = (getCore():getScreenHeight() - height) / 2
            return initialise(Paradise_POI_Manager:new(x, y, width, height))
        end,
        onOpen = function() ParadisePOI.requestSync() end,
    },
    {
        key = "poiBuilder",
        isAdmOnly = true,
        getModule = function() return ParadisePOIBuilder end,
        getInstance = function() return ParadisePOIBuilder and ParadisePOIBuilder.instance end,
        setInstance = function(instance) ParadisePOIBuilder.instance = instance end,
        create = function()
            local width = math.min(1400, getCore():getScreenWidth() - 40)
            local height = math.min(850, getCore():getScreenHeight() - 40)
            local x = math.max(20, (getCore():getScreenWidth() - width) / 2)
            local y = math.max(20, (getCore():getScreenHeight() - height) / 2)
            return initialise(ParadisePOIBuilderPanel:new(x, y, width, height))
        end,
        onOpen = function(panel)
            ParadisePOIBuilder.Client.listener = function()
                if panel and panel.refresh then panel:refresh() end
            end
            ParadisePOIBuilder.Client.requestIndex()
        end,
        onClose = function(panel)
            if panel and panel.clearPick then panel:clearPick() end
            ParadisePOIBuilder.Client.listener = nil
        end,
    },
    {
        key = "luaResetTool",
        isAdmOnly = true,
        getModule = function() return LuaResetTool end,
        getInstance = function() return LuaResetTool and LuaResetTool.window end,
        setInstance = function(instance) LuaResetTool.window = instance end,
        create = function()
            local width, height = 770, 560
            local x = math.floor((getCore():getScreenWidth() - width) / 2)
            local y = math.floor((getCore():getScreenHeight() - height) / 2)
            return initialise(LuaResetWindow:new(x, y, width, height))
        end,
        onOpen = function(panel)
            panel:setAlwaysOnTop(true)
        end,
    },
    {
        key = "waveCaster",
        isAdmOnly = true,
        getModule = function() return WaveCasterPanel end,
        getInstance = function() return WaveCasterPanel and WaveCasterPanel.instance end,
        setInstance = function(instance) WaveCasterPanel.instance = instance end,
        create = function(pl, square)
            pl = pl or getPlayer()
            if not pl then return nil end
            square = square or pl:getSquare()
            if not square then return nil end
            local width, height = 1020, 960
            local x = (getCore():getScreenWidth() - width) / 2 - 300
            local y = (getCore():getScreenHeight() - height) / 2
            return initialise(WaveCasterPanel:new(x, y, width, height, pl, square))
        end,
        onOpen = function(panel, pl, square)
            pl = pl or getPlayer()
            if not pl then return end
            square = square or pl:getSquare()
            if not square then return end
            panel.chr = pl
            panel.plNum = pl:getPlayerNum()
            panel.castX, panel.castY = square:getX(), square:getY()
            panel.selectX, panel.selectY, panel.selectZ = square:getX(), square:getY(), square:getZ()
            panel:removeMarker()
            panel:addPickMarker(square)
        end,
        onClose = function(panel)
            if panel.childEditor then
                if panel.childEditor.onCancel then
                    panel.childEditor:onCancel()
                else
                    panel.childEditor:close()
                end
                panel.childEditor = nil
            end
            panel:removeMarker()
        end,
    },
    {
        key = "jimsRules",
        isAdmOnly = false,
        getModule = function() return JimsRulesUI end,
        getInstance = function() return JimsRulesUI and JimsRulesUI.instance end,
        setInstance = function(instance) JimsRulesUI.instance = instance end,
        create = function(playerNumber, player, title, subtitle, rawRules, reviewOnly)
            if playerNumber == nil then return nil end
            local panel = JimsRulesUI:new(0, 0, getCore():getScreenWidth(), getCore():getScreenHeight(),
                playerNumber, player, title, subtitle, rawRules, reviewOnly)
            return initialise(panel)
        end,
        onOpen = function(panel, playerNumber, player, title, subtitle, rawRules, reviewOnly)
            if playerNumber ~= nil then panel.playerNumber = playerNumber end
            panel.player = player
            panel.title = tostring(title or "JIM'S PARADISE")
            panel.subtitle = tostring(subtitle or "Read the rules below before entering the world.")
            panel.rawRules = tostring(rawRules or "")
            panel.reviewOnly = reviewOnly == true
            panel.awaitingServer = false
            panel.errorMessage = nil
            if panel.rulesPanel then
                panel.rulesPanel:setText(JimsRulesUI.formatRules(panel.rawRules))
                panel.rulesPanel:paginate()
            end
            if panel.agreement then
                panel.agreement:setVisible(not panel.reviewOnly)
                panel.agreement:setSelected(1, false)
            end
            if panel.acceptButton then
                panel.acceptButton:setTitle(panel.reviewOnly and "CLOSE" or "ACCEPT AND ENTER")
                panel.acceptButton:setEnable(panel.reviewOnly)
            end
            panel:setAlwaysOnTop(true)
            panel:setWantKeyEvents(true)
            panel:setForceCursorVisible(true)

            if panel._paradiseFocusCaptured and panel._paradiseFocusPlayer ~= panel.playerNumber then
                local previousPlayer = JoypadState.players[panel._paradiseFocusPlayer + 1]
                if previousPlayer then setJoypadFocus(panel._paradiseFocusPlayer, panel.previousJoypadFocus) end
                panel._paradiseFocusCaptured = false
                panel.previousJoypadFocus = nil
            end
            if JoypadState.players[panel.playerNumber + 1] then
                if not panel._paradiseFocusCaptured then
                    panel.previousJoypadFocus = JoypadState.players[panel.playerNumber + 1].focus
                    panel._paradiseFocusCaptured = true
                    panel._paradiseFocusPlayer = panel.playerNumber
                end
                setJoypadFocus(panel.playerNumber, panel)
            end
        end,
        onClose = function(panel)
            local playerNumber = panel._paradiseFocusPlayer or panel.playerNumber
            if panel._paradiseFocusCaptured and playerNumber ~= nil and JoypadState.players[playerNumber + 1] then
                setJoypadFocus(playerNumber, panel.previousJoypadFocus)
            end
        end,
    },
    {
        key = "promoAdmin",
        isAdmOnly = true,
        getModule = function() return ParadisePromo.AdminPanel end,
        getInstance = function() return ParadisePromo.adminInstance end,
        setInstance = function(instance) ParadisePromo.adminInstance = instance end,
        create = function()
            local width, height = 700, 640
            local x = (getCore():getScreenWidth() - width) / 2
            local y = (getCore():getScreenHeight() - height) / 2
            return initialise(ParadisePromo_Admin_Manager:new(x, y, width, height))
        end,
        onOpen = function()
            sendClientCommand(getPlayer(), "ParadisePromo", "requestSync", {})
        end,
    },
    {
        key = "promoPlayer",
        isAdmOnly = false,
        getModule = function() return ParadisePromo.PlayerPanel end,
        getInstance = function() return ParadisePromo.playerInstance end,
        setInstance = function(instance) ParadisePromo.playerInstance = instance end,
        create = function()
            local width, height = 320, 150
            local x = (getCore():getScreenWidth() - width) / 2
            local y = (getCore():getScreenHeight() - height) / 2
            return initialise(ParadisePromo_Player_Panel:new(x, y, width, height))
        end,
    },
    {
        key = "themes",
        isAdmOnly = false,
        getModule = function() return ParadiseThemes end,
        getInstance = function() return ParadiseThemes and ParadiseThemes.instance or nil end,
        setInstance = function(instance) ParadiseThemes.instance = instance end,
        create = function()
            if not (ParadiseThemes and ParadiseThemes.Panel) then return nil end
            local width, height = 540, 560
            local x = (getCore():getScreenWidth() - width) / 2
            local y = (getCore():getScreenHeight() - height) / 2
            return initialise(ParadiseThemes.Panel:new(x, y, width, height))
        end,
        onOpen = function(panel)
            if panel and panel.refresh then panel:refresh() end
        end,
    },
    {
        key = "themeEditor",
        isAdmOnly = true,
        getModule = function() return ParadiseThemes and ParadiseThemes.Admin end,
        getInstance = function() return ParadiseThemes and ParadiseThemes.Admin and ParadiseThemes.Admin.instance or nil end,
        setInstance = function(instance) ParadiseThemes.Admin.instance = instance end,
        create = function()
            if not (ParadiseThemes and ParadiseThemes.Admin and ParadiseThemes.Admin.Panel) then return nil end
            local width, height = 800, 470
            local x = (getCore():getScreenWidth() - width) / 2
            local y = (getCore():getScreenHeight() - height) / 2
            return initialise(ParadiseThemes.Admin.Panel:new(x, y, width, height))
        end,
        onOpen = function(panel)
            if panel and panel.refresh then panel:refresh() end
        end,
    },
    {
        key = "paradiseManual",
        isAdmOnly = false,
        getModule = function() return ParadiseManual end,
        getInstance = function() return ParadiseManual.instance end,
        setInstance = function(instance) ParadiseManual.instance = instance end,
        create = function()
            if not ParadiseManual.Panel then return nil end
            local width, height = ParadiseManual.getSize()
            local x = math.max(20, (getCore():getScreenWidth() - width) / 2)
            local y = math.max(20, (getCore():getScreenHeight() - height) / 2)
            return initialise(ParadiseManual.Panel:new(x, y, width, height))
        end,
        onOpen = function(panel, target)
            if not panel then return end
            if target and ParadiseManual.PAGE_BY_KEY[target] then
                panel:showPanelKey(target)
            elseif panel.showSection then
                panel:showSection(target)
            end
        end,
    },
    {
        key = "mailAdmin",
        isAdmOnly = true,
        getModule = function() return ParadiseMail.AdminPanel end,
        getInstance = function() return ParadiseMail.adminInstance end,
        setInstance = function(instance) ParadiseMail.adminInstance = instance end,
        create = function()
            if not ParadiseMail_Admin_Panel then return nil end
            local width = math.min(800, getCore():getScreenWidth() - 40)
            local height = math.min(640, getCore():getScreenHeight() - 40)
            return initialise(ParadiseMail_Admin_Panel:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width, height
            ))
        end,
        onOpen = function() ParadiseMail.send("requestAdminState") end,
    },
    {
        key = "paradiseWhips",
        isAdmOnly = true,
        getModule = function() return ParadiseWhips.AdminPanel end,
        getInstance = function() return ParadiseWhips.adminInstance end,
        setInstance = function(instance) ParadiseWhips.adminInstance = instance end,
        create = function()
            if not ParadiseWhips_Admin_Panel then return nil end
            local width = math.min(1000, getCore():getScreenWidth() - 40)
            local height = math.min(700, getCore():getScreenHeight() - 40)
            return initialise(ParadiseWhips_Admin_Panel:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width, height
            ))
        end,
        onOpen = function() ParadiseWhips.send("requestState") end,
    },
    {
        key = "mailPlayer",
        isAdmOnly = false,
        getModule = function() return ParadiseMail.PlayerPanel end,
        getInstance = function() return ParadiseMail.playerInstance end,
        setInstance = function(instance) ParadiseMail.playerInstance = instance end,
        create = function()
            if not ParadiseMail_Player_Panel then return nil end
            local width = math.min(560, getCore():getScreenWidth() - 40)
            local height = math.min(420, getCore():getScreenHeight() - 40)
            return initialise(ParadiseMail_Player_Panel:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width, height
            ))
        end,
        onOpen = function() ParadiseMail.send("requestMailbox") end,
    },
    {
        key = "playerCleanup",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.PlayerCleanup end,
        getInstance = function() return ParadiseDev and ParadiseDev.PlayerCleanup and ParadiseDev.PlayerCleanup.instance end,
        setInstance = function(instance) ParadiseDev.PlayerCleanup.instance = instance end,
        create = function()
            local cleanup = ParadiseDev.PlayerCleanup
            if not cleanup.Panel or not cleanup.canOpen then return nil end
            if not cleanup.canOpen() then return nil end
            local width, height = cleanup.getSize()
            return initialise(cleanup.Panel:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width, height
            ))
        end,
        onOpen = function(panel) ParadiseDev.PlayerCleanup.open(panel) end,
    },
    {
        key = "notesAdmin",
        isAdmOnly = true,
        getModule = function() return ParadiseNotesAuditPanel end,
        getInstance = function() return ParadiseNotesAuditPanel and ParadiseNotesAuditPanel.instance or nil end,
        setInstance = function(instance) ParadiseNotesAuditPanel.instance = instance end,
        create = function()
            if not (ParadiseNotesAuditPanel and ParadiseNotesAuditPanel.Panel) then return nil end
            if not ParadiseNotesAuditPanel.canOpen() then return nil end
            local width, height = ParadiseNotesAuditPanel.getSize()
            return initialise(ParadiseNotesAuditPanel.Panel:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width, height
            ))
        end,
        onOpen = function(panel) ParadiseNotesAuditPanel.onOpen(panel) end,
    },
    {
        key = "scoreboard",
        isAdmOnly = true,
        getModule = function() return ParadiseDev and ParadiseDev.Scoreboard end,
        getInstance = function() return ParadiseDev and ParadiseDev.Scoreboard and ParadiseDev.Scoreboard.instance end,
        setInstance = function(instance) ParadiseDev.Scoreboard.instance = instance end,
        create = function()
            local width, height = 345, 360
            return initialise(ParadiseDev.Scoreboard.UI:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width, height, getPlayer()))
        end,
        onOpen = function() scoreboardUpdate() end,
    },
    {
        key = "specialEventsPlayer",
        isAdmOnly = false,
        getModule = function() return ParadiseSpecialEventsPanel end,
        getInstance = function() return ParadiseSpecialEventsPanel and ParadiseSpecialEventsPanel.instance or nil end,
        setInstance = function(instance) ParadiseSpecialEventsPanel.instance = instance end,
        create = function(plNum, character, preview)
            return ParadiseSpecialEventsPanel.create(plNum, character, preview)
        end,
        onOpen = function() ParadiseSpecialEvents.Client.request("request", {}) end,
    },
    {
        key = "specialEventsOrganizer",
        isAdmOnly = true,
        getModule = function() return ParadiseSpecialEventsOrganizer end,
        getInstance = function() return ParadiseSpecialEventsOrganizer and ParadiseSpecialEventsOrganizer.instance or nil end,
        setInstance = function(instance) ParadiseSpecialEventsOrganizer.instance = instance end,
        create = function(plNum, character)
            return ParadiseSpecialEventsOrganizer.create(plNum, character)
        end,
        onOpen = function() ParadiseSpecialEvents.Client.request("request", {}) end,
    },
    {
        key = "squadManager",
        isAdmOnly = false,
        getModule = function() return SquadManager and SquadManager.Panel end,
        getInstance = function() return SquadManager and SquadManager.Panel and SquadManager.Panel.instance end,
        setInstance = function(instance) SquadManager.Panel.instance = instance end,
        create = function()
            local panel = SquadManager and SquadManager.Panel
            if not panel or not panel.Window or type(panel.canOpen) ~= "function" then return nil end
            if not panel.canOpen() then return nil end
            local width, height = panel.getSize()
            return initialise(panel.Window:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width, height
            ))
        end,
        onOpen = function()
            SquadManager.send(SquadManager.commands.requestState)
        end,
    },
}
