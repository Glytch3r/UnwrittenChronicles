UnwrittenChroniclesPanels = UnwrittenChroniclesPanels or {}
UnwrittenChroniclesPromo = UnwrittenChroniclesPromo or {}
UnwrittenChroniclesPromo.AdminPanel = UnwrittenChroniclesPromo.AdminPanel or {}
UnwrittenChroniclesPromo.PlayerPanel = UnwrittenChroniclesPromo.PlayerPanel or {}
UnwrittenChroniclesZTrailingLights = UnwrittenChroniclesZTrailingLights or {}
JimsRulesAdmin = JimsRulesAdmin or {}
RecordsPanel = RecordsPanel or {}
UnwrittenChroniclesEconomy = UnwrittenChroniclesEconomy or {}
UnwrittenChroniclesAdminHub = UnwrittenChroniclesAdminHub or {}
UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.SafehouseAdmin = UnwrittenChroniclesDev.SafehouseAdmin or {}
UnwrittenChroniclesDev.PlayerCleanup = UnwrittenChroniclesDev.PlayerCleanup or {}
UnwrittenChroniclesManual = UnwrittenChroniclesManual or {}
UnwrittenChroniclesMail = UnwrittenChroniclesMail or {}
UnwrittenChroniclesMail.AdminPanel = UnwrittenChroniclesMail.AdminPanel or {}
UnwrittenChroniclesMail.PlayerPanel = UnwrittenChroniclesMail.PlayerPanel or {}
UnwrittenChroniclesWhips = UnwrittenChroniclesWhips or {}
UnwrittenChroniclesWhips.AdminPanel = UnwrittenChroniclesWhips.AdminPanel or {}
UnwrittenChroniclesNotesAuditPanel = UnwrittenChroniclesNotesAuditPanel or {}
UnwrittenChroniclesPOIBuilder = UnwrittenChroniclesPOIBuilder or {}
SquadManager = SquadManager or {}
SquadManager.Panel = SquadManager.Panel or {}
UnwrittenChroniclesSpecialEventsPanel = UnwrittenChroniclesSpecialEventsPanel or {}
UnwrittenChroniclesSpecialEventsOrganizer = UnwrittenChroniclesSpecialEventsOrganizer or {}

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

