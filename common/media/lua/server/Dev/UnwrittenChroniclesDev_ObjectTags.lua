UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Notes = UnwrittenChroniclesDev.Notes or {}

UnwrittenChroniclesDev.Notes.module = "UnwrittenChroniclesDevNotes"
UnwrittenChroniclesDev.Notes.key = "UnwrittenChroniclesDevNote"
UnwrittenChroniclesDev.Notes.colorKey = "UnwrittenChroniclesDevNoteColor"
UnwrittenChroniclesDev.Notes.ownerKey = "UnwrittenChroniclesDevNoteOwner"
UnwrittenChroniclesDev.Notes.offsetKey = "UnwrittenChroniclesDevNoteOffset"
UnwrittenChroniclesDev.Notes.globalStore = "UnwrittenChroniclesDev_GlobalNotes"
UnwrittenChroniclesDev.Notes.maxLength = 160

function UnwrittenChroniclesDev.Notes.getMaxLength()
    local value = SandboxVars and SandboxVars.UnwrittenChroniclesZnotes and tonumber(SandboxVars.UnwrittenChroniclesZnotes.NotesMaxLineWidth) or UnwrittenChroniclesDev.Notes.maxLength
    return math.max(1, math.min(1000, math.floor(value or UnwrittenChroniclesDev.Notes.maxLength)))
end

function UnwrittenChroniclesDev.Notes.normalizeNote(note)
    if note == nil then return nil end
    note = tostring(note):gsub("[\r\n]+", " ")
    note = note:match("^%s*(.-)%s*$")
    if note == "" then return nil end
    return string.sub(note, 1, UnwrittenChroniclesDev.Notes.getMaxLength())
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

function UnwrittenChroniclesDev.Notes.isFontSize(size)
    return size == "Small" or size == "Medium" or size == "Large"
end

function UnwrittenChroniclesDev.Notes.getFloor(args)
    if type(args) ~= "table" then return nil end
    local x, y, z = tonumber(args.x), tonumber(args.y), tonumber(args.z)
    if not x or not y or not z or x ~= math.floor(x) or y ~= math.floor(y) or z ~= math.floor(z) then return nil end
    local cell = getCell and getCell() or nil
    local sq = cell and cell:getGridSquare(x, y, z) or nil
    return sq and sq:getFloor() or nil
end

function UnwrittenChroniclesDev.Notes.getUsername(pl)
    pl = pl or (getPlayer and getPlayer() or nil)
    return pl and pl.getUsername and tostring(pl:getUsername()) or nil
end

function UnwrittenChroniclesDev.Notes.isAdmin(pl)
    return UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) or false
end

function UnwrittenChroniclesDev.Notes.canWriteNotes(pl)
    local sand = SandboxVars and SandboxVars.UnwrittenChroniclesZnotes
    return UnwrittenChroniclesDev.Notes.isAdmin(pl) or sand and sand.EveryoneCanWriteNotes == true
end

function UnwrittenChroniclesDev.Notes.canModifyFloor(pl, floor)
    if not UnwrittenChroniclesDev.Notes.canWriteNotes(pl) then return false end
    local owner = floor and floor.getModData and floor:getModData()[UnwrittenChroniclesDev.Notes.ownerKey] or nil
    return not owner or UnwrittenChroniclesDev.Notes.isAdmin(pl) or tostring(owner) == UnwrittenChroniclesDev.Notes.getUsername(pl)
end

