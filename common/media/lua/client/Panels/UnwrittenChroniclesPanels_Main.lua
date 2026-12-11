UnwrittenChroniclesPanels = UnwrittenChroniclesPanels or {}
UnwrittenChroniclesPanels.table = UnwrittenChroniclesPanels.table or {}

require "Panels/UnwrittenChroniclesPanels_table"

local function report(message)
    print("[UnwrittenChroniclesPanels] " .. tostring(message))
end

local function isValidEntry(entry)
    return type(entry) == "table"
        and type(entry.key) == "string"
        and entry.key ~= ""
        and type(entry.getModule) == "function"
        and type(entry.getInstance) == "function"
        and type(entry.setInstance) == "function"
        and type(entry.create) == "function"
end

local function isEntryAllowed(entry)
    if not entry.isAdmOnly then return true end
    if type(entry.canOpen) == "function" then
        return entry.canOpen() == true or (UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm() or false)
    end
    return UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm() or false
end

function UnwrittenChroniclesPanels.Open(entry, ...)
    if not isEntryAllowed(entry) then
        return nil
    end

    local instance = entry.getInstance()
    local created = false
    if not instance then
        instance = entry.create(...)
        if not instance then return nil end
        entry.setInstance(instance)
        created = true
    end

    if created and instance.addToUIManager then instance:addToUIManager() end
    if instance.setVisible then instance:setVisible(true) end
    if instance.bringToTop then instance:bringToTop() end
    if entry.onOpen then entry.onOpen(instance, ...) end
    if UnwrittenChroniclesManual and UnwrittenChroniclesManual.attachHelpButton then UnwrittenChroniclesManual.attachHelpButton(instance, entry.key) end
    if UnwrittenChroniclesThemes and UnwrittenChroniclesThemes.applyPanel then UnwrittenChroniclesThemes.applyPanel(instance) end
    return instance
end

function UnwrittenChroniclesPanels.Close(entry)
    local instance = entry.getInstance()
    if not instance then return end

    entry.setInstance(nil)
    if entry.onClose then entry.onClose(instance) end
    if instance.setVisible then instance:setVisible(false) end
    if instance.removeFromUIManager then instance:removeFromUIManager() end
end

function UnwrittenChroniclesPanels.Toggle(entry, ...)
    if entry.getInstance() then
        UnwrittenChroniclesPanels.Close(entry)
        return nil
    end
    return UnwrittenChroniclesPanels.Open(entry, ...)
end

function UnwrittenChroniclesPanels.InstallEntry(entry)
    if not isValidEntry(entry) then
        report("Invalid panel registry entry")
        return false
    end

    local module = entry.getModule()
    if type(module) ~= "table" then return false end

    module.OpenPanel = function(...) return UnwrittenChroniclesPanels.Open(entry, ...) end
    module.ClosePanel = function() return UnwrittenChroniclesPanels.Close(entry) end
    module.TogglePanel = function(...) return UnwrittenChroniclesPanels.Toggle(entry, ...) end
    entry._installedModule = module
    return true
end

function UnwrittenChroniclesPanels.Install()
    local installed = 0
    local keys = {}
    for _, entry in ipairs(UnwrittenChroniclesPanels.table or {}) do
        if type(entry) ~= "table" or type(entry.key) ~= "string" or entry.key == "" then
            report("Panel registry entry is missing a key")
        elseif keys[entry.key] then
            report("Duplicate panel registry key: " .. entry.key)
        else
            keys[entry.key] = true
            if UnwrittenChroniclesPanels.InstallEntry(entry) then installed = installed + 1 end
        end
    end
    return installed
end

if Events and Events.OnGameStart then
    Events.OnGameStart.Remove(UnwrittenChroniclesPanels.Install)
    Events.OnGameStart.Add(UnwrittenChroniclesPanels.Install)
end

function UnwrittenChroniclesPanels.CloseAdminPanels()
    for _, entry in ipairs(UnwrittenChroniclesPanels.table or {}) do
        if entry.isAdmOnly and type(entry.getModule) == "function" then
            local module = entry.getModule()
            if type(module) == "table" and type(module.ClosePanel) == "function" then
                module.ClosePanel()
            end
        end
    end
end

function UnwrittenChroniclesPanels.OpenFactionManager()
    if FactionManager and FactionManager.OpenPanel then return FactionManager.OpenPanel() end
end

function UnwrittenChroniclesPanels.OpenUIInspector()
    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.UI and UnwrittenChroniclesDev.UI.OpenPanel then return UnwrittenChroniclesDev.UI.OpenPanel() end
end

function UnwrittenChroniclesPanels.OpenRulesAdmin()
    if UCRulesAdmin and UCRulesAdmin.OpenPanel then return UCRulesAdmin.OpenPanel() end
end

function UnwrittenChroniclesPanels.OpenContextMenuManager()
    if UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.ContextMenuManager and UnwrittenChroniclesRestore.ContextMenuManager.OpenPanel then
        return UnwrittenChroniclesRestore.ContextMenuManager.OpenPanel()
    end
end

function UnwrittenChroniclesPanels.OpenSafehouseAdmin(pl, targetUser)
    if UnwrittenChroniclesDev and UnwrittenChroniclesDev.SafehouseAdmin and UnwrittenChroniclesDev.SafehouseAdmin.OpenPanel then
        return UnwrittenChroniclesDev.SafehouseAdmin.OpenPanel(pl, targetUser)
    end
end
