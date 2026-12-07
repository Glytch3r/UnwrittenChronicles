require "ISUI/ISCollapsableWindow"
require "ISUI/ISPanel"
require "ISUI/ISButton"
require "ISUI/ISLabel"
require "ISUI/ISScrollingListBox"
require "ISUI/ISComboBox"
require "ISUI/ISTextEntryBox"
require "ISUI/ISTickBox"
require "RadioCom/ISUIRadio/ISSliderPanel"
require "ISUI/ISModalDialog"
require "ISUI/ISTextBox"

local function ensurePanelsMain()
    if UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Open then return true end
    local ok = pcall(require, "Panels/UnwrittenChroniclesPanels_Main")
    return ok and UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Open == true
end

UnwrittenChroniclesWhips = UnwrittenChroniclesWhips or {}
UnwrittenChroniclesWhips.AdminPanel = UnwrittenChroniclesWhips.AdminPanel or {}
UnwrittenChroniclesWhips.adminData = UnwrittenChroniclesWhips.adminData or { whips = {}, scripts = {} }
UnwrittenChroniclesWhips_Admin_Panel = ISCollapsableWindow:derive("UnwrittenChroniclesWhips_Admin_Panel")

local Whips = UnwrittenChroniclesWhips
local Panel = UnwrittenChroniclesWhips_Admin_Panel
local pages = { "Parts", "Appearance", "Engine and doors", "Containers", "Vehicle ModData", "Part ModData" }

function Whips.send(command, args)
    sendClientCommand(getSpecificPlayer(0), Whips.module, command, args or {})
end

function Whips.onServerCommand(module, command, args)
    if module ~= Whips.module then return end
    args = type(args) == "table" and args or {}
    if command == "state" then
        Whips.adminData = Whips.adminData or { whips = {}, scripts = {} }
        if args.whips then Whips.adminData.whips = args.whips end
        if args.scripts then Whips.adminData.scripts = args.scripts end
        if args.capture then
            Whips.adminData.capture = args.capture
            if Whips.adminInstance then Whips.adminInstance:loadCapture(args.capture) end
        elseif Whips.adminInstance then
            Whips.adminInstance:refreshFromData()
        end
    elseif command == "result" and Whips.adminInstance then
        Whips.adminInstance:setStatus(args.ok == true and (args.action == "capture" and "Vehicle captured" or "Done") or (tostring(args.error or "Action failed")), args.ok == true)
    end
end
Events.OnServerCommand.Remove(Whips.onServerCommand)
Events.OnServerCommand.Add(Whips.onServerCommand)

function Panel:new(x, y, width, height)
    local obj = ISCollapsableWindow:new(x, y, width, height)
    setmetatable(obj, self)
    self.__index = self
    obj.title = "Whips"
    obj.minimumWidth, obj.minimumHeight = 860, 580
    obj.resizable = true
    obj.whip = nil
    obj.metadata = nil
    obj.selectedId = nil
    obj.partSliders = {}
    return obj
end

