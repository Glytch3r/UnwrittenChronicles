UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Zones = UnwrittenChroniclesDev.Zones or {}
UnwrittenChroniclesDev.Zones.Visualization = UnwrittenChroniclesDev.Zones.Visualization or {}

UnwrittenChroniclesDev.Zones.Visualization.enabled = UnwrittenChroniclesDev.Zones.Visualization.enabled ~= false
UnwrittenChroniclesDev.Zones.Visualization.zones = UnwrittenChroniclesDev.Zones.Visualization.zones or {}
UnwrittenChroniclesDev.Zones.Visualization.boundaryStateReceived = UnwrittenChroniclesDev.Zones.Visualization.boundaryStateReceived or false
UnwrittenChroniclesDev.Zones.Visualization.boundaryStateRequestTick = 0
UnwrittenChroniclesDev.Zones.Visualization.VISIBLE_RADIUS = 80
UnwrittenChroniclesDev.Zones.Visualization.cagedZoneId = UnwrittenChroniclesDev.Zones.Visualization.cagedZoneId or nil

UnwrittenChroniclesDev.Zones.Visualization.MODDATA_KEY = "UnwrittenChroniclesZShowWorldZoneVisuals"
UnwrittenChroniclesDev.Zones.Visualization.STANDING_ALPHA = 0.05
UnwrittenChroniclesDev.Zones.Visualization.BORDER_ALPHA = 0.95

function UnwrittenChroniclesDev.Zones.Visualization.isEnabledForPlayer(pl)
    if not pl or not pl.getModData then return false end
    local value = pl:getModData()[UnwrittenChroniclesDev.Zones.Visualization.MODDATA_KEY]
    if value == nil then return true end
    return value == true
end

function UnwrittenChroniclesDev.Zones.Visualization.canRenderWorld(pl)
    if not UnwrittenChroniclesDev.Zones.Visualization.isEnabledForPlayer(pl) then return false end
    return UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) or false
end

function UnwrittenChroniclesDev.Zones.Visualization.canRenderMap(pl)
    -- Map zone overlays are available to every player. Personal map preferences
    -- control drawing; world highlights and zone access rules stay separate.
    return pl ~= nil
end

function UnwrittenChroniclesDev.Zones.Visualization.zoneOnLevel(zone, z)
    return zone.zMode == "all" or (z >= zone.zMin and z < zone.zMaxExclusive)
end

function UnwrittenChroniclesDev.Zones.Visualization.regionNearPlayer(region, pl, radius)
    local x, y = pl:getX(), pl:getY()
    return x >= region.xMin - radius and x <= region.xMax + radius and
        y >= region.yMin - radius and y <= region.yMax + radius
end

function UnwrittenChroniclesDev.Zones.Visualization.regionContains(region, x, y)
    return x >= region.xMin and x < region.xMax and y >= region.yMin and y < region.yMax
end

function UnwrittenChroniclesDev.Zones.Visualization.getRegionColors(zone, region, pl)
    local mapText = UnwrittenChroniclesDev.Zones.MapText
    local base = mapText and mapText.getZoneColor and mapText.getZoneColor(zone) or { r = 1.0, g = 0.9, b = 0.10 }
    local border = { r = base.r, g = base.g, b = base.b, a = UnwrittenChroniclesDev.Zones.Visualization.BORDER_ALPHA }
    if not UnwrittenChroniclesDev.Zones.Visualization.regionContains(region, pl:getX(), pl:getY()) then
        return nil, border
    end
    return { r = base.r, g = base.g, b = base.b, a = UnwrittenChroniclesDev.Zones.Visualization.STANDING_ALPHA }, border
end

function UnwrittenChroniclesDev.Zones.Visualization.drawThinLine(x1, y1, x2, y2, color)
    local dx, dy = x2 - x1, y2 - y1
    local length = math.sqrt(dx * dx + dy * dy)
    if length <= 0 then return end
    local half = 0.75
    local nx, ny = -dy / length * half, dx / length * half
    getRenderer():renderPoly(
        x1 + nx, y1 + ny, x2 + nx, y2 + ny,
        x2 - nx, y2 - ny, x1 - nx, y1 - ny,
        color.r, color.g, color.b, color.a
    )
end

function UnwrittenChroniclesDev.Zones.Visualization.drawWorldArea(plNum, x1, y1, x2, y2, z, fill, border)
    if not fill and not border then return end
    local offsetX, offsetY = -getPlayerScreenLeft(plNum), -getPlayerScreenTop(plNum)
    local sx1, sy1 = isoToScreenX(plNum, x1, y1, z) + offsetX, isoToScreenY(plNum, x1, y1, z) + offsetY
    local sx2, sy2 = isoToScreenX(plNum, x2, y1, z) + offsetX, isoToScreenY(plNum, x2, y1, z) + offsetY
    local sx3, sy3 = isoToScreenX(plNum, x2, y2, z) + offsetX, isoToScreenY(plNum, x2, y2, z) + offsetY
    local sx4, sy4 = isoToScreenX(plNum, x1, y2, z) + offsetX, isoToScreenY(plNum, x1, y2, z) + offsetY
    local renderer = getRenderer()
    if fill then
        renderer:renderPoly(sx1, sy1, sx2, sy2, sx3, sy3, sx4, sy4, fill.r, fill.g, fill.b, fill.a)
    end
    if border then
        UnwrittenChroniclesDev.Zones.Visualization.drawThinLine(sx1, sy1, sx2, sy2, border)
        UnwrittenChroniclesDev.Zones.Visualization.drawThinLine(sx2, sy2, sx3, sy3, border)
        UnwrittenChroniclesDev.Zones.Visualization.drawThinLine(sx3, sy3, sx4, sy4, border)
        UnwrittenChroniclesDev.Zones.Visualization.drawThinLine(sx4, sy4, sx1, sy1, border)
    end
