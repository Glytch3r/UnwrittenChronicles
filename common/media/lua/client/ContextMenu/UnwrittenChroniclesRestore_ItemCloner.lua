UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}
UnwrittenChroniclesCloner = UnwrittenChroniclesCloner or {}

local function labelPrompt(title, callback)
    local modal = ISTextBox:new(300, 150, 300, 150, title, "", UnwrittenChroniclesCloner, callback, nil)
    modal:initialise(); modal:addToUIManager(); modal:bringToTop()
end

function UnwrittenChroniclesCloner.onLabel(target, button)
    if button.internal == "OK" then UnwrittenChroniclesCloner.submitRecord(target.entry:getText(), false) end
end

function UnwrittenChroniclesCloner.inventoryContext(playerNum, context, items)
    local player = getSpecificPlayer(playerNum)
    if not player or not UnwrittenChroniclesRestore.isAdm or not UnwrittenChroniclesRestore.isAdm(player) then return end
    local selected = {}
    for _, entry in ipairs(items or {}) do
        local item = entry.items and entry.items[1] or entry
        if instanceof(item, "InventoryItem") then selected[#selected + 1] = { item = item, location = "inventory" } end
    end
    if #selected == 0 then return end
    local root = context:addOption("Record UnwrittenChronicles Loadout", nil, function()
        UnwrittenChroniclesCloner.pendingItems = selected
        labelPrompt("Record Loadout", UnwrittenChroniclesCloner.onLabel)
    end)
    if UnwrittenChroniclesRestore.ContextMenuManager then
        UnwrittenChroniclesRestore.ContextMenuManager.registerParent("inventory", "Item Cloner", context, root)
    end
end

function UnwrittenChroniclesCloner.addTargetOption(context, target)
    context:addOption("UnwrittenChronicles Loadout Record", target, UnwrittenChroniclesCloner.openPanel, target)
    context:addOption("Record Target Inventory", target, function(targ)
        UnwrittenChroniclesCloner.pendingTarget = targ:getUsername()
        labelPrompt("Record Target Inventory", function(box, button)
        if button.internal == "OK" then sendClientCommand(getPlayer(), UnwrittenChroniclesCloner.module, "recordTarget", { username = UnwrittenChroniclesCloner.pendingTarget, key = box.entry:getText() }) end
        end)
    end)
end

Events.OnFillInventoryObjectContextMenu.Remove(UnwrittenChroniclesCloner.inventoryContext)
Events.OnFillInventoryObjectContextMenu.Add(UnwrittenChroniclesCloner.inventoryContext)

UnwrittenChroniclesCloner.LoadoutPanel = ISCollapsableWindow:derive("UnwrittenChroniclesCloner.LoadoutPanel")
UnwrittenChroniclesCloner.panels = UnwrittenChroniclesCloner.panels or {}
function UnwrittenChroniclesCloner.LoadoutPanel:createChildren()
    ISCollapsableWindow.createChildren(self)
    self.list = ISScrollingListBox:new(12, self:titleBarHeight() + 12, self.width - 24, self.height - 80)
    self.list:initialise(); self.list:instantiate(); self:addChild(self.list)
    self.spawn = ISButton:new(12, self.height - 56, 110, 26, "Spawn", self, function() local e = self.list.items[self.list.selected]; if e then UnwrittenChroniclesCloner.cloneRecord(e.item, self.owner, self.targetUsername) end end)
    self.spawn:initialise(); self.spawn:instantiate(); self:addChild(self.spawn)
    self.delete = ISButton:new(130, self.height - 56, 110, 26, "Delete", self, function() local e = self.list.items[self.list.selected]; if e then sendClientCommand(getPlayer(), UnwrittenChroniclesCloner.module, "delete", { owner = self.owner, recordkey = e.item }) end; self:populate() end)
    self.delete:initialise(); self.delete:instantiate(); self:addChild(self.delete)
    self:populate()
end
function UnwrittenChroniclesCloner.LoadoutPanel:populate()
    self.list:clear()
    local records = UnwrittenChroniclesCloner.remoteRecords and UnwrittenChroniclesCloner.remoteRecords[self.owner] or UnwrittenChroniclesCloner.getRecords(self.owner)
    for key in pairs(records) do self.list:addItem(key, key) end
end
function UnwrittenChroniclesCloner.LoadoutPanel:close()
    ISCollapsableWindow.close(self)
    if UnwrittenChroniclesCloner.panels[self.owner] == self then UnwrittenChroniclesCloner.panels[self.owner] = nil end
end
function UnwrittenChroniclesCloner.openPanel(target)
    if not UnwrittenChroniclesRestore.isAdm or not UnwrittenChroniclesRestore.isAdm(getPlayer()) then return end
    target = target or getPlayer()
    local owner = UnwrittenChroniclesCloner.ownerKey(target)
    local existing = UnwrittenChroniclesCloner.panels[owner]
    if existing then existing:setVisible(true); existing:bringToTop(); existing:populate(); return end
    local panel = UnwrittenChroniclesCloner.LoadoutPanel:new(300, 180, 420, 320)
    panel.owner = owner
    panel.targetUsername = target.getUsername and target:getUsername() or tostring(target)
    panel.title = "UnwrittenChronicles Loadout Record - " .. tostring(target.getUsername and target:getUsername() or target)
    panel:initialise(); if UnwrittenChroniclesThemes and UnwrittenChroniclesThemes.applyPanel then UnwrittenChroniclesThemes.applyPanel(panel) end; panel:addToUIManager(); UnwrittenChroniclesCloner.panels[owner] = panel
    if owner ~= UnwrittenChroniclesCloner.ownerKey(getPlayer()) then sendClientCommand(getPlayer(), UnwrittenChroniclesCloner.module, "fetch", { owner = owner }) end
end

function UnwrittenChroniclesCloner.onServerCommand(module, command, args)
    if module ~= UnwrittenChroniclesCloner.module or command ~= "records" or not args then return end
    UnwrittenChroniclesCloner.remoteRecords = UnwrittenChroniclesCloner.remoteRecords or {}
    UnwrittenChroniclesCloner.remoteRecords[args.owner] = args.records or {}
    if UnwrittenChroniclesCloner.panels[args.owner] then UnwrittenChroniclesCloner.panels[args.owner]:populate() end
end
Events.OnServerCommand.Remove(UnwrittenChroniclesCloner.onServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesCloner.onServerCommand)
