UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Notes = UnwrittenChroniclesDev.Notes or {}

-- Replace registered function identities before redefining them on a Lua reload.
-- World notes remain enabled; only their automatic map annotations are removed.
local previousNotes = UnwrittenChroniclesDev.Notes
local function removePrevious(event, callback)
    if event and callback then event.Remove(callback) end
end
removePrevious(Events.OnFillWorldObjectContextMenu, previousNotes.addWorldContext)
removePrevious(Events.OnPostUIDraw, previousNotes.draw)
removePrevious(Events.OnTick, previousNotes.onTick)
removePrevious(Events.OnTick, previousNotes.syncMap)
removePrevious(Events.OnGameStart, previousNotes.onGameStart)
removePrevious(Events.OnReceiveGlobalModData, previousNotes.onReceiveGlobalModData)

UnwrittenChroniclesDev.Notes.module = "UnwrittenChroniclesDevNotes"
UnwrittenChroniclesDev.Notes.key = "UnwrittenChroniclesDevNote"
UnwrittenChroniclesDev.Notes.colorKey = "UnwrittenChroniclesDevNoteColor"
UnwrittenChroniclesDev.Notes.ownerKey = "UnwrittenChroniclesDevNoteOwner"
UnwrittenChroniclesDev.Notes.offsetKey = "UnwrittenChroniclesDevNoteOffset"
UnwrittenChroniclesDev.Notes.globalStore = "UnwrittenChroniclesDev_GlobalNotes"
UnwrittenChroniclesDev.Notes.maxLength = 160
UnwrittenChroniclesDev.Notes.renderRadius = 24
UnwrittenChroniclesDev.Notes.refreshTicks = 30
UnwrittenChroniclesDev.Notes.cache = UnwrittenChroniclesDev.Notes.cache or {}
UnwrittenChroniclesDev.Notes.mapLabels = UnwrittenChroniclesDev.Notes.mapLabels or {}
UnwrittenChroniclesDev.Notes.mapAPI = UnwrittenChroniclesDev.Notes.mapAPI or nil
UnwrittenChroniclesDev.Notes.tick = 0
UnwrittenChroniclesDev.Notes.mapDirty = false
UnwrittenChroniclesDev.Notes.settings = UnwrittenChroniclesDev.Notes.settings or { font = UIFont.Medium, showText = true }

function UnwrittenChroniclesDev.Notes.getMaxLength()
    local value = SandboxVars and SandboxVars.UnwrittenChroniclesZnotes and tonumber(SandboxVars.UnwrittenChroniclesZnotes.NotesMaxLineWidth) or UnwrittenChroniclesDev.Notes.maxLength
    return math.max(1, math.min(1000, math.floor(value or UnwrittenChroniclesDev.Notes.maxLength)))
end

function UnwrittenChroniclesDev.Notes.getIcon(name)
    return getTexture("media/ui/UnwrittenChronicles/" .. name .. ".png")
end

function UnwrittenChroniclesDev.Notes.normalizeTag(tag)
    if tag == nil then return nil end
    tag = tostring(tag):gsub("[\r\n]+", " ")
    tag = tag:match("^%s*(.-)%s*$")
    if tag == "" then return nil end
    return string.sub(tag, 1, UnwrittenChroniclesDev.Notes.getMaxLength())
end

function UnwrittenChroniclesDev.Notes.normalizeColor(color)
    color = type(color) == "table" and color or {}
    local function channel(value, fallback)
        value = tonumber(value) or fallback
        return math.max(0, math.min(1, value))
    end
    return { r = channel(color.r, 1), g = channel(color.g, 0.85), b = channel(color.b, 0.2) }
end

function UnwrittenChroniclesDev.Notes.normalizeOffset(offset)
    offset = type(offset) == "table" and offset or {}
    local function value(number)
        return math.max(-0.49, math.min(0.49, tonumber(number) or 0))
    end
    return { x = value(offset.x), y = value(offset.y) }
end

