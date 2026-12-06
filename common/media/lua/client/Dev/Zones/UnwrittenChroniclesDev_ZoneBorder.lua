require "Dev/UnwrittenChroniclesDev_PvEPolicy"
UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Zones = UnwrittenChroniclesDev.Zones or {}
UnwrittenChroniclesDev.Zones.Border = UnwrittenChroniclesDev.Zones.Border or {}
UnwrittenChroniclesDev.Zones.Border.CELL_SIZE = 100
UnwrittenChroniclesDev.Zones.Border.zones = UnwrittenChroniclesDev.Zones.Border.zones or {}
UnwrittenChroniclesDev.Zones.Border.cellIndex = UnwrittenChroniclesDev.Zones.Border.cellIndex or {}
UnwrittenChroniclesDev.Zones.Border.borderWidth = UnwrittenChroniclesDev.Zones.Border.borderWidth or 2
UnwrittenChroniclesDev.Zones.Border.vehicleMode = UnwrittenChroniclesDev.Zones.Border.vehicleMode or "observe"
UnwrittenChroniclesDev.Zones.Border.cagedZoneId = UnwrittenChroniclesDev.Zones.Border.cagedZoneId or nil
UnwrittenChroniclesDev.Zones.Border.noticeZoneId = UnwrittenChroniclesDev.Zones.Border.noticeZoneId or nil
UnwrittenChroniclesDev.Zones.Border.noticeAt = UnwrittenChroniclesDev.Zones.Border.noticeAt or 0
UnwrittenChroniclesDev.Zones.Border.vehicleReboundAt = UnwrittenChroniclesDev.Zones.Border.vehicleReboundAt or 0
UnwrittenChroniclesDev.Zones.Border.stateReceivedAt = nil
UnwrittenChroniclesDev.Zones.Border.CACHE_TTL_MS = 3000

function UnwrittenChroniclesDev.Zones.Border.isFresh(revision)
    local border = UnwrittenChroniclesDev.Zones.Border
    local now = getTimestampMs()
    return border.stateReceivedAt ~= nil and now >= border.stateReceivedAt
        and now - border.stateReceivedAt <= border.CACHE_TTL_MS
        and (revision == nil or revision == border.stateRevision)
end

function UnwrittenChroniclesDev.Zones.Border.requestFreshState(pl)
    local border = UnwrittenChroniclesDev.Zones.Border
    local now = getTimestampMs()
    if border.stateRequestedAt and now >= border.stateRequestedAt and now - border.stateRequestedAt < 1000 then return end
    if pl and sendClientCommand then
        sendClientCommand(pl, "PZZoneEngine", "requestBoundaryState", {})
        border.stateRequestedAt = now
    end
end

function UnwrittenChroniclesDev.Zones.Border.cellCoord(value)
    return math.floor(value / UnwrittenChroniclesDev.Zones.Border.CELL_SIZE)
end

function UnwrittenChroniclesDev.Zones.Border.cellKey(cx, cy)
    return tostring(cx) .. ":" .. tostring(cy)
end

function UnwrittenChroniclesDev.Zones.Border.area(region)
    return (region.xMax - region.xMin) * (region.yMax - region.yMin)
end

function UnwrittenChroniclesDev.Zones.Border.onLevel(zone, z)
    return UnwrittenChroniclesDev.PvEPolicy.onLevel(zone,z)
end

function UnwrittenChroniclesDev.Zones.Border.contains(region, x, y, padding)
    return UnwrittenChroniclesDev.PvEPolicy.contains(region,x,y,padding)
end

