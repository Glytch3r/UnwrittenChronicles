UnwrittenChroniclesPOI = UnwrittenChroniclesPOI or {}
UnwrittenChronicles_POI_Manager = ISCollapsableWindow:derive("UnwrittenChronicles_POI_Manager")
local FONT_HGT_SMALL = getTextManager():getFontHeight(UIFont.Small)
UnwrittenChroniclesPOI.refreshDelay = 1000
UnwrittenChroniclesPOI.pendingRefresh = false
UnwrittenChroniclesPOI.lastRefresh = 0
UnwrittenChroniclesPOI.liveCoordinateDelay = 250

UnwrittenChroniclesPOI.data = UnwrittenChroniclesPOI.data or {}
UnwrittenChroniclesPOI.localData = UnwrittenChroniclesPOI.localData or {}
UnwrittenChroniclesPOI.localKey = "UnwrittenChroniclesPOI_Local"
-- Personal POIs are stored in a client-local file (Lua cache dir), keyed by
-- account, so they survive player death and stay private to this admin --
-- unlike player modData, which dies with the character.
UnwrittenChroniclesPOI.localFilePrefix = "UnwrittenChroniclesPOI_Local_"
UnwrittenChroniclesPOI.activeList = "local"

local function localFilename()
    local pl = getSpecificPlayer(0)
    local user = pl and pl.getUsername and pl:getUsername() or "unknown"
    user = tostring(user):gsub("[^%w%-_.]", "_")
    if user == "" then user = "unknown" end
    return UnwrittenChroniclesPOI.localFilePrefix .. user .. ".txt"
end

local function serializeLocalPOI(data)
    local lines = { "version=1" }
    for label, item in pairs(data or {}) do
        local cleanLabel = tostring(label):gsub("[%s]", "_")
        local desc = tostring(item.desc or ""):gsub("[\r\n\t]", " ")
        lines[#lines + 1] = table.concat({
            cleanLabel, tostring(tonumber(item.x) or 0), tostring(tonumber(item.y) or 0),
            tostring(tonumber(item.z) or 0), desc,
        }, "\t")
    end
    return table.concat(lines, "\n") .. "\n"
end

local function deserializeLocalPOI(text)
    local result = {}
    if type(text) ~= "string" then return result end
    for line in text:gmatch("[^\r\n]+") do
        if line ~= "version=1" then
            local label, x, y, z, desc = line:match("^([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t?(.*)$")
            if label and label ~= "" then
                result[label] = {
                    x = tonumber(x) or 0,
                    y = tonumber(y) or 0,
                    z = tonumber(z) or 0,
                    desc = desc or "",
                }
            end
        end
    end
    return result
end

