require "ISUI/ISCollapsableWindow"

UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Panels = UnwrittenChroniclesDev.Panels or {}


UnwrittenChroniclesDev.Panels.GlobalModData = GlobalModDataDebug:derive("UnwrittenChroniclesDev.Panels.GlobalModData")
-- GlobalModDataDebug is an ISPanel, so the title bar helpers have to be borrowed from ISCollapsableWindow
UnwrittenChroniclesDev.Panels.GlobalModData.titleBarHeight = ISCollapsableWindow.titleBarHeight
UnwrittenChroniclesDev.Panels.GlobalModData.resizeWidgetHeight = ISCollapsableWindow.resizeWidgetHeight

function UnwrittenChroniclesDev.Panels.GlobalModData:new(x, y, width, height, title)
    local panel = ISCollapsableWindow.new(self, x, y, width, height)
    panel.title = title or "UnwrittenChroniclesZ Global ModData"
    panel.variableColor = { r = 0.9, g = 0.55, b = 0.1, a = 1 }
    panel.borderColor = { r = 0.4, g = 0.4, b = 0.4, a = 1 }
    panel.backgroundColor = { r = 0, g = 0, b = 0, a = 0.8 }
    panel.buttonBorderColor = { r = 0.7, g = 0.7, b = 0.7, a = 0.5 }
    panel.zOffsetSmallFont = 25
    panel.moveWithMouse = true
    panel.resizable = false
    panel.panelTitle = title
    return panel
end

function UnwrittenChroniclesDev.Panels.GlobalModData:prerender()
    ISCollapsableWindow.prerender(self)
end

function UnwrittenChroniclesDev.Panels.GlobalModData:close()
    UnwrittenChroniclesDev.Panels.GlobalModData.ClosePanel()
end

function UnwrittenChroniclesDev.Panels.GlobalModData:createChildren()
    ISCollapsableWindow.createChildren(self)

    local spacing = 10
    local buttonHeight = getTextManager():getFontHeight(UIFont.Small) + 6
    local top = self:titleBarHeight() + spacing * 2 + 1
    local editorTop = self.height - (buttonHeight * 4 + spacing * 5)
    self.tableNamesList = ISScrollingListBox:new(spacing + 1, top, 200, editorTop - top - spacing)
    self.tableNamesList:initialise()
    self.tableNamesList:instantiate()
    self.tableNamesList.itemheight = buttonHeight
    self.tableNamesList.selected = 0
    self.tableNamesList.joypadParent = self
    self.tableNamesList.font = UIFont.NewSmall
    self.tableNamesList.doDrawItem = self.drawTableNameList
    self.tableNamesList.drawBorder = true
    self.tableNamesList.onmousedown = UnwrittenChroniclesDev.Panels.GlobalModData.OnTableNamesListMouseDown
    self.tableNamesList.target = self
    self:addChild(self.tableNamesList)

    self.infoList = ISScrollingListBox:new(self.tableNamesList:getRight() + spacing, top, self.width - self.tableNamesList:getRight() - spacing * 2 - 1, self.tableNamesList.height)
    self.infoList:initialise()
    self.infoList:instantiate()
    self.infoList.itemheight = buttonHeight
    self.infoList.selected = 0
    self.infoList.joypadParent = self
    self.infoList.font = UIFont.NewSmall
    self.infoList.doDrawItem = self.drawInfoList
    self.infoList.drawBorder = true
    self.infoList.onmousedown = UnwrittenChroniclesDev.Panels.GlobalModData.OnInfoListMouseDown
    self.infoList.target = self
    self:addChild(self.infoList)

    local labelWidth = 52
    local fieldY = editorTop
    ISDebugUtils.addLabel(self, {}, spacing, fieldY + 3, "Table", UIFont.Small, true)
    self.tableEntry = ISTextEntryBox:new("", spacing + labelWidth, fieldY, 180, buttonHeight)
    self.tableEntry:initialise()
    self.tableEntry:instantiate()
    self:addChild(self.tableEntry)
    ISDebugUtils.addLabel(self, {}, 250, fieldY + 3, "Key", UIFont.Small, true)
    self.keyEntry = ISTextEntryBox:new("", 285, fieldY, 160, buttonHeight)
    self.keyEntry:initialise()
    self.keyEntry:instantiate()
    self:addChild(self.keyEntry)
    ISDebugUtils.addLabel(self, {}, 455, fieldY + 3, "Value", UIFont.Small, true)
    self.valueEntry = ISTextEntryBox:new("", 500, fieldY, 200, buttonHeight)
    self.valueEntry:initialise()
    self.valueEntry:instantiate()
    self:addChild(self.valueEntry)
    self.valueType = ISComboBox:new(710, fieldY, self.width - 720, buttonHeight, self, nil)
    self.valueType:initialise()
    self.valueType:instantiate()
    self.valueType:addOption("String")
    self.valueType:addOption("Number")
    self.valueType:addOption("Boolean")
    self.valueType:addOption("Table")
    self.valueType:setSelected(1)
    self:addChild(self.valueType)

    local y = fieldY + buttonHeight + spacing
    local _, button = ISDebugUtils.addButton(self, "addTable", spacing, y, 140, buttonHeight, "Add Table", UnwrittenChroniclesDev.Panels.GlobalModData.onClickAddTable)
    button:enableAcceptColor()
    _, button = ISDebugUtils.addButton(self, "setValue", 160, y, 140, buttonHeight, "Set Value", UnwrittenChroniclesDev.Panels.GlobalModData.onClickSetValue)
    button:enableAcceptColor()
    _, button = ISDebugUtils.addButton(self, "deleteValue", 310, y, 140, buttonHeight, "Delete Value", UnwrittenChroniclesDev.Panels.GlobalModData.onClickDeleteValue)
    button:enableCancelColor()
    _, button = ISDebugUtils.addButton(self, "deleteTable", 460, y, 140, buttonHeight, "Delete Table", UnwrittenChroniclesDev.Panels.GlobalModData.onClickDeleteTable)
    button:enableCancelColor()
    _, button = ISDebugUtils.addButton(self, "refresh", self.width - 290, y, 130, buttonHeight, "Refresh", UnwrittenChroniclesDev.Panels.GlobalModData.onClickRefresh)
    button:enableAcceptColor()
    _, button = ISDebugUtils.addButton(self, "close", self.width - 150, y, 140, buttonHeight, "Close", UnwrittenChroniclesDev.Panels.GlobalModData.onClickClose)
    button:enableCancelColor()

    self:populateList()