function UnwrittenChroniclesDev.Notes.normalizeFontSize(size)
    if size == "Small" or size == "Large" then return size end
    return "Medium"
end

function UnwrittenChroniclesDev.Notes.getNote(flr)
    if not flr or not flr.getModData then return nil end
    if flr.hasModData and not flr:hasModData() then return nil end
    return UnwrittenChroniclesDev.Notes.normalizeTag(flr:getModData()[UnwrittenChroniclesDev.Notes.key])
end

function UnwrittenChroniclesDev.Notes.getColor(flr)
    return UnwrittenChroniclesDev.Notes.normalizeColor(flr and flr.getModData and flr:getModData()[UnwrittenChroniclesDev.Notes.colorKey])
end

function UnwrittenChroniclesDev.Notes.getOffset(flr)
    return UnwrittenChroniclesDev.Notes.normalizeOffset(flr and flr.getModData and flr:getModData()[UnwrittenChroniclesDev.Notes.offsetKey])
end

function UnwrittenChroniclesDev.Notes.getOwner(flr)
    local owner = flr and flr.getModData and flr:getModData()[UnwrittenChroniclesDev.Notes.ownerKey] or nil
    return owner and tostring(owner) ~= "" and tostring(owner) or nil
end

function UnwrittenChroniclesDev.Notes.getUsername()
    local pl = getPlayer and getPlayer() or nil
    return pl and pl.getUsername and tostring(pl:getUsername()) or nil
end

function UnwrittenChroniclesDev.Notes.isAdmin()
    return UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm() or false
end

function UnwrittenChroniclesDev.Notes.canWriteNotes()
    local sand = SandboxVars and SandboxVars.UnwrittenChroniclesZnotes
    return UnwrittenChroniclesDev.Notes.isAdmin() or sand and sand.EveryoneCanWriteNotes == true
end

function UnwrittenChroniclesDev.Notes.canModifyFloor(flr)
    if not UnwrittenChroniclesDev.Notes.canWriteNotes() then return false end
    local note = UnwrittenChroniclesDev.Notes.getNote(flr)
    if not note then return true end
    return UnwrittenChroniclesDev.Notes.isAdmin() or UnwrittenChroniclesDev.Notes.getOwner(flr) == UnwrittenChroniclesDev.Notes.getUsername()
end

function UnwrittenChroniclesDev.Notes.getSquareRef(sq)
    if not sq then return nil end
    return { x = sq:getX(), y = sq:getY(), z = sq:getZ() }
end

function UnwrittenChroniclesDev.Notes.getFloorKey(flr)
    local ref = flr and UnwrittenChroniclesDev.Notes.getSquareRef(flr:getSquare()) or nil
    return ref and ref.x .. ":" .. ref.y .. ":" .. ref.z or nil
end

function UnwrittenChroniclesDev.Notes.setNote(flr, note, color, owner, offset)
    -- No client mod-data writes: ownership comes from the authenticated server.
    return UnwrittenChroniclesDev.Notes.requestSet(flr, note, color, offset)
end

function UnwrittenChroniclesDev.Notes.requestSet(flr, note, color, offset)
    local ref = flr and UnwrittenChroniclesDev.Notes.getSquareRef(flr:getSquare()) or nil
    if not ref then return false end
    ref.note = UnwrittenChroniclesDev.Notes.normalizeTag(note)
    ref.color = UnwrittenChroniclesDev.Notes.normalizeColor(color or UnwrittenChroniclesDev.Notes.getColor(flr))
    ref.offset = UnwrittenChroniclesDev.Notes.normalizeOffset(offset or UnwrittenChroniclesDev.Notes.getOffset(flr))
    if isClient() then
        sendClientCommand(UnwrittenChroniclesDev.Notes.module, "set", ref)
        return true
    end
    if UnwrittenChroniclesNotesAudit then UnwrittenChroniclesNotesAudit.command(UnwrittenChroniclesDev.Notes.module, "set", getPlayer(), ref); return true end
    return false
end

