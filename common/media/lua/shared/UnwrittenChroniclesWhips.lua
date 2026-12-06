UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}
UnwrittenChroniclesWhips = UnwrittenChroniclesWhips or {}

UnwrittenChroniclesWhips.module = "UnwrittenChroniclesWhips"
UnwrittenChroniclesWhips.storeName = "unwrittenchronicleswhips"
UnwrittenChroniclesWhips.schemaVersion = 1
UnwrittenChroniclesWhips.maxNameLength = 48
UnwrittenChroniclesWhips.modDataMaxDepth = 16
UnwrittenChroniclesWhips.modDataMaxNodes = 50000
UnwrittenChroniclesWhips.modDataMaxString = 16384
UnwrittenChroniclesWhips.AdminPanel = UnwrittenChroniclesWhips.AdminPanel or {}

function UnwrittenChroniclesWhips.copy(value, seen)
    if type(value) ~= "table" then return value end
    seen = seen or {}
    if seen[value] then return nil end
    seen[value] = true
    local result = {}
    for key, child in pairs(value) do result[UnwrittenChroniclesWhips.copy(key, seen)] = UnwrittenChroniclesWhips.copy(child, seen) end
    seen[value] = nil
    return result
end

function UnwrittenChroniclesWhips.normalizeName(name)
    if type(name) ~= "string" or name:find("[%c]") then return nil end
    local display = name:match("^%s*(.-)%s*$")
    if display == "" or #display > UnwrittenChroniclesWhips.maxNameLength then return nil end
    local normalized = display:lower():gsub("%s+", " ")
    if normalized == "" then return nil end
    return normalized, display
end

function UnwrittenChroniclesWhips.getStore()
    local store = ModData.getOrCreate(UnwrittenChroniclesWhips.storeName)
    store.schema = UnwrittenChroniclesWhips.schemaVersion
    store.nextId = math.max(1, math.floor(tonumber(store.nextId) or 1))
    store.whips = type(store.whips) == "table" and store.whips or {}
    return store
end

