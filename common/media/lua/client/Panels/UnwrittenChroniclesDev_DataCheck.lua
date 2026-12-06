
UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.DataCheck = UnwrittenChroniclesDev.DataCheck or {}


UnwrittenChroniclesDev.DataCheck.entries = UnwrittenChroniclesDev.DataCheck.entries or {}
UnwrittenChroniclesDev.DataCheck.window = UnwrittenChroniclesDev.DataCheck.window or nil
UnwrittenChroniclesDev.DataCheck.maxDepth = 4
UnwrittenChroniclesDev.DataCheck.maxRows = 300
UnwrittenChroniclesDev.DataCheck.objectTypes = {
    { name = "PlayerObject", class = "IsoPlayer" },
    { name = "ZombieObject", class = "IsoZombie" },
    { name = "InventoryItem", class = "InventoryItem" },
    { name = "VehicleObject", class = "BaseVehicle" },
    { name = "WorldInventoryObject", class = "IsoWorldInventoryObject" },
    { name = "DeadBodyObject", class = "IsoDeadBody" },
    { name = "AnimalObject", class = "IsoAnimal" },
    { name = "WorldObject", class = "IsoObject" },
    { name = "OtherObject" },
}

function UnwrittenChroniclesDev.DataCheck.isType(obj, className)
    if not obj or not instanceof then return false end
    local ok, result = pcall(instanceof, obj, className)
    return ok and result or false
end

function UnwrittenChroniclesDev.DataCheck.getObjectType(obj)
    for _, definition in ipairs(UnwrittenChroniclesDev.DataCheck.objectTypes) do
        if not definition.class or UnwrittenChroniclesDev.DataCheck.isType(obj, definition.class) then
            return definition.name
        end
    end
    return "OtherObject"
end

function UnwrittenChroniclesDev.DataCheck.getSpriteName(obj)
    if not obj then return nil end
    if obj.getSprite then
        local okSprite, spr = pcall(obj.getSprite, obj)
        if okSprite and spr and spr.getName then
            local okName, name = pcall(spr.getName, spr)
            if okName and name and tostring(name) ~= "" then return tostring(name) end
        end
    end
    if obj.getSpriteName then
        local ok, name = pcall(obj.getSpriteName, obj)
        if ok and name and tostring(name) ~= "" then return tostring(name) end
    end
    return nil
end

function UnwrittenChroniclesDev.DataCheck.getVehicleName(obj)
    if not obj or not obj.getScript then return nil end
    local okScript, script = pcall(obj.getScript, obj)
    if not okScript or not script then return nil end
    if script.getFullName then
        local okName, name = pcall(script.getFullName, script)
        if okName and name and tostring(name) ~= "" then return tostring(name) end
    end
    if script.getName then
        local okName, name = pcall(script.getName, script)
        if okName and name and tostring(name) ~= "" then return tostring(name) end
    end
    return nil
end

function UnwrittenChroniclesDev.DataCheck.getInventoryItem(obj)
    if UnwrittenChroniclesDev.DataCheck.isType(obj, "InventoryItem") then return obj end
    if not obj or not obj.getItem then return nil end
    local ok, item = pcall(obj.getItem, obj)
    if ok and UnwrittenChroniclesDev.DataCheck.isType(item, "InventoryItem") then return item end
    return nil
end

function UnwrittenChroniclesDev.DataCheck.getObjectTexture(obj)
    if not obj or not getTexture then return nil end
    local spriteName = UnwrittenChroniclesDev.DataCheck.getSpriteName(obj)
    if spriteName then
        local ok, texture = pcall(getTexture, spriteName)
        if ok and texture then return texture end
    end
    if obj.getTexture then
        local ok, texture = pcall(obj.getTexture, obj)
        if ok and texture then return texture end
    end
    return nil
end

function UnwrittenChroniclesDev.DataCheck.setOptionIcon(option, obj)
    if not option or not obj then return end
    local item = UnwrittenChroniclesDev.DataCheck.getInventoryItem(obj)
    if item then
        option.itemForTexture = item
        return
    end
    local texture = UnwrittenChroniclesDev.DataCheck.getObjectTexture(obj)
    if texture then option.iconTexture = texture end