function UnwrittenChroniclesDev.Notes.onEnteredText(target, button, flr)
    if not button or button.internal ~= "OK" or not button.parent or not button.parent.entry then return end
    UnwrittenChroniclesDev.Notes.requestSet(flr, button.parent.entry:getText())
end

function UnwrittenChroniclesDev.Notes.openTextBox(flr, plNum)
    local pl = getSpecificPlayer and plNum ~= nil and getSpecificPlayer(plNum) or getPlayer()
    if not flr or not pl or not UnwrittenChroniclesDev.Notes.canModifyFloor(flr) then return end
    local modal = ISTextBox:new(0, 0, 280, 180, "Note:", UnwrittenChroniclesDev.Notes.getNote(flr) or "", UnwrittenChroniclesDev.Notes, UnwrittenChroniclesDev.Notes.onEnteredText, plNum, flr)
    modal.maxChars = UnwrittenChroniclesDev.Notes.getMaxLength()
    modal:initialise()
--[[     modal:setMaxLines(3)
    modal:setMultipleLine(true) ]]
    modal:addToUIManager()
end

function UnwrittenChroniclesDev.Notes.remove(flr)
    if not UnwrittenChroniclesDev.Notes.canModifyFloor(flr) then return false end
    return UnwrittenChroniclesDev.Notes.requestSet(flr, nil)
end

function UnwrittenChroniclesDev.Notes.onFloorColorPicked(target, color, mouseUp, flr)
    if flr and UnwrittenChroniclesDev.Notes.canModifyFloor(flr) then UnwrittenChroniclesDev.Notes.requestSet(flr, UnwrittenChroniclesDev.Notes.getNote(flr), color) end
end

function UnwrittenChroniclesDev.Notes.openColorPicker(flr, hsb)
    if not flr or not UnwrittenChroniclesDev.Notes.canModifyFloor(flr) then return end
    local color = UnwrittenChroniclesDev.Notes.getColor(flr)
    if hsb then
        local initial = ColorInfo.new()
        initial:set(color.r, color.g, color.b, 1)
        local picker = ISColorPickerHSB:new(getMouseX(), getMouseY(), initial)
        picker:setPickedFunc(UnwrittenChroniclesDev.Notes.onFloorColorPicked, flr)
        picker:initialise()
        UnwrittenChroniclesDev.Notes.placePicker(picker)
        picker:addToUIManager()
        return
    end
    local picker = ISColorPicker:new(getMouseX(), getMouseY())
    local nearest, distance = 1, math.huge
    for index, value in ipairs(picker.colors) do
        local d = (value.r - color.r) ^ 2 + (value.g - color.g) ^ 2 + (value.b - color.b) ^ 2
        if d < distance then nearest, distance = index, d end
    end
    picker.index = nearest
    picker:setPickedFunc(UnwrittenChroniclesDev.Notes.onFloorColorPicked, flr)
    picker:initialise()
    UnwrittenChroniclesDev.Notes.placePicker(picker)
    picker:addToUIManager()
end

function UnwrittenChroniclesDev.Notes.placePicker(picker)
    local core = getCore and getCore() or nil
    if not picker or not core then return end
    local width, height = core:getScreenWidth(), core:getScreenHeight()
    picker:setX(math.max(0, math.min((getMouseX and getMouseX() or 0), width - picker.width)))
    picker:setY(math.max(0, math.min((getMouseY and getMouseY() or 0), height - picker.height)))
end

function UnwrittenChroniclesDev.Notes.getClickedSquare()
    if ISWorldObjectContextMenu and ISWorldObjectContextMenu.fetchVars then return ISWorldObjectContextMenu.fetchVars.clickedSquare end
    return clickedSquare
end

function UnwrittenChroniclesDev.Notes.isContextVisible(menu)
    if not menu then return false end
    if menu.getIsVisible and menu:getIsVisible() then return true end
    for _, option in ipairs(menu.options or {}) do
        local submenu = option.subOption and menu.getSubMenu and menu:getSubMenu(option.subOption) or nil
        if UnwrittenChroniclesDev.Notes.isContextVisible(submenu) then return true end
    end
    return false