function Panel:createChildren()
    ISCollapsableWindow.createChildren(self)
    self:setResizable(true)
    local th, leftX, leftW = self:titleBarHeight(), 12, 218
    self:addLabel("Saved Whips", leftX, th + 10)
    self.whipList = ISScrollingListBox:new(leftX, th + 30, leftW, self.height - th - 160)
    self.whipList:initialise()
    self:addChild(self.whipList)
    self:addButton("Load", leftX, self.height - 116, 64, "loadWhip")
    self:addButton("Spawn", leftX + 70, self.height - 116, 66, "spawnWhip")
    self:addButton("Delete", leftX + 142, self.height - 116, 64, "deleteWhip")
    self:addButton("Rename", leftX, self.height - 84, 64, "renameWhip")
    self:addButton("Capture Vehicle", leftX + 70, self.height - 84, 100, "captureCurrent")
    self:addButton("Exit", leftX + 174, self.height - 84, 64, "exit")

    local x = leftX + leftW + 14
    local right = self.width - 14
    self:addLabel("Vehicle script", x, th + 10)
    self.scriptCombo = ISComboBox:new(x, th + 28, right - x, 22)
    self.scriptCombo:initialise()
    self.scriptCombo:setOnChange(self, Panel.onScriptSelect)
    self:addChild(self.scriptCombo)
    self:addLabel("Whip name", x, th + 58)
    self.nameEntry = ISTextEntryBox:new("", x, th + 76, 250, 22)
    self.nameEntry:initialise()
    self:addChild(self.nameEntry)
    self.genericBox = ISTickBox:new(x + 270, th + 76, right - x - 270, 24, "Generic (retain state, randomize spawn)", self, Panel.onGeneric)
    self.genericBox:initialise()
    self.genericBox:setSelected(1, false)
    self:addChild(self.genericBox)
    self.statusLabel = self:addLabel("", x, th + 104, right - x)

    self:addLabel("Construction", x, th + 130)
    self.pageCombo = ISComboBox:new(x + 96, th + 126, 220, 22)
    self.pageCombo:initialise()
    for _, page in ipairs(pages) do self.pageCombo:addOption(page) end
    self.pageCombo.selected = 1
    self.pageCombo:setOnChange(self, function(target) target:rebuildEditor() end)
    self:addChild(self.pageCombo)

    self.editor = ISPanel:new(x, th + 158, right - x, self.height - th - 294)
    self.editor:initialise()
    self.editor:addScrollBars()
    self.editor:setScrollChildren(true)
    self.editor.doStencilRender = true
    self.editor.onMouseWheel = function(editor, delta)
        editor:setYScroll(editor:getYScroll() - delta * 32)
        return true
    end
    self.editor.prerender = function(editor)
        editor:setStencilRect(0, 0, editor:getWidth(), editor:getHeight())
        ISPanel.prerender(editor)
    end
    self.editor.render = function(editor)
        ISPanel.render(editor)
        editor:clearStencilRect()
    end
    self:addChild(self.editor)
    self.partSliders = {}
    local y = self.height - 124
    self:addButton("Save Whip", x, y, 96, "save")
    self:addButton("Overwrite", x + 104, y, 96, "overwrite")
    self:addButton("Spawn Whip", x + 208, y, 104, "spawn")
    self:addButton("Refresh", right - 84, y, 84, "refresh")
    self:refreshFromData()
end

function Panel:addLabel(text, x, y, width)
    local label = ISLabel:new(x, y, 16, text, 0.85, 0.85, 0.85, 1, UIFont.Small, true)
    label.width = width or 150
    label:initialise()
    self:addChild(label)
    return label
end

function Panel:addButton(text, x, y, width, action)
    local button = ISButton:new(x, y, width, 24, text, self, Panel.onButtonClick)
    button.internal = action
    button:initialise()
    self:addChild(button)
    return button
end

function Panel:editorLabel(text, x, y, width)
    local label = ISLabel:new(x, y, 16, text, 0.8, 0.8, 0.8, 1, UIFont.Small, true)
    label.width = width or 110
    label:initialise()
    self.editor:addChild(label)
    return label
end

function Panel:editorEntry(label, value, x, y, width, callback)
    self:editorLabel(label, x, y + 4, width)
    local entry = ISTextEntryBox:new(label, x + width, y, 92, 22)
    entry:setText(tostring(value or ""))
    entry:initialise()
    entry.target = self
    entry.onTextChangeFunction = function(target, changed) callback(changed) end
    self.editor:addChild(entry)
    return entry
end

function Panel:editorCheck(label, value, x, y, callback)
    local box = ISTickBox:new(x, y, 150, 22, label, self, function(target, index, selected) callback(target, selected) end)
    box:setSelected(1, value == true)
    box:initialise()
    self.editor:addChild(box)
    return box
end

function Panel:setStatus(text, ok)
    if not self.statusLabel then return end
    self.statusLabel:setName(tostring(text))
    self.statusLabel:setColor(ok == false and 1 or 0.65, ok == true and 0.85 or 0.65, ok == true and 0.35 or 0.65, 1)
end

