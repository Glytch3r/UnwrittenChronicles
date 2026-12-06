if isClient and isClient() then return end
require "UnwrittenChroniclesSpecialEvents"
UnwrittenChroniclesSpecialEvents = UnwrittenChroniclesSpecialEvents or {}
UnwrittenChroniclesSpecialEvents.Zones = UnwrittenChroniclesSpecialEvents.Zones or {}
local C = UnwrittenChroniclesSpecialEvents
local Z = UnwrittenChroniclesSpecialEvents.Zones

function Z.engine()
    return UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Engine or nil
end

local function collectionOrLive(zones)
    if zones ~= nil then return zones end
    local e = Z.engine()
    return e and e.zones or {}
end

local function finite(value)
    return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function validRegion(region)
    return type(region) == "table" and finite(region.xMin) and finite(region.yMin)
        and finite(region.xMax) and finite(region.yMax)
        and region.xMin < region.xMax and region.yMin < region.yMax
end

local function validHeight(zone)
    if zone.zMode == "all" then return true end
    return zone.zMode == "floor" and finite(zone.zMin) and finite(zone.zMaxExclusive)
        and zone.zMin < zone.zMaxExclusive
end

local function containsHeight(special, rally)
    if special.zMode == "all" then return validHeight(rally) end
    return validHeight(special) and rally.zMode == "floor" and validHeight(rally)
        and special.zMin <= rally.zMin and rally.zMaxExclusive <= special.zMaxExclusive
end