end

function UnwrittenChroniclesDev.Notes.highlightWhileContextVisible(context, flr)
    flr:setHighlighted(true, false)
    local clearHighlight
    clearHighlight = function()
        if UnwrittenChroniclesDev.Notes.isContextVisible(context) then return end
        flr:setHighlighted(false, false)
        Events.OnTick.Remove(clearHighlight)
    end
    Events.OnTick.Add(clearHighlight)
end

function UnwrittenChroniclesDev.Notes.getGlobalData()
    return ModData and ModData.get and ModData.get(UnwrittenChroniclesDev.Notes.globalStore) or nil
end

function UnwrittenChroniclesDev.Notes.getFontSize()
    local data = UnwrittenChroniclesDev.Notes.getGlobalData()
    return UnwrittenChroniclesDev.Notes.normalizeFontSize(data and data.fontSize)
end

function UnwrittenChroniclesDev.Notes.getFont()
    local size = UnwrittenChroniclesDev.Notes.getFontSize()
    if size == "Small" then return UIFont.Small end
    if size == "Large" then return UIFont.Large end
    return UIFont.Medium
end

function UnwrittenChroniclesDev.Notes.setFontSize(target, size)
    if not UnwrittenChroniclesDev.Notes.canWriteNotes() then return false end
    size = UnwrittenChroniclesDev.Notes.normalizeFontSize(size)
    if isClient() then
        sendClientCommand(UnwrittenChroniclesDev.Notes.module, "setFontSize", { size = size })
        return true
    end
    if UnwrittenChroniclesNotesAudit then UnwrittenChroniclesNotesAudit.command(UnwrittenChroniclesDev.Notes.module, "setFontSize", getPlayer(), {size=size});return true end
    return false
end

function UnwrittenChroniclesDev.Notes.setTextVisible()
    UnwrittenChroniclesDev.Notes.settings.showText = not UnwrittenChroniclesDev.Notes.settings.showText
end

function UnwrittenChroniclesDev.Notes.onOffsetEntered(target, button, flr)
    if not button or button.internal ~= "OK" or not button.parent then return end
    local modal = button.parent
    UnwrittenChroniclesDev.Notes.requestSet(flr, UnwrittenChroniclesDev.Notes.getNote(flr), UnwrittenChroniclesDev.Notes.getColor(flr), {
        x = modal.offsetX and modal.offsetX:getText(), y = modal.offsetY and modal.offsetY:getText()
    })
end

function UnwrittenChroniclesDev.Notes.openOffsetPanel(flr)
    if not flr or not UnwrittenChroniclesDev.Notes.canModifyFloor(flr) then return end
    local offset = UnwrittenChroniclesDev.Notes.getOffset(flr)
    local modal = ISModalDialog:new(0, 0, 300, 170, "World note offset", false, UnwrittenChroniclesDev.Notes, UnwrittenChroniclesDev.Notes.onOffsetEntered, nil, flr)
    modal:initialise()
    modal.offsetX = ISTextEntryBox:new(tostring(offset.x), 75, 58, 180, 24)
    modal.offsetX:initialise()
    modal.offsetX:instantiate()
    modal:addChild(modal.offsetX)
    modal.offsetY = ISTextEntryBox:new(tostring(offset.y), 75, 90, 180, 24)
    modal.offsetY:initialise()
    modal.offsetY:instantiate()
    modal:addChild(modal.offsetY)
    modal.prerender = function(self)
        ISModalDialog.prerender(self)
        self:drawText("X", 48, 62, 1, 1, 1, 1, UIFont.Small)
        self:drawText("Y", 48, 94, 1, 1, 1, 1, UIFont.Small)
    end
    modal:addToUIManager()
end

