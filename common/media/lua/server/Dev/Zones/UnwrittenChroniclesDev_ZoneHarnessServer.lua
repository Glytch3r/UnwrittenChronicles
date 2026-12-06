if isClient and isClient() then return end

UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Zones = UnwrittenChroniclesDev.Zones or {}
UnwrittenChroniclesDev.Zones.Harness = UnwrittenChroniclesDev.Zones.Harness or {}


local MODULE = "PZZoneHarness"
local RESULT = "result"
local ADMIN_STATE = "adminState"
local zoneBackup = nil

function UnwrittenChroniclesDev.Zones.Harness.copyTable(value, seen)
    if type(value) ~= "table" then return value end
    seen = seen or {}
    if seen[value] then return seen[value] end
    local result = {}
    seen[value] = result
    for key, item in pairs(value) do result[UnwrittenChroniclesDev.Zones.Harness.copyTable(key, seen)] = UnwrittenChroniclesDev.Zones.Harness.copyTable(item, seen) end
    return result
end

function UnwrittenChroniclesDev.Zones.Harness.trim(value)
    return tostring(value or ""):match("^%s*(.-)%s*$")
end

function UnwrittenChroniclesDev.Zones.Harness.uniqueZoneId(engine, name)
    local base = string.lower(name):gsub("[^%w]+", "_"):gsub("^_+", ""):gsub("_+$", "")
    if base == "" then base = "zone" end
    local id, suffix = base, 2
    while UnwrittenChroniclesDev.Zones.Engine.zones[id] do
        id = base .. "_" .. tostring(suffix)
        suffix = suffix + 1
    end
    return id
end

function UnwrittenChroniclesDev.Zones.Harness.reply(pl, text)
    sendServerCommand(pl, MODULE, RESULT, { text = text })
end

function UnwrittenChroniclesDev.Zones.Harness.tagsFor(profile)
    if profile == "pve" then return { pve = true } end
    if profile == "range_staff" then return { range_staff = true } end
    if profile == "both" then return { pve = true, range_staff = true } end
    return {}
end

function UnwrittenChroniclesDev.Zones.Harness.parseTags(value)
    local tags = {}
    for tag in string.gmatch(tostring(value or ""), "[^,%s]+") do
        tags[tag] = true
    end
    return tags
end