local function loadLocalPOI()
    UnwrittenChroniclesPOI.localData = {}
    if not getFileReader then return UnwrittenChroniclesPOI.localData end
    local ok, reader = pcall(getFileReader, localFilename(), false)
    if not ok or not reader then return UnwrittenChroniclesPOI.localData end
    local lines = {}
    local okRead = pcall(function()
        local line = reader:readLine()
        while line do
            lines[#lines + 1] = line
            line = reader:readLine()
        end
    end)
    pcall(function() reader:close() end)
    if not okRead then return UnwrittenChroniclesPOI.localData end
    UnwrittenChroniclesPOI.localData = deserializeLocalPOI(table.concat(lines, "\n"))
    -- Migrate any legacy modData-saved local POIs once, then stop using modData.
    local migrated = false
    pcall(function()
        local pl = getSpecificPlayer(0)
        local modData = pl and pl:getModData()
        local stored = modData and modData[UnwrittenChroniclesPOI.localKey]
        if type(stored) == "table" then
            for label, item in pairs(stored) do
                if UnwrittenChroniclesPOI.localData[label] == nil then
                    UnwrittenChroniclesPOI.localData[label] = {
                        x = tonumber(item.x) or 0,
                        y = tonumber(item.y) or 0,
                        z = tonumber(item.z) or 0,
                        desc = tostring(item.desc or ""),
                    }
                end
            end
            modData[UnwrittenChroniclesPOI.localKey] = nil
            migrated = true
        end
    end)
    if migrated then
        local okWrite, writer = pcall(getFileWriter, localFilename(), true, false)
        if okWrite and writer then
            pcall(function()
                writer:write(serializeLocalPOI(UnwrittenChroniclesPOI.localData))
                writer:close()
            end)
        end
    end
    return UnwrittenChroniclesPOI.localData
end

local function saveLocalPOI()
    if not getFileWriter then return false end
    local ok, writer = pcall(getFileWriter, localFilename(), true, false)
    if not ok or not writer then return false end
    local wrote = pcall(function()
        writer:write(serializeLocalPOI(UnwrittenChroniclesPOI.localData))
        writer:close()
    end)
    return wrote
end

function UnwrittenChroniclesPOI.getDataList(which)
    if which == "shared" then return UnwrittenChroniclesPOI.data or {} end
    return UnwrittenChroniclesPOI.localData or {}
end

function UnwrittenChroniclesPOI.setActiveList(which)
    UnwrittenChroniclesPOI.activeList = which or "local"
    if UnwrittenChroniclesPOI.instance then UnwrittenChroniclesPOI.instance:refreshPOIList() end
end

function UnwrittenChroniclesPOI.requestSync()
    if isClient() then
        loadLocalPOI()
        sendClientCommand(getPlayer(), "UnwrittenChroniclesPOI", "requestSync", {})
    else
        UnwrittenChroniclesPOI.data = ModData.getOrCreate("UnwrittenChroniclesPOI_Data")
        if UnwrittenChroniclesPOI.instance then
            UnwrittenChroniclesPOI.instance:refreshPOIList()
        end
    end
end

function UnwrittenChroniclesPOI.OnServerCommand(module, command, args)
    if module ~= "UnwrittenChroniclesPOI" then return end

    if command == "sync" then
        UnwrittenChroniclesPOI.data = args.data or {}
        UnwrittenChroniclesPOI.pendingRefresh = true
    end
end

Events.OnServerCommand.Remove(UnwrittenChroniclesPOI.OnServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesPOI.OnServerCommand)
function UnwrittenChroniclesPOI.processPendingRefresh()
    if not UnwrittenChroniclesPOI.pendingRefresh or not UnwrittenChroniclesPOI.instance then return end
    local now = getTimestampMs and getTimestampMs() or (os.time() * 1000)
    if now - UnwrittenChroniclesPOI.lastRefresh < UnwrittenChroniclesPOI.refreshDelay then return end
    UnwrittenChroniclesPOI.pendingRefresh = false
    UnwrittenChroniclesPOI.lastRefresh = now
    UnwrittenChroniclesPOI.instance:refreshPOIList()
end
Events.OnTick.Remove(UnwrittenChroniclesPOI.processPendingRefresh)
Events.OnTick.Add(UnwrittenChroniclesPOI.processPendingRefresh)

function UnwrittenChronicles_POI_Manager:new(x, y, width, height)
    local o = ISCollapsableWindow.new(self, x, y, width, height)
    o.title = "UnwrittenChronicles POI Manager"
    o.backgroundColor = {r=0, g=0, b=0, a=0.8}
    o.borderColor = {r=0.35, g=0.35, b=0.35, a=1}
    o.moveWithMouse = true
    return o
end

function UnwrittenChronicles_POI_Manager:close()
    UnwrittenChroniclesPOI.ClosePanel()
end

function UnwrittenChronicles_POI_Manager:initialise()
    ISCollapsableWindow.initialise(self)
    self.anchorLeft = true
    self.anchorRight = false
    self.anchorTop = true
    self.anchorBottom = false
    self.drawBackground = true
    self.drawBorder = true
    self.resizable = false
end

function UnwrittenChronicles_POI_Manager:createChildren()
    ISCollapsableWindow.createChildren(self)

    self.keyLabel = ISLabel:new(16, 35, 20, "POI Label", 1, 1, 1, 1, UIFont.Small, true)
    self.keyLabel:initialise()
    self:addChild(self.keyLabel)

    self.key = ISTextEntryBox:new("", 16, 55, 232, 25)
    self.key:initialise()
    self.key:instantiate()
    self.key.onTextChange = UnwrittenChronicles_POI_Manager.onEntryChanged
    self.key.target = self
    self:addChild(self.key)

    self.xLabel = ISLabel:new(16, 90, 20, "X:", 1, 1, 1, 1, UIFont.Small, true)
    self.xLabel:initialise()
    self:addChild(self.xLabel)

    self.coordX = ISTextEntryBox:new("0", 40, 85, 208, 25)
    self.coordX:initialise()
    self.coordX:instantiate()
    self.coordX.onTextChange = UnwrittenChronicles_POI_Manager.onEntryChanged
    self.coordX.target = self
    self:addChild(self.coordX)

    self.yLabel = ISLabel:new(16, 120, 20, "Y:", 1, 1, 1, 1, UIFont.Small, true)
    self.yLabel:initialise()
    self:addChild(self.yLabel)

    self.coordY = ISTextEntryBox:new("0", 40, 115, 208, 25)
    self.coordY:initialise()
    self.coordY:instantiate()
    self.coordY.onTextChange = UnwrittenChronicles_POI_Manager.onEntryChanged
    self.coordY.target = self
    self:addChild(self.coordY)

    self.zLabel = ISLabel:new(16, 150, 20, "Z:", 1, 1, 1, 1, UIFont.Small, true)
    self.zLabel:initialise()
    self:addChild(self.zLabel)

    self.coordZ = ISTextEntryBox:new("0", 40, 145, 208, 25)
    self.coordZ:initialise()
    self.coordZ:instantiate()
    self.coordZ.onTextChange = UnwrittenChronicles_POI_Manager.onEntryChanged
    self.coordZ.target = self
    self:addChild(self.coordZ)

    self.valueLabel = ISLabel:new(16, 180, 20, "Description", 1, 1, 1, 1, UIFont.Small, true)
    self.valueLabel:initialise()
    self:addChild(self.valueLabel)

    self.descriptionBox = ISTextEntryBox:new("", 16, 200, 232, 80)
    self.descriptionBox:initialise()
    self.descriptionBox:instantiate()
    self.descriptionBox:setMultipleLine(true)
    self.descriptionBox.onTextChange = UnwrittenChronicles_POI_Manager.onEntryChanged
    self.descriptionBox.target = self
    self:addChild(self.descriptionBox)

    self.listHeaders = {
        { text = "Label", x = 275 },
        { text = "X", x = 470 },
        { text = "Y", x = 550 },
        { text = "Z", x = 630 },
        { text = "Description", x = 710 },
    }
    for _, header in ipairs(self.listHeaders) do
        local label = ISLabel:new(header.x, 35, 18, header.text, 1, 1, 1, 1, UIFont.Small, true)
        label:initialise()
        self:addChild(label)
    end

    self.targetLabel = ISLabel:new(270, 24, 674, 18, "Local (this account) - Save/Delete/TP target", 1, 1, 1, 1, UIFont.Small, true)
    self.targetLabel:initialise()
    self:addChild(self.targetLabel)

    self.poiList = ISScrollingListBox:new(270, 55, 330, 255)
    self.poiList:initialise()
    self.poiList:instantiate()
    self.poiList.itemheight = 40
    self.poiList.font = UIFont.Small
    self.poiList.selected = 0
    self.poiList.onmousedown = self.onSelectPOI
    self.poiList.doDrawItem = UnwrittenChronicles_POI_Manager.doDrawItem
    self.poiList.target = self
    self.poiList.isShared = false
    self.poiList.drawBorder = true
    self.poiList.borderColor = { r = 0.35, g = 1, b = 0.45, a = 0.9 }
    self:addChild(self.poiList)

    self.poiListShared = ISScrollingListBox:new(612, 55, 332, 255)
    self.poiListShared:initialise()
    self.poiListShared:instantiate()
    self.poiListShared.itemheight = 40
    self.poiListShared.font = UIFont.Small
    self.poiListShared.selected = 0
    self.poiListShared.onmousedown = self.onSelectPOI
    self.poiListShared.doDrawItem = UnwrittenChronicles_POI_Manager.doDrawItem
    self.poiListShared.target = self
    self.poiListShared.isShared = true
    self.poiListShared.drawBorder = true
    self.poiListShared.borderColor = { r = 0.35, g = 0.6, b = 1, a = 0.9 }
    self:addChild(self.poiListShared)

    self.sharedLabel = ISLabel:new(612, 24, 332, 18, "Shared (all admins)", 1, 1, 1, 1, UIFont.Small, true)
    self.sharedLabel:initialise()
    self:addChild(self.sharedLabel)

    self.btnTargetLocal = ISButton:new(270, 400, 160, 22, "Target: Local", self, self.onButtonClick)
    self.btnTargetLocal.internal = "TARGET_LOCAL"
    self.btnTargetLocal:initialise()
    self:addChild(self.btnTargetLocal)

    self.btnTargetShared = ISButton:new(440, 400, 162, 22, "Target: Shared", self, self.onButtonClick)
    self.btnTargetShared.internal = "TARGET_SHARED"
    self.btnTargetShared:initialise()
    self:addChild(self.btnTargetShared)

    self.btnUpdateCoord = ISButton:new(16, 290, 232, 25, "Update Coordinate", self, self.onButtonClick)
    self.btnUpdateCoord.internal = "UPDATE_COORD"
    self.btnUpdateCoord:initialise()
    self.btnUpdateCoord:instantiate()
    self:addChild(self.btnUpdateCoord)

    self.btnTPCoord = ISButton:new(16, 320, 232, 25, "TP to Coordinates", self, self.onButtonClick)
    self.btnTPCoord.internal = "TP_COORD"
    self.btnTPCoord:initialise()
    self.btnTPCoord:instantiate()
    self:addChild(self.btnTPCoord)

    self.btnZPlus = ISButton:new(280, 310, 120, 25, "Z +", self, self.onButtonClick)
    self.btnZPlus.internal = "Z_PLUS"
    self.btnZPlus:initialise()
    self.btnZPlus:instantiate()
    self:addChild(self.btnZPlus)

    self.btnZZero = ISButton:new(280, 340, 120, 25, "Z 0", self, self.onButtonClick)
    self.btnZZero.internal = "Z_ZERO"
    self.btnZZero:initialise()
    self.btnZZero:instantiate()
    self:addChild(self.btnZZero)

    self.btnZMinus = ISButton:new(280, 370, 120, 25, "Z -", self, self.onButtonClick)
    self.btnZMinus.internal = "Z_MINUS"
    self.btnZMinus:initialise()
    self.btnZMinus:instantiate()
    self:addChild(self.btnZMinus)

    self.btnSave = ISButton:new(430, 310, 120, 25, "Save", self, self.onButtonClick)
    self.btnSave.internal = "SAVE"
    self.btnSave:initialise()
    self.btnSave:instantiate()
    self:addChild(self.btnSave)

    self.btnDelete = ISButton:new(560, 310, 120, 25, "Delete", self, self.onButtonClick)
    self.btnDelete.internal = "DELETE"
    self.btnDelete:initialise()
    self.btnDelete:instantiate()
    self:addChild(self.btnDelete)

    self.btnTPPOI = ISButton:new(430, 340, 250, 25, "TP to POI", self, self.onButtonClick)
    self.btnTPPOI.internal = "TP_POI"
    self.btnTPPOI:initialise()
    self.btnTPPOI:instantiate()
    self:addChild(self.btnTPPOI)

    self.btnUnstuck = ISButton:new(430, 370, 120, 25, "Unstuck", self, self.onButtonClick)
    self.btnUnstuck.internal = "UNSTUCK"
    self.btnUnstuck:initialise()
    self.btnUnstuck:instantiate()
    self:addChild(self.btnUnstuck)

    self.btnExit = ISButton:new(560, 370, 120, 25, "Exit", self, self.onButtonClick)
    self.btnExit.internal = "EXIT"
    self.btnExit:initialise()
    self.btnExit:instantiate()
    self:addChild(self.btnExit)

    self.liveCoords = ISLabel:new(16, 385, 20, "Square: X 0  Y 0  Z 0", 0.2, 1, 0.2, 1, UIFont.Small, true)
    self.liveCoords:initialise()
    self:addChild(self.liveCoords)

    loadLocalPOI()
    self:refreshPOIList()
    self:updateButtonStates()
end

function UnwrittenChronicles_POI_Manager:doDrawItem(y, item, alt)
    local list = self
    if y + list:getYScroll() + list.itemheight < 0 or y + list:getYScroll() >= list.height then
        return y + list.itemheight
    end
    if list.selected == item.index then
        list:drawRect(0, y, list:getWidth(), list.itemheight, 0.25, 0.75, 0.35, 0.45)
    elseif alt then
        list:drawRect(0, y, list:getWidth(), list.itemheight, 0.13, 0.30, 0.32, 0.32)
    end
    list:drawRectBorder(0, y, list:getWidth(), list.itemheight, 0.45, 1, 0.35, 0.45)

    local d = item.item or {}
    local textY = y + 2
    local columnX = { 5, 200, 280, 360, 440 }
    local visibleW = list.width - (list:isVScrollBarVisible() and 16 or 2)
    list:drawText(UnwrittenChroniclesZ.fitText(item.text or "", columnX[2] - columnX[1] - 10, list.font), columnX[1], textY, 1, 1, 1, 1, list.font)
    list:drawText(tostring(d.x or 0), columnX[2], textY, 0.8, 0.8, 0.8, 1, list.font)
    list:drawText(tostring(d.y or 0), columnX[3], textY, 0.8, 0.8, 0.8, 1, list.font)
    list:drawText(tostring(d.z or 0), columnX[4], textY, 0.8, 0.8, 0.8, 1, list.font)
    list:drawText(UnwrittenChroniclesZ.fitText(d.desc or "", math.max(24, visibleW - columnX[5]), list.font), columnX[5], textY, 0.7, 0.7, 0.7, 1, list.font)

    return y + self.itemheight
end

function UnwrittenChronicles_POI_Manager:refreshPOIList()
    local selectedLabel = self.key and self.key:getText() or nil
    self:refreshPOIListInto(self.poiList, UnwrittenChroniclesPOI.getDataList("local"), selectedLabel, false)
    self:refreshPOIListInto(self.poiListShared, UnwrittenChroniclesPOI.getDataList("shared"), selectedLabel, true)
    self:updateTargetLabel()
    self:updateButtonStates()
end

function UnwrittenChronicles_POI_Manager:refreshPOIListInto(list, data, selectedLabel, isShared)
    if not list then return end
    list:clear()
    local source = data or {}
    for label, item in pairs(source) do
        list:addItem(label, item)
    end
    if selectedLabel and source[selectedLabel] then
        for index, item in ipairs(list.items) do
            if item.text == selectedLabel then
                list.selected = index
                break
            end
        end
    end
    if list.selected > #list.items then list.selected = 0 end
end

function UnwrittenChronicles_POI_Manager:getActiveList()
    if UnwrittenChroniclesPOI.activeList == "shared" then return self.poiListShared, "shared" end
    return self.poiList, "local"
end

function UnwrittenChronicles_POI_Manager:updateTargetLabel()
    local label
    if UnwrittenChroniclesPOI.activeList == "shared" then
        label = "Shared (all admins) - Save/Delete/TP target"
    else
        label = "Local (this account) - Save/Delete/TP target"
    end
    if self.targetLabel then self.targetLabel:setName(label) end
    if self.btnTargetLocal then self.btnTargetLocal.enabled = UnwrittenChroniclesPOI.activeList ~= "local" end
    if self.btnTargetShared then self.btnTargetShared.enabled = UnwrittenChroniclesPOI.activeList ~= "shared" end
end

function UnwrittenChronicles_POI_Manager:onSelectPOI(x, y)
    -- Clicking a list makes it the active target for Save/Delete/TP.
    local localRow = self.poiList:rowAt(x, y)
    local sharedRow = self.poiListShared:rowAt(x, y)
    if sharedRow > 0 and sharedRow <= #self.poiListShared.items then
        UnwrittenChroniclesPOI.activeList = "shared"
    elseif localRow > 0 and localRow <= #self.poiList.items then
        UnwrittenChroniclesPOI.activeList = "local"
    end
    self:updateTargetLabel()
    local list, which = self:getActiveList()
    local row = list:rowAt(x, y)
    if row <= 0 or row > #list.items then
        list.selected = 0
        self:updateButtonStates()
        return
    end
    list.selected = row
    local item = list.items[row]
    local data = item.item or item
    self.key:setText(tostring(item.text or ""))
    self.coordX:setText(tostring(data.x or 0))
    self.coordY:setText(tostring(data.y or 0))
    self.coordZ:setText(tostring(data.z or 0))
    self.descriptionBox:setText(data.desc or "")
    self:updateButtonStates()
end

function UnwrittenChronicles_POI_Manager:onEntryChanged()
    local target = self.target or self
    if target.updateButtonStates then target:updateButtonStates() end
end

function UnwrittenChronicles_POI_Manager:updateButtonStates()
    if not self.btnTPCoord then return end
    local x = tonumber(self.coordX:getText())
    local y = tonumber(self.coordY:getText())
    local label = tostring(self.key:getText() or ""):gsub("^%s*(.-)%s*$", "%1")
    local active = self:getActiveList()
    local selected = active and active.selected and active.selected > 0 and active.items[active.selected]
    local hasCoordinates = x ~= nil and y ~= nil
    self.btnTPCoord.enable = hasCoordinates
    self.btnSave.enable = hasCoordinates and label ~= ""
    self.btnTPPOI.enable = selected ~= nil
    self.btnDelete.enable = selected ~= nil
end

function UnwrittenChronicles_POI_Manager:onButtonClick(button)
    local pl = getPlayer() 
    if not pl then return end

    if button.internal == "UPDATE_COORD" then
        self.coordX:setText(tostring(math.floor(pl:getX())))
        self.coordY:setText(tostring(math.floor(pl:getY())))
        self.coordZ:setText(tostring(math.floor(pl:getZ())))
        self:updateButtonStates()


        --self.coordZ:setText(tostring((tonumber(self.coordZ:getText()) or 0) + 1))
        --self:updateButtonStates()

    elseif button.internal == "Z_PLUS" then


        local x = tostring(math.floor(pl:getX()))
        local y = tostring(math.floor(pl:getY()))
        local z = tostring(math.floor(pl:getZ()))

        if x and y then
            z = z + 1
            sendClientCommand(pl, UnwrittenChroniclesDev.TP.module, "teleportWithVehicle", {
                x = x,
                y = y,
                z = z
            })
            self.coordZ:setText(tostring(z))
        end
    elseif button.internal == "Z_ZERO" then
        local x = tostring(math.floor(pl:getX()))
        local y = tostring(math.floor(pl:getY()))
        local z = tostring(math.floor(pl:getZ()))
        if x and y then
            sendClientCommand(pl, UnwrittenChroniclesDev.TP.module, "teleportWithVehicle", {
                x = x,
                y = y,
                z = 0
            })
            self.coordZ:setText("0")
        end
    elseif button.internal == "Z_MINUS" then
        local x = tostring(math.floor(pl:getX()))
        local y = tostring(math.floor(pl:getY()))
        local z = tostring(math.floor(pl:getZ()))
        if x and y then
            z = z - 1
            sendClientCommand(pl, UnwrittenChroniclesDev.TP.module, "teleportWithVehicle", {
                x = x,
                y = y,
                z = z
            })
            self.coordZ:setText(tostring(z))
        end
    elseif button.internal == "TP_COORD" then
        local x = tonumber(self.coordX:getText())
        local y = tonumber(self.coordY:getText())
        local z = tonumber(self.coordZ:getText()) or 0
        if x and y then
            sendClientCommand(pl, UnwrittenChroniclesDev.TP.module, "teleportWithVehicle", {
                x = x,
                y = y,
                z = z
            })
        end
    elseif button.internal == "SAVE" then
        local label = tostring(self.key:getText() or ""):gsub("^%s*(.-)%s*$", "%1")
        if label and label ~= "" then
            local args = {
                label = label,
                x = tonumber(self.coordX:getText()) or 0,
                y = tonumber(self.coordY:getText()) or 0,
                z = tonumber(self.coordZ:getText()) or 0,
                desc = self.descriptionBox:getText()
            }
            if UnwrittenChroniclesPOI.activeList == "shared" then
                sendClientCommand(pl, "UnwrittenChroniclesPOI", "save", args)
            else
                local data = UnwrittenChroniclesPOI.localData or {}
                data[label] = { x = args.x, y = args.y, z = args.z, desc = args.desc }
                UnwrittenChroniclesPOI.localData = data
                saveLocalPOI()
                self:refreshPOIList()
            end
        end

    elseif button.internal == "TARGET_LOCAL" then
        UnwrittenChroniclesPOI.activeList = "local"
        self:updateTargetLabel()
        self:refreshPOIList()

    elseif button.internal == "TARGET_SHARED" then
        UnwrittenChroniclesPOI.activeList = "shared"
        self:updateTargetLabel()
        self:refreshPOIList()

    elseif button.internal == "DELETE" then
        local list = self:getActiveList()
        local selectedIndex = list and list.selected
        if selectedIndex and selectedIndex > 0 then
            local item = list.items[selectedIndex]
            if item then
                if UnwrittenChroniclesPOI.activeList == "shared" then
                    sendClientCommand(pl, "UnwrittenChroniclesPOI", "delete", {label = item.text})
                else
                    local data = UnwrittenChroniclesPOI.localData or {}
                    data[item.text] = nil
                    UnwrittenChroniclesPOI.localData = data
                    saveLocalPOI()
                    list.selected = 0
                    self:refreshPOIList()
                end
                self:updateButtonStates()
            end
        end

    elseif button.internal == "TP_POI" then
        local list = self:getActiveList()
        local selectedIndex = list and list.selected
        if selectedIndex and selectedIndex > 0 then
            local item = list.items[selectedIndex]
            if item and item.item then
                sendClientCommand(pl, UnwrittenChroniclesDev.TP.module, "teleportWithVehicle", {
                    x = item.item.x,
                    y = item.item.y,
                    z = item.item.z
                })
            end
        end

    elseif button.internal == "UNSTUCK" then
        if UnwrittenChroniclesDev.reboundCountdown then
            UnwrittenChroniclesDev.reboundCountdown(true)
        end
--[[         if UnwrittenChroniclesDev.TP and UnwrittenChroniclesDev.TP.rebound then
            UnwrittenChroniclesDev.TP.rebound(player)
        end
 ]]
    elseif button.internal == "EXIT" then
        self:close()
    end
end

function UnwrittenChronicles_POI_Manager:prerender()
    ISCollapsableWindow.prerender(self)
    local now = getTimestampMs and getTimestampMs() or (os.time() * 1000)
    if now - (self.lastLiveCoordinateUpdate or 0) < UnwrittenChroniclesPOI.liveCoordinateDelay then return end
    self.lastLiveCoordinateUpdate = now
    local player = getSpecificPlayer(0)
    if player and self.liveCoords then
        local square = player:getSquare()
        local x = square and square:getX() or math.floor(player:getX())
        local y = square and square:getY() or math.floor(player:getY())
        local z = square and square:getZ() or math.floor(player:getZ())
        self.liveCoords:setName(string.format("%d , %d , %d", x, y, z))
    end
end

local function poiRegistryEntry()
    if not UnwrittenChroniclesPanels or not UnwrittenChroniclesPanels.table then return nil end
    for _, entry in ipairs(UnwrittenChroniclesPanels.table) do
        if entry.key == "poi" then return entry end
    end
    return nil
end

local function ensurePanelsMain()
    if UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Open then return true end
    local ok = pcall(require, "Panels/UnwrittenChroniclesPanels_Main")
    return ok and UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Open == true
end

local function poiFallbackOpen()
    ensurePanelsMain()
    local panel = UnwrittenChroniclesPOI.instance
    if not panel then
        local core = getCore()
        local width = math.min(1000, core:getScreenWidth() - 40)
        local height = math.min(520, core:getScreenHeight() - 40)
        panel = UnwrittenChronicles_POI_Manager:new(
            math.max(20, (core:getScreenWidth() - width) / 2),
            math.max(20, (core:getScreenHeight() - height) / 2),
            width, height
        )
        UnwrittenChroniclesPOI.instance = panel
    end
    panel:addToUIManager()
    panel:setVisible(true)
    panel:bringToTop()
    if panel.refreshPOIList then panel:refreshPOIList() end
    if UnwrittenChroniclesPOI.requestSync then UnwrittenChroniclesPOI.requestSync() end
end

function UnwrittenChroniclesPOI.OpenPanel(...)
    ensurePanelsMain()
    local entry = poiRegistryEntry()
    if entry and UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Open then
        return UnwrittenChroniclesPanels.Open(entry, ...)
    end
    poiFallbackOpen()
end

function UnwrittenChroniclesPOI.ClosePanel()
    local entry = poiRegistryEntry()
    if entry and UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Close then
        UnwrittenChroniclesPanels.Close(entry)
        return
    end
    if UnwrittenChroniclesPOI.instance then
        UnwrittenChroniclesPOI.instance:close()
    end
end

function UnwrittenChroniclesPOI.TogglePanel(...)
    local entry = poiRegistryEntry()
    if entry and UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Toggle then
        return UnwrittenChroniclesPanels.Toggle(entry, ...)
    end
end

function UnwrittenChroniclesPOI.Open()
    local entry = poiRegistryEntry()
    if entry and UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Open then
        UnwrittenChroniclesPanels.Open(entry)
    else
        poiFallbackOpen()
    end
end

function UnwrittenChronicles_POI_Manager:render()
    ISCollapsableWindow.render(self)
end