end

function UnwrittenChroniclesDev.Zones.Visualization.renderAreas()
    if not UnwrittenChroniclesDev.Zones.Visualization.enabled then return end
    local pl = getPlayer()
    if not pl then return end
    if not UnwrittenChroniclesDev.Zones.Visualization.canRenderWorld(pl) then return end
    local plNum, z = pl:getPlayerNum(), math.floor(pl:getZ())
    for _, zone in ipairs(UnwrittenChroniclesDev.Zones.Visualization.zones) do
        if UnwrittenChroniclesDev.Zones.Visualization.zoneOnLevel(zone, z) then
            for _, region in ipairs(zone.regions or {}) do
                if UnwrittenChroniclesDev.Zones.Visualization.regionNearPlayer(region, pl, UnwrittenChroniclesDev.Zones.Visualization.VISIBLE_RADIUS) then
                    local fill, border = UnwrittenChroniclesDev.Zones.Visualization.getRegionColors(zone, region, pl)
                    UnwrittenChroniclesDev.Zones.Visualization.drawWorldArea(plNum, region.xMin, region.yMin, region.xMax, region.yMax, z, fill, border)
                end
            end
        end
    end
end

function UnwrittenChroniclesDev.Zones.Visualization.setEnabled(enabled)
    UnwrittenChroniclesDev.Zones.Visualization.enabled = enabled == true
end

function UnwrittenChroniclesDev.Zones.Visualization.setPlayerEnabled(pl, enabled)
    if not pl or not UnwrittenChroniclesRestore.isAdm or not UnwrittenChroniclesRestore.isAdm(pl) then return end
    local modData = pl:getModData()
    modData[UnwrittenChroniclesDev.Zones.Visualization.MODDATA_KEY] = enabled == true
    if pl.transmitModData then pl:transmitModData() end
end

function UnwrittenChroniclesDev.Zones.Visualization.onServerCommand(module, command, args)
    if module ~= "PZZoneEngine" or command ~= "boundaryState" or not args then return end
    UnwrittenChroniclesDev.Zones.Visualization.boundaryStateReceived = true
    UnwrittenChroniclesDev.Zones.Visualization.zones = args.zones or {}
    UnwrittenChroniclesDev.Zones.Visualization.cagedZoneId = args.cagedZoneId
end

function UnwrittenChroniclesDev.Zones.Visualization.onPlayerUpdate(pl)
    if pl ~= getPlayer() then return end
    if isClient() and not UnwrittenChroniclesDev.Zones.Visualization.boundaryStateReceived then
        UnwrittenChroniclesDev.Zones.Visualization.boundaryStateRequestTick = UnwrittenChroniclesDev.Zones.Visualization.boundaryStateRequestTick + 1
        if UnwrittenChroniclesDev.Zones.Visualization.boundaryStateRequestTick >= 30 then
            UnwrittenChroniclesDev.Zones.Visualization.boundaryStateRequestTick = 0
            sendClientCommand("PZZoneEngine", "requestBoundaryState", {})
        end
    end
end

function UnwrittenChroniclesDev.Zones.Visualization.onGameStart()
    UnwrittenChroniclesDev.Zones.Visualization.boundaryStateReceived = false
    UnwrittenChroniclesDev.Zones.Visualization.zones = {}
    UnwrittenChroniclesDev.Zones.Visualization.cagedZoneId = nil
    local pl = getPlayer()
    if pl then
        local modData = pl:getModData()
        if modData[UnwrittenChroniclesDev.Zones.Visualization.MODDATA_KEY] == nil then
            modData[UnwrittenChroniclesDev.Zones.Visualization.MODDATA_KEY] = true
            if pl.transmitModData then pl:transmitModData() end
        end
    end
    if isClient() then sendClientCommand("PZZoneEngine", "requestBoundaryState", {}) end
end

Events.OnServerCommand.Remove(UnwrittenChroniclesDev.Zones.Visualization.onServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesDev.Zones.Visualization.onServerCommand)
--[[ Events.OnPlayerMove.Remove(UnwrittenChroniclesDev.Zones.Visualization.onPlayerMove)
Events.OnPlayerMove.Add(UnwrittenChroniclesDev.Zones.Visualization.onPlayerMove) ]]
Events.OnPlayerUpdate.Remove(UnwrittenChroniclesDev.Zones.Visualization.onPlayerUpdate)
Events.OnPlayerUpdate.Add(UnwrittenChroniclesDev.Zones.Visualization.onPlayerUpdate)
Events.OnGameStart.Remove(UnwrittenChroniclesDev.Zones.Visualization.onGameStart)
Events.OnGameStart.Add(UnwrittenChroniclesDev.Zones.Visualization.onGameStart)
Events.OnPreUIDraw.Remove(UnwrittenChroniclesDev.Zones.Visualization.renderAreas)
Events.OnPreUIDraw.Add(UnwrittenChroniclesDev.Zones.Visualization.renderAreas)