local function coversRegion(special, region)
    if not validRegion(region) then return false end
    local boundaries = { region.xMin, region.xMax }
    for _, segment in ipairs(special.regions or {}) do
        if validRegion(segment) then
            if segment.xMin > region.xMin and segment.xMin < region.xMax then
                boundaries[#boundaries + 1] = segment.xMin
            end
            if segment.xMax > region.xMin and segment.xMax < region.xMax then
                boundaries[#boundaries + 1] = segment.xMax
            end
        end
    end
    table.sort(boundaries)
    for index = 1, #boundaries - 1 do
        local left, right = boundaries[index], boundaries[index + 1]
        if right > left then
            local x = (left + right) / 2
            local intervals = {}
            for _, segment in ipairs(special.regions or {}) do
                if validRegion(segment) and segment.xMin <= x and x < segment.xMax then
                    local yMin = math.max(region.yMin, segment.yMin)
                    local yMax = math.min(region.yMax, segment.yMax)
                    if yMax > yMin then intervals[#intervals + 1] = { yMin, yMax } end
                end
            end
            table.sort(intervals, function(a, b)
                if a[1] ~= b[1] then return a[1] < b[1] end
                return a[2] < b[2]
            end)
            local cursor = region.yMin
            for _, interval in ipairs(intervals) do
                if interval[1] > cursor then return false end
                if interval[2] > cursor then cursor = interval[2] end
                if cursor >= region.yMax then break end
            end
            if cursor < region.yMax then return false end
        end
    end
    return true
end

local function zoneContained(zone, special)
    if not zone or not special or not containsHeight(special, zone) then return false end
    if #(zone.regions or {}) == 0 then return false end
    for _, region in ipairs(zone.regions or {}) do
        if not coversRegion(special, region) then return false end
    end
    return true
end

local function trimmedName(zone)
    return tostring(zone and zone.name or ""):match("^%s*(.-)%s*$")
end

function Z.specialZone(zones)
    local found
    for _, zone in pairs(collectionOrLive(zones)) do
        if zone.features and zone.features.isSpecial == true then
            if found then return nil end
            found = zone
        end
    end
    return found
end

function Z.rallyZones(zones)
    local list = {}
    for _, zone in pairs(collectionOrLive(zones)) do
        if zone.features and zone.features.isRally == true then list[#list + 1] = zone end
    end
    table.sort(list, function(a, b)
        local aName, bName = string.lower(trimmedName(a)), string.lower(trimmedName(b))
        if aName ~= bName then return aName < bName end
        return tostring(a.id) < tostring(b.id)
    end)
    return list
end

function Z.geometryError(zones)
    local collection = collectionOrLive(zones)
    if type(collection) ~= "table" then return "Zone engine is not ready" end
    local specials, rallies = {}, {}
    for _, zone in pairs(collection) do
        if zone.features and zone.features.isSpecial == true then specials[#specials + 1] = zone end
        if zone.features and zone.features.isRally == true then rallies[#rallies + 1] = zone end
    end
    if #specials > 1 then return "Only one Special zone is allowed" end
    if #specials == 0 then
        if #rallies > 0 then return "Rally zones require a Special zone" end
        return nil
    end
    local special = specials[1]
    if not validHeight(special) then return "Special zone has an invalid Z range" end
    local seen = {}
    for _, rally in ipairs(rallies) do
        local name = string.lower(trimmedName(rally))
        if name == "" then return "Rally zones require a nonblank unique name" end
        if seen[name] then return "Rally zone names must be unique" end
        seen[name] = true
        if #(rally.regions or {}) == 0 then return "Rally zones require at least one segment" end
        if not containsHeight(special, rally) then return "Rally Z range must fit inside the Special zone" end
        for _, region in ipairs(rally.regions or {}) do
            if not coversRegion(special, region) then
                return "Rally zones must be fully inside the Special zone"
            end
        end
    end
    return nil
end

function Z.validateProposal(zones)
    local reason = Z.geometryError(zones)
    return reason == nil, reason
end

function Z.validateGeometry(zones)
    local reason = Z.geometryError(zones)
    if reason then return false, reason end
    return Z.specialZone(zones) ~= nil and #Z.rallyZones(zones) > 0
end

function Z.validRally(id)
    if not Z.validateGeometry() then return false end
    if id == "random" then return true end
    for _, rally in ipairs(Z.rallyZones()) do
        if rally.id == id then return true end
    end
    return false
end

function Z.rallyPoint(id)
    if not Z.validRally(id) then return nil end
    local e = Z.engine()
    if not e or not e.regionCenter then return nil end
    local rallies = Z.rallyZones()
    local zone
    if id == "random" then
        zone = rallies[math.random(1, #rallies)]
    else
        for _, rally in ipairs(rallies) do
            if rally.id == id then zone = rally; break end
        end
    end
    if not zone or #(zone.regions or {}) == 0 then return nil end
    local region = zone.regions[math.random(1, #zone.regions)]
    local x, y = e.regionCenter(region)
    local z = 0
    if zone.zMode == "floor" then
        z = zone.zMin
    else
        local special = Z.specialZone()
        if special and special.zMode == "floor" then z = special.zMin end
    end
    return { x = x, y = y, z = z, zoneId = zone.id }
end

local function pointOnSpecialHeight(special, z)
    if special.zMode == "all" then return true end
    return special.zMode == "floor" and finite(special.zMin) and finite(special.zMaxExclusive)
        and z >= special.zMin and z < special.zMaxExclusive
end

function Z.pointInsideSpecial(point)
    if type(point) ~= "table" or not finite(point.x) or not finite(point.y) or not finite(point.z) then return false end
    if point.z ~= math.floor(point.z) or point.z < -32 or point.z >= 32 then return false end
    local special = Z.specialZone()
    if not special or not pointOnSpecialHeight(special, point.z) then return false end
    for _, region in ipairs(special.regions or {}) do
        if validRegion(region) and point.x >= region.xMin and point.x < region.xMax
            and point.y >= region.yMin and point.y < region.yMax then return true end
    end
    return false
end

function Z.areaInsideSpecial(area)
    if type(area) ~= "table" then return false end
    local x1, x2 = tonumber(area.x1), tonumber(area.x2)
    local y1, y2 = tonumber(area.y1), tonumber(area.y2)
    local z1, z2 = tonumber(area.z1), tonumber(area.z2)
    if not x1 or not x2 or not y1 or not y2 or not z1 or not z2 then return false end
    if x1 == x2 or y1 == y2 or z1 ~= math.floor(z1) or z2 ~= math.floor(z2) then return false end
    local special = Z.specialZone()
    if not special then return false end
    local lowZ, highZ = math.min(z1, z2), math.max(z1, z2)
    if lowZ < -32 or highZ >= 32 or not pointOnSpecialHeight(special, lowZ)
        or not pointOnSpecialHeight(special, highZ) then return false end
    if special.zMode == "floor" and (special.zMin > lowZ or highZ + 1 > special.zMaxExclusive) then return false end
    return coversRegion(special, {
        xMin = math.min(x1, x2), yMin = math.min(y1, y2),
        xMax = math.max(x1, x2), yMax = math.max(y1, y2),
    })
end

local function validObjectiveItems(items)
    for _, entry in pairs(items or {}) do
        if type(entry) ~= "table" or type(entry.data) ~= "table" then return false end
        local fullType = tostring(entry.data.fullType or "")
        local qty = tonumber(entry.qty)
        if not fullType:match("^[%a_][%w_]*%.[%a_][%w_]*$") or not qty
            or qty ~= math.floor(qty) or qty < 1 or qty > 10000 then return false end
    end
    return true
end

function Z.validateObjectives(state, requireReady)
    if not state or not state.config or not state.objectives or Z.validateGeometry() ~= true then return false end
    local mode, obj = state.config.mode, state.objectives
    if mode == C.MODES.KING_OF_THE_HILL then
        if obj.hillArea == nil then return requireReady ~= true end
        return Z.areaInsideSpecial(obj.hillArea)
    elseif mode == C.MODES.REACH_DESTINATION then
        for _, point in ipairs(obj.checkpoints or {}) do
            if not Z.pointInsideSpecial(point) then return false end
        end
        return requireReady ~= true or #(obj.checkpoints or {}) >= 2
    elseif mode == C.MODES.CAPTURE_THE_FLAG then
        if obj.teamOneRally ~= "random" and not Z.validRally(obj.teamOneRally) then return false end
        if obj.teamTwoRally ~= "random" and not Z.validRally(obj.teamTwoRally) then return false end
        if requireReady ~= true then return true end
        return obj.teamOneRally ~= "random" and obj.teamTwoRally ~= "random"
            and obj.teamOneRally ~= obj.teamTwoRally
            and Z.validRally(obj.teamOneRally) and Z.validRally(obj.teamTwoRally)
    elseif mode == C.MODES.MANHUNT or mode == C.MODES.PROTECT_VIP then
        local vipSlot = tonumber(obj.vipSlot) or 0
        if vipSlot ~= math.floor(vipSlot) or vipSlot < 0 or vipSlot > #(state.slots or {}) then return false end
        if mode == C.MODES.PROTECT_VIP and obj.extractionRally ~= "random"
            and not Z.validRally(obj.extractionRally) then return false end
        if requireReady ~= true then return true end
        if vipSlot < 1 or vipSlot > #(state.slots or {}) then return false end
        return mode ~= C.MODES.PROTECT_VIP or (obj.extractionRally ~= "random" and Z.validRally(obj.extractionRally))
    elseif mode == C.MODES.EXTRACTION then
        if obj.extractionRally ~= "random" and not Z.validRally(obj.extractionRally) then return false end
        return not requireReady or (obj.extractionRally ~= "random" and Z.validRally(obj.extractionRally))
    elseif mode == C.MODES.ITEM_RETRIEVAL or mode == C.MODES.ITEM_COLLECTION then
        if not validObjectiveItems(obj.objectiveItems) then return false end
        return not requireReady or #(obj.objectiveItems or {}) > 0
    end
    return true
end

Z.TRANSFER_TIMEOUT = 30
Z.RETURN_TIMEOUT = 35
Z.transfers = Z.transfers or {}
Z.returns = Z.returns or {}

local function eventState()
    local server = C.Server
    if not server or not server.getStore then return nil end
    local store = server.getStore()
    return store and store.state or nil
end

local function onlinePlayer(key)
    local online = getOnlinePlayers()
    for index = 0, online:size() - 1 do
        local pl = online:get(index)
        if C.identityKey(pl) == key then return pl end
    end
    return nil
end

local function countEntries(tab)
    local count = 0
    for _ in pairs(tab or {}) do count = count + 1 end
    return count
end

local function transferPending(pl, transfer)
    local tp = UnwrittenChroniclesDev and UnwrittenChroniclesDev.TP
    local pending = tp and tp.pendingTeleports and tp.pendingTeleports[pl]
    if not pending then return false end
    local current = pending.current
    local queued = pending.next
    return (current and current.onArrive == transfer.onArrive) or (queued and queued.onArrive == transfer.onArrive) or false
end

function Z.participant(pl)
    local state = eventState()
    local key = C.identityKey(pl)
    local entry = state and key and state.participants and state.participants[key]
    return entry and entry.returned ~= true and entry or nil
end

function Z.admission(pl)
    local state = eventState()
    local key = C.identityKey(pl)
    local transfer = key and Z.transfers[key]
    if not state or not transfer or transfer.eventId ~= state.eventId then return nil end
    local late = state.phase == C.PHASES.LAUNCH and transfer.late == true
    if state.phase ~= C.PHASES.LOBBY and not late then return nil end
    if (tonumber(C.now()) or 0) - transfer.at > Z.TRANSFER_TIMEOUT then
        if transferPending(pl, transfer) then return transfer end
        Z.transfers[key] = nil
        return nil
    end
    return transfer
end

function Z.returning(pl)
    local state = eventState()
    local key = C.identityKey(pl)
    local transfer = key and Z.returns[key]
    if not state or not transfer or transfer.eventId ~= state.eventId then return nil end
    if state.phase ~= C.PHASES.END and transfer.early ~= true then return nil end
    if transfer.native ~= true and (tonumber(C.now()) or 0) - transfer.at > Z.RETURN_TIMEOUT then
        if transferPending(pl, transfer) then return transfer end
        Z.returns[key] = nil
        return nil
    end
    return transfer
end

function Z.isActive()
    local state = eventState()
    return state ~= nil and state.phase ~= C.PHASES.SETUP
end

function Z.adminBypass(pl, special)
    local e = Z.engine()
    return pl ~= nil and UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) == true
        and e and e.adminBypassEnabled and e.adminBypassEnabled() == true
        and special and special.policy and special.policy.adminBypass ~= false or false
end

function Z.canEnter(pl)
    if not pl then return false end
    local special = Z.specialZone()
    if Z.adminBypass(pl, special) then return true end
    if Z.admission(pl) or Z.returning(pl) then return true end
    local state = eventState()
    local entry = Z.participant(pl)
    return state ~= nil and (state.phase == C.PHASES.LOBBY or state.phase == C.PHASES.LAUNCH)
        and entry ~= nil and entry.alive == true and entry.eliminated ~= true
end

function Z.requiredZoneId(pl)
    local state = eventState()
    if not state then return nil end
    local transfer = Z.admission(pl)
    if transfer then return transfer.rallyId end
    if Z.returning(pl) then return nil end
    local entry = Z.participant(pl)
    if not entry then return nil end
    if state.phase == C.PHASES.LOBBY then return entry.rallyId end
    if state.phase == C.PHASES.LAUNCH then
        local special = Z.specialZone()
        return special and special.id or nil
    end
    if state.phase == C.PHASES.END then return entry.rallyId end
    return nil
end

function Z.deniedReason(pl, zone, position, context)
    local e = Z.engine()
    local special = Z.specialZone()
    if not e or not special or not pl then return nil end
    local bypass = context and context.admin == true and context.adminBypass == true
        and special.policy and special.policy.adminBypass ~= false
    if bypass or (not context and Z.adminBypass(pl, special)) then return nil end
    local p = position
    if type(p) ~= "table" then
        p = { x = pl:getX(), y = pl:getY(), z = pl:getZ() }
    end
    if not finite(p.x) or not finite(p.y) or not finite(p.z) then return nil end
    local inside = e.zoneContains(special, p.x, p.y, p.z, 0)
    local state = eventState()
    local phase = state and state.phase or C.PHASES.SETUP
    if context and context.eventReturnAllowed == true and context.eventParticipant
        and context.eventParticipant.key == C.identityKey(pl) then
        if context.eventReturnOutsideOnly == true and inside then
            return "Controlled returns must leave the Special event zone"
        end
        return nil
    end
    local transfer = Z.admission(pl)
    if transfer then
        local rally = transfer.rallyId and e.zones[transfer.rallyId] or nil
        if not rally or not rally.features or rally.features.isRally ~= true
            or not e.zoneContains(rally, p.x, p.y, p.z, 0) then
            return "Event registrants must remain in their assigned rally zone"
        end
        return nil
    end
    if Z.returning(pl) then
        if context and context.eventReturnOutside == true and inside then
            return "Controlled returns must leave the Special event zone"
        end
        return nil
    end
    local entry = Z.participant(pl)
    if phase == C.PHASES.END and entry then
        local rally = entry.rallyId and e.zones[entry.rallyId] or nil
        if not rally or not rally.features or rally.features.isRally ~= true
            or not e.zoneContains(rally, p.x, p.y, p.z, 0) then
            return "Event participants must wait for a controlled return"
        end
        return nil
    end
    if not entry then
        if inside then return "Special event zone is restricted" end
        return nil
    end
    if phase == C.PHASES.LOBBY then
        local rally = entry.rallyId and e.zones[entry.rallyId] or nil
        if not rally or not rally.features or rally.features.isRally ~= true
            or not e.zoneContains(rally, p.x, p.y, p.z, 0) then
            return "Lobby participants must remain in their assigned rally zone"
        end
        return nil
    end
    if phase == C.PHASES.LAUNCH then
        if not inside then return "Launched participants must remain in the Special zone" end
        return nil
    end
    if inside then return "Special event zone is restricted" end
    return nil
end

function Z.refreshBoundary()
    local e = Z.engine()
    if not e then return false end
    e.zoneRevision = (e.zoneRevision or 0) + 1
    if e.syncAllBoundaryStates then e.syncAllBoundaryStates() end
    return true
end

local function copyPoint(point)
    if not finite(point and point.x) or not finite(point and point.y) or not finite(point and point.z) then return nil end
    return { x = point.x, y = point.y, z = point.z }
end

function Z.dropInventory(pl, departureSquare)
    if not pl or not departureSquare or not departureSquare.AddWorldInventoryItem then return false end
    local inv = pl.getInventory and pl:getInventory()
    local items = inv and inv.getItems and inv:getItems()
    if items and items.size and items.get then
        for index = items:size() - 1, 0, -1 do
            local item = items:get(index)
            if item and inv.Remove then
                inv:Remove(item)
                departureSquare:AddWorldInventoryItem(item)
            end
        end
    end
    local worn = pl.getWornItems and pl:getWornItems()
    if worn and worn.size and worn.get then
        for index = worn:size() - 1, 0, -1 do
            local wrapper = worn:get(index)
            local item = wrapper and wrapper.getItem and wrapper:getItem() or nil
            if item and pl.removeWornItem then
                pl:removeWornItem(item)
                departureSquare:AddWorldInventoryItem(item)
            end
        end
    end
    return true
end

local function store() return C.Server and C.Server.getStore and C.Server.getStore() or nil end

local function syncParticipant(eventId, key)
    local s = store()
    if not s or not s.state or s.state.eventId ~= eventId or not key then return nil end
    local server = C.Server
    if server and server.save then server.save() end
    if server and server.broadcast then server.broadcast() end
    Z.refreshBoundary()
    return s.state
end

local function exitVehicle(pl)
    local vehicle = pl.getVehicle and pl:getVehicle() or nil
    if not vehicle then return end
    local seat = vehicle.getSeat and vehicle:getSeat(pl) or -1
    if seat >= 0 and vehicle.exit then vehicle:exit(pl) end
    if seat == 0 and vehicle.shutOff then vehicle:shutOff() end
    if seat >= 0 and vehicle.setCharacterPosition then vehicle:setCharacterPosition(pl, seat, "outside") end
end

local function finishParticipant(eventId, transfer)
    local state = eventState()
    if not transfer or not state or state.eventId ~= eventId then return end
    local key, pl = transfer.key, transfer.pl
    if Z.transfers[key] ~= transfer then return end
    local lobby = state.lobby and state.lobby[key]
    local slot = lobby and lobby.slotId and state.slots[lobby.slotId]
    local expectedPhase = transfer.late and C.PHASES.LAUNCH or C.PHASES.LOBBY
    local occupant = C.Server and C.Server.slotOccupant and C.Server.slotOccupant(slot and slot.id)
    if state.phase ~= expectedPhase or not slot or slot.rallyId ~= transfer.slotRallyId
        or occupant ~= key or not Z.validRally(transfer.rallyId) then
        Z.transfers[key] = nil
        if C.Server and C.Server.reply then C.Server.reply(pl, false, C.MESSAGES.SLOT_UNAVAILABLE) end
        return
    end
    Z.transfers[key] = nil
    state.participants = state.participants or {}
    state.participants[key] = {
        key = key,
        username = lobby.username,
        slotId = lobby.slotId,
        rallyId = transfer.rallyId,
        returnPoint = transfer.returnPoint,
        joinedAt = tonumber(C.now()) or 0,
        survivalSeconds = 0,
        health = 100,
        maxHealth = 100,
        alive = true,
        eliminated = false,
        kills = 0,
        pvpKills = 0,
        zombieKills = 0,
        deaths = 0,
        flags = 0,
        score = 0,
        collected = 0,
    }
    state.lobby[key] = nil
    if UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.Immortality then
        UnwrittenChroniclesRestore.Immortality.set(pl, not transfer.late)
    end
    if C.Damage and C.Damage.captureBaseline then C.Damage.captureBaseline(pl) end
    syncParticipant(eventId, key)
    if transfer.late and C.Server and C.Server.reply then C.Server.reply(pl, true, C.MESSAGES.JOINED_EVENT) end
end

function Z.acceptLobby(pl)
    local state = eventState()
    local key = C.identityKey(pl)
    local lobby = state and state.lobby and state.lobby[key]
    local late = state and state.phase == C.PHASES.LAUNCH and lobby and lobby.late == true
    if not state or not key or not lobby or (state.phase ~= C.PHASES.LOBBY and not late) then
        if C.Server and C.Server.reply then C.Server.reply(pl, false, C.MESSAGES.NO_REGISTRATION) end
        return false
    end
    if Z.transfers[key] and Z.transfers[key].eventId == state.eventId then
        if transferPending(pl, Z.transfers[key]) then
            if C.Server and C.Server.reply then C.Server.reply(pl, false, C.MESSAGES.TRANSFER_PENDING) end
            return false
        end
        Z.transfers[key] = nil
        Z.refreshBoundary()
    end
    if late and state.config and state.config.allowLateJoin == false then
        if C.Server and C.Server.reply then C.Server.reply(pl, false, C.MESSAGES.LATE_JOIN_DISABLED) end
        return false
    end
    local slot = lobby.slotId and state.slots[lobby.slotId] or nil
    local point = slot and slot.rallyId and Z.rallyPoint(slot.rallyId) or nil
    local occupant = slot and C.Server and C.Server.slotOccupant and C.Server.slotOccupant(slot.id)
    if not slot or not point or occupant ~= key or Z.participant(pl) then
        if C.Server and C.Server.reply then C.Server.reply(pl, false, C.MESSAGES.SLOT_UNAVAILABLE) end
        return false
    end
    local tp = UnwrittenChroniclesDev and UnwrittenChroniclesDev.TP
    local safe = UnwrittenChroniclesDev and UnwrittenChroniclesDev.SafePlacement
    if not tp or not tp.teleportPlayer or not safe or not safe.fromPlayer or not safe.evaluate then
        if C.Server and C.Server.reply then C.Server.reply(pl, false, C.MESSAGES.TELEPORT_NOT_READY) end
        return false
    end
    local departureSquare = pl.getSquare and pl:getSquare() or nil
    if not departureSquare or not departureSquare.AddWorldInventoryItem then
        if C.Server and C.Server.reply then C.Server.reply(pl, false, C.MESSAGES.DEPARTURE_NOT_READY) end
        return false
    end
    local returnPoint
    if tp.getReboundXYZ then
        local x, y, z = tp.getReboundXYZ(pl)
        returnPoint = copyPoint({ x = x, y = y, z = z })
    end
    local transfer
    transfer = {
        eventId = state.eventId,
        key = key,
        pl = pl,
        rallyId = point.zoneId,
        slotRallyId = slot.rallyId,
        point = point,
        returnPoint = returnPoint,
        late = late,
        at = tonumber(C.now()) or 0,
    }
    transfer.onArrive = function() finishParticipant(state.eventId, transfer) end
    Z.transfers[key] = transfer
    local context = safe.fromPlayer(pl)
    if not context or context.ready ~= true or type(context.contextId) ~= "string" or context.contextId == "" then
        Z.transfers[key] = nil
        if C.Server and C.Server.reply then C.Server.reply(pl, false, context and context.reason or C.MESSAGES.PERMISSIONS_NOT_READY) end
        return false
    end
    local result = safe.evaluate(point, context)
    if result.status == "denied" then
        local e = Z.engine()
        local rally = e and e.zones[transfer.rallyId]
        result = safe.findRally and safe.findRally(pl, rally, point) or result
        if result.status == "denied" then
            Z.transfers[key] = nil
            if C.Server and C.Server.reply then C.Server.reply(pl, false, result.reason or C.MESSAGES.NO_RALLY_DESTINATION) end
            return false
        end
    end
    if result.location then
        local verified = copyPoint(result.location)
        if verified then transfer.point = verified; point = verified end
    end
    local current = eventState()
    local currentLobby = current and current.eventId == state.eventId and current.lobby and current.lobby[key]
    local currentSlot = currentLobby and currentLobby.slotId and current.slots[currentLobby.slotId]
    local currentOccupant = currentSlot and C.Server and C.Server.slotOccupant and C.Server.slotOccupant(currentSlot.id)
    if current ~= state or currentLobby ~= lobby or not currentSlot or currentSlot.rallyId ~= transfer.slotRallyId
        or currentOccupant ~= key or current.phase ~= (late and C.PHASES.LAUNCH or C.PHASES.LOBBY) then
        Z.transfers[key] = nil
        if C.Server and C.Server.reply then C.Server.reply(pl, false, C.MESSAGES.SLOT_UNAVAILABLE) end
        return false
    end
    exitVehicle(pl)
    Z.dropInventory(pl, departureSquare)
    local accepted = tp.teleportPlayer(pl, point.x, point.y, point.z, transfer.onArrive,
        { recovery = true, eventRequiredZoneId = transfer.rallyId })
    if not accepted then
        if Z.transfers[key] == transfer then Z.transfers[key] = nil end
        if C.Server and C.Server.reply then C.Server.reply(pl, false, C.MESSAGES.RALLY_TRANSFER_REJECTED) end
        return false
    end
    return true
end

function Z.launch()
    local state = eventState()
    if not state or state.phase ~= C.PHASES.LAUNCH then return false end
    local e = Z.engine()
    local special = Z.specialZone()
    if not e or not special then return false end
    Z.transfers = {}
    local online = getOnlinePlayers()
    for index = 0, online:size() - 1 do
        local pl = online:get(index)
        local entry = Z.participant(pl)
        if entry and UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.Immortality then
            UnwrittenChroniclesRestore.Immortality.set(pl, false)
        end
    end
    Z.refreshBoundary()
    return true
end

local function countActive(state)
    local count = 0
    for _, entry in pairs(state and state.participants or {}) do
        if entry.returned ~= true then count = count + 1 end
    end
    return count
end

local function returnDestination(pl, entry, safe, outsideOnly)
    local context = safe.fromPlayer(pl)
    if not context or context.ready ~= true then return nil end
    context.eventRequiredZoneId = nil
    context.eventReturnAllowed = true
    context.eventReturnOutside = true
    context.eventReturnOutsideOnly = outsideOnly == true
    local stored = copyPoint(entry and entry.returnPoint)
    if stored then
        local result = safe.evaluate(stored, context)
        if result.status == "safe" then return copyPoint(result.location) end
        if result.status == "pending" then safe.prepare(result); return nil end
    end
    if not outsideOnly then
        local rallyPoint = Z.rallyPoint(entry and entry.rallyId)
        if rallyPoint then
            local result = safe.evaluate(rallyPoint, context)
            if result.status == "safe" then return copyPoint(result.location) end
            if result.status == "denied" and safe.findRally then
                local e = Z.engine()
                local rally = e and e.zones[entry.rallyId]
                result = safe.findRally(pl, rally, rallyPoint)
                if result.status == "safe" then return copyPoint(result.location) end
                if result.status == "pending" then safe.prepare(result); return nil end
            elseif result.status == "pending" then
                safe.prepare(result)
                return nil
            end
        end
    end
    local origin = { x = pl:getX(), y = pl:getY(), z = pl:getZ() }
    local result = safe.find(origin, context)
    if result.status == "safe" then return copyPoint(result.location) end
    if result.status == "pending" then safe.prepare(result) end
    return nil
end

local function clearReturnWork(entry)
    entry.returnRequested = nil
    entry.returnForced = nil
    entry.returnOutsideOnly = nil
    entry.respawnAt = nil
    entry.respawnToken = nil
    entry.respawnPoint = nil
    entry.returnToken = nil
end

local function completeReturn(state, key, entry, pl, early)
    if UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.Immortality then UnwrittenChroniclesRestore.Immortality.set(pl, false) end
    if C.Damage and C.Damage.restore then C.Damage.restore(pl) end
    clearReturnWork(entry)
    local slot = entry.slotId and state.slots[entry.slotId]
    if slot and slot.occupant == key then slot.occupant = nil end
    if early then
        entry.returned = true
        entry.returnedAt = tonumber(C.now()) or 0
        entry.alive = false
        entry.eliminated = true
        entry.health = 0
    else
        state.participants[key] = nil
    end
    state.returnPending = countActive(state)
end

local function finishReturn(eventId, key, transfer)
    local state = eventState()
    if not transfer or not state or state.eventId ~= eventId or Z.returns[key] ~= transfer then return end
    Z.returns[key] = nil
    local entry = state.participants and state.participants[key]
    if entry then completeReturn(state, key, entry, transfer.pl, transfer.early == true) end
    syncParticipant(eventId, key)
end

function Z.returnReady(pl, args)
    local state = eventState()
    local key = C.identityKey(pl)
    local transfer = key and Z.returns[key]
    local entry = state and key and state.participants and state.participants[key]
    if not state or not transfer or transfer.eventId ~= state.eventId or transfer.native ~= true
        or not entry or entry.returned == true or type(args) ~= "table" then return false end
    if tostring(args.eventId or "") ~= tostring(state.eventId) or args.token ~= transfer.token then return false end
    if not pl:isAlive() or not transfer.point or math.abs(pl:getX() - transfer.point.x) > 1.5
        or math.abs(pl:getY() - transfer.point.y) > 1.5 or math.abs(pl:getZ() - transfer.point.z) > 0.1 then return false end
    Z.returns[key] = nil
    completeReturn(state, key, entry, pl, transfer.early == true)
    syncParticipant(state.eventId, key)
    return true
end

function Z.returnParticipant(key, force)
    local state = eventState()
    local early = force == true and state and state.phase == C.PHASES.LAUNCH
    if not state or (state.phase ~= C.PHASES.END and not early) then return false end
    local entry = state.participants and state.participants[key]
    if not entry or entry.returned == true then return false end
    if Z.returns[key] then
        if Z.returns[key].eventId ~= state.eventId then Z.returns[key] = nil else return false end
    end
    entry.returnRequested = true
    entry.returnForced = early
    entry.returnOutsideOnly = early
    entry.respawnAt = nil
    entry.respawnToken = nil
    entry.respawnPoint = nil
    state.returnPending = countActive(state)
    local pl = onlinePlayer(key)
    if not pl then
        syncParticipant(state.eventId, key)
        return false
    end
    local safe = UnwrittenChroniclesDev and UnwrittenChroniclesDev.SafePlacement
    local tp = UnwrittenChroniclesDev and UnwrittenChroniclesDev.TP
    if not safe or not safe.fromPlayer or not safe.evaluate or not safe.find then return false end
    local transfer = {
        eventId = state.eventId,
        key = key,
        pl = pl,
        early = early,
        outsideOnly = early,
        at = tonumber(C.now()) or 0,
        token = tostring(state.eventId) .. ":" .. tostring(key) .. ":return:" .. tostring(math.random(100000, 999999)),
    }
    Z.returns[key] = transfer
    local point = returnDestination(pl, entry, safe, early)
    if not point then
        if Z.returns[key] == transfer then Z.returns[key] = nil end
        syncParticipant(state.eventId, key)
        return false
    end
    transfer.point = point
    entry.returnToken = transfer.token
    if not pl:isAlive() then
        transfer.native = true
        transfer.sentAt = tonumber(C.now()) or 0
        syncParticipant(state.eventId, key)
        sendServerCommand(pl, C.MODULE, "return", {
            eventId = state.eventId,
            token = transfer.token,
            point = copyPoint(point),
        })
        return true
    end
    if not tp or not tp.teleportPlayer then
        Z.returns[key] = nil
        return false
    end
    transfer.onArrive = function() finishReturn(state.eventId, key, transfer) end
    local accepted = tp.teleportPlayer(pl, point.x, point.y, point.z, transfer.onArrive,
        { recovery = true, eventReturnOutside = true })
    if not accepted then
        if Z.returns[key] == transfer then Z.returns[key] = nil end
        return false
    end
    syncParticipant(state.eventId, key)
    return true
end

function Z.returnAll()
    local state = eventState()
    if not state or state.phase ~= C.PHASES.END then return false end
    state.returnPending = countActive(state)
    local keys = {}
    for key, entry in pairs(state.participants or {}) do
        if entry.returned ~= true then keys[#keys + 1] = key end
    end
    for _, key in ipairs(keys) do Z.returnParticipant(key) end
    return true
end

function Z.retryReturns()
    local state = eventState()
    if not state or (state.phase ~= C.PHASES.END and state.phase ~= C.PHASES.LAUNCH) then return false end
    local now = tonumber(C.now()) or 0
    state.returnPending = countActive(state)
    local keys = {}
    for key, entry in pairs(state.participants or {}) do
        if entry.returned ~= true then keys[#keys + 1] = key end
    end
    for _, key in ipairs(keys) do
        local entry = state.participants[key]
        local transfer = Z.returns[key]
        if transfer and transfer.eventId ~= state.eventId then
            Z.returns[key] = nil
            transfer = nil
        end
        if transfer and transfer.native == true then
            if now - (tonumber(transfer.sentAt) or 0) >= 5 then
                transfer.sentAt = now
                local pl = onlinePlayer(key)
                if pl then
                    sendServerCommand(pl, C.MODULE, "return", {
                        eventId = state.eventId,
                        token = transfer.token,
                        point = copyPoint(transfer.point),
                    })
                end
            end
        elseif transfer and now - transfer.at > Z.RETURN_TIMEOUT and not transferPending(transfer.pl, transfer) then
            Z.returns[key] = nil
            Z.returnParticipant(key, transfer.early == true)
        elseif not transfer and (state.finished or entry.returnRequested == true) then
            Z.returnParticipant(key, entry.returnForced == true)
        end
    end
    return true
end

function Z.editorEligibility(zone, zones)
    local result = { canSpecial = false, canRally = false, locked = false, featuresLocked = false, reason = "" }
    if not zone then result.reason = "Select a zone"; return result end
    local features = zone.features or {}
    if Z.isActive() and (features.isSpecial == true or features.isRally == true) then
        result.locked = true
        result.featuresLocked = true
        result.reason = "Special event geometry and features are locked during an active event"
        return result
    end
    if Z.isActive() then
        result.reason = "Special event features are locked during an active event"
        return result
    end
    local collection = collectionOrLive(zones)
    local specials = 0
    for _, candidate in pairs(collection) do
        if candidate.features and candidate.features.isSpecial == true then specials = specials + 1 end
    end
    if features.isSpecial == true or specials == 0 then
        result.canSpecial = true
    else
        result.reason = "Another Special zone already exists"
    end
    if features.isRally == true then
        result.canRally = true
    else
        local special = Z.specialZone(collection)
        local name = string.lower(trimmedName(zone))
        local unique = name ~= ""
        if unique then
            for _, rally in ipairs(Z.rallyZones(collection)) do
                if rally ~= zone and string.lower(trimmedName(rally)) == name then unique = false; break end
            end
        end
        if special and unique and zoneContained(zone, special) then
            result.canRally = true
        elseif result.reason == "" then
            result.reason = "Rally zones need a unique name and must fit inside the Special zone"
        end
    end
    return result
end