function Panel:clearEditor()
    self.editor:clearChildren()
    self.editor:addScrollBars()
    self.editor:setYScroll(0)
    self.editorContentHeight = self.editor.height
    self.partSliders = {}
    self.modDataEntry = nil
    self.modDataTarget = nil
end

function Panel:findMetadata(name)
    for _, metadata in ipairs(Whips.adminData.scripts or {}) do
        if metadata.name == name then return metadata end
    end
    return nil
end

function Panel:refreshFromData()
    if not self.whipList then return end
    local selected = self:selectedWhip()
    self.whipList:clear()
    local whips = {}
    for _, whip in ipairs(Whips.adminData.whips or {}) do whips[#whips + 1] = whip end
    table.sort(whips, function(a, b) return tostring(a.name or ""):lower() < tostring(b.name or ""):lower() end)
    self.whips = whips
    for index, whip in ipairs(whips) do
        self.whipList:addItem(tostring(whip.name or "?"), whip)
        if selected and (whip == selected or selected.id ~= nil and whip.id == selected.id) then self.whipList.selected = index end
    end
    if self.scriptCombo then
        self.scriptCombo:clear()
        self.scriptOptions = {}
        local selected = self.whip and self.whip.script
        for _, metadata in ipairs(Whips.adminData.scripts or {}) do
            self.scriptCombo:addOption(metadata.name)
            self.scriptOptions[#self.scriptOptions + 1] = metadata
            if metadata.name == selected then self.scriptCombo.selected = #self.scriptOptions end
        end
        if self.scriptCombo.selected == 0 and #self.scriptOptions > 0 then self.scriptCombo.selected = 1 end
    end
    if self.whip then self:rebuildEditor() end
end

function Panel.onScriptSelect(target)
    target.metadata = target.scriptOptions and target.scriptOptions[target.scriptCombo.selected]
    target.selectedId = nil
    target.whip = Whips.buildDraft(target.metadata, target.nameEntry:getText(), false)
    target.genericBox:setSelected(1, false)
    target:rebuildEditor()
end

function Panel:loadCapture(capture)
    self.metadata = self:findMetadata(capture.script)
    self.whip = Whips.copy(capture)
    self.whip.name = ""
    self.whip.generic = false
    self.selectedId = nil
    self:refreshFromData()
    self:rebuildEditor()
end

function Panel:selectedWhip()
    local item = self.whipList.selected > 0 and self.whipList.items[self.whipList.selected] or nil
    return item and item.item or nil
end

function Panel:loadWhip()
    local whip = self:selectedWhip()
    if not whip then self:setStatus("Select a saved Whip", false) return end
    self.whip = Whips.copy(whip)
    self.selectedId = whip.id
    self.metadata = self:findMetadata(whip.script)
    self.nameEntry:setText(whip.name or "")
    self.genericBox:setSelected(1, whip.generic == true)
    self:refreshFromData()
    self:rebuildEditor()
    self:setStatus("Loaded " .. tostring(whip.name), true)
end

function Panel:rebuildEditor()
    self:clearEditor()
    if not self.whip then self:editorLabel("Select a vehicle script", 0, 0) return end
    local page = pages[self.pageCombo.selected] or pages[1]
    if page == "Parts" then self:buildPartsEditor()
    elseif page == "Appearance" then self:buildAppearanceEditor()
    elseif page == "Engine and doors" then self:buildEngineEditor()
    elseif page == "Containers" then self:buildContainersEditor()
    elseif page == "Vehicle ModData" then self:buildModDataEditor(self.whip.state.modData)
    else self:buildPartModDataEditor() end
    self.editor:setScrollHeight(math.max(self.editor.height, self.editorContentHeight or self.editor.height))
    self.editor:updateScrollbars()
end

function Panel:buildPartsEditor()
    local partIds = {}
    for partId in pairs(self.whip.state.parts) do partIds[#partIds + 1] = partId end
    table.sort(partIds)
    local y = 0
    for _, partId in ipairs(partIds) do
        local metadata = self.metadata and self.metadata.parts and self.metadata.parts[partId]
        local data = self.whip.state.parts[partId]
        self:editorLabel(partId, 0, y + 5, 170)
        if metadata and metadata.removable then
            local slider = ISSliderPanel:new(176, y, math.max(160, self.editor.width - 330), 20, self, Panel.onPartCondition)
            slider:setValues(0, 100, 1, 10)
            slider.partId = partId
            slider:setCurrentValue(data.condition, true)
            slider:initialise()
            slider.conditionLabel = self:editorLabel("Condition " .. tostring(data.condition), self.editor.width - 145, y + 5, 145)
            self.editor:addChild(slider)
            self.partSliders[#self.partSliders + 1] = slider
        else
            self:editorLabel("Permanent part: " .. tostring(data.condition) .. "%", 176, y + 5, self.editor.width - 180)
        end
        y = y + 26
    end
    self.editorContentHeight = y
end

function Panel.onPartCondition(target, value, slider)
    local data = target.whip and slider and target.whip.state.parts[slider.partId]
    if not data then return end
    data.condition = math.floor(value)
    data.missing = data.condition == 0
    if data.missing then data.installedItem = nil end
    if slider.conditionLabel then slider.conditionLabel:setName("Condition " .. tostring(data.condition)) end
end

function Panel:buildAppearanceEditor()
    local appearance = self.whip.state.appearance
    local color = appearance.color
    appearance.blood = type(appearance.blood) == "table" and appearance.blood or {}
    for _, side in ipairs({ "Front", "Rear", "Left", "Right" }) do
        if appearance.blood[side] == nil then appearance.blood[side] = 0 end
    end
    self:editorEntry("Hue", color.hue, 0, 0, 110, function(entry) color.hue = tonumber(entry:getText()) or 0 end)
    self:editorEntry("Saturation", color.saturation, 220, 0, 110, function(entry) color.saturation = tonumber(entry:getText()) or 0 end)
    self:editorEntry("Value", color.value, 440, 0, 110, function(entry) color.value = tonumber(entry:getText()) or 1 end)
    self:editorEntry("Skin index", appearance.skinIndex, 0, 32, 110, function(entry) appearance.skinIndex = tonumber(entry:getText()) or 0 end)
    self:editorEntry("Rust", appearance.rust, 220, 32, 110, function(entry) appearance.rust = tonumber(entry:getText()) or 0 end)
    local y = 72
    for _, side in ipairs({ "Front", "Rear", "Left", "Right" }) do
        self:editorEntry(side .. " blood", appearance.blood[side], 0, y, 110, function(entry) appearance.blood[side] = tonumber(entry:getText()) or 0 end)
        y = y + 30
    end
end

function Panel:buildEngineEditor()
    local engine = self.whip.state.engine
    local x, y = 0, 0
    for _, key in ipairs({ "quality", "loudness", "power" }) do
        self:editorEntry(key, engine[key], x, y, 100, function(entry) engine[key] = tonumber(entry:getText()) or 0 end)
        x = x + 220
    end
    y = 34
    for _, key in ipairs({ "started", "running" }) do
        self:editorCheck(key, engine[key], x, y, function(target, selected) engine[key] = selected end)
        x = x + 130
    end
    self:editorLabel("Working: derived from parts", 390, y + 5, math.max(100, self.editor.width - 390))
    local doorIds = {}
    for partId in pairs(self.whip.state.doors) do doorIds[#doorIds + 1] = partId end
    table.sort(doorIds)
    y = 74
    for _, partId in ipairs(doorIds) do
        local data = self.whip.state.doors[partId]
        self:editorLabel(partId, 0, y + 5, 140)
        self:editorCheck("Open", data.open, 150, y, function(target, selected) data.open = selected end)
        self:editorCheck("Locked", data.locked, 270, y, function(target, selected) data.locked = selected end)
        self:editorCheck("Broken", data.lockBroken, 390, y, function(target, selected) data.lockBroken = selected end)
        y = y + 28
    end
    self.editorContentHeight = y
end

function Panel:buildContainersEditor()
    self.containerIds = {}
    for partId in pairs(self.whip.state.containers) do self.containerIds[#self.containerIds + 1] = partId end
    table.sort(self.containerIds)
    if #self.containerIds == 0 then self:editorLabel("This vehicle has no editable containers", 0, 0) return end
    self:editorLabel("Container", 0, 4, 90)
    self.containerCombo = ISComboBox:new(94, 0, 220, 22)
    self.containerCombo:initialise()
    for _, partId in ipairs(self.containerIds) do self.containerCombo:addOption(partId) end
    local selectedIndex = 1
    for index, partId in ipairs(self.containerIds) do
        if partId == self.selectedContainerId then selectedIndex = index break end
    end
    self.containerCombo.selected = selectedIndex
    self.containerCombo:setOnChange(self, function(target, combo)
        target.selectedContainerId = combo.options[combo.selected]
        target:rebuildEditor()
    end)
    self.editor:addChild(self.containerCombo)
    local selected = self:currentContainer()
    self:editorEntry("Content", selected.contentAmount, 0, 32, 90, function(entry) selected.contentAmount = tonumber(entry:getText()) or 0 end)
    self:editorEntry("Capacity", selected.capacity, 220, 32, 90, function(entry) selected.capacity = tonumber(entry:getText()) or 0 end)
    local listY, listH = 66, math.max(60, self.editor.height - 104)
    self.containerItems = ISScrollingListBox:new(0, listY, (self.editor.width - 18) / 2, listH)
    self.containerItems:initialise()
    self.editor:addChild(self.containerItems)
    self.inventoryItems = ISScrollingListBox:new(self.containerItems.width + 18, listY, self.containerItems.width, listH)
    self.inventoryItems:initialise()
    self.editor:addChild(self.inventoryItems)
    self:addEditorButton("Add selected item", 0, self.editor.height - 30, 150, "addContainerItem")
    self:addEditorButton("Remove selected", 158, self.editor.height - 30, 150, "removeContainerItem")
    self:refreshContainerItems()
end

function Panel:addEditorButton(text, x, y, width, action)
    local button = ISButton:new(x, y, width, 24, text, self, Panel.onEditorButton)
    button.internal = action
    button:initialise()
    self.editor:addChild(button)
    return button
end

function Panel:currentContainer()
    local partId = self.containerIds and self.containerIds[self.containerCombo and self.containerCombo.selected or 1]
    return self.whip and partId and self.whip.state.containers[partId] or nil
end

function Panel:refreshContainerItems()
    if not self.containerItems then return end
    self.containerItems:clear()
    local container = self:currentContainer()
    for _, data in ipairs(container and container.items or {}) do
        local summary = UnwrittenChroniclesEconomy.ItemData.getSummary and UnwrittenChroniclesEconomy.ItemData.getSummary(data) or data.fullType
        self.containerItems:addItem(tostring(summary or "?"), data)
    end
    self.inventoryItems:clear()
    local player = getSpecificPlayer(0)
    local inventory = player and player.getInventory and player:getInventory()
    local items = inventory and inventory.getItems and inventory:getItems()
    if items then
        for index = 0, items:size() - 1 do
            local item = items:get(index)
            local data = UnwrittenChroniclesEconomy.ItemData.toData(item, true)
            if data then self.inventoryItems:addItem(tostring(data.fullType or "?"), data) end
        end
    end
end

function Panel:addContainerItem()
    local container = self:currentContainer()
    local item = self.inventoryItems.selected > 0 and self.inventoryItems.items[self.inventoryItems.selected] or nil
    if not container or not item then self:setStatus("Select an inventory item and container", false) return end
    container.items[#container.items + 1] = Whips.copy(item.item)
    self:refreshContainerItems()
end

function Panel:removeContainerItem()
    local container = self:currentContainer()
    local selected = self.containerItems.selected
    if not container or selected < 1 or not container.items[selected] then self:setStatus("Select a container item", false) return end
    table.remove(container.items, selected)
    self:refreshContainerItems()
end

function Panel:buildPartModDataEditor()
    self.partModIds = {}
    for partId in pairs(self.whip.state.parts) do self.partModIds[#self.partModIds + 1] = partId end
    table.sort(self.partModIds)
    if #self.partModIds == 0 then return end
    self:editorLabel("Part", 0, 4, 90)
    self.partModCombo = ISComboBox:new(94, 0, 220, 22)
    self.partModCombo:initialise()
    for _, partId in ipairs(self.partModIds) do self.partModCombo:addOption(partId) end
    local selectedIndex = 1
    for index, partId in ipairs(self.partModIds) do
        if partId == self.selectedPartModId then selectedIndex = index break end
    end
    self.partModCombo.selected = selectedIndex
    self.partModCombo:setOnChange(self, function(target, combo)
        target.selectedPartModId = combo.options[combo.selected]
        target:rebuildEditor()
    end)
    self.editor:addChild(self.partModCombo)
    local partId = self.partModIds[self.partModCombo.selected]
    self.whip.state.parts[partId].modData = type(self.whip.state.parts[partId].modData) == "table" and self.whip.state.parts[partId].modData or {}
    self:buildModDataEditor(self.whip.state.parts[partId].modData)
end

function Panel:buildModDataEditor(data)
    self:editorLabel("Lua table data: strings, numbers, booleans, and nested tables.", 0, 34, self.editor.width)
    local encoded, err = Whips.encodeModData(data)
    if not encoded then
        encoded = "{}"
        self:setStatus(err or "Invalid ModData", false)
    end
    self.modDataEntry = ISTextEntryBox:new(encoded, 0, 58, self.editor.width, self.editor.height - 58)
    self.modDataEntry:initialise()
    self.modDataTarget = data
    self.editor:addChild(self.modDataEntry)
end

function Panel:applyModData()
    if not self.modDataEntry or not self.modDataTarget then return true end
    local text = self.modDataEntry:getText()
    local target, err
    if text:match("%S") then target, err = Whips.decodeModData(text) else target = {} end
    if type(target) ~= "table" then self:setStatus(err or "Invalid ModData", false) return false end
    for key in pairs(self.modDataTarget) do self.modDataTarget[key] = nil end
    for key, value in pairs(target) do self.modDataTarget[key] = value end
    return true
end

function Panel:syncDraft()
    if not self.whip then return false end
    if not self:applyModData() then return false end
    self.whip.name = self.nameEntry:getText()
    self.whip.generic = self.genericBox:isSelected(1)
    return true
end

function Panel.onGeneric(target, index, selected)
    if target.whip then target.whip.generic = selected == true end
end

function Panel:saveWhip(overwrite)
    local draft = Whips.copy(self.whip)
    local normalized = Whips.normalizeName(draft.name)
    for _, saved in ipairs(Whips.adminData.whips or {}) do
        local savedName = Whips.normalizeName(saved.name)
        if normalized and savedName == normalized and overwrite ~= true then
            self:confirmOverwrite(draft)
            return
        end
    end
    Whips.send("save", { whip = draft, overwrite = overwrite == true })
end

function Panel:confirmOverwrite(whip)
    local modal = ISModalDialog:new(0, 0, 420, 150, "A Whip named " .. tostring(whip.name) .. " already exists. Overwrite it?", true, self, function(target, button)
        if button.internal == "YES" then Whips.send("save", { whip = whip, overwrite = true }) end
    end)
    modal:initialise()
    modal:addToUIManager()
end

function Panel:onButtonClick(button)
    local action = button.internal
    if action == "exit" then Whips.AdminPanel.ClosePanel()
    elseif action == "refresh" then Whips.send("requestState")
    elseif action == "captureCurrent" then
        local pl = getSpecificPlayer(0)
        local vehicle = pl and pl.getVehicle and pl:getVehicle() or nil
        if not vehicle or not vehicle.getId then
            self:setStatus("Enter a vehicle before capturing", false)
            return
        end
        self:setStatus("Capturing current vehicle...", true)
        Whips.send("capture", { vehicleId = vehicle:getId() })
    elseif action == "loadWhip" then self:loadWhip()
    elseif action == "spawnWhip" then
        local whip = self:selectedWhip()
        if whip then Whips.send("spawn", { id = whip.id }) else self:setStatus("Select a saved Whip", false) end
    elseif action == "deleteWhip" then self:confirmDelete(self:selectedWhip())
    elseif action == "renameWhip" then self:renameSelected()
    elseif action == "save" or action == "overwrite" then
        if self:syncDraft() then self:saveWhip(action == "overwrite") end
    elseif action == "spawn" then
        if not self:syncDraft() then return end
        if self.selectedId then Whips.send("spawn", { id = self.selectedId }) else self:setStatus("Save this Whip before spawning", false) end
    end
end

function Panel:onEditorButton(button)
    if button.internal == "addContainerItem" then self:addContainerItem()
    elseif button.internal == "removeContainerItem" then self:removeContainerItem() end
end

function Panel:confirmDelete(whip)
    if not whip then self:setStatus("Select a saved Whip", false) return end
    local modal = ISModalDialog:new(0, 0, 380, 150, "Delete Whip " .. tostring(whip.name) .. "?", true, self, function(target, button)
        if button.internal == "YES" then Whips.send("delete", { id = whip.id }) end
    end)
    modal:initialise()
    modal:addToUIManager()
end

function Panel:renameSelected()
    local whip = self:selectedWhip()
    if not whip then self:setStatus("Select a saved Whip", false) return end
    local modal = ISTextBox:new(0, 0, 340, 180, "New Whip name", tostring(whip.name or ""), self, function(target, button)
        if button.internal == "OK" then Whips.send("rename", { id = whip.id, name = button.parent.entry:getText() }) end
    end)
    modal:initialise()
    modal:addToUIManager()
end

function Panel:onAction(action) self:onButtonClick({ internal = action }) end

local function whipsRegistryEntry()
    if not UnwrittenChroniclesPanels or not UnwrittenChroniclesPanels.table then return nil end
    for _, entry in ipairs(UnwrittenChroniclesPanels.table) do
        if entry.key == "unwrittenchroniclesWhips" then return entry end
    end
    return nil
end

function Whips.AdminPanel.OpenPanel(...)
    ensurePanelsMain()
    local entry = whipsRegistryEntry()
    if entry and UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Open then
        return UnwrittenChroniclesPanels.Open(entry, ...)
    end
end

function Whips.AdminPanel.ClosePanel()
    local entry = whipsRegistryEntry()
    if entry and UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Close then
        UnwrittenChroniclesPanels.Close(entry)
        return
    end
    if UnwrittenChroniclesWhips.AdminPanel.instance then
        UnwrittenChroniclesWhips.AdminPanel.instance:close()
    end
end

function Whips.AdminPanel.TogglePanel(...)
    local entry = whipsRegistryEntry()
    if entry and UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Toggle then
        return UnwrittenChroniclesPanels.Toggle(entry, ...)
    end
end

local function whipsFallbackOpen()
    ensurePanelsMain()
    local panel = UnwrittenChroniclesWhips.AdminPanel.instance
    if not panel then
        local core = getCore()
        local width = math.min(1000, core:getScreenWidth() - 40)
        local height = math.min(700, core:getScreenHeight() - 40)
        panel = UnwrittenChroniclesWhips_Admin_Panel:new(
            math.max(20, (core:getScreenWidth() - width) / 2),
            math.max(20, (core:getScreenHeight() - height) / 2),
            width, height
        )
        UnwrittenChroniclesWhips.AdminPanel.instance = panel
    end
    panel:addToUIManager()
    panel:setVisible(true)
    panel:bringToTop()
end

function Whips.AdminPanel.Open()
    local entry = whipsRegistryEntry()
    if entry and UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Open then
        UnwrittenChroniclesPanels.Open(entry)
    else
        whipsFallbackOpen()
    end
end

function Whips.AdminPanel:close()
    if UnwrittenChroniclesWhips.AdminPanel.instance then
        UnwrittenChroniclesWhips.AdminPanel.instance:close()
    end
end

function Panel:close()
    Whips.AdminPanel.ClosePanel()
end