function UnwrittenChroniclesDev.Notes.addSettings(menu, flr)
    if not UnwrittenChroniclesDev.Notes.canWriteNotes() then return end
    local settingsOption = menu:addOption("Settings")
    settingsOption.iconTexture = UnwrittenChroniclesDev.Notes.getIcon("context_noteWrite")
    local settingsMenu = ISContextMenu:getNew(menu)
    menu:addSubMenu(settingsOption, settingsMenu)
    local sizeOption = settingsMenu:addOption("Size")
    sizeOption.iconTexture = UnwrittenChroniclesDev.Notes.getIcon("context_noteRead")
    local sizeMenu = ISContextMenu:getNew(settingsMenu)
    settingsMenu:addSubMenu(sizeOption, sizeMenu)
    local small = sizeMenu:addOption("Small", UnwrittenChroniclesDev.Notes, UnwrittenChroniclesDev.Notes.setFontSize, "Small")
    local medium = sizeMenu:addOption("Medium", UnwrittenChroniclesDev.Notes, UnwrittenChroniclesDev.Notes.setFontSize, "Medium")
    local large = sizeMenu:addOption("Large", UnwrittenChroniclesDev.Notes, UnwrittenChroniclesDev.Notes.setFontSize, "Large")
    local size = UnwrittenChroniclesDev.Notes.getFontSize()
    sizeMenu:setOptionChecked(small, size == "Small")
    sizeMenu:setOptionChecked(medium, size == "Medium")
    sizeMenu:setOptionChecked(large, size == "Large")
    local text = settingsMenu:addOption("Show", UnwrittenChroniclesDev.Notes, UnwrittenChroniclesDev.Notes.setTextVisible)
    settingsMenu:setOptionChecked(text, UnwrittenChroniclesDev.Notes.settings.showText)
    settingsMenu:addOption("World Offset", flr, UnwrittenChroniclesDev.Notes.openOffsetPanel)
end

function UnwrittenChroniclesDev.Notes.getGlobalNotes()
    local data = UnwrittenChroniclesDev.Notes.getGlobalData()
    return data and data.notes or {}
end

-- Compatibility entry points: map-note display is permanently disabled.
-- Retain historical discovery data but never create/transmit it for map labels.
function UnwrittenChroniclesDev.Notes.getDiscovery()
    local pl = getPlayer and getPlayer() or nil
    local md = pl and pl.getModData and pl:getModData() or nil
    return md and md.UnwrittenChroniclesDevNotesDiscovery or {}
end

function UnwrittenChroniclesDev.Notes.rememberFloor(flr)
    return false
end

function UnwrittenChroniclesDev.Notes.isMapVisible(flr)
    return false
end

function UnwrittenChroniclesDev.Notes.toggleMapVisible(flr)
    return false
end

function UnwrittenChroniclesDev.Notes.requestGlobal(flr, note, color)
    if not UnwrittenChroniclesDev.Notes.isAdmin() then return false end
    local ref = flr and UnwrittenChroniclesDev.Notes.getSquareRef(flr:getSquare()) or nil
    if not ref then return false end
    ref.note = UnwrittenChroniclesDev.Notes.normalizeTag(note)
    ref.color = UnwrittenChroniclesDev.Notes.normalizeColor(color)
    if isClient() then
        sendClientCommand(UnwrittenChroniclesDev.Notes.module, "globalSet", ref)
        return true
    end
    return false
end

function UnwrittenChroniclesDev.Notes.openGlobalTextBox(flr, plNum)
    if not UnwrittenChroniclesDev.Notes.isAdmin() then return end
    local key = UnwrittenChroniclesDev.Notes.getFloorKey(flr)
    local entry = key and UnwrittenChroniclesDev.Notes.getGlobalNotes()[key] or nil
    local modal = ISTextBox:new(0, 0, 280, 180, "Global Note:", entry and entry.text or "", UnwrittenChroniclesDev.Notes, function(target, button, floor)
        if button and button.internal == "OK" and button.parent and button.parent.entry then UnwrittenChroniclesDev.Notes.requestGlobal(floor, button.parent.entry:getText(), entry and entry.color or nil) end
    end, plNum, flr)
    modal.maxChars = UnwrittenChroniclesDev.Notes.getMaxLength()
    modal:initialise()
    modal:addToUIManager()
