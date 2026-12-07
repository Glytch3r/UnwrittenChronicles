UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Zones = UnwrittenChroniclesDev.Zones or {}


UnwrittenChroniclesDev.Zones.MODULE = UnwrittenChroniclesDev.Zones.MODULE or "UnwrittenChroniclesZoneAdmin"
UnwrittenChroniclesDev.Zones.adminZones = UnwrittenChroniclesDev.Zones.adminZones or {}
UnwrittenChroniclesDev.Zones.window = UnwrittenChroniclesDev.Zones.window or nil
UnwrittenChroniclesDev.Zones.editorWindow = UnwrittenChroniclesDev.Zones.editorWindow or nil
UnwrittenChroniclesDev.Zones.testWindow = UnwrittenChroniclesDev.Zones.testWindow or nil
UnwrittenChroniclesDev.Zones.serverVehicleMode = UnwrittenChroniclesDev.Zones.serverVehicleMode or "observe"

local FONT_SMALL = getTextManager():getFontHeight(UIFont.Small)
local FONT_MEDIUM = getTextManager():getFontHeight(UIFont.Medium)
local ENTRY_HGT = FONT_SMALL + 8
local GAP = 8
local UI_PATH = "media/ui/UnwrittenChronicles/"
local FEATURE_PATH = "media/textures/zone/"

local FEATURE_DEFS = {
    { key = "isRad", label = "Rad", texture = "UnwrittenChroniclesZ_Zone_Rad", tooltip = "Radiation zone" },
    { key = "isHunt", label = "Hunt", texture = "UnwrittenChroniclesZ_Zone_Hunt", tooltip = "Hunt zone: range staff or hunt-authorized players may enter" },
    { key = "isBlaze", label = "Blaze", texture = "UnwrittenChroniclesZ_Zone_Blaze", tooltip = "Blaze zone: raises body temperature while inside, amount set by the Blaze Temp sandbox option" },
    { key = "isFrost", label = "Frost", texture = "UnwrittenChroniclesZ_Zone_Frost", tooltip = "Frost zone: lowers body temperature while inside, amount set by the Frost Temp sandbox option" },
    { key = "isBomb", label = "Bomb", texture = "UnwrittenChroniclesZ_Zone_Bomb", tooltip = "Bomb zone: the server randomly detonates explosions near players inside, tuned by the Bomb Zone sandbox options" },
    { key = "isMine", label = "Mine", texture = "UnwrittenChroniclesZ_Zone_MineField", tooltip = "Minefield zone" },
    { key = "isKos", label = "KoS", texture = "UnwrittenChroniclesZ_Zone_PvP", tooltip = "KoS zone: PvE profiles cannot enter. Existing characters inside this zone will need a safe location; offline characters must select one at login. Keep the Bunker recovery area accessible." },
    { key = "isPvE", label = "PvE", texture = "UnwrittenChroniclesZ_Zone_NonPvP", tooltip = "PvE / non-PvP zone" },
    { key = "isSafe", label = "Safe", texture = "UnwrittenChroniclesZ_Zone_Protected", tooltip = "Protected / safe zone" },
    { key = "isNoCamp", label = "NoCamp", texture = "UnwrittenChroniclesZ_Zone_NoCamp", tooltip = "No-camping zone: safehouses cannot be claimed inside and existing safehouses overlapping the zone are removed" },
    { key = "isNoFire", label = "NoFire", texture = "UnwrittenChroniclesZ_Zone_NoFire", tooltip = "No-fire zone: server extinguishes ground fire, campfires, fireplaces, barbecues and stoves inside, and stops burning players and zombies" },
    { key = "isCage", label = "Cage", texture = "UnwrittenChroniclesZ_Zone_Cage", tooltip = "Cage zone: confinement takes priority over public recovery. Keep valid dry ground inside; KoS and Blocked cannot be combined with Cage. Overlapping restrictions may require administrator correction." },
    { key = "isParty", label = "Party", texture = "UnwrittenChroniclesZ_Zone_Party", tooltip = "Party zone" },
    { key = "isRally", label = "Rally", texture = "UnwrittenChroniclesZ_Zone_Rally", tooltip = "Rally zone" },
    { key = "isSpecial", label = "Special", texture = "UnwrittenChroniclesZ_Zone_Special", tooltip = "Special zone" },
    { key = "isTrade", label = "Trade", texture = "UnwrittenChroniclesZ_Zone_Trade", tooltip = "Trade zone" },
    { key = "isSprint", label = "Sprint", texture = "UnwrittenChroniclesZ_Zone_Sprint", tooltip = "Sprinter-zombie zone" },
    { key = "isBlocked", label = "Blocked", texture = "UnwrittenChroniclesZ_Zone_Blocked", tooltip = "Blocked zone: all players rebound, including admins" },
}
local FEATURE_BY_KEY = {}
for _, def in ipairs(FEATURE_DEFS) do
    def.onTexture = getTexture(FEATURE_PATH .. def.texture .. ".png")
    def.offTexture = getTexture(FEATURE_PATH .. def.texture .. "_off.png")
    FEATURE_BY_KEY[def.key] = def
end

local PANEL_TEXTURES = {
    point1 = getTexture(UI_PATH .. "Point1.png"),
    point2 = getTexture(UI_PATH .. "Point2.png"),
    sync = getTexture(UI_PATH .. "sync.png"),
    syncOn = getTexture(UI_PATH .. "sync_on.png"),
    backup = getTexture(UI_PATH .. "backup.png"),
    reset = getTexture(UI_PATH .. "reset.png"),
    add = getTexture(UI_PATH .. "add.png"),
    delete = getTexture(UI_PATH .. "delete.png"),
    deleteOff = getTexture(UI_PATH .. "delete_off.png"),
    teleport = getTexture(UI_PATH .. "TP.png"),
    teleportOff = getTexture(UI_PATH .. "TP_off.png"),
    background = getTexture(UI_PATH .. "bg.png"),
}

function UnwrittenChroniclesDev.Zones.send(command, args)
    sendClientCommand(UnwrittenChroniclesDev.Zones.MODULE, command, args or {})
end

function UnwrittenChroniclesDev.Zones.addLabel(parent, text, x, y, color, font)
    color = color or { r = 0.85, g = 0.85, b = 0.85 }
    local label = ISLabel:new(x, y, ENTRY_HGT, text, color.r, color.g, color.b, 1, font or UIFont.Small, true)
    label.fullText = tostring(text or "")
    label:initialise()
    label:instantiate()
    parent:addChild(label)
    return label
end

function UnwrittenChroniclesDev.Zones.setLabel(label, text)
    if not label then return end
    if text ~= nil then label.fullText = tostring(text or "") end
    local str = label.fullText or ""
    if label.maxTextW then str = UnwrittenChroniclesZ.fitText(str, label.maxTextW, label.font) end
    if label.setNameWithoutMoving then
        label:setNameWithoutMoving(str)
    else
        label:setName(str)
    end
end

function UnwrittenChroniclesDev.Zones.addEntry(parent, text, x, y, width)
    local entry = ISTextEntryBox:new(tostring(text or ""), x, y, width, ENTRY_HGT)
    entry:initialise()
    entry:instantiate()
    parent:addChild(entry)
    return entry
end

function UnwrittenChroniclesDev.Zones.addButton(parent, text, x, y, width, target, callback)
    local button = ISButton:new(x, y, width, ENTRY_HGT, text, target, callback)
    button:initialise()
    button:instantiate()
    parent:addChild(button)
    return button
end

function UnwrittenChroniclesDev.Zones.addImageButton(parent, x, y, width, height, image, internal, tooltip, callback)
    local button = ISButton:new(x, y, width, height, "", parent, callback)
    button.internal = internal
    button.tooltip = tooltip
    button:initialise()
    button:instantiate()
    button:setImage(image)
    button.borderColor = { r = 0.35, g = 0.55, b = 0.75, a = 0.75 }
    parent:addChild(button)
    return button
end

function UnwrittenChroniclesDev.Zones.layoutWindowChrome(window)
    local buttonHeight = window:titleBarHeight() - 2
    local rightX = window.width - 1 - buttonHeight
    if window.pinButton then window.pinButton:setX(rightX) end
    if window.collapseButton then window.collapseButton:setX(rightX) end
    local rh = window:resizeWidgetHeight()
    if window.resizeWidget then
        window.resizeWidget:setX(window.width - rh)
        window.resizeWidget:setY(window.height - rh)
    end
    if window.resizeWidget2 then
        window.resizeWidget2:setY(window.height - rh)
        window.resizeWidget2:setWidth(window.width - rh)
    end