function UnwrittenChroniclesDev.Notes.setNote(floor, note, color, owner, offset)
    if not floor or not floor.getModData then return false end
    local md = floor:getModData()
    note = UnwrittenChroniclesDev.Notes.normalizeNote(note)
    md[UnwrittenChroniclesDev.Notes.key] = note
    if note then
        md[UnwrittenChroniclesDev.Notes.colorKey] = UnwrittenChroniclesDev.Notes.normalizeColor(color or md[UnwrittenChroniclesDev.Notes.colorKey])
        md[UnwrittenChroniclesDev.Notes.offsetKey] = UnwrittenChroniclesDev.Notes.normalizeOffset(offset or md[UnwrittenChroniclesDev.Notes.offsetKey])
        md[UnwrittenChroniclesDev.Notes.ownerKey] = md[UnwrittenChroniclesDev.Notes.ownerKey] or owner or UnwrittenChroniclesDev.Notes.getUsername()
    else
        md[UnwrittenChroniclesDev.Notes.colorKey] = nil
        md[UnwrittenChroniclesDev.Notes.offsetKey] = nil
        md[UnwrittenChroniclesDev.Notes.ownerKey] = nil
    end
    if floor.transmitModData then floor:transmitModData() end
    return true
end

function UnwrittenChroniclesDev.Notes.getGlobalStore()
    local store = ModData.getOrCreate(UnwrittenChroniclesDev.Notes.globalStore)
    store.notes = store.notes or {}
    store.fontSize = UnwrittenChroniclesDev.Notes.normalizeFontSize(store.fontSize)
    return store
end

function UnwrittenChroniclesDev.Notes.setFontSize(size)
    local store = UnwrittenChroniclesDev.Notes.getGlobalStore()
    store.fontSize = UnwrittenChroniclesDev.Notes.normalizeFontSize(size)
    ModData.transmit(UnwrittenChroniclesDev.Notes.globalStore)
end

function UnwrittenChroniclesDev.Notes.globalKey(args)
    return tostring(math.floor(args.x)) .. ":" .. tostring(math.floor(args.y)) .. ":" .. tostring(math.floor(args.z))
end

function UnwrittenChroniclesDev.Notes.setGlobal(args)
    local store, key = UnwrittenChroniclesDev.Notes.getGlobalStore(), UnwrittenChroniclesDev.Notes.globalKey(args)
    local note = UnwrittenChroniclesDev.Notes.normalizeNote(args.note)
    if not note then
        store.notes[key] = nil
    else
        store.notes[key] = { x = math.floor(args.x), y = math.floor(args.y), z = math.floor(args.z), text = note, color = UnwrittenChroniclesDev.Notes.normalizeColor(args.color) }
    end
    ModData.transmit(UnwrittenChroniclesDev.Notes.globalStore)
end

function UnwrittenChroniclesDev.Notes.onInitGlobalModData()
    UnwrittenChroniclesDev.Notes.getGlobalStore()
end

function UnwrittenChroniclesDev.Notes.onClientCommand(module, command, pl, args)
    if module ~= UnwrittenChroniclesDev.Notes.module or type(args) ~= "table" then return end
    if command == "setFontSize" then
        if UnwrittenChroniclesDev.Notes.canWriteNotes(pl) and UnwrittenChroniclesDev.Notes.isFontSize(args.size) then UnwrittenChroniclesDev.Notes.setFontSize(args.size) end
        return
    end
    if command == "globalSet" then
        if UnwrittenChroniclesDev.Notes.isAdmin(pl) and UnwrittenChroniclesDev.Notes.getFloor(args) then UnwrittenChroniclesDev.Notes.setGlobal(args) end
        return
    end
    if command ~= "set" then return end
    local floor = UnwrittenChroniclesDev.Notes.getFloor(args)
    if not floor or not UnwrittenChroniclesDev.Notes.canModifyFloor(pl, floor) then return end
    UnwrittenChroniclesDev.Notes.setNote(floor, args.note, args.color, UnwrittenChroniclesDev.Notes.getUsername(pl), args.offset)
end

require "Dev/UnwrittenChroniclesNotesAudit"

Events.OnInitGlobalModData.Remove(UnwrittenChroniclesDev.Notes.onInitGlobalModData)
Events.OnInitGlobalModData.Add(UnwrittenChroniclesDev.Notes.onInitGlobalModData)
Events.OnClientCommand.Remove(UnwrittenChroniclesDev.Notes.onClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesDev.Notes.onClientCommand)