end

function UnwrittenChroniclesDev.Notes.addWorldContext(plNum, context, worldobjects, test)
    if test then return end
    if not UnwrittenChroniclesDev.Notes.canWriteNotes() then return end
    local sq = UnwrittenChroniclesDev.Notes.getClickedSquare()
    local flr = sq and sq:getFloor() or nil
    if not flr then return end
    local note = UnwrittenChroniclesDev.Notes.getNote(flr)
    local option = context:addOption("Notes:")
    option.iconTexture = UnwrittenChroniclesDev.Notes.getIcon("context_note")
    if note then
        UnwrittenChroniclesDev.Notes.highlightWhileContextVisible(context, flr)
        local tooltip = ISToolTip:new()
        tooltip:initialise()
        tooltip.description = note
        option.toolTip = tooltip
    end
    local submenu = ISContextMenu:getNew(context)
    context:addSubMenu(option, submenu)
    local modify = submenu:addOption(note and "Edit" or "Write", flr, UnwrittenChroniclesDev.Notes.openTextBox, plNum)
    modify.iconTexture = UnwrittenChroniclesDev.Notes.getIcon("context_noteWrite")
    modify.notAvailable = not UnwrittenChroniclesDev.Notes.canModifyFloor(flr)
    local remove = submenu:addOption("Erase", flr, UnwrittenChroniclesDev.Notes.remove)
    remove.iconTexture = UnwrittenChroniclesDev.Notes.getIcon("context_noteRead")
    remove.notAvailable = not UnwrittenChroniclesDev.Notes.getNote(flr) or not UnwrittenChroniclesDev.Notes.canModifyFloor(flr)
    local colors = submenu:addOption("Colors")
    colors.iconTexture = UnwrittenChroniclesDev.Notes.getIcon("context_noteRGB")
    local colorsMenu = ISContextMenu:getNew(submenu)
    submenu:addSubMenu(colors, colorsMenu)
    local color = colorsMenu:addOption("Note Color", flr, UnwrittenChroniclesDev.Notes.openColorPicker, false)
    color.iconTexture = UnwrittenChroniclesDev.Notes.getIcon("context_noteRGB")
    color.notAvailable = not UnwrittenChroniclesDev.Notes.getNote(flr) or not UnwrittenChroniclesDev.Notes.canModifyFloor(flr)
    local hsbColor = colorsMenu:addOption("Note Color HSB", flr, UnwrittenChroniclesDev.Notes.openColorPicker, true)
    hsbColor.iconTexture = UnwrittenChroniclesDev.Notes.getIcon("context_noteRGB")
    hsbColor.notAvailable = color.notAvailable
    if UnwrittenChroniclesDev.Notes.isAdmin() then
        local global = submenu:addOption("Write Global Note", flr, UnwrittenChroniclesDev.Notes.openGlobalTextBox, plNum)
        global.iconTexture = UnwrittenChroniclesDev.Notes.getIcon("context_noteWrite")
        local key = UnwrittenChroniclesDev.Notes.getFloorKey(flr)
        local globalNote = key and UnwrittenChroniclesDev.Notes.getGlobalNotes()[key] or nil
        local eraseGlobal = submenu:addOption("Erase Global Note", flr, UnwrittenChroniclesDev.Notes.requestGlobal, nil, nil)
        eraseGlobal.iconTexture = UnwrittenChroniclesDev.Notes.getIcon("context_noteRead")
        eraseGlobal.notAvailable = not globalNote
        local globalColor = colorsMenu:addOption("Global Note Color", flr, function(floor)
            local existing = UnwrittenChroniclesDev.Notes.getGlobalNotes()[UnwrittenChroniclesDev.Notes.getFloorKey(floor)]
            if not existing then return end
            local picker = ISColorPicker:new(getMouseX(), getMouseY())
            picker:setPickedFunc(function(target, picked, mouseUp, targetFloor)
                UnwrittenChroniclesDev.Notes.requestGlobal(targetFloor, existing.text, picked)
            end, floor)
            picker:initialise()
            UnwrittenChroniclesDev.Notes.placePicker(picker)
            picker:addToUIManager()
        end)
        globalColor.iconTexture = UnwrittenChroniclesDev.Notes.getIcon("context_noteRGB")
        globalColor.notAvailable = not globalNote
    end
    UnwrittenChroniclesDev.Notes.addSettings(submenu, flr)
    if UnwrittenChroniclesRestore.ContextMenuManager then
        UnwrittenChroniclesRestore.ContextMenuManager.registerParent("world", "Notes", context, option, submenu)
    end