end

function UnwrittenChroniclesDev.Zones.resizeWindow(target, newWidth, newHeight)
    target:setWidth(math.max(newWidth, target.minimumWidth or 0))
    target:setHeight(math.max(newHeight, target.minimumHeight or 0))
    UnwrittenChroniclesDev.Zones.layoutWindowChrome(target)
    if target.layoutChildren then target:layoutChildren() end
end

function UnwrittenChroniclesDev.Zones.enableWindowResize(window)
    window:setResizable(true)
    if window.resizeWidget then window.resizeWidget.resizeFunction = UnwrittenChroniclesDev.Zones.resizeWindow end
    if window.resizeWidget2 then window.resizeWidget2.resizeFunction = UnwrittenChroniclesDev.Zones.resizeWindow end
    UnwrittenChroniclesDev.Zones.layoutWindowChrome(window)
end
function UnwrittenChroniclesDev.Zones.primarySegment(zone)
    return zone and zone.segments and zone.segments[1] or nil
end

function UnwrittenChroniclesDev.Zones.activeFlags(zone)
    local names = {}
    local features = zone and zone.features or {}
    for _, def in ipairs(FEATURE_DEFS) do
        if features[def.key] then names[#names + 1] = def.label end
    end
    return table.concat(names, ", ")
end

local function featureButtonColor(key)
    local mapText = UnwrittenChroniclesDev.Zones.MapText
    local color = mapText and mapText.featureColors and mapText.featureColors[key]
    return color or { r = 0.55, g = 0.55, b = 0.55 }
end

local function applyFeatureButtonColor(button, key, active)
    local color = featureButtonColor(key)
    local alpha = active and 1.0 or 0.18
    button.borderColor = { r = color.r, g = color.g, b = color.b, a = 1.0 }
    button.borderColorMouseOver = { r = color.r, g = color.g, b = color.b, a = 1.0 }
    button.backgroundColor = { r = color.r, g = color.g, b = color.b, a = alpha }
    button.backgroundColorMouseOver = { r = color.r, g = color.g, b = color.b, a = alpha }
end

function UnwrittenChroniclesDev.Zones.zoneById(id)
    for _, zone in ipairs(UnwrittenChroniclesDev.Zones.adminZones) do
        if zone.id == id then return zone end
    end
    return nil
end

UnwrittenChroniclesDev.Zones.Panel = ISCollapsableWindow:derive("UnwrittenChroniclesDev.Zones.Panel")

function UnwrittenChroniclesDev.Zones.Panel.onFilterChanged(entry)
    local panel = entry and entry.parent or nil
    if panel and panel.populateZones then panel:populateZones(panel:selectedZoneId()) end
end

function UnwrittenChroniclesDev.Zones.Panel:createChildren()
    ISCollapsableWindow.createChildren(self)
    UnwrittenChroniclesDev.Zones.enableWindowResize(self)

    local contentX = 13
    local top = self:titleBarHeight() + 8
    self.totalLabel = UnwrittenChroniclesDev.Zones.addLabel(self, "Total Zones: 0", contentX + 8, top, nil, UIFont.Medium)
    self.infoLabel = UnwrittenChroniclesDev.Zones.addLabel(self, "Double-click a zone for segments, priority, Z levels, and advanced access",
        contentX + 185, top, { r = 0.75, g = 0.88, b = 1.0 }, UIFont.Medium)

    self.zoneList = ISScrollingListBox:new(contentX, top + FONT_MEDIUM + 12 + ENTRY_HGT, self.width - 26, 220)
    self.zoneList:initialise()
    self.zoneList:instantiate()
    self.zoneList.itemheight = 24
    self.zoneList.selected = 0
    self.zoneList.font = UIFont.Small
    self.zoneList.doDrawItem = UnwrittenChroniclesDev.Zones.Panel.drawZoneItem
    self.zoneList.drawBorder = true
    self.zoneList.borderColor = { r = 0.2, g = 0.2, b = 0.5, a = 0.1 }
    self.zoneList.altBgColor = { r = 0.1, g = 0.1, b = 0.7, a = 0.3 }
    self.zoneList.listHeaderColor = { r = 0.0, g = 0.0, b = 0.4, a = 0.1 }
    self.zoneList:addColumn("Name", 4)
    self.zoneList:addColumn("Point 1", 235)
    self.zoneList:addColumn("Point 2 / Segments", 390)
    self.zoneList:addColumn("Pri", 555)
    self.zoneList:addColumn("Flags", 620)
    self.zoneList:setOnMouseDoubleClick(self, UnwrittenChroniclesDev.Zones.Panel.onEditZone)
    self:addChild(self.zoneList)

    local bigW, halfW, iconW, buttonH, spacing = 160, 78, 32, 32, 4
    self.point1Button = UnwrittenChroniclesDev.Zones.addImageButton(self, 0, 0, bigW, buttonH, PANEL_TEXTURES.point1,
        "POINT1", "Set point 1 of the primary segment to your server position", UnwrittenChroniclesDev.Zones.Panel.onPanelButton)
    self.deleteButton = UnwrittenChroniclesDev.Zones.addImageButton(self, 0, 0, bigW, buttonH, PANEL_TEXTURES.deleteOff,
        "DELETE", "Delete the selected zone", UnwrittenChroniclesDev.Zones.Panel.onPanelButton)
    self.restoreButton = UnwrittenChroniclesDev.Zones.addImageButton(self, 0, 0, halfW, buttonH, PANEL_TEXTURES.reset,

        "RESTORE", "Restore the last in-memory server backup", UnwrittenChroniclesDev.Zones.Panel.onPanelButton)
    self.backupButton = UnwrittenChroniclesDev.Zones.addImageButton(self, 0, 0, halfW, buttonH, PANEL_TEXTURES.backup,
        "BACKUP", "Capture an in-memory server backup of all zones", UnwrittenChroniclesDev.Zones.Panel.onPanelButton)

    self.featureButtons = {}
    for index = 1, 9 do
        local def = FEATURE_DEFS[index]
        self.featureButtons[def.key] = UnwrittenChroniclesDev.Zones.addImageButton(self, 0, 0, iconW, buttonH, def.offTexture,
            "FEATURE:" .. def.key, def.tooltip, UnwrittenChroniclesDev.Zones.Panel.onPanelButton)
    end

    self.point2Button = UnwrittenChroniclesDev.Zones.addImageButton(self, 0, 0, bigW, buttonH, PANEL_TEXTURES.point2,
        "POINT2", "Set point 2 of the primary segment to your server position", UnwrittenChroniclesDev.Zones.Panel.onPanelButton)
    self.teleportButton = UnwrittenChroniclesDev.Zones.addImageButton(self, 0, 0, bigW, buttonH, PANEL_TEXTURES.teleportOff,
        "TELEPORT", "Teleport to the center of the selected zone's primary segment", UnwrittenChroniclesDev.Zones.Panel.onPanelButton)
    self.syncButton = UnwrittenChroniclesDev.Zones.addImageButton(self, 0, 0, bigW, buttonH, PANEL_TEXTURES.sync,
        "SYNC", "Gold means zone state changed since the last explicit server re-broadcast", UnwrittenChroniclesDev.Zones.Panel.onPanelButton)

    for index = 10, 18 do
        local def = FEATURE_DEFS[index]
        self.featureButtons[def.key] = UnwrittenChroniclesDev.Zones.addImageButton(self, 0, 0, iconW, buttonH, def.offTexture,
            "FEATURE:" .. def.key, def.tooltip, UnwrittenChroniclesDev.Zones.Panel.onPanelButton)
    end

    self.filtersLabel = UnwrittenChroniclesDev.Zones.addLabel(self, "Filters:", contentX, 0, nil, UIFont.Medium)
    self.nameFilter = UnwrittenChroniclesDev.Zones.addEntry(self, "", contentX, 0, 226)
    self.point1Filter = UnwrittenChroniclesDev.Zones.addEntry(self, "", contentX + 231, 0, 150)
    self.point2Filter = UnwrittenChroniclesDev.Zones.addEntry(self, "", contentX + 386, 0, 160)
    self.flagsFilter = UnwrittenChroniclesDev.Zones.addEntry(self, "", contentX + 551, 0, self.width - 577)
    self.nameFilter.tooltip = "Filter by zone name"
    self.point1Filter.tooltip = "Filter by point 1"
    self.point2Filter.tooltip = "Filter by point 2 or segment count"
    self.flagsFilter.tooltip = "Filter by feature flags"
    self.nameFilter.onTextChange = UnwrittenChroniclesDev.Zones.Panel.onFilterChanged
    self.point1Filter.onTextChange = UnwrittenChroniclesDev.Zones.Panel.onFilterChanged
    self.point2Filter.onTextChange = UnwrittenChroniclesDev.Zones.Panel.onFilterChanged
    self.flagsFilter.onTextChange = UnwrittenChroniclesDev.Zones.Panel.onFilterChanged

    self.newZoneLabel = UnwrittenChroniclesDev.Zones.addLabel(self, "New Zone:", contentX, 0, nil, UIFont.Medium)
    self.newZoneName = UnwrittenChroniclesDev.Zones.addEntry(self, "", contentX, 0, 220)
    self.newZoneName.tooltip = "Zone name (server creates a stable ID)"
    self.newX1 = UnwrittenChroniclesDev.Zones.addEntry(self, "", contentX + 226, 0, 105)
    self.newX1.tooltip = "X1 (blank uses player X - 5)"
    self.newY1 = UnwrittenChroniclesDev.Zones.addEntry(self, "", contentX + 337, 0, 105)
    self.newY1.tooltip = "Y1 (blank uses player Y - 5)"
    self.newX2 = UnwrittenChroniclesDev.Zones.addEntry(self, "", contentX + 448, 0, 105)
    self.newX2.tooltip = "X2 (blank uses player X + 5)"
    self.newY2 = UnwrittenChroniclesDev.Zones.addEntry(self, "", contentX + 559, 0, 105)
    self.newY2.tooltip = "Y2 (blank uses player Y + 5)"
    self.addButton = UnwrittenChroniclesDev.Zones.addImageButton(self, contentX + 670, 0, 125, ENTRY_HGT,
        PANEL_TEXTURES.add, "ADD", "Create the zone on the server", UnwrittenChroniclesDev.Zones.Panel.onPanelButton)
    self.statusLabel = UnwrittenChroniclesDev.Zones.addLabel(self, "Requesting authoritative zone state...", contentX + 810, 0,
        { r = 0.70, g = 0.90, b = 0.70 })

    self:layoutChildren()
    self:populateZones(nil)
    UnwrittenChroniclesDev.Zones.send("requestAdminState")
end

function UnwrittenChroniclesDev.Zones.Panel:layoutChildren()
    local contentX, contentW = 13, self.width - 26
    local top = self:titleBarHeight() + 8
    local listY = top + FONT_MEDIUM + 12 + ENTRY_HGT
    local listHeight = math.max(120, self.height - listY - 246)
    self.zoneList:setX(contentX)
    self.zoneList:setY(listY)
    self.zoneList:setWidth(contentW)
    self.zoneList:setHeight(listHeight)
    self.zoneList.columns[1].size = 4
    self.zoneList.columns[2].size = math.floor(contentW * 0.20)
    self.zoneList.columns[3].size = math.floor(contentW * 0.33)
    self.zoneList.columns[4].size = math.floor(contentW * 0.47)
    self.zoneList.columns[5].size = math.floor(contentW * 0.53)

    local bigW, halfW, iconW, buttonH, spacing = 160, 78, 32, 32, 4
    local buttonY = self.zoneList:getBottom() + 12
    local buttonY2 = buttonY + buttonH + spacing
    local firstRow = { self.point1Button, self.deleteButton, self.restoreButton, self.backupButton }
    local firstX = { contentX, contentX + 164, contentX + 328, contentX + 410 }
    for index, button in ipairs(firstRow) do button:setX(firstX[index]); button:setY(buttonY) end
    local x = contentX + 492
    for index = 1, 9 do
        local button = self.featureButtons[FEATURE_DEFS[index].key]
        button:setX(x); button:setY(buttonY); x = x + iconW + spacing
    end

    self.point2Button:setX(contentX); self.point2Button:setY(buttonY2)
    self.teleportButton:setX(contentX + 164); self.teleportButton:setY(buttonY2)
    self.syncButton:setX(contentX + 328); self.syncButton:setY(buttonY2)
    x = contentX + 492
    for index = 10, 18 do
        local button = self.featureButtons[FEATURE_DEFS[index].key]
        button:setX(x); button:setY(buttonY2); x = x + iconW + spacing
    end

    local filterY = buttonY2 + buttonH + 9
    local entryY = filterY + FONT_MEDIUM + 3
    self.filtersLabel:setX(contentX); self.filtersLabel:setY(filterY)
    local col2 = math.floor(contentW * 0.20)

    local col3 = math.floor(contentW * 0.33)
    local flagsX = math.floor(contentW * 0.47)
    self.nameFilter:setX(contentX); self.nameFilter:setY(entryY); self.nameFilter:setWidth(col2 - 5)
    self.point1Filter:setX(contentX + col2); self.point1Filter:setY(entryY); self.point1Filter:setWidth(col3 - col2 - 5)
    self.point2Filter:setX(contentX + col3); self.point2Filter:setY(entryY); self.point2Filter:setWidth(flagsX - col3 - 5)
    self.flagsFilter:setX(contentX + flagsX); self.flagsFilter:setY(entryY); self.flagsFilter:setWidth(contentW - flagsX)

    local newLabelY = entryY + ENTRY_HGT + 9
    local newY = newLabelY + FONT_MEDIUM + 3
    self.newZoneLabel:setX(contentX); self.newZoneLabel:setY(newLabelY)
    local newControls = { self.newZoneName, self.newX1, self.newY1, self.newX2, self.newY2, self.addButton }
    local newX = { 0, 226, 337, 448, 559, 670 }
    for index, control in ipairs(newControls) do control:setX(contentX + newX[index]); control:setY(newY) end
    self.totalLabel.maxTextW = 169
    self.infoLabel.maxTextW = math.max(40, contentW - 193)
    self.statusLabel:setX(contentX); self.statusLabel:setY(newY + ENTRY_HGT + 4)
    self.statusLabel.maxTextW = math.max(40, contentW - 8)
    UnwrittenChroniclesDev.Zones.setLabel(self.totalLabel)
    UnwrittenChroniclesDev.Zones.setLabel(self.infoLabel)
    UnwrittenChroniclesDev.Zones.setLabel(self.statusLabel)
    self._lastLayoutW, self._lastLayoutH = self.width, self.height
end
function UnwrittenChroniclesDev.Zones.Panel:selectedZone()
    local item = self.zoneList.items[self.zoneList.selected]
    return item and item.item or nil
end

function UnwrittenChroniclesDev.Zones.Panel:selectedZoneId()
    local zone = self:selectedZone()
    return zone and zone.id or nil
end

function UnwrittenChroniclesDev.Zones.containsPlain(value, filter)
    filter = string.lower(tostring(filter or ""))
    if filter == "" then return true end
    return string.find(string.lower(tostring(value or "")), filter, 1, true) ~= nil
end

function UnwrittenChroniclesDev.Zones.Panel:zoneMatchesFilters(zone)
    local segment = UnwrittenChroniclesDev.Zones.primarySegment(zone)
    local point1 = segment and (tostring(segment.x1) .. "," .. tostring(segment.y1)) or ""
    local point2 = segment and (tostring(segment.x2) .. "," .. tostring(segment.y2)) or ""
    point2 = point2 .. " " .. tostring(#(zone.segments or {}))
    return UnwrittenChroniclesDev.Zones.containsPlain(zone.name, self.nameFilter and self.nameFilter:getText()) and
        UnwrittenChroniclesDev.Zones.containsPlain(point1, self.point1Filter and self.point1Filter:getText()) and
        UnwrittenChroniclesDev.Zones.containsPlain(point2, self.point2Filter and self.point2Filter:getText()) and
        UnwrittenChroniclesDev.Zones.containsPlain(UnwrittenChroniclesDev.Zones.activeFlags(zone), self.flagsFilter and self.flagsFilter:getText())
end

function UnwrittenChroniclesDev.Zones.Panel:populateZones(preferredId)
    self.zoneList:clear()
    local selected, visible = 0, 0
    for _, zone in ipairs(UnwrittenChroniclesDev.Zones.adminZones) do
        if self:zoneMatchesFilters(zone) then
            visible = visible + 1
            self.zoneList:addItem(zone.name or zone.id, zone)
            if preferredId and zone.id == preferredId then selected = visible end
        end
    end
    self.zoneList.selected = selected
    self._lastSelection = -1
    UnwrittenChroniclesDev.Zones.setLabel(self.totalLabel, "Total Zones: " .. tostring(#UnwrittenChroniclesDev.Zones.adminZones) ..
        (visible ~= #UnwrittenChroniclesDev.Zones.adminZones and " (" .. tostring(visible) .. " shown)" or ""))
end

function UnwrittenChroniclesDev.Zones.Panel.drawZoneItem(list, y, item, alt)
    if y + list:getYScroll() + list.itemheight < 0 or y + list:getYScroll() >= list.height then
        return y + list.itemheight
    end
    local zone = item.item
    if list.selected == item.index then
        list:drawRect(0, y, list:getWidth(), list.itemheight, 0.32, 0.70, 0.35, 0.16)
    elseif alt then
        list:drawRect(0, y, list:getWidth(), list.itemheight, 0.13, 0.30, 0.32, 0.32)
    end
    list:drawRectBorder(0, y, list:getWidth(), list.itemheight, 0.45, 0.30, 0.35, 0.45)
    local segment = UnwrittenChroniclesDev.Zones.primarySegment(zone)
    local p1 = segment and (segment.x1 .. "," .. segment.y1) or "-"
    local p2 = segment and (segment.x2 .. "," .. segment.y2) or "-"
    local count = #(zone.segments or {})
    if count > 1 then p2 = p2 .. "  [" .. tostring(count) .. "]" end
    list:drawText(UnwrittenChroniclesZ.fitText(zone.name or zone.id, math.max(24, list.columns[2].size - list.columns[1].size - 18), list.font), list.columns[1].size + 10, y + 4, 1, 1, 1, 0.95, list.font)
    list:drawText(p1, list.columns[2].size + 10, y + 4, 0.82, 0.82, 0.82, 0.95, list.font)
    list:drawText(p2, list.columns[3].size + 10, y + 4, 0.82, 0.82, 0.82, 0.95, list.font)
    list:drawText(tostring(zone.priority or 0), list.columns[4].size + 10, y + 4, 0.95, 0.85, 0.45, 0.95, list.font)
    local flagsRight = (list:isVScrollBarVisible() and list.vscroll.x or list.width) - 6
    list:drawText(UnwrittenChroniclesZ.fitText(UnwrittenChroniclesDev.Zones.activeFlags(zone), math.max(24, flagsRight - list.columns[5].size - 10), list.font), list.columns[5].size + 10, y + 4, 0.70, 0.90, 1.0, 0.95, list.font)
    return y + list.itemheight
end
function UnwrittenChroniclesDev.Zones.Panel:updateSelection()
    local zone = self:selectedZone()
    local hasZone = zone ~= nil
    local eligibility = hasZone and zone.eventEligibility or nil
    local locked = eligibility and eligibility.locked == true or false
    local featuresLocked = eligibility and eligibility.featuresLocked == true or false
    self.point1Button.enable = hasZone and not locked
    self.point2Button.enable = hasZone and not locked
    self.deleteButton.enable = hasZone and not locked
    self.teleportButton.enable = hasZone
    self.deleteButton:setImage(hasZone and PANEL_TEXTURES.delete or PANEL_TEXTURES.deleteOff)
    self.teleportButton:setImage(hasZone and PANEL_TEXTURES.teleport or PANEL_TEXTURES.teleportOff)
    for key, button in pairs(self.featureButtons) do
        local def = FEATURE_BY_KEY[key]
        local enabled = hasZone and not featuresLocked
        if key == "isSpecial" and eligibility then enabled = enabled and eligibility.canSpecial == true end
        if key == "isRally" and eligibility then enabled = enabled and eligibility.canRally == true end
        button.enable = enabled
        local active = hasZone and zone.features and zone.features[key] == true
        button:setImage(active and def.onTexture or def.offTexture)
        applyFeatureButtonColor(button, key, active)
        local reason = eligibility and eligibility.reason or ""
        if (key == "isSpecial" and eligibility and eligibility.canSpecial ~= true)
            or (key == "isRally" and eligibility and eligibility.canRally ~= true) then
            button.tooltip = def.tooltip .. (reason ~= "" and ("\n" .. reason) or "")
        else
            button.tooltip = def.tooltip
        end
    end
end

function UnwrittenChroniclesDev.Zones.Panel:prerender()

    if self._lastLayoutW ~= self.width or self._lastLayoutH ~= self.height then self:layoutChildren() end
    UnwrittenChroniclesDev.Zones.layoutWindowChrome(self)
    ISCollapsableWindow.prerender(self)
    if PANEL_TEXTURES.background then
        local bgX = (self.width - PANEL_TEXTURES.background:getWidth()) / 2
        self:drawTexture(PANEL_TEXTURES.background, bgX, 45, 0.30, 1, 1, 1)
    end
    self.syncButton:setImage(self.shouldSync and PANEL_TEXTURES.syncOn or PANEL_TEXTURES.sync)
    if self.zoneList.selected ~= self._lastSelection then
        self._lastSelection = self.zoneList.selected
        self:updateSelection()
    end
end
function UnwrittenChroniclesDev.Zones.Panel:onEditZone(zone)
    if not zone then return end
    UnwrittenChroniclesDev.Zones.Editor.ClosePanel()
    UnwrittenChroniclesDev.Zones.Editor.OpenPanel(zone.id, self)
end

function UnwrittenChroniclesDev.Zones.Panel:onPanelButton(button)
    local internal = button.internal
    local zone = self:selectedZone()

    if internal == "ADD" then
        self:markDirty()
        UnwrittenChroniclesDev.Zones.send("quickCreateZone", {
            name = self.newZoneName:getText(),
            x1 = self.newX1:getText(), y1 = self.newY1:getText(),
            x2 = self.newX2:getText(), y2 = self.newY2:getText(),
        })
        self.newZoneName:setText("")
        self.newX1:setText("")
        self.newY1:setText("")
        self.newX2:setText("")
        self.newY2:setText("")
        return
    elseif internal == "BACKUP" then
        UnwrittenChroniclesDev.Zones.send("backupZones")
        return
    elseif internal == "RESTORE" then
        local modal = ISModalDialog:new(
            getCore():getScreenWidth() / 2 - 175, getCore():getScreenHeight() / 2 - 75,
            350, 150, "Restore the last in-memory server zone backup?",
            true, self, UnwrittenChroniclesDev.Zones.Panel.onRestoreConfirmed, nil
        )
        modal:initialise()
        modal:addToUIManager()
        return
    elseif internal == "SYNC" then
        self.syncRequested = true
        for id, changes in pairs(self.pendingFeatureChanges or {}) do
            for feature, enabled in pairs(changes) do
                UnwrittenChroniclesDev.Zones.send("toggleFeature", {
                    id = id,
                    feature = feature,
                    enabled = enabled == true,
                })
            end
        end
        self.pendingFeatureChanges = {}
        UnwrittenChroniclesDev.Zones.send("syncZones")
        return
    end

    if not zone then return end
    if string.sub(internal, 1, 8) == "FEATURE:" then
        local key = string.sub(internal, 9)
        local enabled = not (zone.features and zone.features[key] == true)
        if key == "isCage" or key == "isBlocked" then
            zone.features = zone.features or {}
            zone.features[key] = enabled
            local otherKey = key == "isCage" and "isBlocked" or "isCage"
            zone.features[otherKey] = false
            self.pendingFeatureChanges[zone.id] = self.pendingFeatureChanges[zone.id] or {}
            self.pendingFeatureChanges[zone.id][key] = enabled
            self.pendingFeatureChanges[zone.id][otherKey] = false
            self:markDirty()
            self:updateSelection()
            return
        end
        self:markDirty()
        UnwrittenChroniclesDev.Zones.send("toggleFeature", {
            id = zone.id,
            feature = key,
            enabled = enabled,
        })
    elseif internal == "POINT1" then
        self:markDirty()
        UnwrittenChroniclesDev.Zones.send("setPrimaryPoint", { id = zone.id, corner = 1 })
    elseif internal == "POINT2" then
        self:markDirty()
        UnwrittenChroniclesDev.Zones.send("setPrimaryPoint", { id = zone.id, corner = 2 })
    elseif internal == "TELEPORT" then
        UnwrittenChroniclesDev.Zones.send("teleportToZone", { id = zone.id })
    elseif internal == "DELETE" then
        local modal = ISModalDialog:new(
            getCore():getScreenWidth() / 2 - 175, getCore():getScreenHeight() / 2 - 75,
            350, 150, "Delete zone '" .. tostring(zone.name) .. "' and all of its segments?",
            true, self, UnwrittenChroniclesDev.Zones.Panel.onDeleteConfirmed, nil, zone.id
        )
        modal:initialise()
        modal:addToUIManager()
    end
end
function UnwrittenChroniclesDev.Zones.Panel:onDeleteConfirmed(button, id)
    if button.internal == "YES" then
        self:markDirty()
        UnwrittenChroniclesDev.Zones.send("deleteZone", { id = id })
    end
end

function UnwrittenChroniclesDev.Zones.Panel:onRestoreConfirmed(button)
    if button.internal == "YES" then
        self:markDirty()
        UnwrittenChroniclesDev.Zones.send("restoreZones")
    end
end

function UnwrittenChroniclesDev.Zones.Panel:setServerState(args)
    local selectedId = self:selectedZoneId()
    UnwrittenChroniclesDev.Zones.adminZones = args.zones or {}
    UnwrittenChroniclesDev.Zones.serverVehicleMode = args.vehicleMode or "observe"
    self:populateZones(selectedId)
    self:updateSelection()
    UnwrittenChroniclesDev.Zones.setLabel(self.statusLabel, "Server: " .. tostring(#UnwrittenChroniclesDev.Zones.adminZones) .. " zones; border " ..
        tostring(args.borderWidth or 2) .. " tiles.")
    if self.syncRequested then
        self.syncRequested = false
        self.shouldSync = false
    end
    if UnwrittenChroniclesDev.Zones.editorWindow then UnwrittenChroniclesDev.Zones.editorWindow:refreshFromState() end
end

function UnwrittenChroniclesDev.Zones.Panel:markDirty()
    self.shouldSync = true
    if self.syncButton then self.syncButton:setImage(PANEL_TEXTURES.syncOn) end
end

function UnwrittenChroniclesDev.Zones.markZoneDirty()
    if UnwrittenChroniclesDev.Zones.window then UnwrittenChroniclesDev.Zones.window:markDirty() end
end
function UnwrittenChroniclesDev.Zones.Panel:setStatus(text)
    if self.statusLabel then UnwrittenChroniclesDev.Zones.setLabel(self.statusLabel, text) end
end

function UnwrittenChroniclesDev.Zones.Panel:close()
    UnwrittenChroniclesDev.Zones.ClosePanel()
end

function UnwrittenChroniclesDev.Zones.Panel:new(x, y, width, height)
    local o = ISCollapsableWindow:new(x, y, width, height)
    setmetatable(o, self)
    self.__index = self
    o.title = "UnwrittenChroniclesZ Zone Editor"
    o.resizable = true
    o.minimumWidth = 900
    o.minimumHeight = 480
    o.shouldSync = false
    o.syncRequested = false
    o.pendingFeatureChanges = {}
    o.borderColor = { r = 0.81, g = 0.92, b = 0.84, a = 0.75 }
    o.backgroundColor = { r = 0.1, g = 0.1, b = 0.1, a = 0.90 }
    o.moveWithMouse = true
    return o
end

function UnwrittenChroniclesDev.Zones.Panel:titleBarHeight()
    return 24
end

UnwrittenChroniclesDev.Zones.Editor = ISCollapsableWindow:derive("UnwrittenChroniclesDev.Zones.Editor")

function UnwrittenChroniclesDev.Zones.Editor:createChildren()
    ISCollapsableWindow.createChildren(self)
    UnwrittenChroniclesDev.Zones.enableWindowResize(self)
    local top = self:titleBarHeight() + GAP
    local leftX, leftW = GAP, 330
    local rightX = leftX + leftW + GAP
    local fieldX = rightX + 108
    local fieldW = self.width - fieldX - GAP

    self.segmentTitle = UnwrittenChroniclesDev.Zones.addLabel(self, "Segments (rectangles sharing this zone ID)", leftX, top)
    self.segmentList = ISScrollingListBox:new(leftX, top + ENTRY_HGT, leftW, 180)
    self.segmentList:initialise()
    self.segmentList:instantiate()
    self.segmentList.itemheight = 24
    self.segmentList.selected = 0
    self.segmentList.font = UIFont.Small
    self.segmentList.doDrawItem = UnwrittenChroniclesDev.Zones.Editor.drawSegmentItem
    self:addChild(self.segmentList)

    self.addSegmentButton = UnwrittenChroniclesDev.Zones.addButton(self, "Add Segment", leftX, 0, 105, self, UnwrittenChroniclesDev.Zones.Editor.onAddSegment)
    self.saveSegmentButton = UnwrittenChroniclesDev.Zones.addButton(self, "Save Segment", leftX + 109, 0, 105, self, UnwrittenChroniclesDev.Zones.Editor.onSaveSegment)
    self.removeSegmentButton = UnwrittenChroniclesDev.Zones.addButton(self, "Remove", leftX + 218, 0, 104, self, UnwrittenChroniclesDev.Zones.Editor.onRemoveSegment)
    self.activeFeaturesTitle = UnwrittenChroniclesDev.Zones.addLabel(self, "Active features", leftX, 0, { r = 1, g = 0.85, b = 0.35 })
    self.featureLine1 = UnwrittenChroniclesDev.Zones.addLabel(self, "", leftX, 0, { r = 0.70, g = 0.90, b = 1.0 })
    self.featureLine2 = UnwrittenChroniclesDev.Zones.addLabel(self, "", leftX, 0, { r = 0.70, g = 0.90, b = 1.0 })

    local y = top
    UnwrittenChroniclesDev.Zones.addLabel(self, "Zone ID", rightX, y)
    self.idEntry = UnwrittenChroniclesDev.Zones.addEntry(self, "", fieldX, y, fieldW)
    self.idEntry:setEditable(false)
    y = y + ENTRY_HGT + GAP
    UnwrittenChroniclesDev.Zones.addLabel(self, "Display name", rightX, y)
    self.nameEntry = UnwrittenChroniclesDev.Zones.addEntry(self, "", fieldX, y, fieldW)
    y = y + ENTRY_HGT + GAP
    UnwrittenChroniclesDev.Zones.addLabel(self, "Priority", rightX, y)
    self.priorityEntry = UnwrittenChroniclesDev.Zones.addEntry(self, "0", fieldX, y, 100)

    y = y + ENTRY_HGT + GAP
    UnwrittenChroniclesDev.Zones.addLabel(self, "Z levels", rightX, y)
    self.zModeCombo = ISComboBox:new(fieldX, y, 155, ENTRY_HGT, self, nil)
    self.zModeCombo:initialise()
    self.zModeCombo:instantiate()
    self.zModeCombo:addOptionWithData("All Z levels", "all")
    self.zModeCombo:addOptionWithData("Floor range", "floor")

    self:addChild(self.zModeCombo)
    UnwrittenChroniclesDev.Zones.addLabel(self, "Min", fieldX + 166, y)
    self.zMinEntry = UnwrittenChroniclesDev.Zones.addEntry(self, "0", fieldX + 198, y, 55)
    UnwrittenChroniclesDev.Zones.addLabel(self, "Max excl.", fieldX + 263, y)
    self.zMaxEntry = UnwrittenChroniclesDev.Zones.addEntry(self, "1", fieldX + 323, y, 55)

    y = y + ENTRY_HGT + GAP
    UnwrittenChroniclesDev.Zones.addLabel(self, "Deny tags", rightX, y)
    self.denyEntry = UnwrittenChroniclesDev.Zones.addEntry(self, "", fieldX, y, fieldW)
    y = y + ENTRY_HGT + GAP

    y = y + ENTRY_HGT + GAP
    self.adminBypass = ISTickBox:new(fieldX, y, 190, ENTRY_HGT, "", self, nil)
    self.adminBypass:initialise()
    self.adminBypass:instantiate()
    self.adminBypass:addOption("Admins bypass policy")
    self:addChild(self.adminBypass)

    y = y + ENTRY_HGT + GAP * 2
    self.cornersTitle = UnwrittenChroniclesDev.Zones.addLabel(self, "Selected segment corners", rightX, y, { r = 1, g = 0.85, b = 0.35 })
    y = y + ENTRY_HGT
    UnwrittenChroniclesDev.Zones.addLabel(self, "Point 1", rightX, y)
    self.x1Entry = UnwrittenChroniclesDev.Zones.addEntry(self, "", fieldX, y, 85)
    self.y1Entry = UnwrittenChroniclesDev.Zones.addEntry(self, "", fieldX + 90, y, 85)
    self.point1Button = UnwrittenChroniclesDev.Zones.addButton(self, "Use Player", fieldX + 180, y, 95, self, UnwrittenChroniclesDev.Zones.Editor.onPoint1)
    y = y + ENTRY_HGT + GAP
    UnwrittenChroniclesDev.Zones.addLabel(self, "Point 2", rightX, y)
    self.x2Entry = UnwrittenChroniclesDev.Zones.addEntry(self, "", fieldX, y, 85)
    self.y2Entry = UnwrittenChroniclesDev.Zones.addEntry(self, "", fieldX + 90, y, 85)
    self.point2Button = UnwrittenChroniclesDev.Zones.addButton(self, "Use Player", fieldX + 180, y, 95, self, UnwrittenChroniclesDev.Zones.Editor.onPoint2)

    y = y + ENTRY_HGT + GAP * 2
    self.saveButton = UnwrittenChroniclesDev.Zones.addButton(self, "Save Zone Settings", rightX, y, 160, self, UnwrittenChroniclesDev.Zones.Editor.onSave)
    self.closeEditorButton = UnwrittenChroniclesDev.Zones.addButton(self, "Close", rightX + 168, y, 90, self, UnwrittenChroniclesDev.Zones.Editor.onCloseButton)
    y = y + ENTRY_HGT + GAP * 2
    self.advancedHelp = UnwrittenChroniclesDev.Zones.addLabel(self,
        "Advanced policy tags are comma-separated. Z maximum is exclusive.", rightX, y,
        { r = 0.65, g = 0.72, b = 0.78 })

    self.statusLabel = UnwrittenChroniclesDev.Zones.addLabel(self, "", GAP, self.height - ENTRY_HGT - GAP - self:resizeWidgetHeight(),
        { r = 0.75, g = 0.9, b = 0.75 })
    self:layoutChildren()
    self:loadZone(UnwrittenChroniclesDev.Zones.zoneById(self.zoneId))
end

function UnwrittenChroniclesDev.Zones.Editor.drawSegmentItem(list, y, item, alt)
    if y + list:getYScroll() + list.itemheight < 0 or y + list:getYScroll() >= list.height then
        return y + list.itemheight
    end
    if list.selected == item.index then
        list:drawRect(0, y, list:getWidth(), list.itemheight, 0.32, 0.70, 0.35, 0.16)
    elseif alt then
        list:drawRect(0, y, list:getWidth(), list.itemheight, 0.13, 0.30, 0.32, 0.32)
    end
    list:drawRectBorder(0, y, list:getWidth(), list.itemheight, 0.45, 0.30, 0.35, 0.45)
    list:drawText(UnwrittenChroniclesZ.fitText(item.text, math.max(24, (list:isVScrollBarVisible() and list.vscroll.x or list.width) - 20), list.font), 10, y + 1, 1, 1, 1, 0.95, list.font)
    return y + list.itemheight
end

function UnwrittenChroniclesDev.Zones.Editor:layoutChildren()
    local top = self:titleBarHeight() + GAP
    local listHeight = math.max(120, self.height - top - 170)
    self.segmentList:setY(top + ENTRY_HGT)
    self.segmentList:setHeight(listHeight)
    local buttonsY = self.segmentList:getBottom() + GAP
    self.addSegmentButton:setY(buttonsY)
    self.saveSegmentButton:setY(buttonsY)
    self.removeSegmentButton:setY(buttonsY)
    local featureY = buttonsY + ENTRY_HGT + GAP * 2
    self.activeFeaturesTitle:setY(featureY)
    self.featureLine1:setY(featureY + ENTRY_HGT)
    self.featureLine2:setY(featureY + ENTRY_HGT + FONT_SMALL)
    self.featureLine1.maxTextW = 322
    self.featureLine2.maxTextW = 322

    local fieldX = GAP + 330 + GAP + 108
    local fieldW = math.max(120, self.width - fieldX - GAP)
    self.idEntry:setWidth(fieldW)
    self.nameEntry:setWidth(fieldW)
    self.denyEntry:setWidth(fieldW)
    self.statusLabel:setY(self.height - ENTRY_HGT - GAP - self:resizeWidgetHeight())
    self.statusLabel.maxTextW = math.max(40, self.width - 24)
    UnwrittenChroniclesDev.Zones.setLabel(self.featureLine1)
    UnwrittenChroniclesDev.Zones.setLabel(self.featureLine2)
    UnwrittenChroniclesDev.Zones.setLabel(self.statusLabel)
    self._lastLayoutW, self._lastLayoutH = self.width, self.height
end
function UnwrittenChroniclesDev.Zones.Editor:selectedSegment()
    local item = self.segmentList.items[self.segmentList.selected]
    return item and item.item or nil
end

function UnwrittenChroniclesDev.Zones.Editor:eventEligibility()
    local zone = UnwrittenChroniclesDev.Zones.zoneById(self.zoneId)
    return zone and zone.eventEligibility or nil
end

function UnwrittenChroniclesDev.Zones.Editor:applyEventLock()
    local eligibility = self:eventEligibility()
    local locked = eligibility and eligibility.locked == true or false
    local hasSegment = self:selectedSegment() ~= nil
    self.saveButton.enable = not locked
    self.addSegmentButton.enable = not locked
    self.saveSegmentButton.enable = hasSegment and not locked
    self.removeSegmentButton.enable = hasSegment and not locked
    self.point1Button.enable = not locked
    self.point2Button.enable = not locked
    self.nameEntry:setEditable(not locked)
    self.priorityEntry:setEditable(not locked)
    self.zMinEntry:setEditable(not locked)
    self.zMaxEntry:setEditable(not locked)
    self.denyEntry:setEditable(not locked)
    self.x1Entry:setEditable(not locked)
    self.y1Entry:setEditable(not locked)
    self.x2Entry:setEditable(not locked)
    self.y2Entry:setEditable(not locked)
    self.zModeCombo:setEnabled(not locked)
    self.adminBypass.enable = not locked
    if locked then
        UnwrittenChroniclesDev.Zones.setLabel(self.statusLabel, eligibility.reason or "Special event zone is locked")
    end
end

function UnwrittenChroniclesDev.Zones.Editor:loadZone(zone)
    if not zone then
        UnwrittenChroniclesDev.Zones.setLabel(self.statusLabel, "Zone no longer exists.")
        self.saveButton.enable = false
        return
    end
    self.zoneId = zone.id
    self.title = "Edit Zone: " .. tostring(zone.name)
    self.idEntry:setText(zone.id)
    self.nameEntry:setText(zone.name or zone.id)
    self.priorityEntry:setText(tostring(zone.priority or 0))

    self.zModeCombo:setSelectedData(zone.zMode or "all")
    self.zMinEntry:setText(tostring(zone.zMin or 0))
    self.zMaxEntry:setText(tostring(zone.zMaxExclusive or 1))
    self.denyEntry:setText(zone.denyTags or "")
    self.adminBypass:setSelected(1, zone.adminBypass ~= false)

    local names = {}
    for _, def in ipairs(FEATURE_DEFS) do
        if zone.features and zone.features[def.key] then names[#names + 1] = def.label end
    end
    local first, second = {}, {}
    for index, name in ipairs(names) do
        if index <= 9 then first[#first + 1] = name else second[#second + 1] = name end
    end
    UnwrittenChroniclesDev.Zones.setLabel(self.featureLine1, #first > 0 and table.concat(first, ", ") or "None")
    UnwrittenChroniclesDev.Zones.setLabel(self.featureLine2, table.concat(second, ", "))

    local selected = self:selectedSegment()
    local selectedIndex = selected and selected.index or 1
    self.segmentList:clear()
    self.segmentList.selected = 0
    for _, segment in ipairs(zone.segments or {}) do
        self.segmentList:addItem(
            tostring(segment.index) .. ": (" .. segment.x1 .. "," .. segment.y1 .. ") to (" ..
            segment.x2 .. "," .. segment.y2 .. ")", segment
        )
        if segment.index == selectedIndex then self.segmentList.selected = #self.segmentList.items end
    end
    if self.segmentList.selected == 0 and #self.segmentList.items > 0 then self.segmentList.selected = 1 end
    self._lastSegmentSelection = -1
    self.saveButton.enable = true
    self:applyEventLock()
end

function UnwrittenChroniclesDev.Zones.Editor:refreshFromState()
    local zone = UnwrittenChroniclesDev.Zones.zoneById(self.zoneId)
    if not zone then
        self:close()
        return
    end
    self:loadZone(zone)
end

function UnwrittenChroniclesDev.Zones.Editor:prerender()
    if self._lastLayoutW ~= self.width or self._lastLayoutH ~= self.height then self:layoutChildren() end
    UnwrittenChroniclesDev.Zones.layoutWindowChrome(self)
    ISCollapsableWindow.prerender(self)
    if self.segmentList.selected ~= self._lastSegmentSelection then
        self._lastSegmentSelection = self.segmentList.selected
        local segment = self:selectedSegment()
        if segment then
            self.x1Entry:setText(tostring(segment.x1))
            self.y1Entry:setText(tostring(segment.y1))
            self.x2Entry:setText(tostring(segment.x2))
            self.y2Entry:setText(tostring(segment.y2))
        end
    end
    self:applyEventLock()
end
function UnwrittenChroniclesDev.Zones.Editor:zoneArgs(includeRegion)
    local args = {
        id = self.zoneId,
        name = self.nameEntry:getText(),
        priority = self.priorityEntry:getText(),
        zMode = self.zModeCombo:getOptionData(self.zModeCombo.selected),
        zMin = self.zMinEntry:getText(),
        zMaxExclusive = self.zMaxEntry:getText(),
        denyTags = self.denyEntry:getText(),
        adminBypass = self.adminBypass:isSelected(1),
    }
    if includeRegion then
        args.x1, args.y1 = self.x1Entry:getText(), self.y1Entry:getText()
        args.x2, args.y2 = self.x2Entry:getText(), self.y2Entry:getText()
    end
    return args
end

function UnwrittenChroniclesDev.Zones.Editor:onSave()
    UnwrittenChroniclesDev.Zones.markZoneDirty()
    UnwrittenChroniclesDev.Zones.send("updateZone", self:zoneArgs(false))
end

function UnwrittenChroniclesDev.Zones.Editor:onAddSegment()
    UnwrittenChroniclesDev.Zones.markZoneDirty()
    UnwrittenChroniclesDev.Zones.send("addSegment", self:zoneArgs(true))
end

function UnwrittenChroniclesDev.Zones.Editor:onSaveSegment()
    local segment = self:selectedSegment()
    if not segment then return end
    UnwrittenChroniclesDev.Zones.markZoneDirty()
    local args = self:zoneArgs(true)
    args.regionIndex = segment.index
    UnwrittenChroniclesDev.Zones.send("updateSegment", args)
end

function UnwrittenChroniclesDev.Zones.Editor:onRemoveSegment()

    local segment = self:selectedSegment()
    if segment then
        UnwrittenChroniclesDev.Zones.markZoneDirty()
        UnwrittenChroniclesDev.Zones.send("removeSegment", { id = self.zoneId, regionIndex = segment.index })
    end
end

function UnwrittenChroniclesDev.Zones.setPoint(xEntry, yEntry)
    local pl = getPlayer()
    if not pl then return end
    xEntry:setText(tostring(math.floor(pl:getX())))
    yEntry:setText(tostring(math.floor(pl:getY())))
end

function UnwrittenChroniclesDev.Zones.Editor:onPoint1() UnwrittenChroniclesDev.Zones.setPoint(self.x1Entry, self.y1Entry) end
function UnwrittenChroniclesDev.Zones.Editor:onPoint2() UnwrittenChroniclesDev.Zones.setPoint(self.x2Entry, self.y2Entry) end

function UnwrittenChroniclesDev.Zones.Editor:onCloseButton()
    UnwrittenChroniclesDev.Zones.Editor.ClosePanel()
end

function UnwrittenChroniclesDev.Zones.Editor:setStatus(text)
    if self.statusLabel then UnwrittenChroniclesDev.Zones.setLabel(self.statusLabel, text) end
end

function UnwrittenChroniclesDev.Zones.Editor:close()
    UnwrittenChroniclesDev.Zones.Editor.ClosePanel()
end

function UnwrittenChroniclesDev.Zones.Editor:new(x, y, width, height, zoneId, parent)
    local o = ISCollapsableWindow:new(x, y, width, height)
    setmetatable(o, self)
    self.__index = self
    o.title = "Edit Zone"
    o.resizable = true
    o.minimumWidth = 860
    o.minimumHeight = 480
    o.zoneId = zoneId
    o.parentWindow = parent
    if parent then parent.childEditor = o end
    return o
end

UnwrittenChroniclesDev.Zones.TestRemote = ISCollapsableWindow:derive("UnwrittenChroniclesDev.Zones.TestRemote")

function UnwrittenChroniclesDev.Zones.TestRemote:createChildren()
    ISCollapsableWindow.createChildren(self)
    UnwrittenChroniclesDev.Zones.enableWindowResize(self)
    local x, y = GAP, self:titleBarHeight() + GAP
    self.showBorders = ISTickBox:new(x, y, 180, ENTRY_HGT, "", self, UnwrittenChroniclesDev.Zones.TestRemote.onShowBorders)
    self.showBorders:initialise()
    self.showBorders:instantiate()
    self.showBorders:addOption("Show zone borders")
    self.showBorders:setSelected(1, UnwrittenChroniclesDev.Zones.Visualization == nil or
        UnwrittenChroniclesDev.Zones.Visualization.isEnabledForPlayer(getPlayer()))
    self:addChild(self.showBorders)
    self.borderLegend = UnwrittenChroniclesDev.Zones.addLabel(self, "Blue: 2 outside    Orange: 2 inside", x + 190, y + 2,
        { r = 0.55, g = 0.78, b = 1.0 })

    y = y + ENTRY_HGT + GAP
    self.vehicleLabel = UnwrittenChroniclesDev.Zones.addLabel(self, "Vehicle", x, y + 2)
    self.vehicleCombo = ISComboBox:new(x + 70, y, 180, ENTRY_HGT, self, nil)
    self.vehicleCombo:initialise()
    self.vehicleCombo:instantiate()
    self.vehicleCombo:addOptionWithData("Observe only", "observe")
    self.vehicleCombo:addOptionWithData("Rebound", "rebound")
    self.vehicleCombo:setSelectedData(UnwrittenChroniclesDev.Zones.serverVehicleMode)
    self:addChild(self.vehicleCombo)
    self.applyVehicleButton = UnwrittenChroniclesDev.Zones.addButton(self, "Apply Vehicle Mode", x + 258, y, 155, self, UnwrittenChroniclesDev.Zones.TestRemote.onApplyVehicle)

    y = y + ENTRY_HGT + GAP
    self.targetLabel = UnwrittenChroniclesDev.Zones.addLabel(self, "Target", x, y + 2)
    self.targetUser = UnwrittenChroniclesDev.Zones.addEntry(self, getPlayer() and getPlayer():getUsername() or "UC", x + 70, y, 180)
    y = y + ENTRY_HGT + GAP
    self.profileLabel = UnwrittenChroniclesDev.Zones.addLabel(self, "Profile", x, y + 2)
    self.profileCombo = ISComboBox:new(x + 70, y, 180, ENTRY_HGT, self, nil)
    self.profileCombo:initialise()
    self.profileCombo:instantiate()
    self.profileCombo:addOptionWithData("No tags", "none")
    self.profileCombo:addOptionWithData("PvE", "pve")
    self.profileCombo:addOptionWithData("Range staff", "range_staff")
    self.profileCombo:addOptionWithData("PvE + range", "both")
    self:addChild(self.profileCombo)
    self.applyProfileButton = UnwrittenChroniclesDev.Zones.addButton(self, "Apply Test Profile", x + 258, y, 155, self, UnwrittenChroniclesDev.Zones.TestRemote.onApplyProfile)

    y = y + ENTRY_HGT + GAP * 2
    self.featureLabel = UnwrittenChroniclesDev.Zones.addLabel(self, "Feature-zone tester (all UnwrittenChroniclesZ zone flags)", x, y,
        { r = 1, g = 0.85, b = 0.35 })
    y = y + ENTRY_HGT
    self.featureCombo = ISComboBox:new(x, y, self.width - GAP * 2, ENTRY_HGT, self, nil)
    self.featureCombo:initialise()
    self.featureCombo:instantiate()
    for _, def in ipairs(FEATURE_DEFS) do
        self.featureCombo:addOptionWithData(def.label .. "  (" .. def.key .. ")", def.key)
    end

    self:addChild(self.featureCombo)
    y = y + ENTRY_HGT + GAP
    self.testFeatureButton = UnwrittenChroniclesDev.Zones.addButton(self, "Move Target to Nearest Feature Zone", x, y, 270, self, UnwrittenChroniclesDev.Zones.TestRemote.onTestFeature)
    self.probeButton = UnwrittenChroniclesDev.Zones.addButton(self, "Probe Target's Current Authority", x + 278, y, 240, self, UnwrittenChroniclesDev.Zones.TestRemote.onProbe)
    y = y + ENTRY_HGT + GAP
    self.cageButton = UnwrittenChroniclesDev.Zones.addButton(self, "Cage Target", x, y, 160, self, UnwrittenChroniclesDev.Zones.TestRemote.onCage)
    self.releaseButton = UnwrittenChroniclesDev.Zones.addButton(self, "Release Target", x + 168, y, 160, self, UnwrittenChroniclesDev.Zones.TestRemote.onRelease)
    y = y + ENTRY_HGT + GAP * 2
    self.testHelp1 = UnwrittenChroniclesDev.Zones.addLabel(self, "Feature tester locates and teleports; it does not fake gameplay effects that are not ported yet.",
        x, y, { r = 0.65, g = 0.72, b = 0.78 })
    self.testHelp2 = UnwrittenChroniclesDev.Zones.addLabel(self, "Cage is server-authoritative and confines the target to the nearest Cage zone.",
        x, y + FONT_SMALL, { r = 0.65, g = 0.72, b = 0.78 })
    self.statusLabel = UnwrittenChroniclesDev.Zones.addLabel(self, "Requesting authoritative test state...", x,
        self.height - ENTRY_HGT - GAP - self:resizeWidgetHeight(), { r = 0.75, g = 0.9, b = 0.75 })
    self:layoutChildren()
    UnwrittenChroniclesDev.Zones.send("requestAdminState")
end

function UnwrittenChroniclesDev.Zones.TestRemote:layoutChildren()
    local contentW = self.width - GAP * 2
    self.featureCombo:setWidth(contentW)
    self.probeButton:setX(GAP + math.floor(contentW / 2) + 4)
    self.probeButton:setWidth(math.max(150, math.floor(contentW / 2) - 4))
    self.testFeatureButton:setWidth(math.max(180, math.floor(contentW / 2) - 4))
    self.statusLabel:setY(self.height - ENTRY_HGT - GAP - self:resizeWidgetHeight())
    self.testHelp1.maxTextW = contentW
    self.testHelp2.maxTextW = contentW
    self.statusLabel.maxTextW = contentW
    UnwrittenChroniclesDev.Zones.setLabel(self.testHelp1)
    UnwrittenChroniclesDev.Zones.setLabel(self.testHelp2)
    UnwrittenChroniclesDev.Zones.setLabel(self.statusLabel)
    self._lastLayoutW, self._lastLayoutH = self.width, self.height
end

function UnwrittenChroniclesDev.Zones.TestRemote:prerender()
    if self._lastLayoutW ~= self.width or self._lastLayoutH ~= self.height then self:layoutChildren() end
    UnwrittenChroniclesDev.Zones.layoutWindowChrome(self)
    ISCollapsableWindow.prerender(self)
end

function UnwrittenChroniclesDev.Zones.TestRemote:onShowBorders(index, selected)
    if UnwrittenChroniclesDev.Zones.Visualization and UnwrittenChroniclesDev.Zones.Visualization.setPlayerEnabled then
        UnwrittenChroniclesDev.Zones.Visualization.setPlayerEnabled(getPlayer(), selected)
    end
end

function UnwrittenChroniclesDev.Zones.TestRemote:onApplyVehicle()
    UnwrittenChroniclesDev.Zones.send("vehicleMode", { mode = self.vehicleCombo:getOptionData(self.vehicleCombo.selected) })
end

function UnwrittenChroniclesDev.Zones.TestRemote:onApplyProfile()
    UnwrittenChroniclesDev.Zones.send("profile", {
        username = self.targetUser:getText(),
        profile = self.profileCombo:getOptionData(self.profileCombo.selected),
    })
end

function UnwrittenChroniclesDev.Zones.TestRemote:onTestFeature()
    UnwrittenChroniclesDev.Zones.send("testFeature", {
        username = self.targetUser:getText(),
        feature = self.featureCombo:getOptionData(self.featureCombo.selected),
    })
end

function UnwrittenChroniclesDev.Zones.TestRemote:onProbe()
    UnwrittenChroniclesDev.Zones.send("probeFeature", { username = self.targetUser:getText() })
end

function UnwrittenChroniclesDev.Zones.TestRemote:onCage()
    UnwrittenChroniclesDev.Zones.send("cagePlayer", { username = self.targetUser:getText() })
end

function UnwrittenChroniclesDev.Zones.TestRemote:onRelease()
    UnwrittenChroniclesDev.Zones.send("uncagePlayer", { username = self.targetUser:getText() })
end

function UnwrittenChroniclesDev.Zones.TestRemote:setServerState(args)
    UnwrittenChroniclesDev.Zones.serverVehicleMode = args.vehicleMode or "observe"
    if self.vehicleCombo then self.vehicleCombo:setSelectedData(UnwrittenChroniclesDev.Zones.serverVehicleMode) end
end

function UnwrittenChroniclesDev.Zones.TestRemote:setStatus(text)
    if self.statusLabel then UnwrittenChroniclesDev.Zones.setLabel(self.statusLabel, text) end
end

function UnwrittenChroniclesDev.Zones.TestRemote:close()
    UnwrittenChroniclesDev.Zones.TestRemote.ClosePanel()
end

function UnwrittenChroniclesDev.Zones.TestRemote:new(x, y, width, height)
    local o = ISCollapsableWindow:new(x, y, width, height)
    setmetatable(o, self)
    self.__index = self
    o.title = "UnwrittenChroniclesZ Test Control Remote"
    o.resizable = true
    o.minimumWidth = 520
    o.minimumHeight = 390
    o.moveWithMouse = true
    return o
end

function UnwrittenChroniclesDev.Zones.Panel.onServerCommand(module, command, args)
    if module ~= UnwrittenChroniclesDev.Zones.MODULE then return end
    if command == "adminState" then
        UnwrittenChroniclesDev.Zones.adminZones = args and args.zones or {}
        UnwrittenChroniclesDev.Zones.serverVehicleMode = args and args.vehicleMode or "observe"
        if UnwrittenChroniclesDev.Zones.window then UnwrittenChroniclesDev.Zones.window:setServerState(args or {}) end
        if UnwrittenChroniclesDev.Zones.editorWindow and not UnwrittenChroniclesDev.Zones.window then UnwrittenChroniclesDev.Zones.editorWindow:refreshFromState() end
        if UnwrittenChroniclesDev.Zones.testWindow then UnwrittenChroniclesDev.Zones.testWindow:setServerState(args or {}) end
    elseif command == "result" then
        local message = tostring(args and args.text or "")
        if UnwrittenChroniclesDev.Zones.window then UnwrittenChroniclesDev.Zones.window:setStatus(message) end
        if UnwrittenChroniclesDev.Zones.editorWindow then UnwrittenChroniclesDev.Zones.editorWindow:setStatus(message) end
        if UnwrittenChroniclesDev.Zones.testWindow then UnwrittenChroniclesDev.Zones.testWindow:setStatus(message) end
    end
end

Events.OnServerCommand.Remove(UnwrittenChroniclesDev.Zones.Panel.onServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesDev.Zones.Panel.onServerCommand)