function UnwrittenChroniclesDev.Zones.Harness.tagsText(tags)
    local values = {}
    for tag, enabled in pairs(tags or {}) do
        if enabled then values[#values + 1] = tag end
    end
    table.sort(values)
    return table.concat(values, ",")
end

function UnwrittenChroniclesDev.Zones.Harness.editorOptions(args)
    local zMode = args and args.zMode == "floor" and "floor" or "all"
    local zMin = tonumber(args and args.zMin) or 0
    local zMaxExclusive = tonumber(args and args.zMaxExclusive) or 1
    if zMode == "floor" and zMaxExclusive <= zMin then
        return nil, "Z maximum must be greater than Z minimum."
    end
    return {
        name = tostring(args and args.name or args and args.id or ""),
        priority = tonumber(args and args.priority) or 0,
        zMode = zMode,
        zMin = zMin,
        zMaxExclusive = zMaxExclusive,
        policy = {
            denyTags = UnwrittenChroniclesDev.Zones.Harness.parseTags(args and args.denyTags),
            requireAnyTags = UnwrittenChroniclesDev.Zones.Harness.parseTags(args and args.requireTags),
            adminBypass = not (args and args.adminBypass == false),
        },
    }
end

function UnwrittenChroniclesDev.Zones.Harness.validRegionArgs(args)
    local x1 = tonumber(args and args.x1)
    local y1 = tonumber(args and args.y1)
    local x2 = tonumber(args and args.x2)
    local y2 = tonumber(args and args.y2)
    if not x1 or not y1 or not x2 or not y2 then
        return nil, "Both segment corners are required."
    end
    x1, y1, x2, y2 = math.floor(x1), math.floor(y1), math.floor(x2), math.floor(y2)
    if x1 == x2 or y1 == y2 then return nil, "A segment must have width and height." end
    return { x1 = x1, y1 = y1, x2 = x2, y2 = y2 }
end

function UnwrittenChroniclesDev.Zones.Harness.createDemo(pl)
    local engine = UnwrittenChroniclesDev.Zones.Engine
    if not engine then return false, "Zone engine is not loaded" end
    UnwrittenChroniclesDev.Zones.Engine.clear()
    local x, y = math.floor(pl:getX()), math.floor(pl:getY())

    UnwrittenChroniclesDev.Zones.Engine.addRegion("kos_demo", x + 10, y - 5, x + 19, y + 4, {
        name = "KoS Demo", priority = 100,
        policy = { denyTags = {}, requireAnyTags = {} },
        features = { isKos = true },
    })

    UnwrittenChroniclesDev.Zones.Engine.addRegion("range_l_demo", x + 30, y - 10, x + 34, y + 10, {
        name = "Range L Demo", priority = 200,
        policy = { denyTags = {}, requireAnyTags = {} },
        features = { isHunt = true },
    })
    UnwrittenChroniclesDev.Zones.Engine.addRegion("range_l_demo", x + 34, y + 6, x + 49, y + 10, {})

    UnwrittenChroniclesDev.Zones.Engine.addRegion("blocked_demo", x + 15, y - 2, x + 22, y + 2, {
        name = "Blocked Priority Demo", priority = 300,
        policy = { denyTags = {}, requireAnyTags = {} },
        features = { isBlocked = true },
    })

    return true, "Demo zones created east of you: KoS(priority 100), Range L(priority 200), Blocked(priority 300)."
end

function UnwrittenChroniclesDev.Zones.Harness.adminState(engine, pl)
    local zones = {}
    for _, zone in pairs(UnwrittenChroniclesDev.Zones.Engine.zones) do
        local segments = {}
        for index, region in ipairs(zone.regions) do
            segments[#segments + 1] = {
                index = index,
                x1 = region.xMin, y1 = region.yMin,
                x2 = region.xMax - 1, y2 = region.yMax - 1,
            }
        end
        zones[#zones + 1] = {
            id = zone.id,
            name = zone.name,
            priority = zone.priority,
            zMode = zone.zMode,
            zMin = zone.zMin,
            zMaxExclusive = zone.zMaxExclusive,
            adminBypass = zone.policy.adminBypass ~= false,
            denyTags = UnwrittenChroniclesDev.Zones.Harness.tagsText(zone.policy.denyTags),
            requireTags = UnwrittenChroniclesDev.Zones.Harness.tagsText(zone.policy.requireAnyTags),
            features = UnwrittenChroniclesDev.Zones.Engine.copyFeatures(zone.features),
            eventEligibility = UnwrittenChroniclesSpecialEvents and UnwrittenChroniclesSpecialEvents.Zones
                and UnwrittenChroniclesSpecialEvents.Zones.editorEligibility(zone) or nil,
            segments = segments,
        }
    end
    table.sort(zones, function(a, b)
        local aName, bName = string.lower(a.name or a.id), string.lower(b.name or b.id)
        if aName ~= bName then return aName < bName end
        return a.id < b.id
    end)
    sendServerCommand(pl, MODULE, ADMIN_STATE, {
        zones = zones,
        vehicleMode = UnwrittenChroniclesDev.Zones.Engine.vehicleMode,
        borderWidth = UnwrittenChroniclesDev.Zones.Engine.BORDER_WIDTH,
    })
end

function UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, message)
    UnwrittenChroniclesDev.Zones.Engine.syncAllBoundaryStates()
    UnwrittenChroniclesDev.Zones.Harness.adminState(engine, pl)
    if message then UnwrittenChroniclesDev.Zones.Harness.reply(pl, message) end
end

function UnwrittenChroniclesDev.Zones.Harness.findOnlinePlayer(username, fallback)
    username = UnwrittenChroniclesDev.Zones.Harness.trim(username)
    if username == "" then return fallback end
    local players = getOnlinePlayers and getOnlinePlayers() or nil
    if not players then return nil end
    for index = 0, players:size() - 1 do
        local candidate = players:get(index)
        if string.lower(candidate:getUsername()) == string.lower(username) then return candidate end
    end
    return nil