function UnwrittenChroniclesDev.Zones.Border.rebuildIndex()
    UnwrittenChroniclesDev.Zones.Border.cellIndex = {}
    for _, zone in ipairs(UnwrittenChroniclesDev.Zones.Border.zones) do
        for _, region in ipairs(zone.regions) do
            local minCX = UnwrittenChroniclesDev.Zones.Border.cellCoord(region.xMin - UnwrittenChroniclesDev.Zones.Border.borderWidth)
            local maxCX = UnwrittenChroniclesDev.Zones.Border.cellCoord(region.xMax + UnwrittenChroniclesDev.Zones.Border.borderWidth - 0.001)
            local minCY = UnwrittenChroniclesDev.Zones.Border.cellCoord(region.yMin - UnwrittenChroniclesDev.Zones.Border.borderWidth)
            local maxCY = UnwrittenChroniclesDev.Zones.Border.cellCoord(region.yMax + UnwrittenChroniclesDev.Zones.Border.borderWidth - 0.001)
            for cx = minCX, maxCX do
                for cy = minCY, maxCY do
                    local key = UnwrittenChroniclesDev.Zones.Border.cellKey(cx, cy)
                    local bucket = UnwrittenChroniclesDev.Zones.Border.cellIndex[key]
                    if not bucket then
                        bucket = {}
                        UnwrittenChroniclesDev.Zones.Border.cellIndex[key] = bucket
                    end
                    bucket[#bucket + 1] = { zone = zone, region = region }
                end
            end
        end
    end
end

function UnwrittenChroniclesDev.Zones.Border.authorityAt(x, y, z, padding)
    local bucket = UnwrittenChroniclesDev.Zones.Border.cellIndex[UnwrittenChroniclesDev.Zones.Border.cellKey(UnwrittenChroniclesDev.Zones.Border.cellCoord(x), UnwrittenChroniclesDev.Zones.Border.cellCoord(y))]
    if not bucket then return nil, nil end
    local winner, winnerRegion
    for _, candidate in ipairs(bucket) do
        local zone, region = candidate.zone, candidate.region
        if UnwrittenChroniclesDev.Zones.Border.onLevel(zone, z) and UnwrittenChroniclesDev.Zones.Border.contains(region, x, y, padding) and
            UnwrittenChroniclesDev.PvEPolicy.better(zone,region,winner,winnerRegion) then
            winner, winnerRegion = zone, region
        end
    end
    return winner, winnerRegion
end

function UnwrittenChroniclesDev.Zones.Border.zoneById(id)
    if not id then return nil end
    for _, zone in ipairs(UnwrittenChroniclesDev.Zones.Border.zones) do
        if zone.id == id then return zone end
    end
    return nil
end

function UnwrittenChroniclesDev.Zones.Border.zoneContains(zone, x, y, z)
    if not zone or not UnwrittenChroniclesDev.Zones.Border.onLevel(zone, z) then return false end
    for _, region in ipairs(zone.regions or {}) do
        if UnwrittenChroniclesDev.Zones.Border.contains(region, x, y, 0) then return true end
    end
    return false
end

function UnwrittenChroniclesDev.Zones.Border.nearestRegionCenter(zone, x, y)
    local winner, winnerDistance
    for _, region in ipairs(zone and zone.regions or {}) do
        local closestX = math.max(region.xMin, math.min(x, region.xMax - 0.001))
        local closestY = math.max(region.yMin, math.min(y, region.yMax - 0.001))
        local dx, dy = x - closestX, y - closestY
        local distance = dx * dx + dy * dy
        if not winner or distance < winnerDistance then
            winner, winnerDistance = region, distance
        end
    end
    if not winner then return nil, nil end
    return (winner.xMin + winner.xMax - 1) / 2, (winner.yMin + winner.yMax - 1) / 2
end

function UnwrittenChroniclesDev.Zones.Border.inBoundaryBand(region, x, y, width)
    if not region or not UnwrittenChroniclesDev.Zones.Border.contains(region, x, y, width) then return false end
    if not UnwrittenChroniclesDev.Zones.Border.contains(region, x, y, 0) then return true end
    local edgeDistance = math.min(x - region.xMin, region.xMax - x, y - region.yMin, region.yMax - y)
    return edgeDistance <= width
end

function UnwrittenChroniclesDev.Zones.Border.getAuthorityAt(x, y, z, padding)
    return UnwrittenChroniclesDev.Zones.Border.authorityAt(x, y, z, padding or 0)
end

function UnwrittenChroniclesDev.Zones.Border.getZoneFor(pl)
    pl = pl or getPlayer()
    if not pl then return nil, nil end
    local vehicle = pl:getVehicle()
    local x, y = pl:getX(), pl:getY()
    if vehicle then x, y = vehicle:getX(), vehicle:getY() end
    return UnwrittenChroniclesDev.Zones.Border.authorityAt(x, y, pl:getZ(), vehicle and 2.0 or 0)
end

function UnwrittenChroniclesDev.Zones.Border.hasFeatureAt(x, y, z, feature)
    local zone = UnwrittenChroniclesDev.Zones.Border.authorityAt(x, y, z, 0)
    return zone ~= nil and zone.features ~= nil and zone.features[feature] == true
end

function UnwrittenChroniclesDev.Zones.Border.localPlayerHasFeature(feature)
    local zone = UnwrittenChroniclesDev.Zones.Border.getZoneFor(getPlayer())
    return zone ~= nil and zone.features ~= nil and zone.features[feature] == true
end

function UnwrittenChroniclesDev.Zones.Border.nearestOutside(region, x, y, padding)
    local left, right = region.xMin - padding, region.xMax + padding
    local top, bottom = region.yMin - padding, region.yMax + padding
    local west, east = x - left, right - x
    local north, south = y - top, bottom - y
    if west <= east and west <= north and west <= south then return left - 0.05, y end
    if east <= north and east <= south then return right + 0.05, y end
    if north <= south then return x, top - 0.05 end
    return x, bottom + 0.05
end

-- Do not predict a correction from one denied rectangle into another denied authority.
function UnwrittenChroniclesDev.Zones.Border.safeOutside(x, y, z, padding)
    local firstZone, region = UnwrittenChroniclesDev.Zones.Border.authorityAt(x,y,z,padding)
    if not firstZone or firstZone.allowed then return x,y end
    if padding~=0 or not UnwrittenChroniclesDev.Zones.Border.inBoundaryBand(region,x,y,2) then return nil,nil end
    local queue, seen = {region}, {[region]=true}
    local cursor, queries = 1,0
    local bestX,bestY,bestDistance
    while queue[cursor] and queries < 32 do
        local current = queue[cursor]
        cursor = cursor+1
        local left,right = current.xMin-padding,current.xMax+padding
        local top,bottom = current.yMin-padding,current.yMax+padding
        local cx,cy = math.max(left,math.min(x,right)),math.max(top,math.min(y,bottom))
        local points = {{left-0.05,cy},{right+0.05,cy},{cx,top-0.05},{cx,bottom+0.05}}
        for _,point in ipairs(points) do
            if queries >= 32 then break end
            queries = queries+1
            local nextZone,nextRegion = UnwrittenChroniclesDev.Zones.Border.authorityAt(point[1],point[2],z,padding)
            if not nextZone or nextZone.allowed then
                local px,py=math.floor(point[1])+0.5,math.floor(point[2])+0.5
                local distance = (px-x)^2+(py-y)^2
                local client=UnwrittenChroniclesDev.Zones.ReboundClient
                local safe=distance<=16 and client and client.safeFootLocation(getPlayer(),px,py,z)
                if safe and (not bestDistance or distance < bestDistance) then
                    bestX,bestY,bestDistance = px,py,distance
                end
            elseif nextRegion and not seen[nextRegion] then
                seen[nextRegion]=true
                queue[#queue+1]=nextRegion
            end
        end
    end
    return bestX,bestY
end

function UnwrittenChroniclesDev.Zones.Border.onPlayerUpdate(pl)
    if not pl or pl ~= getPlayer() or not pl:isAlive() then return end
    local client = UnwrittenChroniclesDev.Zones.ReboundClient
    if client and client.observeActor then client.observeActor(pl) end
    if not UnwrittenChroniclesDev.Zones.Border.isFresh() then
        UnwrittenChroniclesDev.Zones.Border.requestFreshState(pl)
        return
    end
    local vehicle = pl:getVehicle()
    local x, y = pl:getX(), pl:getY()
    if vehicle then x,y = UnwrittenChroniclesDev.Zones.ReboundClient.vehiclePosition(vehicle) end

    local cageZone = UnwrittenChroniclesDev.Zones.Border.zoneById(UnwrittenChroniclesDev.Zones.Border.cagedZoneId)
    if cageZone and (not cageZone.features or not cageZone.features.isCage) then cageZone = nil end
    if cageZone and not UnwrittenChroniclesDev.Zones.Border.zoneContains(cageZone, x, y, pl:getZ()) then

        return
    end

    local padding = vehicle and 2.0 or 0
    local zone, region = UnwrittenChroniclesDev.Zones.Border.authorityAt(x, y, pl:getZ(), padding)
    local noticeZone, noticeRegion = UnwrittenChroniclesDev.Zones.Border.authorityAt(x, y, pl:getZ(), padding + UnwrittenChroniclesDev.Zones.Border.borderWidth)
    if noticeZone and not noticeZone.allowed and UnwrittenChroniclesDev.Zones.Border.inBoundaryBand(noticeRegion, x, y, padding + UnwrittenChroniclesDev.Zones.Border.borderWidth) then
        local now = getTimestampMs()
        if UnwrittenChroniclesDev.Zones.Border.noticeZoneId ~= noticeZone.id or now - UnwrittenChroniclesDev.Zones.Border.noticeAt >= 1800 then
            pl:setHaloNote("You cannot enter this zone", 255, 90, 60, 160.0)
            UnwrittenChroniclesDev.Zones.Border.noticeZoneId = noticeZone.id
            UnwrittenChroniclesDev.Zones.Border.noticeAt = now
        end
    elseif UnwrittenChroniclesDev.Zones.Border.noticeZoneId then
        UnwrittenChroniclesDev.Zones.Border.noticeZoneId = nil
    end
    if not zone or zone.allowed then return end
    -- A fresh server snapshot already decided both occupants' permissions for
    -- this exact ride. Exit locally on contact; normal VehicleExit synchronizes
    -- everyone. Missing/stale ride authority leaves the server fallback in charge.
    if vehicle and vehicle:getCharacter(0) ~= pl then
        if client and client.predictPassengerExit then client.predictPassengerExit(pl,zone) end
        return
    end
    if vehicle then vehicle:setForceBrake(); return end

    -- Repeated updates on the same unsafe tile need not repeat the bounded
    -- geometry/ground search each render frame. A new policy revision or tile
    -- bypasses the short delay; every actual move still rechecks its endpoint.
    local now=getTimestampMs()
    local previous=UnwrittenChroniclesDev.Zones.Border.predictionCheck
    local tileX,tileY=math.floor(x),math.floor(y)
    if previous and previous.player==pl and previous.x==tileX and previous.y==tileY
        and previous.z==pl:getZ() and previous.revision==UnwrittenChroniclesDev.Zones.Border.stateRevision
        and now>=previous.at and now-previous.at<150 then return end
    UnwrittenChroniclesDev.Zones.Border.predictionCheck={player=pl,x=tileX,y=tileY,z=pl:getZ(),
        revision=UnwrittenChroniclesDev.Zones.Border.stateRevision,at=now}
    local outX, outY = UnwrittenChroniclesDev.Zones.Border.safeOutside(x, y, pl:getZ(), padding)
    if not outX then return end
    if not vehicle then
        local client = UnwrittenChroniclesDev.Zones.ReboundClient
        if client and client.applyFoot then client.applyFoot(pl, outX, outY, pl:getZ()) end
    elseif vehicle:getCharacter(0) == pl then
        local client = UnwrittenChroniclesDev.Zones.ReboundClient
        if client and client.moveVehicle then client.moveVehicle(vehicle, outX, outY) end
    end
end
function UnwrittenChroniclesDev.Zones.Border.onServerCommand(module, command, args)
    if module ~= "PZZoneEngine" or command ~= "boundaryState" or not args then return end
    local client = UnwrittenChroniclesDev.Zones.ReboundClient
    if not client or not client.acceptState or not client.acceptState(args) then return end
    UnwrittenChroniclesDev.Zones.Border.zones = args.zones or {}
    UnwrittenChroniclesDev.Zones.Border.borderWidth = tonumber(args.borderWidth) or 2
    UnwrittenChroniclesDev.Zones.Border.vehicleMode = args.vehicleMode or "observe"
    UnwrittenChroniclesDev.Zones.Border.cagedZoneId = args.cagedZoneId
    UnwrittenChroniclesDev.Zones.Border.passengerRide = args.passengerRide
    UnwrittenChroniclesDev.Zones.Border.stateRevision = args.stateRevision
    UnwrittenChroniclesDev.Zones.Border.stateReceivedAt = getTimestampMs()
    UnwrittenChroniclesDev.Zones.Border.rebuildIndex()
end

Events.OnServerCommand.Remove(UnwrittenChroniclesDev.Zones.Border.onServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesDev.Zones.Border.onServerCommand)
Events.OnPlayerUpdate.Remove(UnwrittenChroniclesDev.Zones.Border.onPlayerUpdate)
Events.OnPlayerUpdate.Add(UnwrittenChroniclesDev.Zones.Border.onPlayerUpdate)