end

function UnwrittenChroniclesDev.Panels.GlobalModData:getSelectedTableName()
    local name = self.tableEntry:getInternalText()
    if name == "" then return nil end
    return name
end

function UnwrittenChroniclesDev.Panels.GlobalModData:transmitTable(name)
    if ModData.request and name then ModData.request(name) end
end

function UnwrittenChroniclesDev.Panels.GlobalModData:requestMutation(command, args)
    if isClient() then
        sendClientCommand("UnwrittenChroniclesDevGlobalModData", command, args)
        return true
    end
    return false
end

function UnwrittenChroniclesDev.Panels.GlobalModData:populateList()
    local currentName = self.selectedTableName or self:getSelectedTableName()
    local tableNames = ModData.getTableNames()
    self.tableNamesList:clear()
    self.selectedTableName = nil

    if tableNames:size() == 0 then
        self:populateInfoList(nil)
        return
    end

    for i = 0, tableNames:size() - 1 do
        local name = tableNames:get(i)
        self.tableNamesList:addItem(name, name)
        if name == currentName then
            self.selectedTableName = name
            self.tableNamesList.selected = i + 1
        end
    end
    self.selectedTableName = self.selectedTableName or tableNames:get(0)
    self.tableEntry:setText(self.selectedTableName)
    self:populateInfoList(self.selectedTableName)
end

function UnwrittenChroniclesDev.Panels.GlobalModData:OnTableNamesListMouseDown(item)
    self.selectedTableName = item
    self.tableEntry:setText(item)
    self:populateInfoList(item)
end