function UnwrittenChroniclesWhips.getList()
    local list = {}
    for _, whip in pairs(UnwrittenChroniclesWhips.getStore().whips) do
        if type(whip) == "table" then list[#list + 1] = whip end
    end
    table.sort(list, function(a, b) return tostring(a.name or ""):lower() < tostring(b.name or ""):lower() end)
    return list
end

function UnwrittenChroniclesWhips.findWhip(value)
    local store = UnwrittenChroniclesWhips.getStore()
    if type(value) == "number" or (type(value) == "string" and value:match("^%d+$")) then
        local id = tonumber(value)
        for _, whip in pairs(store.whips) do
            if type(whip) == "table" and tonumber(whip.id) == id then return whip end
        end
    end
    local normalized = UnwrittenChroniclesWhips.normalizeName(value)
    if normalized then
        local whip = store.whips[normalized]
        if type(whip) == "table" then return whip end
    end
    return nil
end

function UnwrittenChroniclesWhips.validNumber(value, minimum, maximum)
    return type(value) == "number" and value == value and value >= minimum and value <= maximum
end

local function validPayload(value, depth, active, budget)
    local kind = type(value)
    if kind == "nil" or kind == "boolean" then return true end
    if kind == "number" then return value == value and value ~= math.huge and value ~= -math.huge end
    if kind == "string" then return #value <= 16384 end
    if kind ~= "table" or depth > 16 or active[value] then return false end
    budget.count = budget.count + 1
    if budget.count > 50000 then return false end
    active[value] = true
    local entries = 0
    for key, child in pairs(value) do
        entries = entries + 1
        if entries > 5000 then active[value] = nil return false end
        if (type(key) ~= "string" and type(key) ~= "number") or not validPayload(key, depth + 1, active, budget)
            or not validPayload(child, depth + 1, active, budget) then
            active[value] = nil
            return false
        end
    end
    active[value] = nil
    return true
end

local function encodeModDataString(value)
    if type(value) ~= "string" or #value > UnwrittenChroniclesWhips.modDataMaxString then return nil, "Invalid ModData string" end
    local out = { '"' }
    for index = 1, #value do
        local byte = string.byte(value, index)
        if byte == 34 then out[#out + 1] = '\\"'
        elseif byte == 92 then out[#out + 1] = "\\\\"
        elseif byte == 10 then out[#out + 1] = "\\n"
        elseif byte == 13 then out[#out + 1] = "\\r"
        elseif byte == 9 then out[#out + 1] = "\\t"
        elseif byte < 32 or byte == 127 then out[#out + 1] = string.format("\\%03d", byte)
        else out[#out + 1] = string.char(byte) end
    end
    out[#out + 1] = '"'
    return table.concat(out)
end

local function encodeModDataValue(value, depth, active, budget)
    local kind = type(value)
    if kind == "nil" or kind == "boolean" then
        if kind == "nil" then return nil, "ModData cannot contain nil" end
        return value and "true" or "false"
    elseif kind == "number" then
        if value ~= value or value == math.huge or value == -math.huge then return nil, "Invalid ModData number" end
        return tostring(value)
    elseif kind == "string" then return encodeModDataString(value) end
    if kind ~= "table" or depth > UnwrittenChroniclesWhips.modDataMaxDepth or active[value] then return nil, "Invalid or cyclic ModData" end
    budget.count = budget.count + 1
    if budget.count > UnwrittenChroniclesWhips.modDataMaxNodes then return nil, "ModData is too large" end
    active[value] = true
    local keys = {}
    for key in pairs(value) do
        if type(key) ~= "string" and type(key) ~= "number" then active[value] = nil return nil, "Invalid ModData key" end
        keys[#keys + 1] = key
    end
    table.sort(keys, function(a, b)
        if type(a) ~= type(b) then return type(a) < type(b) end
        return a < b
    end)
    local out = { "{" }
    for _, key in ipairs(keys) do
        local encodedKey, keyErr = encodeModDataValue(key, depth + 1, active, budget)
        local encodedValue, valueErr = encodeModDataValue(value[key], depth + 1, active, budget)
        if not encodedKey or not encodedValue then return nil, keyErr or valueErr end
        out[#out + 1] = "[" .. encodedKey .. "]=" .. encodedValue .. ","
    end
    active[value] = nil
    out[#out + 1] = "}"
    return table.concat(out)
end

function UnwrittenChroniclesWhips.encodeModData(value)
    if type(value) ~= "table" then return nil, "ModData must be a table" end
    local encoded, err = encodeModDataValue(value, 0, {}, { count = 0 })
    if not encoded then return nil, err end
    local valid, validErr = validPayload(value, 0, {}, { count = 0 })
    if not valid then return nil, validErr or "Invalid ModData" end
    return encoded
end

function UnwrittenChroniclesWhips.decodeModData(text)
    if type(text) ~= "string" then return nil, "Invalid ModData text" end
    local position, length, nodes = 1, #text, 0
    local parse
    local function skip()
        while position <= length and string.sub(text, position, position):match("%s") do position = position + 1 end
    end
    local function parseString()
        local quote = string.sub(text, position, position)
        position = position + 1
        local out = {}
        while position <= length do
            local byte = string.byte(text, position)
            position = position + 1
            if byte == string.byte(quote) then
                local value = table.concat(out)
                if #value > UnwrittenChroniclesWhips.modDataMaxString then error("ModData string is too long") end
                return value
            elseif byte == 92 then
                if position > length then error("Incomplete ModData escape") end
                local escape = string.sub(text, position, position)
                position = position + 1
                if escape == "n" then out[#out + 1] = "\n"
                elseif escape == "r" then out[#out + 1] = "\r"
                elseif escape == "t" then out[#out + 1] = "\t"
                elseif escape == "\\" or escape == '"' or escape == "'" then out[#out + 1] = escape
                elseif escape:match("%d") then
                    local digits = escape
                    while #digits < 3 and position <= length and string.sub(text, position, position):match("%d") do
                        digits = digits .. string.sub(text, position, position)
                        position = position + 1
                    end
                    local value = tonumber(digits)
                    if not value or value > 255 then error("Invalid ModData byte escape") end
                    out[#out + 1] = string.char(value)
                else error("Invalid ModData escape") end
            elseif byte < 32 or byte == 127 then error("Invalid ModData string character")
            else out[#out + 1] = string.char(byte) end
        end
        error("Unterminated ModData string")
    end
    parse = function(depth)
        nodes = nodes + 1
        if nodes > UnwrittenChroniclesWhips.modDataMaxNodes or depth > UnwrittenChroniclesWhips.modDataMaxDepth then error("ModData is too large or deeply nested") end
        skip()
        local char = string.sub(text, position, position)
        if char == '"' or char == "'" then return parseString() end
        if char == "{" then
            position = position + 1
            local result, arrayIndex = {}, 1
            skip()
            if string.sub(text, position, position) == "}" then position = position + 1 return result end
            while true do
                skip()
                local key
                if string.sub(text, position, position) == "[" then
                    position = position + 1
                    key = parse(depth + 1)
                    skip()
                    if string.sub(text, position, position) ~= "]" then error("Invalid ModData table key") end
                    position = position + 1
                else
                    local identifier, tail = string.sub(text, position):match("^([A-Za-z_][A-Za-z0-9_]*)(.*)$")
                    if identifier and tail:match("^%s*=") then
                        position = position + #identifier
                        key = identifier
                    else
                        key = arrayIndex
                        arrayIndex = arrayIndex + 1
                    end
                end
                skip()
                if string.sub(text, position, position) == "=" then position = position + 1 else error("ModData table entry requires a value") end
                local value = parse(depth + 1)
                if type(key) ~= "string" and type(key) ~= "number" then error("Invalid ModData table key") end
                if result[key] ~= nil then error("Duplicate ModData table key") end
                result[key] = value
                skip()
                local delimiter = string.sub(text, position, position)
                if delimiter == "," or delimiter == ";" then
                    position = position + 1
                    skip()
                    if string.sub(text, position, position) == "}" then position = position + 1 return result end
                elseif delimiter == "}" then position = position + 1 return result
                else error("Invalid ModData table separator") end
            end
        end
        local token = string.sub(text, position):match("^[^%s,;%]}]+")
        if not token then error("Invalid ModData value") end
        position = position + #token
        if token == "true" then return true elseif token == "false" then return false end
        local value = tonumber(token)
        if not value or value ~= value or value == math.huge or value == -math.huge then error("Invalid ModData value") end
        return value
    end
    local ok, result = pcall(function()
        local value = parse(0)
        skip()
        if position ~= length + 1 then error("Trailing ModData text") end
        if type(value) ~= "table" then error("ModData must be a table") end
        return value
    end)
    if not ok then return nil, tostring(result) end
    local valid, err = validPayload(result, 0, {}, { count = 0 })
    if not valid then return nil, err or "Invalid ModData" end
    return result
end

function UnwrittenChroniclesWhips.validate(whip)
    if type(whip) ~= "table" then return false, "Invalid Whip" end
    local normalized, display = UnwrittenChroniclesWhips.normalizeName(whip.name)
    if not normalized then return false, "Invalid Whip name" end
    if type(whip.script) ~= "string" or whip.script == "" or #whip.script > 160 then return false, "Invalid vehicle script" end
    if type(whip.generic) ~= "boolean" then return false, "Generic must be true or false" end
    local state = whip.state
    if type(state) ~= "table" or type(state.parts) ~= "table" or type(state.containers) ~= "table" or type(state.doors) ~= "table" then
        return false, "Invalid Whip state"
    end
    if not validPayload(state, 0, {}, { count = 0 }) then return false, "Invalid or oversized Whip state" end
    if type(state.modData) ~= "table" then return false, "Invalid vehicle ModData" end
    if state.sourceKeyId ~= nil and (type(state.sourceKeyId) ~= "number" or state.sourceKeyId % 1 ~= 0 or not UnwrittenChroniclesWhips.validNumber(state.sourceKeyId, 0, 2147483647)) then return false, "Invalid source key ID" end
    for partId, part in pairs(state.parts) do
        if type(partId) ~= "string" or partId == "" or type(part) ~= "table" then return false, "Invalid part state" end
        if not UnwrittenChroniclesWhips.validNumber(part.condition, 0, 100) or part.condition % 1 ~= 0 then return false, "Invalid condition for " .. partId end
        if part.missing ~= nil and type(part.missing) ~= "boolean" then return false, "Invalid missing state for " .. partId end
        if part.missing == true and part.installedItem ~= nil then return false, "Missing part cannot have an installed item: " .. partId end
        if part.modData ~= nil and type(part.modData) ~= "table" then return false, "Invalid part ModData for " .. partId end
        if part.installedItem ~= nil and (type(part.installedItem) ~= "table" or type(part.installedItem.fullType) ~= "string"
            or part.installedItem.fullType == "" or #part.installedItem.fullType > 160 or part.installedItem.fullType:find("[%c]")) then
            return false, "Invalid installed item for " .. partId
        end
    end
    local appearance = state.appearance or {}
    if type(appearance) ~= "table" then return false, "Invalid appearance" end
    local color = appearance.color or {}
    if appearance.color ~= nil and type(appearance.color) ~= "table" then return false, "Invalid vehicle color" end
    if type(color) ~= "table" or not UnwrittenChroniclesWhips.validNumber(color.hue, 0, 1)
        or not UnwrittenChroniclesWhips.validNumber(color.saturation, 0, 1) or not UnwrittenChroniclesWhips.validNumber(color.value, 0, 1) then
        return false, "Invalid vehicle color"
    end
    if appearance.skinIndex ~= nil and (type(appearance.skinIndex) ~= "number" or appearance.skinIndex % 1 ~= 0 or appearance.skinIndex < 0) then
        return false, "Invalid skin index"
    end
    if appearance.rust ~= nil and not UnwrittenChroniclesWhips.validNumber(appearance.rust, 0, 1) then return false, "Invalid rust" end
    local blood = appearance.blood
    if type(blood) ~= "table" then return false, "Invalid blood intensity" end
    for _, side in ipairs({ "Front", "Rear", "Left", "Right" }) do
        local value = blood[side]
        if value ~= nil and not UnwrittenChroniclesWhips.validNumber(value, 0, 1) then return false, "Invalid blood intensity" end
    end
    local engine = state.engine
    if type(engine) ~= "table" then return false, "Invalid engine state" end
    if engine.quality ~= nil and (not UnwrittenChroniclesWhips.validNumber(engine.quality, 0, 100) or engine.quality % 1 ~= 0) then
        return false, "Invalid engine quality"
    end
    for _, key in ipairs({ "loudness", "power" }) do
        if engine[key] ~= nil and (type(engine[key]) ~= "number" or engine[key] < 0 or engine[key] % 1 ~= 0) then return false, "Invalid engine " .. key end
    end
    for _, key in ipairs({ "started", "running", "working" }) do
        if engine[key] ~= nil and type(engine[key]) ~= "boolean" then return false, "Invalid engine " .. key end
    end
    for partId, container in pairs(state.containers) do
        if type(partId) ~= "string" or partId == "" or type(container) ~= "table" or type(container.items) ~= "table" then
            return false, "Invalid container state"
        end
        if not UnwrittenChroniclesWhips.validNumber(container.contentAmount, 0, 2147483647) then return false, "Invalid container amount" end
        if not UnwrittenChroniclesWhips.validNumber(container.capacity, 0, 2147483647) then return false, "Invalid container capacity" end
        if container.contentAmount > container.capacity then return false, "Container amount exceeds capacity" end
        if container.seatNumber ~= nil and (type(container.seatNumber) ~= "number" or container.seatNumber % 1 ~= 0 or container.seatNumber < -1) then
            return false, "Invalid container seat number"
        end
        if #container.items > 5000 then return false, "Too many container items" end
        for _, item in ipairs(container.items) do
            if type(item) ~= "table" or type(item.fullType) ~= "string" or item.fullType == "" or #item.fullType > 160 or item.fullType:find("[%c]") then
                return false, "Invalid container item"
            end
        end
    end
    for partId, door in pairs(state.doors) do
        if type(partId) ~= "string" or type(door) ~= "table" then return false, "Invalid door state" end
        for _, key in ipairs({ "open", "locked", "lockBroken" }) do
            if door[key] ~= nil and type(door[key]) ~= "boolean" then return false, "Invalid door " .. key end
        end
    end
    return true, nil, normalized, display
end

function UnwrittenChroniclesWhips.copyForMail(whip)
    if type(whip) ~= "table" then return nil end
    local snapshot = UnwrittenChroniclesWhips.copy(whip)
    snapshot.id = nil
    snapshot.createdBy = nil
    snapshot.updatedAt = nil
    return snapshot
end

function UnwrittenChroniclesWhips.buildDraft(metadata, name, generic)
    if type(metadata) ~= "table" or type(metadata.name) ~= "string" or type(metadata.parts) ~= "table" then return nil end
    local whip = {
        name = name,
        script = metadata.name,
        generic = generic == true,
        state = {
            parts = {},
            appearance = {
                color = { hue = 0, saturation = 0, value = 1 },
                skinIndex = 0,
                rust = 0,
                blood = { Front = 0, Rear = 0, Left = 0, Right = 0 },
            },
            engine = { quality = 80, loudness = 30, power = 100, started = false, running = false, working = true },
            doors = {},
            containers = {},
            modData = {},
        },
    }
    for partId, part in pairs(metadata.parts) do
        if type(partId) ~= "string" or type(part) ~= "table" then return nil end
        whip.state.parts[partId] = { condition = math.floor(tonumber(part.condition) or 100), missing = false }
        if part.door then whip.state.doors[partId] = { open = false, locked = false, lockBroken = false } end
        if type(part.container) == "table" then
            local capacity = math.max(0, math.floor(tonumber(part.container.capacity) or 0))
            whip.state.containers[partId] = {
                seatNumber = part.container.seatNumber,
                contentAmount = capacity,
                capacity = capacity,
                items = {},
            }
        end
    end
    return whip
end

function UnwrittenChroniclesWhips.convexHull(points)
    if #points <= 1 then return points end
    table.sort(points, function(a, b)
        if a.x == b.x then return a.z < b.z end
        return a.x < b.x
    end)
    local function cross(o, a, b) return (a.x - o.x) * (b.z - o.z) - (a.z - o.z) * (b.x - o.x) end
    local lower = {}
    for _, point in ipairs(points) do
        while #lower >= 2 and cross(lower[#lower - 1], lower[#lower], point) <= 0 do table.remove(lower) end
        lower[#lower + 1] = point
    end
    local upper = {}
    for index = #points, 1, -1 do
        local point = points[index]
        while #upper >= 2 and cross(upper[#upper - 1], upper[#upper], point) <= 0 do table.remove(upper) end
        upper[#upper + 1] = point
    end
    table.remove(lower)
    table.remove(upper)
    for _, point in ipairs(upper) do lower[#lower + 1] = point end
    return lower
end

function UnwrittenChroniclesWhips.makeFootprint(script, x, y, direction)
    if not script or not script.getExtents or not script.getCenterOfMassOffset or not direction or not direction.toAngle then return nil end
    local extents = script:getExtents()
    local center = script:getCenterOfMassOffset()
    local width, length = tonumber(extents.x) / 2, tonumber(extents.z) / 2
    local centerX, centerZ = tonumber(center.x) or 0, tonumber(center.z) or 0
    local baseAngle = direction:toAngle() + math.pi
    local points = {}
    for _, jitter in ipairs({ -0.2, 0, 0.2 }) do
        local angle = baseAngle + jitter
        local cosine, sine = math.cos(angle), math.sin(angle)
        for _, corner in ipairs({ { -width, -length }, { width, -length }, { width, length }, { -width, length } }) do
            local localX, localZ = centerX + corner[1], centerZ + corner[2]
            points[#points + 1] = { x = x + cosine * localX + sine * localZ, z = y - sine * localX + cosine * localZ }
        end
    end
    return UnwrittenChroniclesWhips.convexHull(points)
end

function UnwrittenChroniclesWhips.makeVehicleFootprint(vehicle)
    if not vehicle or not vehicle.getScript or not vehicle.getX or not vehicle.getAngleY then return nil end
    local script = vehicle:getScript()
    local extents, center = script:getExtents(), script:getCenterOfMassOffset()
    local angle = math.rad(vehicle:getAngleY())
    local cosine, sine = math.cos(angle), math.sin(angle)
    local width, length = tonumber(extents.x) / 2, tonumber(extents.z) / 2
    local points = {}
    for _, corner in ipairs({ { -width, -length }, { width, -length }, { width, length }, { -width, length } }) do
        local localX, localZ = (tonumber(center.x) or 0) + corner[1], (tonumber(center.z) or 0) + corner[2]
        points[#points + 1] = { x = vehicle:getX() + cosine * localX + sine * localZ, z = vehicle:getY() - sine * localX + cosine * localZ }
    end
    return points
end

function UnwrittenChroniclesWhips.polygonsIntersect(a, b)
    if type(a) ~= "table" or type(b) ~= "table" or #a < 3 or #b < 3 then return false end
    for _, polygon in ipairs({ a, b }) do
        for index, point in ipairs(polygon) do
            local nextPoint = polygon[index % #polygon + 1]
            local axisX, axisZ = -(nextPoint.z - point.z), nextPoint.x - point.x
            local minA, maxA, minB, maxB
            for _, candidate in ipairs({ { polygon = a, min = 0, max = 0 }, { polygon = b, min = 0, max = 0 } }) do
                local first = candidate.polygon[1]
                local projection = axisX * first.x + axisZ * first.z
                local minimum, maximum = projection, projection
                for pointIndex = 2, #candidate.polygon do
                    local value = axisX * candidate.polygon[pointIndex].x + axisZ * candidate.polygon[pointIndex].z
                    if value < minimum then minimum = value end
                    if value > maximum then maximum = value end
                end
                if candidate.polygon == a then minA, maxA = minimum, maximum else minB, maxB = minimum, maximum end
            end
            if maxA < minB or maxB < minA then return false end
        end
    end
    return true
end

function UnwrittenChroniclesWhips.tilePolygon(x, z)
    return { { x = x, z = z }, { x = x + 1, z = z }, { x = x + 1, z = z + 1 }, { x = x, z = z + 1 } }
end

function UnwrittenChroniclesWhips.remapKeyIds(data, oldKeyId, newKeyId)
    if oldKeyId == nil or newKeyId == nil or type(data) ~= "table" then return end
    if data.keyId ~= nil and tonumber(data.keyId) == tonumber(oldKeyId) then data.keyId = newKeyId end
    for _, child in pairs(data) do
        if type(child) == "table" then UnwrittenChroniclesWhips.remapKeyIds(child, oldKeyId, newKeyId) end
    end
end