UnwrittenChroniclesPanels.table = {
    {
        key = "adminHub",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesAdminHub end,
        getInstance = function() return UnwrittenChroniclesAdminHub.instance end,
        setInstance = function(instance) UnwrittenChroniclesAdminHub.instance = instance end,
        create = function()
            if not UnwrittenChroniclesAdminHub.canOpen() then return nil end
            local width, height = UnwrittenChroniclesAdminHub.getSize()
            width = math.min(width, getCore():getScreenWidth() - 40)
            height = math.min(height, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesAdminHub.Panel:new(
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
        getModule = function() return UnwrittenChroniclesEconomy end,
        getInstance = function() return UnwrittenChroniclesEconomy.instance end,
        setInstance = function(instance) UnwrittenChroniclesEconomy.instance = instance end,
        create = function()
            if not UnwrittenChroniclesEconomy.isEnabled() then return nil end
            local width, height = math.min(1000, getCore():getScreenWidth() - 40), math.min(700, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesEconomy.Panel:new((getCore():getScreenWidth() - width) / 2, (getCore():getScreenHeight() - height) / 2, width, height))
        end,
        onOpen = function() UnwrittenChroniclesEconomy.send("requestState") end,
    },
    {
        key = "economyAccount",
        isAdmOnly = false,
        getModule = function() return UnwrittenChroniclesEconomy.AccountPanel end,
        getInstance = function() return UnwrittenChroniclesEconomy.accountPanel end,
        setInstance = function(instance) UnwrittenChroniclesEconomy.accountPanel = instance end,
        create = function(account)
            if not UnwrittenChroniclesEconomy.isEnabled() then return nil end
            local width, height = math.min(720, getCore():getScreenWidth() - 40), math.min(520, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesEconomy.AccountPanel:new((getCore():getScreenWidth() - width) / 2, (getCore():getScreenHeight() - height) / 2, width, height, account))
        end,
        onOpen = function(panel, account)
            panel:setAccount(account)
            UnwrittenChroniclesEconomy.send("requestState")
        end,
    },
    {
        key = "economyAccountBrowser",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesEconomy.AccountBrowser end,
        getInstance = function() return UnwrittenChroniclesEconomy.accountBrowser end,
        setInstance = function(instance) UnwrittenChroniclesEconomy.accountBrowser = instance end,
        create = function()
            if not UnwrittenChroniclesEconomy.isEnabled() or not UnwrittenChroniclesEconomy.canManageEconomy() then return nil end
            local width, height = math.min(960, getCore():getScreenWidth() - 40), math.min(640, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesEconomy.AccountBrowser:new((getCore():getScreenWidth() - width) / 2, (getCore():getScreenHeight() - height) / 2, width, height))
        end,
        onOpen = function() UnwrittenChroniclesEconomy.send("requestState") end,
    },
    {
        key = "unwrittenchroniclesMart",
        isAdmOnly = false,
        getModule = function() return UnwrittenChroniclesEconomy.MartPanel end,
        getInstance = function() return UnwrittenChroniclesEconomy.martInstance end,
        setInstance = function(instance) UnwrittenChroniclesEconomy.martInstance = instance end,
        create = function()
            if not UnwrittenChroniclesEconomy.isEnabled() then return nil end
            local width, height = math.min(1040, getCore():getScreenWidth() - 40), math.min(700, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesEconomy.MartPanel:new((getCore():getScreenWidth() - width) / 2, (getCore():getScreenHeight() - height) / 2, width, height))
        end,
        onOpen = function(panel, scope)
            panel:setScope(scope)
            UnwrittenChroniclesEconomy.send("requestState")
        end,
    },
    {
        key = "tradeManagement",
        isAdmOnly = false,
        getModule = function() return UnwrittenChroniclesEconomy.TradeManagementPanel end,
        getInstance = function() return UnwrittenChroniclesEconomy.tradeManagementInstance end,
        setInstance = function(instance) UnwrittenChroniclesEconomy.tradeManagementInstance = instance end,
        create = function()
            if not UnwrittenChroniclesEconomy.isEnabled() or not UnwrittenChroniclesEconomy.canManageTradeZones() then return nil end
            local width, height = math.min(1360, getCore():getScreenWidth() - 40), math.min(740, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesEconomy.TradeManagementPanel:new(
                (getCore():getScreenWidth() - width) / 2, (getCore():getScreenHeight() - height) / 2, width, height))
        end,
        onOpen = function(panel, scope)
            panel:setScope(scope)
            UnwrittenChroniclesEconomy.send("requestState")
        end,
    },
    {
        key = "economyAdmin",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesEconomy.AdminPanel end,
        getInstance = function() return UnwrittenChroniclesEconomy.adminInstance end,
        setInstance = function(instance) UnwrittenChroniclesEconomy.adminInstance = instance end,
        create = function(targetUser)
            if not UnwrittenChroniclesEconomy.isEnabled() or not UnwrittenChroniclesEconomy.canManageEconomy() then return nil end
            local width, height = math.min(1020, getCore():getScreenWidth() - 40), math.min(700, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesEconomy.AdminPanel:new((getCore():getScreenWidth() - width) / 2, (getCore():getScreenHeight() - height) / 2, width, height, targetUser))
        end,
        onOpen = function(panel, targetUser)
            panel:setTargetUsername(targetUser)
            UnwrittenChroniclesEconomy.send("requestState")
        end,
    },
    {
        key = "economyTables",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesEconomy.TablesPanel end,
        getInstance = function() return UnwrittenChroniclesEconomy.tablesPanel end,
        setInstance = function(instance) UnwrittenChroniclesEconomy.tablesPanel = instance end,
        create = function()
            if not UnwrittenChroniclesEconomy.isEnabled() or not UnwrittenChroniclesEconomy.canManageEconomy() then return nil end
            local width, height = math.min(1000, getCore():getScreenWidth() - 40), math.min(680, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesEconomy.TablesPanel:new((getCore():getScreenWidth() - width) / 2, (getCore():getScreenHeight() - height) / 2, width, height))
        end,
        onOpen = function() UnwrittenChroniclesEconomy.send("requestState") end,
    },
    {
        key = "economyLedger",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesEconomy.LedgerPanel end,
        getInstance = function() return UnwrittenChroniclesEconomy.ledgerPanel end,
        setInstance = function(instance) UnwrittenChroniclesEconomy.ledgerPanel = instance end,
        create = function()
            if not UnwrittenChroniclesEconomy.isEnabled() or not UnwrittenChroniclesEconomy.canManageEconomy() then return nil end
            local width, height = math.min(1000, getCore():getScreenWidth() - 40), math.min(700, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesEconomy.LedgerPanel:new((getCore():getScreenWidth() - width) / 2,
                (getCore():getScreenHeight() - height) / 2, width, height))
        end,
        onOpen = function(panel) panel:requestDays() end,
    },
    {
        key = "safehouseAdmin",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.SafehouseAdmin end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.SafehouseAdmin and UnwrittenChroniclesDev.SafehouseAdmin.instance end,
        setInstance = function(instance) UnwrittenChroniclesDev.SafehouseAdmin.instance = instance end,
        create = function(pl)
            pl = pl or getPlayer()
            local width = math.min(1000, getCore():getScreenWidth() - 40)
            local height = math.min(620, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesDev.SafehouseAdmin.Panel:new(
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
        getModule = function() return UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.ContextMenuManager end,
        getInstance = function() return UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.ContextMenuManager and UnwrittenChroniclesRestore.ContextMenuManager.instance end,
        setInstance = function(instance) UnwrittenChroniclesRestore.ContextMenuManager.instance = instance end,
        create = function()
            local width = math.min(900, getCore():getScreenWidth() - 40)
            local height = math.min(620, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesRestore.ContextMenuManager.Panel:new(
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
        getModule = function() return UnwrittenChroniclesZTrailingLights end,
        getInstance = function() return UnwrittenChroniclesZTrailingLights.instance end,
        setInstance = function(instance) UnwrittenChroniclesZTrailingLights.instance = instance end,
        create = function(plNum)
            plNum = plNum or 0
            local width = 276
            local height = 392
            local x = math.max(20, math.floor((getCore():getScreenWidth() - width) / 2))
            local y = math.max(20, math.floor((getCore():getScreenHeight() - height) / 2))
            return initialise(UnwrittenChroniclesZTrailingLightsWindow:new(x, y, width, height, plNum))
        end,
        onOpen = function(panel)
            UnwrittenChroniclesZTrailingLights.windows[panel.playerNum] = panel
            panel:syncFromState()
        end,
        onClose = function(panel)
            UnwrittenChroniclesZTrailingLights.windows[panel.playerNum] = nil
            if panel.colorPicker then
                panel.colorPicker:removeSelf()
                panel.colorPicker = nil
            end
        end,
    },
    {
        key = "clearPanel",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Context end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Context and UnwrittenChroniclesDev.Context.clearPanel end,
        setInstance = function(instance) UnwrittenChroniclesDev.Context.clearPanel = instance end,
        create = function(pl)
            return initialise(UnwrittenChroniclesDev.Context.ClearPanel:new(pl or getPlayer()))
        end,
    },
    {
        key = "uiInspector",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.UI end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.UI and UnwrittenChroniclesDev.UI.instance end,
        setInstance = function(instance) UnwrittenChroniclesDev.UI.instance = instance end,
        create = function()
            local bounds = UnwrittenChroniclesDev.UI.getPanelBounds(
                getCore():getScreenWidth(),
                getCore():getScreenHeight()
            )
            return initialise(UnwrittenChroniclesDev.UI.Panel:new(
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
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.DataCheck end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.DataCheck and UnwrittenChroniclesDev.DataCheck.window end,
        setInstance = function(instance) UnwrittenChroniclesDev.DataCheck.window = instance end,
        create = function()
            return initialise(UnwrittenChroniclesDev.DataCheck.Panel:new(60, 60, 1250, 620))
        end,
        onOpen = function(panel, obj, name)
            local index = UnwrittenChroniclesDev.DataCheck.add(obj, name) or 1
            panel:refresh(index)
        end,
    },
    {
        key = "dataSniffer",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Sniffer end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Sniffer and UnwrittenChroniclesDev.Sniffer.window end,
        setInstance = function(instance) UnwrittenChroniclesDev.Sniffer.window = instance end,
        create = function()
            local width = math.min(1360, getCore():getScreenWidth() - 40)
            local height = math.min(720, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesDev.Sniffer.Panel:new(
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
            if UnwrittenChroniclesDev and UnwrittenChroniclesDev.Sniffer then
                if UnwrittenChroniclesDev.Sniffer.cancelPick then
                    UnwrittenChroniclesDev.Sniffer.cancelPick()
                end
                if UnwrittenChroniclesDev.Sniffer.clearMarker then
                    UnwrittenChroniclesDev.Sniffer.clearMarker()
                end
            end
        end,
    },
    {
        key = "scriptDB",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.ScriptDB end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.ScriptDB and UnwrittenChroniclesDev.ScriptDB.window end,
        setInstance = function(instance) UnwrittenChroniclesDev.ScriptDB.window = instance end,
        create = function()
            local width = math.min(1250, getCore():getScreenWidth() - 40)
            local height = math.min(720, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesDev.ScriptDB.Panel:new(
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
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Panels and UnwrittenChroniclesDev.Panels.GlobalModData end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Panels and UnwrittenChroniclesDev.Panels.globalModData end,
        setInstance = function(instance) UnwrittenChroniclesDev.Panels.globalModData = instance end,
        create = function()
            return initialise(UnwrittenChroniclesDev.Panels.GlobalModData:new(100, 100, 900, 600, "UnwrittenChroniclesZ Global ModData"), true)
        end,
        onOpen = function(panel) panel:populateList() end,
    },
    {
        key = "mediaSpawner",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Panels and UnwrittenChroniclesDev.Panels.MediaSpawner end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Panels and UnwrittenChroniclesDev.Panels.mediaSpawner end,
        setInstance = function(instance) UnwrittenChroniclesDev.Panels.mediaSpawner = instance end,
        create = function()
            return initialise(UnwrittenChroniclesDev.Panels.MediaSpawner:new(250, 180, 620, 500))
        end,
        onOpen = function(panel)
            panel:populateCategories()
            panel:populateList()
        end,
    },
    {
        key = "modActiveCheck",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Panels and UnwrittenChroniclesDev.Panels.ModActiveCheck end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Panels and UnwrittenChroniclesDev.Panels.modActiveCheck end,
        setInstance = function(instance) UnwrittenChroniclesDev.Panels.modActiveCheck = instance end,
        create = function()
            return initialise(UnwrittenChroniclesDev.Panels.ModActiveCheck:new(250, 180, 360, 150))
        end,
    },
    {
        key = "playtimeCheck",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Panels and UnwrittenChroniclesDev.Panels.PlaytimeCheck end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Panels and UnwrittenChroniclesDev.Panels.playtimeCheck end,
        setInstance = function(instance) UnwrittenChroniclesDev.Panels.playtimeCheck = instance end,
        create = function()
            return initialise(UnwrittenChroniclesDev.Panels.PlaytimeCheck:new(250, 180, 400, 180))
        end,
    },
    {
        key = "playerDataSyncer",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.PlayerDataSyncer end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.PlayerDataSyncer and UnwrittenChroniclesDev.PlayerDataSyncer.window end,
        setInstance = function(instance) UnwrittenChroniclesDev.PlayerDataSyncer.window = instance end,
        create = function()
            return initialise(UnwrittenChroniclesDev.PlayerDataSyncer.Panel:new(220, 180, 700, 420))
        end,
        onOpen = function() UnwrittenChroniclesDev.PlayerDataSyncer.requestState() end,
    },
    {
        key = "zedController",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.ZedController end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.ZedController and UnwrittenChroniclesDev.ZedController.instance end,
        setInstance = function(instance) UnwrittenChroniclesDev.ZedController.instance = instance end,
        create = function(pl)
            local module = UnwrittenChroniclesDev.ZedController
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
            local resize = UnwrittenChroniclesDev.ZedController.Panel.resizeWindow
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
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.window end,
        setInstance = function(instance) UnwrittenChroniclesDev.Zones.window = instance end,
        create = function()
            local core = getCore()
            local width = math.min(1200, math.max(900, core:getScreenWidth() - 20))
            local height = math.min(568, math.max(480, core:getScreenHeight() - 60))
            local x = math.max(0, (getCore():getScreenWidth() - width) / 2 - 180)
            local y = math.max(0, (getCore():getScreenHeight() - height) / 2)
            return initialise(UnwrittenChroniclesDev.Zones.Panel:new(x, y, width, height))
        end,
        onOpen = function() UnwrittenChroniclesDev.Zones.send("requestAdminState") end,
        onClose = function()
            if UnwrittenChroniclesDev.Zones.Editor and UnwrittenChroniclesDev.Zones.Editor.ClosePanel then
                UnwrittenChroniclesDev.Zones.Editor.ClosePanel()
            end
        end,
    },
    {
        key = "zonesEditor",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Editor end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.editorWindow end,
        setInstance = function(instance) UnwrittenChroniclesDev.Zones.editorWindow = instance end,
        create = function(zoneId, parent)
            if not zoneId then return nil end
            local core = getCore()
            local width = math.min(950, math.max(860, core:getScreenWidth() - 20))
            local height = math.min(520, math.max(480, core:getScreenHeight() - 60))
            local x = math.max(0, math.min(core:getScreenWidth() - width, (getCore():getScreenWidth() - width) / 2 + 220))
            local y = math.max(0, (getCore():getScreenHeight() - height) / 2)
            return initialise(UnwrittenChroniclesDev.Zones.Editor:new(x, y, width, height, zoneId, parent))
        end,
        onOpen = function(panel, zoneId, parent)
            if zoneId then panel.zoneId = zoneId end
            if panel.parentWindow and panel.parentWindow ~= parent and panel.parentWindow.childEditor == panel then
                panel.parentWindow.childEditor = nil
            end
            panel.parentWindow = parent
            if parent then parent.childEditor = panel end
            local zone = UnwrittenChroniclesDev.Zones.zoneById(panel.zoneId)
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
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.TestRemote end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.testWindow end,
        setInstance = function(instance) UnwrittenChroniclesDev.Zones.testWindow = instance end,
        create = function()
            local core = getCore()
            local width = math.min(560, math.max(520, core:getScreenWidth() - 20))
            local height = math.min(410, math.max(390, core:getScreenHeight() - 60))
            local x = math.max(0, math.min(core:getScreenWidth() - width, (getCore():getScreenWidth() - width) / 2 + 260))
            local y = math.max(0, (getCore():getScreenHeight() - height) / 2)
            return initialise(UnwrittenChroniclesDev.Zones.TestRemote:new(x, y, width, height))
        end,
        onOpen = function() UnwrittenChroniclesDev.Zones.send("requestAdminState") end,
    },
    {
        key = "poi",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesPOI end,
        getInstance = function() return UnwrittenChroniclesPOI and UnwrittenChroniclesPOI.instance end,
        setInstance = function(instance) UnwrittenChroniclesPOI.instance = instance end,
        create = function()
            local width, height = 960, 430
            local x = (getCore():getScreenWidth() - width) / 2
            local y = (getCore():getScreenHeight() - height) / 2
            return initialise(UnwrittenChronicles_POI_Manager:new(x, y, width, height))
        end,
        onOpen = function() UnwrittenChroniclesPOI.requestSync() end,
    },
    {
        key = "poiBuilder",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesPOIBuilder end,
        getInstance = function() return UnwrittenChroniclesPOIBuilder and UnwrittenChroniclesPOIBuilder.instance end,
        setInstance = function(instance) UnwrittenChroniclesPOIBuilder.instance = instance end,
        create = function()
            local width = math.min(1400, getCore():getScreenWidth() - 40)
            local height = math.min(850, getCore():getScreenHeight() - 40)
            local x = math.max(20, (getCore():getScreenWidth() - width) / 2)
            local y = math.max(20, (getCore():getScreenHeight() - height) / 2)
            return initialise(UnwrittenChroniclesPOIBuilderPanel:new(x, y, width, height))
        end,
        onOpen = function(panel)
            UnwrittenChroniclesPOIBuilder.Client.listener = function()
                if panel and panel.refresh then panel:refresh() end
            end
            UnwrittenChroniclesPOIBuilder.Client.requestIndex()
        end,
        onClose = function(panel)
            if panel and panel.clearPick then panel:clearPick() end
            UnwrittenChroniclesPOIBuilder.Client.listener = nil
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
            panel.title = tostring(title or "UNWRITTEN CHRONICLES")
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

            if panel._unwrittenchroniclesFocusCaptured and panel._unwrittenchroniclesFocusPlayer ~= panel.playerNumber then
                local previousPlayer = JoypadState.players[panel._unwrittenchroniclesFocusPlayer + 1]
                if previousPlayer then setJoypadFocus(panel._unwrittenchroniclesFocusPlayer, panel.previousJoypadFocus) end
                panel._unwrittenchroniclesFocusCaptured = false
                panel.previousJoypadFocus = nil
            end
            if JoypadState.players[panel.playerNumber + 1] then
                if not panel._unwrittenchroniclesFocusCaptured then
                    panel.previousJoypadFocus = JoypadState.players[panel.playerNumber + 1].focus
                    panel._unwrittenchroniclesFocusCaptured = true
                    panel._unwrittenchroniclesFocusPlayer = panel.playerNumber
                end
                setJoypadFocus(panel.playerNumber, panel)
            end
        end,
        onClose = function(panel)
            local playerNumber = panel._unwrittenchroniclesFocusPlayer or panel.playerNumber
            if panel._unwrittenchroniclesFocusCaptured and playerNumber ~= nil and JoypadState.players[playerNumber + 1] then
                setJoypadFocus(playerNumber, panel.previousJoypadFocus)
            end
        end,
    },
    {
        key = "promoAdmin",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesPromo.AdminPanel end,
        getInstance = function() return UnwrittenChroniclesPromo.adminInstance end,
        setInstance = function(instance) UnwrittenChroniclesPromo.adminInstance = instance end,
        create = function()
            local width, height = 700, 640
            local x = (getCore():getScreenWidth() - width) / 2
            local y = (getCore():getScreenHeight() - height) / 2
            return initialise(UnwrittenChroniclesPromo_Admin_Manager:new(x, y, width, height))
        end,
        onOpen = function()
            sendClientCommand(getPlayer(), "UnwrittenChroniclesPromo", "requestSync", {})
        end,
    },
    {
        key = "promoPlayer",
        isAdmOnly = false,
        getModule = function() return UnwrittenChroniclesPromo.PlayerPanel end,
        getInstance = function() return UnwrittenChroniclesPromo.playerInstance end,
        setInstance = function(instance) UnwrittenChroniclesPromo.playerInstance = instance end,
        create = function()
            local width, height = 320, 150
            local x = (getCore():getScreenWidth() - width) / 2
            local y = (getCore():getScreenHeight() - height) / 2
            return initialise(UnwrittenChroniclesPromo_Player_Panel:new(x, y, width, height))
        end,
    },
    {
        key = "themes",
        isAdmOnly = false,
        getModule = function() return UnwrittenChroniclesThemes end,
        getInstance = function() return UnwrittenChroniclesThemes and UnwrittenChroniclesThemes.instance or nil end,
        setInstance = function(instance) UnwrittenChroniclesThemes.instance = instance end,
        create = function()
            if not (UnwrittenChroniclesThemes and UnwrittenChroniclesThemes.Panel) then return nil end
            local width, height = 540, 560
            local x = (getCore():getScreenWidth() - width) / 2
            local y = (getCore():getScreenHeight() - height) / 2
            return initialise(UnwrittenChroniclesThemes.Panel:new(x, y, width, height))
        end,
        onOpen = function(panel)
            if panel and panel.refresh then panel:refresh() end
        end,
    },
    {
        key = "themeEditor",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesThemes and UnwrittenChroniclesThemes.Admin end,
        getInstance = function() return UnwrittenChroniclesThemes and UnwrittenChroniclesThemes.Admin and UnwrittenChroniclesThemes.Admin.instance or nil end,
        setInstance = function(instance) UnwrittenChroniclesThemes.Admin.instance = instance end,
        create = function()
            if not (UnwrittenChroniclesThemes and UnwrittenChroniclesThemes.Admin and UnwrittenChroniclesThemes.Admin.Panel) then return nil end
            local width, height = 800, 470
            local x = (getCore():getScreenWidth() - width) / 2
            local y = (getCore():getScreenHeight() - height) / 2
            return initialise(UnwrittenChroniclesThemes.Admin.Panel:new(x, y, width, height))
        end,
        onOpen = function(panel)
            if panel and panel.refresh then panel:refresh() end
        end,
    },
    {
        key = "unwrittenchroniclesManual",
        isAdmOnly = false,
        getModule = function() return UnwrittenChroniclesManual end,
        getInstance = function() return UnwrittenChroniclesManual.instance end,
        setInstance = function(instance) UnwrittenChroniclesManual.instance = instance end,
        create = function()
            if not UnwrittenChroniclesManual.Panel then return nil end
            local width, height = UnwrittenChroniclesManual.getSize()
            local x = math.max(20, (getCore():getScreenWidth() - width) / 2)
            local y = math.max(20, (getCore():getScreenHeight() - height) / 2)
            return initialise(UnwrittenChroniclesManual.Panel:new(x, y, width, height))
        end,
        onOpen = function(panel, target)
            if not panel then return end
            if target and UnwrittenChroniclesManual.PAGE_BY_KEY[target] then
                panel:showPanelKey(target)
            elseif panel.showSection then
                panel:showSection(target)
            end
        end,
    },
    {
        key = "mailAdmin",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesMail.AdminPanel end,
        getInstance = function() return UnwrittenChroniclesMail.adminInstance end,
        setInstance = function(instance) UnwrittenChroniclesMail.adminInstance = instance end,
        create = function()
            if not UnwrittenChroniclesMail_Admin_Panel then return nil end
            local width = math.min(800, getCore():getScreenWidth() - 40)
            local height = math.min(640, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesMail_Admin_Panel:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width, height
            ))
        end,
        onOpen = function() UnwrittenChroniclesMail.send("requestAdminState") end,
    },
    {
        key = "unwrittenchroniclesWhips",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesWhips.AdminPanel end,
        getInstance = function() return UnwrittenChroniclesWhips.adminInstance end,
        setInstance = function(instance) UnwrittenChroniclesWhips.adminInstance = instance end,
        create = function()
            if not UnwrittenChroniclesWhips_Admin_Panel then return nil end
            local width = math.min(1000, getCore():getScreenWidth() - 40)
            local height = math.min(700, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesWhips_Admin_Panel:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width, height
            ))
        end,
        onOpen = function() UnwrittenChroniclesWhips.send("requestState") end,
    },
    {
        key = "mailPlayer",
        isAdmOnly = false,
        getModule = function() return UnwrittenChroniclesMail.PlayerPanel end,
        getInstance = function() return UnwrittenChroniclesMail.playerInstance end,
        setInstance = function(instance) UnwrittenChroniclesMail.playerInstance = instance end,
        create = function()
            if not UnwrittenChroniclesMail_Player_Panel then return nil end
            local width = math.min(560, getCore():getScreenWidth() - 40)
            local height = math.min(420, getCore():getScreenHeight() - 40)
            return initialise(UnwrittenChroniclesMail_Player_Panel:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width, height
            ))
        end,
        onOpen = function() UnwrittenChroniclesMail.send("requestMailbox") end,
    },
    {
        key = "playerCleanup",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.PlayerCleanup end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.PlayerCleanup and UnwrittenChroniclesDev.PlayerCleanup.instance end,
        setInstance = function(instance) UnwrittenChroniclesDev.PlayerCleanup.instance = instance end,
        create = function()
            local cleanup = UnwrittenChroniclesDev.PlayerCleanup
            if not cleanup.Panel or not cleanup.canOpen then return nil end
            if not cleanup.canOpen() then return nil end
            local width, height = cleanup.getSize()
            return initialise(cleanup.Panel:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width, height
            ))
        end,
        onOpen = function(panel) UnwrittenChroniclesDev.PlayerCleanup.open(panel) end,
    },
    {
        key = "notesAdmin",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesNotesAuditPanel end,
        getInstance = function() return UnwrittenChroniclesNotesAuditPanel and UnwrittenChroniclesNotesAuditPanel.instance or nil end,
        setInstance = function(instance) UnwrittenChroniclesNotesAuditPanel.instance = instance end,
        create = function()
            if not (UnwrittenChroniclesNotesAuditPanel and UnwrittenChroniclesNotesAuditPanel.Panel) then return nil end
            if not UnwrittenChroniclesNotesAuditPanel.canOpen() then return nil end
            local width, height = UnwrittenChroniclesNotesAuditPanel.getSize()
            return initialise(UnwrittenChroniclesNotesAuditPanel.Panel:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width, height
            ))
        end,
        onOpen = function(panel) UnwrittenChroniclesNotesAuditPanel.onOpen(panel) end,
    },
    {
        key = "scoreboard",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Scoreboard end,
        getInstance = function() return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Scoreboard and UnwrittenChroniclesDev.Scoreboard.instance end,
        setInstance = function(instance) UnwrittenChroniclesDev.Scoreboard.instance = instance end,
        create = function()
            local width, height = 345, 360
            return initialise(UnwrittenChroniclesDev.Scoreboard.UI:new(
                math.max(20, (getCore():getScreenWidth() - width) / 2),
                math.max(20, (getCore():getScreenHeight() - height) / 2),
                width, height, getPlayer()))
        end,
        onOpen = function() scoreboardUpdate() end,
    },
    {
        key = "specialEventsPlayer",
        isAdmOnly = false,
        getModule = function() return UnwrittenChroniclesSpecialEventsPanel end,
        getInstance = function() return UnwrittenChroniclesSpecialEventsPanel and UnwrittenChroniclesSpecialEventsPanel.instance or nil end,
        setInstance = function(instance) UnwrittenChroniclesSpecialEventsPanel.instance = instance end,
        create = function(plNum, character, preview)
            return UnwrittenChroniclesSpecialEventsPanel.create(plNum, character, preview)
        end,
        onOpen = function() UnwrittenChroniclesSpecialEvents.Client.request("request", {}) end,
    },
    {
        key = "specialEventsOrganizer",
        isAdmOnly = true,
        getModule = function() return UnwrittenChroniclesSpecialEventsOrganizer end,
        getInstance = function() return UnwrittenChroniclesSpecialEventsOrganizer and UnwrittenChroniclesSpecialEventsOrganizer.instance or nil end,
        setInstance = function(instance) UnwrittenChroniclesSpecialEventsOrganizer.instance = instance end,
        create = function(plNum, character)
            return UnwrittenChroniclesSpecialEventsOrganizer.create(plNum, character)
        end,
        onOpen = function() UnwrittenChroniclesSpecialEvents.Client.request("request", {}) end,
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