end

function UnwrittenChroniclesDev.DataCheck.objectName(obj, name)
    if name and name ~= "" then return tostring(name) end
    local item = UnwrittenChroniclesDev.DataCheck.getInventoryItem(obj)
    if item and item.getFullType then
        local ok, value = pcall(item.getFullType, item)
        if ok and value and tostring(value) ~= "" then return tostring(value) end
    end
    if UnwrittenChroniclesDev.DataCheck.isType(obj, "IsoZombie") and obj.getOutfitName then
        local ok, value = pcall(obj.getOutfitName, obj)
        if ok and value and tostring(value) ~= "" then return tostring(value) end
    end
    if UnwrittenChroniclesDev.DataCheck.isType(obj, "BaseVehicle") then
        local value = UnwrittenChroniclesDev.DataCheck.getVehicleName(obj)
        if value then return value end
    end
    local spriteName = UnwrittenChroniclesDev.DataCheck.getSpriteName(obj)
    if spriteName then return spriteName end
    if obj and obj.getDisplayName then
        local ok, value = pcall(obj.getDisplayName, obj)
        if ok and value then return tostring(value) end
    end
    if obj and obj.getObjectName then
        local ok, value = pcall(obj.getObjectName, obj)
        if ok and value then return tostring(value) end
    end
    return tostring(obj)
end

function UnwrittenChroniclesDev.DataCheck.find(obj)
    for index, entry in ipairs(UnwrittenChroniclesDev.DataCheck.entries) do
        if entry.obj == obj then return index end
    end
    return nil
end

function UnwrittenChroniclesDev.DataCheck.add(obj, name)
    if not obj then return nil end
    local index = UnwrittenChroniclesDev.DataCheck.find(obj)
    if index then return index end
    UnwrittenChroniclesDev.DataCheck.entries[#UnwrittenChroniclesDev.DataCheck.entries + 1] = {
        obj = obj,
        name = UnwrittenChroniclesDev.DataCheck.objectName(obj, name),
        type = UnwrittenChroniclesDev.DataCheck.getObjectType(obj),
        focusRows = {},
    }
    if UnwrittenChroniclesDev.DataCheck.isType(obj, "IsoZombie") then
        dbgZed = obj
    end
    return #UnwrittenChroniclesDev.DataCheck.entries
end

function UnwrittenChroniclesDev.DataCheck.remove(index)
    if not index or index < 1 then return end
    table.remove(UnwrittenChroniclesDev.DataCheck.entries, index)
end

function UnwrittenChroniclesDev.DataCheck.clear()
    UnwrittenChroniclesDev.DataCheck.entries = {}
end

function UnwrittenChroniclesDev.DataCheck.getClickedSquare(worldobjects)
    if ISWorldObjectContextMenu and ISWorldObjectContextMenu.fetchVars then
        local sq = ISWorldObjectContextMenu.fetchVars.clickedSquare
        if sq then return sq end
    end
    if clickedSquare then return clickedSquare end
    for _, obj in ipairs(worldobjects or {}) do
        if obj and obj.getSquare then
            local ok, sq = pcall(obj.getSquare, obj)
            if ok and sq then return sq end
        end
    end
    return nil
end

function UnwrittenChroniclesDev.DataCheck.addWorldObjectOption(menu, obj, name)
    if not menu or not obj then return end
    name = UnwrittenChroniclesDev.DataCheck.objectName(obj, name)
    local option = menu:addOption(name, obj, UnwrittenChroniclesDev.DataCheck.OpenPanel, name)
    UnwrittenChroniclesDev.DataCheck.setOptionIcon(option, obj)
    return option
end