function UnwrittenChroniclesDev.Panels.GlobalModData:parseTable(value, parent, key, indent, path)
    local entryPath = {}
    for index, pathKey in ipairs(path or {}) do entryPath[index] = pathKey end
    entryPath[#entryPath + 1] = key
    local text = tostring(indent) .. "[" .. tostring(key) .. "] -> "
    if type(value) == "table" then
        self.infoList:addItem(text, { parent = parent, key = key, value = value, isTable = true, path = entryPath })
        for childKey, childValue in pairs(value) do
            self:parseTable(childValue, value, childKey, indent .. "    ", entryPath)
        end
    else
        self.infoList:addItem(text .. tostring(value), { parent = parent, key = key, value = value, path = entryPath })
    end
end

function UnwrittenChroniclesDev.Panels.GlobalModData:populateInfoList(name)
    self.infoList:clear()
    self.selectedEntry = nil
    if not name then
        self.infoList:addItem("No data.", nil)
        return
    end
    local modData = ModData.get(name)
    if not modData then
        self.infoList:addItem("Table not found.", nil)
        return
    end
    for key, value in pairs(modData) do
        self:parseTable(value, modData, key, "")
    end
end

function UnwrittenChroniclesDev.Panels.GlobalModData:OnInfoListMouseDown(item)
    local data = item.item
    if not data then return end
    self.selectedEntry = data
    self.keyEntry:setText(tostring(data.key))
    if data.isTable then
        self.valueEntry:setText("")
        self.valueType:setSelected(4)
    else
        self.valueEntry:setText(tostring(data.value))
        if type(data.value) == "number" then
            self.valueType:setSelected(2)
        elseif type(data.value) == "boolean" then
            self.valueType:setSelected(3)
        else
            self.valueType:setSelected(1)
        end
    end
end

function UnwrittenChroniclesDev.Panels.GlobalModData:readValue()
    local value = self.valueEntry:getInternalText()
    if self.valueType.selected == 2 then return tonumber(value) end
    if self.valueType.selected == 3 then return value == "true" or value == "1" end
    if self.valueType.selected == 4 then return {} end
    return value
end

function UnwrittenChroniclesDev.Panels.GlobalModData:onClickAddTable()
    local name = self:getSelectedTableName()
    if not name then return end
    if not self:requestMutation("addTable", { name = name }) then
        ModData.getOrCreate(name)
        self:transmitTable(name)
    end
    self.selectedTableName = name
    self:populateList()
end

function UnwrittenChroniclesDev.Panels.GlobalModData:onClickSetValue()
    local name = self:getSelectedTableName()
    local key = self.keyEntry:getInternalText()
    local value = self:readValue()
    if not name or key == "" or value == nil then return end
    local selected = self.selectedEntry
    local args = { name = name, key = key, value = value }
    if selected and selected.path and tostring(selected.key) == key then
        args.path = selected.path
    end
    if not self:requestMutation("setValue", args) then
        local target = ModData.getOrCreate(name)
        local targetKey = key
        if selected and selected.parent and tostring(selected.key) == key then
            target = selected.parent
            targetKey = selected.key
        end
        target[targetKey] = value
        self:transmitTable(name)
    end
    self.selectedTableName = name
    self:populateList()
end

function UnwrittenChroniclesDev.Panels.GlobalModData:onClickDeleteValue()
    local name = self:getSelectedTableName()
    local key = self.keyEntry:getInternalText()
    if not name or key == "" then return end
    local selected = self.selectedEntry
    local args = { name = name, key = key }
    if selected and selected.path and tostring(selected.key) == key then
        args.path = selected.path
    end
    if not self:requestMutation("deleteValue", args) then
        local target = ModData.get(name)
        local targetKey = key
        if selected and selected.parent and tostring(selected.key) == key then
            target = selected.parent
            targetKey = selected.key
        end
        if not target then return end
        target[targetKey] = nil
        self:transmitTable(name)
    end
    self.selectedTableName = name
    self:populateList()
end

function UnwrittenChroniclesDev.Panels.GlobalModData:onClickDeleteTable()
    local name = self:getSelectedTableName()
    if not name then return end
    if not self:requestMutation("deleteTable", { name = name }) then ModData.remove(name) end
    self.selectedTableName = nil
    self.keyEntry:setText("")
    self.valueEntry:setText("")
    self:populateList()
end 

function UnwrittenChroniclesDev.Panels.onGlobalModDataServerCommand(module, command, args)
    if module ~= "UnwrittenChroniclesDevGlobalModData" or not args or not args.name then return end
    if command == "removed" and ModData.exists(args.name) then ModData.remove(args.name) end
    if command == "updated" and ModData.request then ModData.request(args.name) end
    local panel = UnwrittenChroniclesDev.Panels.globalModData
    if panel and panel:isVisible() and command == "removed" then panel:populateList() end
end

function UnwrittenChroniclesDev.Panels.onReceiveGlobalModData(name)
    local panel = UnwrittenChroniclesDev.Panels.globalModData
    if panel and panel:isVisible() then panel:populateList() end
end

Events.OnServerCommand.Remove(UnwrittenChroniclesDev.Panels.onGlobalModDataServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesDev.Panels.onGlobalModDataServerCommand)

Events.OnReceiveGlobalModData.Remove(UnwrittenChroniclesDev.Panels.onReceiveGlobalModData)
Events.OnReceiveGlobalModData.Add(UnwrittenChroniclesDev.Panels.onReceiveGlobalModData)
