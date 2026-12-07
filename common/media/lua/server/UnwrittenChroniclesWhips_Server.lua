if isClient and isClient() then return end
UnwrittenChroniclesWhips = UnwrittenChroniclesWhips or {}

if not UnwrittenChroniclesWhips.isB41 then
    function UnwrittenChroniclesWhips.isB41()
        return getCore():getGameVersion():getMajor() == 41
    end
end
if UnwrittenChroniclesWhips.isB41() then return end

local Whips = UnwrittenChroniclesWhips
local bloodSides = { "Front", "Rear", "Left", "Right" }

local function copyInto(target, source)
    for key in pairs(target) do target[key] = nil end
    for key, value in pairs(source or {}) do target[key] = UnwrittenChroniclesEconomy.ItemData.copyValue(value) end
end

local function readContainerItems(cont)
    local items = {}
    if not cont or not cont.getItems then return items end
    local entries = cont:getItems()
    for index = 0, entries:size() - 1 do
        local data = UnwrittenChroniclesEconomy.ItemData.toData(entries:get(index), true)
        if data then items[#items + 1] = data end
    end
    return items
end

function Whips.capture(vehicle)
    if not vehicle or not UnwrittenChroniclesEconomy or not UnwrittenChroniclesEconomy.ItemData then return nil end
    local state = {
        sourceKeyId = vehicle:getKeyId(),
        parts = {},
        appearance = {
            color = { hue = vehicle:getColorHue(), saturation = vehicle:getColorSaturation(), value = vehicle:getColorValue() },
            skinIndex = vehicle:getSkinIndex(),
            rust = vehicle:getRust(),
            blood = {},
        },
        engine = {
            quality = vehicle:getEngineQuality(),
            loudness = vehicle:getEngineLoudness(),
            power = vehicle:getEnginePower(),
            started = vehicle:isEngineStarted(),
            running = vehicle:isEngineRunning(),
            working = vehicle:isEngineWorking(),
        },
        doors = {},
        containers = {},
        modData = vehicle.hasModData and vehicle:hasModData() and UnwrittenChroniclesEconomy.ItemData.copyValue(vehicle:getModData()) or {},
    }
    for _, side in ipairs(bloodSides) do state.appearance.blood[side] = vehicle:getBloodIntensity(side) end
    local parts = vehicle:getParts()
    for index = 0, parts:getPartCount() - 1 do
        local part = parts:getPartByIndex(index)
        local partId = part:getId()
        local installed = part:getInventoryItem()
        local data = {
            condition = part:getCondition(),
            missing = part:isInventoryItemUninstalled() == true,
            installedItem = installed and UnwrittenChroniclesEconomy.ItemData.toData(installed, true) or nil,
            modData = part.hasModData and part:hasModData() and UnwrittenChroniclesEconomy.ItemData.copyValue(part:getModData()) or nil,
        }
        if data.missing then data.condition = 0 end
        state.parts[partId] = data
        local door = part:getDoor()
        if door then
            state.doors[partId] = { open = door:isOpen(), locked = door:isLocked(), lockBroken = door:isLockBroken() }
        end
        if part:isContainer() then
            local cont = part:getItemContainer()
            state.containers[partId] = {
                seatNumber = part:getContainerSeatNumber(),
                contentAmount = part:getContainerContentAmount(),
                capacity = part:getContainerCapacity(),
                items = readContainerItems(cont),
            }
        end
    end
    return { script = vehicle:getScript():getFullName(), state = state }
end

local function allowedItem(part, fullType)
    local allowed = part:getItemType()
    if not allowed or allowed:size() == 0 then return true end
    for index = 0, allowed:size() - 1 do
        if allowed:get(index) == fullType then return true end
    end
    return false
end

local function findPart(parts, partId)
    return parts and parts.getPartById and parts:getPartById(partId) or nil
end

local function prepareRestore(vehicle, whip)
    local parts = vehicle:getParts()
    local prepared = { parts = {}, containers = {}, doors = {} }
    for partId, data in pairs(whip.state.parts) do
        local part = findPart(parts, partId)
        if not part then return nil, "Missing vehicle part " .. partId end
        local installed
        if data.installedItem then
            if not allowedItem(part, data.installedItem.fullType) then return nil, "Invalid item type for " .. partId end
            installed = UnwrittenChroniclesEconomy.ItemData.cloneItem(data.installedItem)
            if not installed then return nil, "Unable to create item for " .. partId end
        end
        prepared.parts[partId] = { part = part, data = data, item = installed }
    end
    for partId, data in pairs(whip.state.containers) do
        local part = findPart(parts, partId)
        local cont = part and part:getItemContainer()
        if not part or not part:isContainer() or not cont then return nil, "Missing vehicle container " .. partId end
        local items = {}
        local weight = 0
        for _, itemData in ipairs(data.items) do
            local item = UnwrittenChroniclesEconomy.ItemData.cloneItem(itemData)
            if not item then return nil, "Unable to create container item for " .. partId end
            weight = weight + item:getUnequippedWeight()
            items[#items + 1] = item
        end
        if math.floor(weight * 100 + 0.5) / 100 > data.capacity then return nil, "Container contents exceed capacity for " .. partId end
        prepared.containers[partId] = { part = part, cont = cont, data = data, items = items }
    end
    for partId, data in pairs(whip.state.doors) do
        local part = findPart(parts, partId)
        local door = part and part:getDoor()
        if not door then return nil, "Missing vehicle door " .. partId end
        prepared.doors[partId] = { part = part, door = door, data = data }
    end
    return prepared
end

function Whips.restore(vehicle, whip)
    if type(whip) ~= "table" or type(whip.state) ~= "table" then return false, "Invalid Whip" end
    if whip.generic == true then return true end
    local valid, err = Whips.validate(whip)
    if not valid then return false, err end
    if not UnwrittenChroniclesEconomy or not UnwrittenChroniclesEconomy.ItemData then return false, "Item serializer unavailable" end
    local state = Whips.copy(whip.state)
    if state.sourceKeyId ~= nil then Whips.remapKeyIds(state, state.sourceKeyId, vehicle:getKeyId()) end
    local snapshot = Whips.copy(whip)
    snapshot.state = state
    local prepared, prepareErr = prepareRestore(vehicle, snapshot)
    if not prepared then return false, prepareErr end

    for partId, entry in pairs(prepared.parts) do
        local part, data = entry.part, entry.data
        part:setInventoryItem(entry.item)
        part:setCondition(math.floor(data.condition))
        local modData = part.getModData and part:getModData() or nil
        if modData then copyInto(modData, data.modData or {}) end
        vehicle:transmitPartCondition(part)
        vehicle:transmitPartItem(part)
        vehicle:transmitPartModData(part)
    end
    for partId, entry in pairs(prepared.containers) do
        local part, cont, data = entry.part, entry.cont, entry.data
        part:setContainerCapacity(math.floor(data.capacity))
        cont:removeAllItems()
        part:setContainerContentAmount(data.contentAmount)
        for _, item in ipairs(entry.items) do
            if not cont:AddItem(item) then return false, "Unable to fill container " .. partId end
            if item.SynchSpawn then item:SynchSpawn() end
            sendAddItemToContainer(cont, item)
        end
        local wheelIndex = part:getWheelIndex()
        if wheelIndex >= 0 and part:getInventoryItem() and data.capacity > 0 then
            vehicle:setTireInflation(wheelIndex, data.contentAmount / data.capacity)
        end
        vehicle:transmitPartModData(part)
    end
    for partId, entry in pairs(prepared.doors) do
        entry.door:setOpen(entry.data.open == true)
        entry.door:setLocked(entry.data.locked == true)
        entry.door:setLockBroken(entry.data.lockBroken == true)
        vehicle:transmitPartDoor(entry.part)
    end

    local appearance = state.appearance
    vehicle:setColorHSV(appearance.color.hue, appearance.color.saturation, appearance.color.value)
    if appearance.skinIndex ~= nil then vehicle:setSkinIndex(math.floor(appearance.skinIndex)) end
    if appearance.rust ~= nil then vehicle:setRust(appearance.rust) end
    for _, side in ipairs(bloodSides) do
        if appearance.blood[side] ~= nil then vehicle:setBloodIntensity(side, appearance.blood[side]) end
    end
    local engine = state.engine
    if engine.quality ~= nil or engine.loudness ~= nil or engine.power ~= nil then
        vehicle:setEngineFeature(math.floor(engine.quality or 0), math.floor((engine.loudness or 0) / 0.37037036 + 0.5), math.floor(engine.power or 0))
        vehicle:transmitEngine()
    end
    if engine.running == true then
        vehicle:resumeRunningAfterLoad()
    elseif engine.started == true then
        vehicle:engineDoStartingSuccess()
    end
    copyInto(vehicle:getModData(), state.modData)
    vehicle:transmitModData()
    vehicle:transmitBlood()
    vehicle:transmitRust()
    vehicle:transmitColorHSV()
    vehicle:transmitSkinIndex()
    return true
end

local function getVehicleScript(name)
    if not getScriptManager or not name then return nil end
    local scripts = getScriptManager():getAllVehicleScripts()
    for index = 0, scripts:size() - 1 do
        local script = scripts:get(index)
        if script:getFullName() == name then return script end
    end
    return nil
end

local function validateScriptState(script, whip)
    if not script or not script.getPartById or not script.getPartCount or not script.getPart then
        return false, "Vehicle script parts are unavailable"
    end
    for _, group in ipairs({ "parts", "containers", "doors" }) do
        for partId in pairs(whip.state[group] or {}) do
            if not script:getPartById(partId) then return false, "Unknown vehicle part " .. tostring(partId) end
        end
    end
    if whip.generic then return true end
    if not script.getSkinCount then return false, "Vehicle script skins are unavailable" end
    if whip.state.appearance.skinIndex ~= nil and whip.state.appearance.skinIndex >= script:getSkinCount() then
        return false, "Skin index is outside the vehicle script range"
    end
    for index = 0, script:getPartCount() - 1 do
        local scriptPart = script:getPart(index)
        local partId = scriptPart and scriptPart:getId()
        if not partId then return false, "Vehicle script parts are unavailable" end
        if type(whip.state.parts[partId]) ~= "table" then return false, "Missing vehicle part " .. tostring(partId) end
    end
    if not BaseVehicle or not getWorld then return false, "Vehicle script state is unavailable" end
    local ok, blueprint = pcall(function()
        local vehicle = BaseVehicle:new(getWorld():getCell())
        vehicle:setScriptName(script:getFullName())
        vehicle:setScript()
        return vehicle
    end)
    if not ok or not blueprint or not blueprint.getParts then return false, "Vehicle script state is unavailable" end
    local parts = blueprint:getParts()
    if not parts or not parts.getPartCount or not parts.getPartByIndex then return false, "Vehicle script state is unavailable" end
    for index = 0, parts:getPartCount() - 1 do
        local part = parts:getPartByIndex(index)
        local partId = part and part:getId()
        if not partId then return false, "Vehicle script state is unavailable" end
        local hasDoor = part.getDoor and part:getDoor() ~= nil
        local hasContainer = part.isContainer and part:isContainer() == true
        if hasDoor and type(whip.state.doors[partId]) ~= "table" then return false, "Missing door state " .. tostring(partId) end
        if not hasDoor and whip.state.doors[partId] ~= nil then return false, "Unexpected door state " .. tostring(partId) end
        if hasContainer and type(whip.state.containers[partId]) ~= "table" then return false, "Missing container state " .. tostring(partId) end
        if not hasContainer and whip.state.containers[partId] ~= nil then return false, "Unexpected container state " .. tostring(partId) end
    end
    return true
end

function Whips.getVehicleScripts()
    if Whips.scriptCatalog then return Whips.copy(Whips.scriptCatalog) end
    local catalog = {}
    if not getScriptManager or not BaseVehicle or not getWorld then return catalog end
    local scripts = getScriptManager():getAllVehicleScripts()
    local cell = getWorld():getCell()
    for index = 0, scripts:size() - 1 do
        local vehicleScript = scripts:get(index)
        local fullName = vehicleScript:getFullName()
        local ok, vehicle = pcall(function()
            local blueprint = BaseVehicle:new(cell)
            blueprint:setScriptName(fullName)
            blueprint:setScript()
            return blueprint
        end)
        if ok then
            local entry = {
                name = fullName,
                skinCount = math.max(1, math.floor(vehicleScript:getSkinCount())),
                parts = {},
            }
            local parts = vehicle:getParts()
            for partIndex = 0, parts:getPartCount() - 1 do
                local part = parts:getPartByIndex(partIndex)
                local itemTypes = {}
                local allowed = part:getItemType()
                if allowed then
                    for itemIndex = 0, allowed:size() - 1 do itemTypes[#itemTypes + 1] = allowed:get(itemIndex) end
                end
                local metadata = {
                    condition = 100,
                    removable = #itemTypes > 0,
                    itemTypes = itemTypes,
                    door = part:getDoor() ~= nil,
                    wheelIndex = part:getWheelIndex(),
                }
                if part:isContainer() then
                    metadata.container = {
                        capacity = part:getContainerCapacity(),
                        seatNumber = part:getContainerSeatNumber(),
                    }
                end
                entry.parts[part:getId()] = metadata
            end
            catalog[#catalog + 1] = entry
        end
    end
    table.sort(catalog, function(a, b) return a.name < b.name end)
    Whips.scriptCatalog = catalog
    return Whips.copy(catalog)
end

local function footprintBounds(footprint)
    local minX, maxX, minY, maxY = footprint[1].x, footprint[1].x, footprint[1].z, footprint[1].z
    for index = 2, #footprint do
        local point = footprint[index]
        minX, maxX = math.min(minX, point.x), math.max(maxX, point.x)
        minY, maxY = math.min(minY, point.z), math.max(maxY, point.z)
    end
    return math.floor(minX), math.floor(maxX), math.floor(minY), math.floor(maxY)
end

local function overlapsCage(footprint, z)
    local zones = UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Engine and UnwrittenChroniclesDev.Zones.Engine.zones
    for _, zone in pairs(zones or {}) do
        if zone.features and zone.features.isCage == true and (zone.zMode == "all" or (z >= zone.zMin and z < zone.zMaxExclusive)) then
            for _, region in ipairs(zone.regions or {}) do
                local rectangle = {
                    { x = region.xMin, z = region.yMin }, { x = region.xMax, z = region.yMin },
                    { x = region.xMax, z = region.yMax }, { x = region.xMin, z = region.yMax },
                }
                if Whips.polygonsIntersect(footprint, rectangle) then return true end
            end
        end
    end
    return false
end

function Whips.isWorldVehicle(vehicle)
    if not vehicle or not vehicle.getCell then return false end
    local cell = vehicle:getCell()
    if not cell or not cell.getVehicles then return false end
    local iterator = cell:getVehicles():iterator()
    while iterator:hasNext() do
        if iterator:next() == vehicle then return true end
    end
    return false
end

function Whips.validatePlacement(pl, script, direction)
    local square = pl and pl.getSquare and pl:getSquare()
    if not square then return false, "No ground square is available" end
    local x, y, z = square:getX(), square:getY(), square:getZ()
    if z ~= 0 then return false, "Vehicles can only spawn on the ground floor" end
    if not direction then return false, "No spawn direction is available" end
    local footprint = Whips.makeFootprint(script, x, y, direction)
    if not footprint or #footprint < 3 then return false, "Invalid vehicle footprint" end
    local minX, maxX, minY, maxY = footprintBounds(footprint)
    local cell = square.getCell and square:getCell() or pl:getCell()
    if not cell or not cell.getGridSquare then return false, "The spawn area is unavailable" end
    for tileX = minX, maxX do
        for tileY = minY, maxY do
            local tile = cell:getGridSquare(tileX, tileY, 0)
            if not tile then return false, "The full vehicle footprint needs loaded ground" end
            if not tile.getFloor or not tile:getFloor() then return false, "The full vehicle footprint needs solid ground" end
            if not tile:isOutside() then return false, "Vehicles cannot spawn indoors" end
            if tile.getBuilding and tile:getBuilding() then return false, "Vehicles cannot overlap a building" end
            if SafeHouse and SafeHouse.isSafeHouse and SafeHouse.isSafeHouse(tile, nil, false) then return false, "Vehicles cannot spawn inside a safehouse" end
            if tile:isSolid() or tile:isSolidTrans() then return false, "The vehicle footprint contains a blocking tile" end
        end
    end
    if overlapsCage(footprint, z) then return false, "Vehicles cannot spawn inside a cage zone" end
    if cell.getVehicles then
        local iterator = cell:getVehicles():iterator()
        while iterator:hasNext() do
            local other = iterator:next()
            if other:getZ() == z then
                local otherFootprint = Whips.makeVehicleFootprint(other)
                if otherFootprint and Whips.polygonsIntersect(footprint, otherFootprint) then return false, "The vehicle footprint overlaps another vehicle" end
            end
        end
    end
    return true
end

local function checkVehicleCollisions(vehicle)
    local cell = vehicle:getCell()
    if not cell or not cell.getVehicles then return false, "World vehicle verification unavailable" end
    local iterator = cell:getVehicles():iterator()
    while iterator:hasNext() do
        local other = iterator:next()
        if other ~= vehicle and other:getZ() == vehicle:getZ() and vehicle:testCollisionWithVehicle(other) then
            return false, "The spawned vehicle overlaps another vehicle"
        end
    end
    return true
end

local function checkObjectCollisions(vehicle, footprint)
    if not vehicle.testCollisionWithObject or not Vector2 or not Vector2.new then return false, "World object collision verification unavailable" end
    local square = vehicle:getSquare()
    local cell = square.getCell and square:getCell() or vehicle:getCell()
    local minX, maxX, minY, maxY = footprintBounds(footprint)
    local out = Vector2.new()
    for tileX = minX, maxX do
        for tileY = minY, maxY do
            local tile = cell:getGridSquare(tileX, tileY, 0)
            local objects = tile and tile.getObjects and tile:getObjects()
            if objects then
                for index = 0, objects:size() - 1 do
                    if vehicle:testCollisionWithObject(objects:get(index), 0.3, out) then return false, "The spawned vehicle overlaps a world object" end
                end
            end
        end
    end
    return true
end

function Whips.rollback(vehicle)
    if vehicle and vehicle.removeFromWorld then vehicle:removeFromWorld() end
end

local function unlockDoors(vehicle)
    local parts = vehicle:getParts()
    for index = 0, parts:getPartCount() - 1 do
        local part = parts:getPartByIndex(index)
        local door = part:getDoor()
        if door then
            door:setLocked(false)
            vehicle:transmitPartDoor(part)
        end
    end
end

local function deliverReward(vehicle, pl)
    local key = vehicle:createVehicleKey()
    if not key then return false, "Unable to create the vehicle key" end
    local inv = pl:getInventory()
    if not inv or (inv.hasRoomFor and not inv:hasRoomFor(pl, key)) then
        return false, "The vehicle key does not fit in your inventory"
    end
    if not inv:AddItem(key) or not inv:contains(key) then
        if inv:contains(key) then inv:Remove(key) end
        return false, "Unable to deliver the vehicle key"
    end
    if key.SynchSpawn then key:SynchSpawn() end
    sendAddItemToContainer(inv, key)
    unlockDoors(vehicle)
    return true
end

function Whips.spawn(pl, whip, reward)
    local valid, err = Whips.validate(whip)
    if not valid then return nil, err end
    local script = getVehicleScript(whip.script)
    if not script then return nil, "Unknown vehicle script" end
    local stateValid, stateErr = validateScriptState(script, whip)
    if not stateValid then return nil, stateErr end
    if not pl or not pl.getSquare or not pl.getDirectionAngleRadians or not IsoDirections or not IsoDirections.fromAngle then
        return nil, "No valid spawn position is available"
    end
    local direction = IsoDirections.fromAngle(pl:getDirectionAngleRadians())
    local fits, fitErr = Whips.validatePlacement(pl, script, direction)
    if not fits then return nil, fitErr end
    local square = pl:getSquare()
    local footprint = Whips.makeFootprint(script, square:getX(), square:getY(), direction)
    local vehicle = addVehicleDebug(whip.script, direction, nil, square)
    if not vehicle then return nil, "Unable to create the vehicle" end
    if not Whips.isWorldVehicle(vehicle) then
        Whips.rollback(vehicle)
        return nil, "Native vehicle placement rejected the spawn"
    end
    local clear, collisionErr = checkVehicleCollisions(vehicle)
    if not clear then
        Whips.rollback(vehicle)
        return nil, collisionErr
    end
    clear, collisionErr = checkObjectCollisions(vehicle, footprint)
    if not clear then
        Whips.rollback(vehicle)
        return nil, collisionErr
    end
    if not whip.generic then
        local restored, restoreErr = Whips.restore(vehicle, whip)
        if not restored then
            Whips.rollback(vehicle)
            return nil, restoreErr
        end
    end
    if reward == true then
        local delivered, keyErr = deliverReward(vehicle, pl)
        if not delivered then
            Whips.rollback(vehicle)
            return nil, keyErr
        end
    end
    return vehicle
end

local function sendState(pl)
    sendServerCommand(pl, Whips.module, "state", { whips = Whips.copy(Whips.getList()), scripts = Whips.getVehicleScripts() })
end

function Whips.save(pl, args)
    if type(args.whip) ~= "table" then return false, "Invalid Whip" end
    local whip = Whips.copy(args.whip)
    local valid, err, normalized, display = Whips.validate(whip)
    if not valid then return false, err end
    local script = getVehicleScript(whip.script)
    if not script then return false, "Unknown vehicle script" end
    valid, err = validateScriptState(script, whip)
    if not valid then return false, err end
    local store = Whips.getStore()
    local existing = store.whips[normalized]
    if existing ~= nil and type(existing) ~= "table" then return false, "Stored Whip entry is malformed" end
    if existing and args.overwrite ~= true then return false, "A Whip with that name already exists" end
    whip.name = display
    if existing then
        whip.id = existing.id
        whip.createdBy = existing.createdBy
    else
        whip.id = store.nextId
        store.nextId = store.nextId + 1
        whip.createdBy = pl:getUsername()
    end
    whip.updatedAt = getTimestampMs()
    store.whips[normalized] = whip
    ModData.transmit(Whips.storeName)
    sendState(pl)
    return true, nil, whip
end

function Whips.rename(pl, args)
    local whip = Whips.findWhip(args.id)
    if not whip then return false, "Whip not found" end
    local normalized, display = Whips.normalizeName(args.name)
    if not normalized then return false, "Invalid Whip name" end
    local store = Whips.getStore()
    local existing = store.whips[normalized]
    if existing and existing ~= whip then return false, "A Whip with that name already exists" end
    for key in pairs(store.whips) do
        if store.whips[key] == whip then store.whips[key] = nil end
    end
    whip.name = display
    whip.updatedAt = getTimestampMs()
    store.whips[normalized] = whip
    ModData.transmit(Whips.storeName)
    sendState(pl)
    return true
end

function Whips.delete(pl, args)
    local whip = Whips.findWhip(args.id)
    if not whip then return false, "Whip not found" end
    local store = Whips.getStore()
    for key in pairs(store.whips) do
        if store.whips[key] == whip then store.whips[key] = nil end
    end
    ModData.transmit(Whips.storeName)
    sendState(pl)
    return true
end

local function getCommandVehicle(args)
    if type(args) ~= "table" then return nil end
    local vehicleId = args.vehicleId
    if type(vehicleId) ~= "number" or vehicleId < 0 or vehicleId % 1 ~= 0 then return nil end
    return getVehicleById and getVehicleById(vehicleId)
end

function Whips.captureSave(pl, args)
    local vehicle = getCommandVehicle(args)
    local captured = Whips.isWorldVehicle(vehicle) and Whips.capture(vehicle)
    if not captured then return false, "Vehicle is unavailable" end
    local whip = { name = args.name, script = captured.script, generic = false, state = captured.state }
    return Whips.save(pl, { whip = whip, overwrite = args.overwrite == true })
end

function Whips.onClientCommand(module, command, pl, args)
    if module ~= Whips.module or not pl then return end
    if not UnwrittenChroniclesRestore or not UnwrittenChroniclesRestore.isAdm or not UnwrittenChroniclesRestore.isAdm(pl) then return end
    args = type(args) == "table" and args or {}
    if command == "requestState" then
        sendState(pl)
    elseif command == "capture" then
        local vehicle = getCommandVehicle(args)
        local captured = Whips.isWorldVehicle(vehicle) and Whips.capture(vehicle)
        if captured then
            sendServerCommand(pl, Whips.module, "state", { capture = captured })
        end
        sendServerCommand(pl, Whips.module, "result", {
            action = command,
            ok = type(captured) == "table",
            error = captured and nil or "Vehicle is unavailable",
        })
    elseif command == "captureSave" then
        local ok, err = Whips.captureSave(pl, args)
        sendServerCommand(pl, Whips.module, "result", { action = command, ok = ok, error = err })
    elseif command == "spawn" then
        local whip = Whips.findWhip(args.id)
        local vehicle, spawnErr
        if whip then vehicle, spawnErr = Whips.spawn(pl, whip, false) end
        sendServerCommand(pl, Whips.module, "result", {
            action = command, ok = vehicle ~= nil, error = whip == nil and "Whip not found" or spawnErr,
            vehicleId = vehicle and vehicle:getId(),
        })
    elseif command == "save" then
        local ok, err = Whips.save(pl, args)
        sendServerCommand(pl, Whips.module, "result", { action = command, ok = ok, error = err })
    elseif command == "rename" then
        local ok, err = Whips.rename(pl, args)
        sendServerCommand(pl, Whips.module, "result", { action = command, ok = ok, error = err })
    elseif command == "delete" then
        local ok, err = Whips.delete(pl, args)
        sendServerCommand(pl, Whips.module, "result", { action = command, ok = ok, error = err })
    end
end
Events.OnClientCommand.Remove(Whips.onClientCommand)
Events.OnClientCommand.Add(Whips.onClientCommand)