function UnwrittenChroniclesDev.DataCheck.getInventoryItems(items)
    local result = {}
    local seen = {}
    local function addItem(item)
        if not instanceof(item, "InventoryItem") then return end
        local id = item:getID()
        local key = id and tostring(id) or tostring(item)
        if seen[key] then return end
        seen[key] = true
        result[#result + 1] = item
    end
    if instanceof(items, "InventoryItem") then
        addItem(items)
        return result
    end
    for _, entry in ipairs(items or {}) do
        if instanceof(entry, "InventoryItem") then
            addItem(entry)
        elseif type(entry) == "table" and entry.items then
            for _, item in ipairs(entry.items) do
                addItem(item)
            end
        end
    end
    return result
end

function UnwrittenChroniclesDev.DataCheck.addWorldContext(plNum, context, worldobjects, test)
    if test then return end
    if not getCore():getDebug() then return end

    local root = context:addOptionOnTop("Data")
    local submenu = ISContextMenu:getNew(context)
    context:addSubMenu(root, submenu)
    local pl = getSpecificPlayer(plNum)
    if pl then
        UnwrittenChroniclesDev.DataCheck.addWorldObjectOption(submenu, pl, pl:getUsername())
    end
    if clickedPlayer then
        UnwrittenChroniclesDev.DataCheck.addWorldObjectOption(submenu, clickedPlayer, clickedPlayer:getUsername())
    end
    local sq = UnwrittenChroniclesDev.DataCheck.getClickedSquare(worldobjects)
    if not sq then return end
    UnwrittenChroniclesDev.DataCheck.addWorldObjectOption(submenu, sq, "Square")
    local floor = sq:getFloor()
    if floor then UnwrittenChroniclesDev.DataCheck.addWorldObjectOption(submenu, floor, "Floor") end
    local objects = sq:getObjects()
    for index = 0, objects:size() - 1 do
        UnwrittenChroniclesDev.DataCheck.addWorldObjectOption(submenu, objects:get(index))
    end
    local movingObjects = sq:getMovingObjects()
    for index = 0, movingObjects:size() - 1 do
        UnwrittenChroniclesDev.DataCheck.addWorldObjectOption(submenu, movingObjects:get(index))
    end
    local staticMovingObjects = sq:getStaticMovingObjects()
    for index = 0, staticMovingObjects:size() - 1 do
        UnwrittenChroniclesDev.DataCheck.addWorldObjectOption(submenu, staticMovingObjects:get(index))
    end
    local body = ISWorldObjectContextMenu and ISWorldObjectContextMenu.fetchVars and ISWorldObjectContextMenu.fetchVars.body
    if body then UnwrittenChroniclesDev.DataCheck.addWorldObjectOption(submenu, body, "Dead Body") end
end

function UnwrittenChroniclesDev.DataCheck.addInventoryContext(plNum, context, items)
    if not UnwrittenChroniclesRestore.isAdm() then return end
    local selected = UnwrittenChroniclesDev.DataCheck.getInventoryItems(items)
    if #selected == 0 then return end
    local root = context:addOption("Add to Data Inspector")
    local submenu = ISContextMenu:getNew(context)
    context:addSubMenu(root, submenu)
    for _, item in ipairs(selected) do
        local name = UnwrittenChroniclesDev.DataCheck.objectName(item)
        local option = submenu:addOption(name, item, UnwrittenChroniclesDev.DataCheck.OpenPanel, name)
        UnwrittenChroniclesDev.DataCheck.setOptionIcon(option, item)
    end
end

function UnwrittenChroniclesDev.DataCheck.addTableRows(list, value, path, depth, seen, rowCount)
    if rowCount[1] >= UnwrittenChroniclesDev.DataCheck.maxRows then return end
    if type(value) ~= "table" then
        list:addItem(path .. " = " .. tostring(value))
        rowCount[1] = rowCount[1] + 1
        return
    end
    if seen[value] then
        list:addItem(path .. " = <recursive>")
        rowCount[1] = rowCount[1] + 1
        return
    end
    if depth >= UnwrittenChroniclesDev.DataCheck.maxDepth then
        list:addItem(path .. " = <max depth>")
        rowCount[1] = rowCount[1] + 1
        return
    end
    seen[value] = true
    for key, child in pairs(value) do
        if rowCount[1] >= UnwrittenChroniclesDev.DataCheck.maxRows then break end
        UnwrittenChroniclesDev.DataCheck.addTableRows(list, child, path .. "[" .. tostring(key) .. "]", depth + 1, seen, rowCount)
    end
    seen[value] = nil
end

function UnwrittenChroniclesDev.DataCheck.addModDataRows(list, obj)
    if not obj or not obj.hasModData or not obj:hasModData() then
        list:addItem("No ModData found.")
        return
    end
    local ok, modData = pcall(obj.getModData, obj)
    if not ok or not modData then
        list:addItem("ModData could not be read.")
        return
    end
    UnwrittenChroniclesDev.DataCheck.addTableRows(list, modData, "ModData", 0, {}, { 0 })
end

function UnwrittenChroniclesDev.DataCheck.addFieldRows(list, obj)
    if not obj then
        list:addItem("No object selected.")
        return
    end
    local okCount, count = pcall(getNumClassFields, obj)
    if not okCount or not count or count <= 0 then
        list:addItem("No readable Java fields.")
        return
    end
    for index = 0, count - 1 do
        local okField, field = pcall(getClassField, obj, index)
        if okField and field then
            local okName, name = pcall(field.getName, field)
            local okValue, value = pcall(field.get, field, obj)
            local valueText = okValue and tostring(value) or "<unreadable>"
            list:addItem(tostring(okName and name or index) .. " = " .. valueText)
        end
    end
end

function UnwrittenChroniclesDev.DataCheck.getColumnText(list)
    local lines = {}
    for _, row in ipairs((list and list.items) or {}) do
        lines[#lines + 1] = tostring(row.text or "")
    end
    return table.concat(lines, "\n")
end

function UnwrittenChroniclesDev.DataCheck.copyDetails(panel)
    if not panel or not Clipboard or not Clipboard.setClipboard then return end
    local text = "ModData\n\n"
        .. UnwrittenChroniclesDev.DataCheck.getColumnText(panel.modData)
        .. "\n\nJava Fields\n\n"
        .. UnwrittenChroniclesDev.DataCheck.getColumnText(panel.fields)
        .. "\n\nFocus\n\n"
        .. UnwrittenChroniclesDev.DataCheck.getColumnText(panel.focus)
    Clipboard.setClipboard(text)
end

function UnwrittenChroniclesDev.DataCheck.getObjectCoordinates(obj)
    local loc = obj
    for index = 1, 2 do
        if loc and loc.getX and loc.getY and loc.getZ then
            local okX, x = pcall(loc.getX, loc)
            local okY, y = pcall(loc.getY, loc)
            local okZ, z = pcall(loc.getZ, loc)
            if okX and okY and okZ and tonumber(x) and tonumber(y) and tonumber(z) then
                return tonumber(x), tonumber(y), tonumber(z)
            end
        end
        if not loc or not loc.getSquare then return nil end
        local okSquare, sq = pcall(loc.getSquare, loc)
        if not okSquare or not sq or sq == loc then return nil end
        loc = sq
    end
    return nil
end

function UnwrittenChroniclesDev.DataCheck.teleportTo(obj)
    if not UnwrittenChroniclesDev.TP or not UnwrittenChroniclesDev.TP.requestTeleport then return false end
    local x, y, z = UnwrittenChroniclesDev.DataCheck.getObjectCoordinates(obj)
    if not x then return false end
    return UnwrittenChroniclesDev.TP.requestTeleport(x, y, z)
end

UnwrittenChroniclesDev.DataCheck.Panel = ISCollapsableWindow:derive("UnwrittenChroniclesDev.DataCheck.Panel")

function UnwrittenChroniclesDev.DataCheck.updateScrollWidth(list)
    if not list then return end
    local width = list:getWidth()
    for _, row in ipairs(list.items or {}) do
        width = math.max(width, getTextManager():MeasureStringX(list.font, tostring(row.text or "")) + 30)
    end
    list:setScrollWidth(width)
end

function UnwrittenChroniclesDev.DataCheck.resizeWindow(panel, newWidth, newHeight)
    if not panel then return end
    local core = getCore()
    local maxWidth = math.max(120, core:getScreenWidth() - panel:getX())
    local maxHeight = math.max(120, core:getScreenHeight() - panel:getY())
    local minWidth = math.min(panel.minimumWidth or 120, maxWidth)
    local minHeight = math.min(panel.minimumHeight or 120, maxHeight)
    panel:setWidth(math.max(minWidth, math.min(newWidth, maxWidth)))
    panel:setHeight(math.max(minHeight, math.min(newHeight, maxHeight)))
    if panel.layoutChildren then panel:layoutChildren() end
end

function UnwrittenChroniclesDev.DataCheck.enableWindowResize(panel)
    panel:setResizable(true)
    if panel.resizeWidget then panel.resizeWidget.resizeFunction = UnwrittenChroniclesDev.DataCheck.resizeWindow end
    if panel.resizeWidget2 then panel.resizeWidget2.resizeFunction = UnwrittenChroniclesDev.DataCheck.resizeWindow end
end

function UnwrittenChroniclesDev.DataCheck.Panel:createChildren()
    ISCollapsableWindow.createChildren(self)
    UnwrittenChroniclesDev.DataCheck.enableWindowResize(self)
    local top = self:titleBarHeight() + 8
    self.titleLabel = ISLabel:new(12, top, 18, "Data Inspector", 0.85, 0.9, 1, 1, UIFont.Medium, true)
    self.titleLabel:initialise()
    self.titleLabel:instantiate()
    self:addChild(self.titleLabel)
    self.typeVisibility = {}
    self.typeFilterGroups = {}
    for index, definition in ipairs(UnwrittenChroniclesDev.DataCheck.objectTypes) do
        self.typeVisibility[definition.name] = true
        local groupIndex = math.ceil(index / 3)
        local filter = self.typeFilterGroups[groupIndex]
        if not filter then
            filter = ISTickBox:new(0, 0, 155, 20, "", self, UnwrittenChroniclesDev.DataCheck.Panel.onTypeFilterChanged)
            filter:initialise()
            filter:instantiate()
            self.typeFilterGroups[groupIndex] = filter
            self:addChild(filter)
        end
        local optionIndex = filter:addOption(definition.name, definition.name)
        filter:setSelected(optionIndex, true)
    end
    self.typeFilters = self.typeFilterGroups[1]
    self.objects = ISScrollingListBox:new(12, top + 116, 235, self.height - top - 176)
    self.objects:initialise()
    self.objects:instantiate()
    self.objects:addScrollBars(true)
    self.objects.itemheight = 22
    self.objects.font = UIFont.Small
    self.objects.drawBorder = true
    self.objects:setOnMouseDownFunction(self, UnwrittenChroniclesDev.DataCheck.Panel.onObjectSelected)
    self:addChild(self.objects)
    self.modData = ISScrollingListBox:new(255, top + 116, 330, self.height - top - 176)
    self.modData:initialise()
    self.modData:instantiate()
    self.modData:addScrollBars(true)
    self.modData.itemheight = 22
    self.modData.font = UIFont.Small
    self.modData.drawBorder = true
    self:addChild(self.modData)
    self.fields = ISScrollingListBox:new(593, top + 116, 330, self.height - top - 176)
    self.fields:initialise()
    self.fields:instantiate()
    self.fields:addScrollBars(true)
    self.fields.itemheight = 22
    self.fields.font = UIFont.Small
    self.fields.drawBorder = true
    self:addChild(self.fields)
    self.focus = ISScrollingListBox:new(931, top + 116, self.width - 943, self.height - top - 176)
    self.focus:initialise()
    self.focus:instantiate()
    self.focus:addScrollBars(true)
    self.focus.itemheight = 22
    self.focus.font = UIFont.Small
    self.focus.drawBorder = true
    self.focus:setOnMouseDownFunction(self, UnwrittenChroniclesDev.DataCheck.Panel.onFocusSelected)
    self:addChild(self.focus)
    self.refreshButton = ISButton:new(12, self.height - 40, 55, 26, "Refresh", self, UnwrittenChroniclesDev.DataCheck.Panel.onClick)
    self.refreshButton.internal = "REFRESH"
    self.refreshButton:initialise()
    self.refreshButton:instantiate()
    self:addChild(self.refreshButton)
    self.removeButton = ISButton:new(73, self.height - 40, 55, 26, "Remove", self, UnwrittenChroniclesDev.DataCheck.Panel.onClick)
    self.removeButton.internal = "REMOVE"
    self.removeButton:initialise()
    self.removeButton:instantiate()
    self:addChild(self.removeButton)
    self.clearButton = ISButton:new(134, self.height - 40, 55, 26, "Clear", self, UnwrittenChroniclesDev.DataCheck.Panel.onClick)
    self.clearButton.internal = "CLEAR"
    self.clearButton:initialise()
    self.clearButton:instantiate()
    self:addChild(self.clearButton)
    self.clipButton = ISButton:new(195, self.height - 40, 55, 26, "Clip", self, UnwrittenChroniclesDev.DataCheck.Panel.onClick)
    self.clipButton.internal = "CLIP"
    self.clipButton:initialise()
    self.clipButton:instantiate()
    self:addChild(self.clipButton)
    self.focusButton = ISButton:new(256, self.height - 40, 55, 26, "Focus", self, UnwrittenChroniclesDev.DataCheck.Panel.onClick)
    self.focusButton.internal = "FOCUS"
    self.focusButton:initialise()
    self.focusButton:instantiate()
    self:addChild(self.focusButton)
    self.clearFocusButton = ISButton:new(317, self.height - 40, 80, 26, "Clear Focus", self, UnwrittenChroniclesDev.DataCheck.Panel.onClick)
    self.clearFocusButton.internal = "CLEAR_FOCUS"
    self.clearFocusButton:initialise()
    self.clearFocusButton:instantiate()
    self:addChild(self.clearFocusButton)
    self.tpButton = ISButton:new(403, self.height - 40, 55, 26, "TP", self, UnwrittenChroniclesDev.DataCheck.Panel.onClick)
    self.tpButton.internal = "TP"
    self.tpButton:initialise()
    self.tpButton:instantiate()
    self:addChild(self.tpButton)
    self:layoutChildren()
end

function UnwrittenChroniclesDev.DataCheck.Panel:layoutChildren()
    local contentX, spacing = 12, 8
    local contentWidth = self.width - contentX * 2
    local top = self:titleBarHeight() + 8
    self.titleLabel:setX(contentX)
    self.titleLabel:setY(top)
    local filtersY = top + 28
    local filterWidth = math.max(145, math.floor((contentWidth - spacing * 4) / 5))
    for index, filter in ipairs(self.typeFilterGroups) do
        filter:setX(contentX + (index - 1) * (filterWidth + spacing))
        filter:setY(filtersY)
        filter:setWidth(filterWidth)
    end
    local listsY = filtersY + 88
    local listsHeight = math.max(120, self.height - listsY - 52)
    local objectsWidth = math.max(170, math.floor(contentWidth * 0.14))
    local modDataWidth = math.max(250, math.floor(contentWidth * 0.22))
    local fieldsWidth = math.max(310, math.floor(contentWidth * 0.31))
    local focusWidth = math.max(280, contentWidth - objectsWidth - modDataWidth - fieldsWidth - spacing * 3)
    local objectsX = contentX
    local modDataX = objectsX + objectsWidth + spacing
    local fieldsX = modDataX + modDataWidth + spacing
    local focusX = fieldsX + fieldsWidth + spacing
    self.objects:setX(objectsX); self.objects:setY(listsY); self.objects:setWidth(objectsWidth); self.objects:setHeight(listsHeight)
    self.modData:setX(modDataX); self.modData:setY(listsY); self.modData:setWidth(modDataWidth); self.modData:setHeight(listsHeight)
    self.fields:setX(fieldsX); self.fields:setY(listsY); self.fields:setWidth(fieldsWidth); self.fields:setHeight(listsHeight)
    self.focus:setX(focusX); self.focus:setY(listsY); self.focus:setWidth(focusWidth); self.focus:setHeight(listsHeight)
    local buttonY = self.height - 40
    self.refreshButton:setY(buttonY); self.removeButton:setY(buttonY); self.clearButton:setY(buttonY)
    self.clipButton:setY(buttonY); self.focusButton:setY(buttonY); self.clearFocusButton:setY(buttonY); self.tpButton:setY(buttonY)
    UnwrittenChroniclesDev.DataCheck.updateScrollWidth(self.objects)
    UnwrittenChroniclesDev.DataCheck.updateScrollWidth(self.modData)
    UnwrittenChroniclesDev.DataCheck.updateScrollWidth(self.fields)
    UnwrittenChroniclesDev.DataCheck.updateScrollWidth(self.focus)
end

function UnwrittenChroniclesDev.DataCheck.Panel:getSelectedEntry()
    local row = self.objects.items[self.objects.selected]
    return row and row.item or nil
end

function UnwrittenChroniclesDev.DataCheck.Panel:isEntryVisible(entry)
    return entry and self.typeVisibility[entry.type] ~= false
end

function UnwrittenChroniclesDev.DataCheck.Panel:refresh(selected)
    local selectedEntry = self:getSelectedEntry()
    if type(selected) == "number" then selectedEntry = UnwrittenChroniclesDev.DataCheck.entries[selected] end
    if type(selected) == "table" then selectedEntry = selected end
    if not self.objects then return end
    self.objects:clear()
    for _, entry in ipairs(UnwrittenChroniclesDev.DataCheck.entries) do
        entry.type = entry.type or UnwrittenChroniclesDev.DataCheck.getObjectType(entry.obj)
        entry.focusRows = entry.focusRows or {}
        if self:isEntryVisible(entry) then
            self.objects:addItem("[" .. entry.type .. "] " .. entry.name, entry)
        end
    end
    if #self.objects.items == 0 then
        self.objects.selected = 0
    else
        self.objects.selected = 1
        for index, row in ipairs(self.objects.items) do
            if row.item == selectedEntry then
                self.objects.selected = index
                break
            end
        end
    end
    UnwrittenChroniclesDev.DataCheck.updateScrollWidth(self.objects)
    self:refreshDetails()
end

function UnwrittenChroniclesDev.DataCheck.Panel:refreshDetails()
    self.modData:clear()
    self.fields:clear()
    self.focus:clear()
    local entry = self:getSelectedEntry()
    self.titleLabel:setName("Data Inspector: " .. tostring(entry and entry.name or "No selection")
        .. (entry and " [" .. tostring(entry.type) .. "]" or ""))
    if not entry then return end
    UnwrittenChroniclesDev.DataCheck.addModDataRows(self.modData, entry.obj)
    UnwrittenChroniclesDev.DataCheck.addFieldRows(self.fields, entry.obj)
    for _, text in ipairs(entry.focusRows or {}) do self.focus:addItem(text) end
    UnwrittenChroniclesDev.DataCheck.updateScrollWidth(self.modData)
    UnwrittenChroniclesDev.DataCheck.updateScrollWidth(self.fields)
    UnwrittenChroniclesDev.DataCheck.updateScrollWidth(self.focus)
    self.focusButton:setTitle("Focus")
    self.focusButton.backgroundColor = { r = 0, g = 0, b = 0, a = 0 }
    self.focusButton.backgroundColorMouseOver = { r = 0.3, g = 0.3, b = 0.3, a = 1 }
end

function UnwrittenChroniclesDev.DataCheck.Panel:onObjectSelected()
    self:refreshDetails()
end

function UnwrittenChroniclesDev.DataCheck.Panel:onFocusSelected()
    if self.focus.items[self.focus.selected] then
        self.focusButton:setTitle("Unfocus")
        self.focusButton.backgroundColor = { r = 0.65, g = 0, b = 0, a = 1 }
        self.focusButton.backgroundColorMouseOver = { r = 0.9, g = 0.1, b = 0.1, a = 1 }
    end
end

function UnwrittenChroniclesDev.DataCheck.Panel.onTypeFilterChanged(panel, index, selected, _, _, tickBox)
    if not panel or not tickBox then return end
    local objectType = tickBox:getOptionData(index)
    if not objectType then return end
    panel.typeVisibility[objectType] = selected
    panel:refresh(panel:getSelectedEntry())
end

function UnwrittenChroniclesDev.DataCheck.Panel:addFocusRow()
    local entry = self:getSelectedEntry()
    local row = self.fields.items[self.fields.selected]
    if not entry or not row or not row.text then return end
    entry.focusRows = entry.focusRows or {}
    for _, text in ipairs(entry.focusRows) do
        if text == row.text then return end
    end
    entry.focusRows[#entry.focusRows + 1] = row.text
    self.focus:addItem(row.text)
    UnwrittenChroniclesDev.DataCheck.updateScrollWidth(self.focus)
end

function UnwrittenChroniclesDev.DataCheck.Panel:removeFocusRow()
    local entry = self:getSelectedEntry()
    local row = self.focus.items[self.focus.selected]
    if not entry or not row then return end
    table.remove(entry.focusRows, self.focus.selected)
    self.focus:removeItemByIndex(self.focus.selected)
    self.focus.selected = math.min(self.focus.selected, #self.focus.items)
    self.focusButton:setTitle("Focus")
    self.focusButton.backgroundColor = { r = 0, g = 0, b = 0, a = 0 }
    self.focusButton.backgroundColorMouseOver = { r = 0.3, g = 0.3, b = 0.3, a = 1 }
end

function UnwrittenChroniclesDev.DataCheck.Panel:onClick(button)
    if button.internal == "REFRESH" then
        self:refresh(self.objects.selected)
    elseif button.internal == "REMOVE" then
        UnwrittenChroniclesDev.DataCheck.remove(self.objects.selected)
        self:refresh(self.objects.selected)
    elseif button.internal == "CLEAR" then
        UnwrittenChroniclesDev.DataCheck.clear()
        self:refresh(0)
    elseif button.internal == "CLIP" then
        UnwrittenChroniclesDev.DataCheck.copyDetails(self)
    elseif button.internal == "FOCUS" then
        if self.focus.items[self.focus.selected] and self.focusButton:getTitle() == "Unfocus" then
            self:removeFocusRow()
        else
            self:addFocusRow()
        end
    elseif button.internal == "CLEAR_FOCUS" then
        local entry = self:getSelectedEntry()
        if entry then entry.focusRows = {} end
        self.focus:clear()
        self.focusButton:setTitle("Focus")
        self.focusButton.backgroundColor = { r = 0, g = 0, b = 0, a = 0 }
        self.focusButton.backgroundColorMouseOver = { r = 0.3, g = 0.3, b = 0.3, a = 1 }
    elseif button.internal == "TP" then
        local entry = self:getSelectedEntry()
        UnwrittenChroniclesDev.DataCheck.teleportTo(entry and entry.obj)
    end
end

function UnwrittenChroniclesDev.DataCheck.Panel:close()
    UnwrittenChroniclesDev.DataCheck.ClosePanel()
end

function UnwrittenChroniclesDev.DataCheck.Panel:new(x, y, width, height)
    local panel = ISCollapsableWindow:new(x, y, width, height)
    setmetatable(panel, self)
    self.__index = self
    panel.title = "UnwrittenChroniclesZ Data Inspector"
    panel.minimumWidth = 1100
    panel.minimumHeight = 400
    panel.resizable = true
    return panel
end

Events.OnFillWorldObjectContextMenu.Remove(UnwrittenChroniclesDev.DataCheck.addWorldContext)
Events.OnFillWorldObjectContextMenu.Add(UnwrittenChroniclesDev.DataCheck.addWorldContext)
Events.OnFillInventoryObjectContextMenu.Remove(UnwrittenChroniclesDev.DataCheck.addInventoryContext)
Events.OnFillInventoryObjectContextMenu.Add(UnwrittenChroniclesDev.DataCheck.addInventoryContext)