end

function UnwrittenChroniclesDev.Notes.refresh(force)
    UnwrittenChroniclesDev.Notes.tick = UnwrittenChroniclesDev.Notes.tick + 1
    if not force and UnwrittenChroniclesDev.Notes.tick < UnwrittenChroniclesDev.Notes.refreshTicks then return end
    UnwrittenChroniclesDev.Notes.tick = 0
    UnwrittenChroniclesDev.Notes.cache = {}
    local pl = getPlayer()
    local cell = getCell and getCell() or nil
    if not pl or not cell then return end
    local radius = math.floor(UnwrittenChroniclesDev.Notes.renderRadius)
    local x, y, z = math.floor(pl:getX()), math.floor(pl:getY()), math.floor(pl:getZ())
    for sx = x - radius, x + radius do
        for sy = y - radius, y + radius do
            local sq = cell:getGridSquare(sx, sy, z)
            local flr = sq and sq:getFloor() or nil
            local note = UnwrittenChroniclesDev.Notes.getNote(flr)
            local key = note and UnwrittenChroniclesDev.Notes.getFloorKey(flr) or nil
            if key then
                UnwrittenChroniclesDev.Notes.cache[key] = flr
            end
        end
    end
end

function UnwrittenChroniclesDev.Notes.canDraw()
    if not UnwrittenChroniclesDev.Notes.settings.showText then return false end
    return not (ISWorldMap_instance and ISWorldMap_instance.isVisible and ISWorldMap_instance:isVisible())
end

function UnwrittenChroniclesDev.Notes.drawText(plNum, pl, ref, note, color, offset)
    offset = UnwrittenChroniclesDev.Notes.normalizeOffset(offset)
    local x = isoToScreenX(plNum, ref.x + 0.5 + offset.x, ref.y + 0.5 + offset.y, ref.z)
    local y = isoToScreenY(plNum, ref.x + 0.5 + offset.x, ref.y + 0.5 + offset.y, ref.z) - 18
    local font = UnwrittenChroniclesDev.Notes.getFont()
    getTextManager():DrawStringCentre(font, x - 1, y - 1, note, 0, 0, 0, 1)
    getTextManager():DrawStringCentre(font, x + 1, y + 1, note, 0, 0, 0, 1)
    getTextManager():DrawStringCentre(font, x, y, note, color.r, color.g, color.b, 1)
end

function UnwrittenChroniclesDev.Notes.draw()
    if not UnwrittenChroniclesDev.Notes.canDraw() then return end
    local pl = getPlayer()
    if not pl then return end
    local plNum, radius = pl:getPlayerNum(), UnwrittenChroniclesDev.Notes.renderRadius
    local radiusSq = radius * radius
    for key, flr in pairs(UnwrittenChroniclesDev.Notes.cache) do
        local note = UnwrittenChroniclesDev.Notes.getNote(flr)
        local ref = flr and UnwrittenChroniclesDev.Notes.getSquareRef(flr:getSquare()) or nil
        if not note or not ref then
            UnwrittenChroniclesDev.Notes.cache[key] = nil
        else
            local dx, dy = ref.x - pl:getX(), ref.y - pl:getY()
            if dx * dx + dy * dy <= radiusSq then UnwrittenChroniclesDev.Notes.drawText(plNum, pl, ref, note, UnwrittenChroniclesDev.Notes.getColor(flr), UnwrittenChroniclesDev.Notes.getOffset(flr)) end
        end
    end
    for _, entry in pairs(UnwrittenChroniclesDev.Notes.getGlobalNotes()) do
        local ref = { x = tonumber(entry.x), y = tonumber(entry.y), z = tonumber(entry.z) or 0 }
        local dx, dy = ref.x - pl:getX(), ref.y - pl:getY()
        if entry.text and dx * dx + dy * dy <= radiusSq then UnwrittenChroniclesDev.Notes.drawText(plNum, pl, ref, tostring(entry.text), UnwrittenChroniclesDev.Notes.normalizeColor(entry.color), entry.offset) end
    end