end

function UnwrittenChroniclesDev.Zones.Harness.nearestFeatureZone(engine, target, feature)
    local winner, winnerRegion, winnerDistance
    for _, zone in pairs(UnwrittenChroniclesDev.Zones.Engine.zones) do
        if zone.features and zone.features[feature] then
            local region, distance = UnwrittenChroniclesDev.Zones.Engine.nearestRegion(zone, target:getX(), target:getY())
            if region and (not winner or distance < winnerDistance or
                (distance == winnerDistance and zone.id < winner.id)) then
                winner, winnerRegion, winnerDistance = zone, region, distance
            end
        end
    end
    return winner, winnerRegion
end

function UnwrittenChroniclesDev.Zones.Harness.moveTargetToRegion(engine, target, zone, region)
    local x, y = UnwrittenChroniclesDev.Zones.Engine.regionCenter(region)
    local z = zone.zMode == "floor" and zone.zMin or target:getZ()
    local vehicle = target:getVehicle()
    if vehicle and vehicle:getCharacter(0) == target then
        UnwrittenChroniclesDev.Zones.Engine.reboundVehicle(vehicle, vehicle:getX(), vehicle:getY(), x, y, target)
    elseif vehicle then
        UnwrittenChroniclesDev.Zones.Engine.forcePassengerOut(target, x, y, z)
    else
        UnwrittenChroniclesDev.Zones.Engine.teleportPlayer(target, x, y, z)
    end
end

function UnwrittenChroniclesDev.Zones.Harness.featureIsValid(engine, feature)
    for _, key in ipairs(UnwrittenChroniclesDev.Zones.Engine.FEATURE_KEYS) do
        if key == feature then return true end
    end
    return false