end

-- Notes are world content only: never obtain map APIs or create map symbols.
-- Removing the single symbol producer covers both the world map and minimap.
function UnwrittenChroniclesDev.Notes.getSymbolsAPI()
    return nil
end

function UnwrittenChroniclesDev.Notes.clearMapLabels()
    local api = UnwrittenChroniclesDev.Notes.mapAPI
    local labels = UnwrittenChroniclesDev.Notes.mapLabels or {}
    local removed = false
    if api and api.removeSymbol then
        for _, label in pairs(labels) do
            -- These exact handles were created by this notes module. A stale
            -- handle may already have been removed during map recreation.
            -- Never clear all symbols or guess ownership by text/coordinates.
            if label then
                local ok = pcall(function() api:removeSymbol(label) end)
                removed = removed or ok
            end
        end
        if removed and api.invalidateLayout then
            pcall(function() api:invalidateLayout() end)
        end
    end
    UnwrittenChroniclesDev.Notes.mapLabels = {}
    UnwrittenChroniclesDev.Notes.mapAPI = nil
    UnwrittenChroniclesDev.Notes.mapDirty = false
end

function UnwrittenChroniclesDev.Notes.addMapLabel(api, key, text, ref, color)
    return nil
end

function UnwrittenChroniclesDev.Notes.syncMap()
    -- Safe compatibility call for old callers; no scan, API lookup or rebuild.
    if UnwrittenChroniclesDev.Notes.mapAPI then UnwrittenChroniclesDev.Notes.clearMapLabels() end
end

-- Clean retained note-owned handles when updating in an existing Lua session.
UnwrittenChroniclesDev.Notes.clearMapLabels()

function UnwrittenChroniclesDev.Notes.onGameStart()
    UnwrittenChroniclesDev.Notes.clearMapLabels()
    if ModData and ModData.request then ModData.request(UnwrittenChroniclesDev.Notes.globalStore) end
end

function UnwrittenChroniclesDev.Notes.onReceiveGlobalModData(name)
    -- World drawing reads the synchronized note store directly; no map rebuild.
end

function UnwrittenChroniclesDev.Notes.onTick()
    UnwrittenChroniclesDev.Notes.refresh()
end

Events.OnFillWorldObjectContextMenu.Remove(UnwrittenChroniclesDev.Notes.addWorldContext)
Events.OnFillWorldObjectContextMenu.Add(UnwrittenChroniclesDev.Notes.addWorldContext)
Events.OnPostUIDraw.Remove(UnwrittenChroniclesDev.Notes.draw)
Events.OnPostUIDraw.Add(UnwrittenChroniclesDev.Notes.draw)
Events.OnTick.Remove(UnwrittenChroniclesDev.Notes.onTick)
Events.OnTick.Add(UnwrittenChroniclesDev.Notes.onTick)
Events.OnGameStart.Remove(UnwrittenChroniclesDev.Notes.onGameStart)
Events.OnGameStart.Add(UnwrittenChroniclesDev.Notes.onGameStart)
Events.OnReceiveGlobalModData.Remove(UnwrittenChroniclesDev.Notes.onReceiveGlobalModData)
Events.OnReceiveGlobalModData.Add(UnwrittenChroniclesDev.Notes.onReceiveGlobalModData)