end
function UnwrittenChroniclesDev.Zones.Harness.onClientCommand(module, command, pl, args)
    if module ~= MODULE then return end
    if not pl or not UnwrittenChroniclesRestore.isAdm(pl) then
        if pl then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Admin access is required for zone-harness commands.") end
        return
    end

    local engine = UnwrittenChroniclesDev.Zones.Engine
    if not engine then
        UnwrittenChroniclesDev.Zones.Harness.reply(pl, "PZZoneEngine_Test is not loaded.")
        return
    end

    if command == "requestAdminState" then
        UnwrittenChroniclesDev.Zones.Engine.syncBoundaryState(pl)
        UnwrittenChroniclesDev.Zones.Harness.adminState(engine, pl)
    elseif command == "syncZones" then
        UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, "Zone state re-broadcast to all players.")
    elseif command == "demoHere" then
        local ok, message = UnwrittenChroniclesDev.Zones.Harness.createDemo(pl)
        if ok then UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, message) else UnwrittenChroniclesDev.Zones.Harness.reply(pl, message) end
    elseif command == "clear" then
        local ok, clearError = UnwrittenChroniclesDev.Zones.Engine.clear()
        if not ok then UnwrittenChroniclesDev.Zones.Harness.reply(pl, tostring(clearError)); return end
        UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, "All test zones and movement state cleared.")
    elseif command == "profile" then
        local target = args and args.username or pl:getUsername()
        local profile = args and args.profile or "none"
        UnwrittenChroniclesDev.Zones.Engine.setProfile(target, UnwrittenChroniclesDev.Zones.Harness.tagsFor(profile))
        UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, "Profile for " .. tostring(target) .. " set to " .. tostring(profile) .. ".")
    elseif command == "vehicleMode" then
        UnwrittenChroniclesDev.Zones.Engine.vehicleMode = "rebound"
        UnwrittenChroniclesDev.Zones.Engine.save()
        UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, "Vehicle mode: " .. UnwrittenChroniclesDev.Zones.Engine.vehicleMode)
    elseif command == "testFeature" then
        local feature = tostring(args and args.feature or "")
        if not UnwrittenChroniclesDev.Zones.Harness.featureIsValid(engine, feature) then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Select a valid zone feature.") return end
        local target = UnwrittenChroniclesDev.Zones.Harness.findOnlinePlayer(args and args.username, pl)
        if not target then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Target player is not online.") return end
        local zone, region = UnwrittenChroniclesDev.Zones.Harness.nearestFeatureZone(engine, target, feature)
        if not zone then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "No zone currently has " .. feature .. " enabled.") return end
        UnwrittenChroniclesDev.Zones.Harness.moveTargetToRegion(engine, target, zone, region)
        UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Moved " .. target:getUsername() .. " to nearest " .. feature .. " zone: " .. zone.name .. ".")
    elseif command == "probeFeature" then
        local target = UnwrittenChroniclesDev.Zones.Harness.findOnlinePlayer(args and args.username, pl)
        if not target then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Target player is not online.") return end
        local vehicle = target:getVehicle()
        local x, y = target:getX(), target:getY()
        if vehicle then x, y = vehicle:getX(), vehicle:getY() end
        local zone = UnwrittenChroniclesDev.Zones.Engine.getAuthority(x, y, target:getZ(), vehicle and 2.0 or 0)
        if not zone then UnwrittenChroniclesDev.Zones.Harness.reply(pl, target:getUsername() .. " is not in a zone.") return end
        local flags = {}
        for _, key in ipairs(UnwrittenChroniclesDev.Zones.Engine.FEATURE_KEYS) do
            if zone.features and zone.features[key] then flags[#flags + 1] = key end
        end
        UnwrittenChroniclesDev.Zones.Harness.reply(pl, target:getUsername() .. " authority: " .. zone.name .. " [" .. table.concat(flags, ", ") .. "]")
    elseif command == "cagePlayer" then
        local target = UnwrittenChroniclesDev.Zones.Harness.findOnlinePlayer(args and args.username, pl)
        if not target then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Target player is not online.") return end
        local zone = UnwrittenChroniclesDev.Zones.Harness.nearestFeatureZone(engine, target, "isCage")
        if not zone then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "No Cage zone exists.") return end
        if not UnwrittenChroniclesDev.Cage or not UnwrittenChroniclesDev.Cage.set then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Cage service is unavailable.") return end
        local ok, cageError = UnwrittenChroniclesDev.Cage.set(target, true, zone)
        if not ok then UnwrittenChroniclesDev.Zones.Harness.reply(pl, tostring(cageError)) return end
        UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Caged " .. target:getUsername() .. " in nearest Cage zone: " .. zone.name .. ".")
    elseif command == "uncagePlayer" then
        local target = UnwrittenChroniclesDev.Zones.Harness.findOnlinePlayer(args and args.username, pl)
        if not target then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Target player is not online.") return end
        if not UnwrittenChroniclesDev.Cage or not UnwrittenChroniclesDev.Cage.set then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Cage service is unavailable.") return end
        if UnwrittenChroniclesDev.Cage.set(target, false) then
            UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Released " .. target:getUsername() .. " from Cage assignment.")
        else
            UnwrittenChroniclesDev.Zones.Harness.reply(pl, target:getUsername() .. " is not caged.")
        end
    elseif command == "quickCreateZone" then
        local name = UnwrittenChroniclesDev.Zones.Harness.trim(args and args.name)
        if name == "" then name = "New Zone" end
        local px, py = math.floor(pl:getX()), math.floor(pl:getY())
        local region, regionError = UnwrittenChroniclesDev.Zones.Harness.validRegionArgs({
            x1 = tonumber(args and args.x1) or px - 5,
            y1 = tonumber(args and args.y1) or py - 5,
            x2 = tonumber(args and args.x2) or px + 5,
            y2 = tonumber(args and args.y2) or py + 5,
        })
        if not region then UnwrittenChroniclesDev.Zones.Harness.reply(pl, regionError) return end
        local id = UnwrittenChroniclesDev.Zones.Harness.uniqueZoneId(engine, name)
        local zone, addError = UnwrittenChroniclesDev.Zones.Engine.addRegion(id, region.x1, region.y1, region.x2, region.y2, {
            name = name,
            priority = 0,
            zMode = "all",
            policy = { denyTags = {}, requireAnyTags = {}, adminBypass = true },
            features = {},
        })
        if not zone then UnwrittenChroniclesDev.Zones.Harness.reply(pl, tostring(addError)) return end
        UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, "Created zone " .. name .. ". Select it and click feature icons.")
    elseif command == "toggleFeature" then
        local id = tostring(args and args.id or "")
        local key = tostring(args and args.feature or "")
        local enabled = args and args.enabled == true
        local ok, featureError = UnwrittenChroniclesDev.Zones.Engine.setZoneFeature(id, key, enabled)
        if not ok then UnwrittenChroniclesDev.Zones.Harness.reply(pl, tostring(featureError)) return end
        UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, tostring(UnwrittenChroniclesDev.Zones.Engine.zones[id].name) .. ": " .. key .. "=" .. tostring(enabled))
    elseif command == "setPrimaryPoint" then
        local id = tostring(args and args.id or "")
        local zone = UnwrittenChroniclesDev.Zones.Engine.zones[id]
        local region = zone and zone.regions[1] or nil
        if not region then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "The selected zone has no primary segment.") return end
        local x1, y1 = region.xMin, region.yMin
        local x2, y2 = region.xMax - 1, region.yMax - 1
        local px, py = math.floor(pl:getX()), math.floor(pl:getY())
        if args and args.corner == 1 then x1, y1 = px, py else x2, y2 = px, py end
        local ok, pointError = UnwrittenChroniclesDev.Zones.Engine.updateRegion(id, 1, x1, y1, x2, y2)
        if not ok then UnwrittenChroniclesDev.Zones.Harness.reply(pl, tostring(pointError)) return end
        UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, "Updated primary point " .. tostring(args and args.corner or 2) .. " for " .. zone.name .. ".")
    elseif command == "teleportToZone" then
        local id = tostring(args and args.id or "")
        local zone = UnwrittenChroniclesDev.Zones.Engine.zones[id]
        local region = zone and zone.regions[1] or nil
        if not region then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "The selected zone has no primary segment.") return end
        local x = math.floor((region.xMin + region.xMax - 1) / 2)
        local y = math.floor((region.yMin + region.yMax - 1) / 2)
        local z = zone.zMode == "floor" and zone.zMin or pl:getZ()
        local vehicle = pl:getVehicle()
        if vehicle and vehicle:getCharacter(0) == pl then
            UnwrittenChroniclesDev.Zones.Engine.reboundVehicle(vehicle, vehicle:getX(), vehicle:getY(), x, y, pl)
        elseif vehicle then
            UnwrittenChroniclesDev.Zones.Engine.forcePassengerOut(pl, x, y, z)
        else
            UnwrittenChroniclesDev.Zones.Engine.teleportPlayer(pl, x, y, z)
        end
        UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Teleported to " .. zone.name .. ".")
    elseif command == "backupZones" then
        zoneBackup = UnwrittenChroniclesDev.Zones.Harness.copyTable(UnwrittenChroniclesDev.Zones.Engine.zones)
        UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Zone backup captured in server memory.")
    elseif command == "restoreZones" then
        if not zoneBackup then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "No in-memory zone backup exists yet.") return end
        local events=UnwrittenChroniclesSpecialEvents and UnwrittenChroniclesSpecialEvents.Zones
        if events and events.isActive and events.isActive() then
            UnwrittenChroniclesDev.Zones.Harness.reply(pl,"Special event geometry and features are locked during an active event")
            return
        end
        local proposed=UnwrittenChroniclesDev.Zones.Harness.copyTable(zoneBackup)
        local valid,restoreError=UnwrittenChroniclesDev.Zones.Engine.validateZoneProposal(proposed)
        if not valid then UnwrittenChroniclesDev.Zones.Harness.reply(pl,tostring(restoreError)); return end
        UnwrittenChroniclesDev.Zones.Engine.zones = proposed
        UnwrittenChroniclesDev.Zones.Engine.lastValid = {}
        UnwrittenChroniclesDev.Zones.Engine.cageAssignments = {}
        UnwrittenChroniclesDev.Zones.Engine.rebuildIndex()
        UnwrittenChroniclesDev.Zones.Engine.save()
        UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, "Restored the in-memory zone backup.")
    elseif command == "createZone" then
        local id = tostring(args and args.id or "")
        if id == "" then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Zone ID is required.") return end
        if UnwrittenChroniclesDev.Zones.Engine.zones[id] then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Zone ID already exists: " .. id) return end
        local region, regionError = UnwrittenChroniclesDev.Zones.Harness.validRegionArgs(args)
        if not region then UnwrittenChroniclesDev.Zones.Harness.reply(pl, regionError) return end
        local options, optionError = UnwrittenChroniclesDev.Zones.Harness.editorOptions(args)
        if not options then UnwrittenChroniclesDev.Zones.Harness.reply(pl, optionError) return end
        local zone, addError = UnwrittenChroniclesDev.Zones.Engine.addRegion(id, region.x1, region.y1, region.x2, region.y2, options)
        if not zone then UnwrittenChroniclesDev.Zones.Harness.reply(pl, tostring(addError)) return end
        UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, "Created zone " .. id .. ".")
    elseif command == "updateZone" then
        local id = tostring(args and args.id or "")
        local options, optionError = UnwrittenChroniclesDev.Zones.Harness.editorOptions(args)
        if not options then UnwrittenChroniclesDev.Zones.Harness.reply(pl, optionError) return end
        local ok, updateError = UnwrittenChroniclesDev.Zones.Engine.updateZone(id, options)
        if not ok then UnwrittenChroniclesDev.Zones.Harness.reply(pl, tostring(updateError)) return end
        UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, "Updated zone " .. id .. ".")
    elseif command == "addSegment" then
        local id = tostring(args and args.id or "")
        if not UnwrittenChroniclesDev.Zones.Engine.zones[id] then UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Select an existing zone first.") return end
        local region, regionError = UnwrittenChroniclesDev.Zones.Harness.validRegionArgs(args)
        if not region then UnwrittenChroniclesDev.Zones.Harness.reply(pl, regionError) return end
        local zone, addError = UnwrittenChroniclesDev.Zones.Engine.addRegion(id, region.x1, region.y1, region.x2, region.y2, {})
        if not zone then UnwrittenChroniclesDev.Zones.Harness.reply(pl, tostring(addError)) return end
        UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, "Added a segment to " .. id .. ".")
    elseif command == "updateSegment" then
        local id = tostring(args and args.id or "")
        local region, regionError = UnwrittenChroniclesDev.Zones.Harness.validRegionArgs(args)
        if not region then UnwrittenChroniclesDev.Zones.Harness.reply(pl, regionError) return end
        local ok, updateError = UnwrittenChroniclesDev.Zones.Engine.updateRegion(id, args and args.regionIndex,
            region.x1, region.y1, region.x2, region.y2)
        if not ok then UnwrittenChroniclesDev.Zones.Harness.reply(pl, tostring(updateError)) return end
        UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, "Updated the selected segment in " .. id .. ".")
    elseif command == "removeSegment" then
        local id = tostring(args and args.id or "")
        local ok, removeError = UnwrittenChroniclesDev.Zones.Engine.removeRegion(id, args and args.regionIndex)
        if not ok then UnwrittenChroniclesDev.Zones.Harness.reply(pl, tostring(removeError)) return end
        UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, "Removed the selected segment from " .. id .. ".")
    elseif command == "deleteZone" then
        local id = tostring(args and args.id or "")
        local ok, removeError = UnwrittenChroniclesDev.Zones.Engine.removeZone(id)
        if not ok then UnwrittenChroniclesDev.Zones.Harness.reply(pl, tostring(removeError)) return end
        UnwrittenChroniclesDev.Zones.Harness.publish(engine, pl, "Deleted zone " .. id .. ".")
    elseif command == "status" then
        local count = 0
        for _ in pairs(UnwrittenChroniclesDev.Zones.Engine.zones) do count = count + 1 end
        UnwrittenChroniclesDev.Zones.Harness.reply(pl, "Zones=" .. count .. " vehicleMode=" .. UnwrittenChroniclesDev.Zones.Engine.vehicleMode .. " events=" .. #UnwrittenChroniclesDev.Zones.Engine.eventLog)
    end
end

Events.OnClientCommand.Remove(UnwrittenChroniclesDev.Zones.Harness.onClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesDev.Zones.Harness.onClientCommand)
