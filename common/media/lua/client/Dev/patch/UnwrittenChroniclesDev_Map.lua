UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.PlayerMapMaxZoom = UnwrittenChroniclesDev.PlayerMapMaxZoom or 18
UnwrittenChroniclesDev.Map = UnwrittenChroniclesDev.Map or {}

require "ISUI/Maps/ISMiniMap"
require "Dev/patch/UnwrittenChroniclesDev_MapPreferences"
require "ISUI/ISToolTip"

UnwrittenChroniclesDev.Map.vanillaInstantiate = UnwrittenChroniclesDev.Map.vanillaInstantiate or ISWorldMap.instantiate
UnwrittenChroniclesDev.Map.overlayHooks = UnwrittenChroniclesDev.Map.overlayHooks or {}

function UnwrittenChroniclesDev.Map.addOverlayHook(hook)
    if not hook then return false end
    for _, existing in ipairs(UnwrittenChroniclesDev.Map.overlayHooks) do
        if existing == hook then return false end
    end
    UnwrittenChroniclesDev.Map.overlayHooks[#UnwrittenChroniclesDev.Map.overlayHooks + 1] = hook
    return true
end

function UnwrittenChroniclesDev.Map.removeOverlayHook(hook)
    for index, existing in ipairs(UnwrittenChroniclesDev.Map.overlayHooks) do
        if existing == hook then
            table.remove(UnwrittenChroniclesDev.Map.overlayHooks, index)
            return true
        end
    end
    return false
end

function UnwrittenChroniclesDev.Map.drawOverlayHooks(map, clip, mini)
    for _, hook in ipairs(UnwrittenChroniclesDev.Map.overlayHooks) do hook(map, clip, mini) end
end

function UnwrittenChroniclesDev.Map.instantiate(self)
    UnwrittenChroniclesDev.Map.vanillaInstantiate(self)

    if not UnwrittenChroniclesRestore.isAdm() then
        self.mapAPI:setMaxZoom(tonumber(UnwrittenChroniclesDev.PlayerMapMaxZoom) or 18)
    end
end

function ISWorldMap:instantiate()
    UnwrittenChroniclesDev.Map.instantiate(self)
end

local function mapZoneColor(zone)
    local mapText = UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.MapText
    local color = mapText and mapText.getZoneColor and mapText.getZoneColor(zone)
    if color then return color.r, color.g, color.b end
    return 0.03, 0.55, 0.03
end

local function mapPlayer(map)
    local playerNum = map.playerNum or 0
    return getSpecificPlayer and getSpecificPlayer(playerNum) or getPlayer()
end

local function drawMapLine(map, x1, y1, x2, y2, r, g, b, a, half)
    local dx, dy = x2 - x1, y2 - y1
    local length = math.sqrt(dx * dx + dy * dy)
    if length <= 0 then return end
    local nx, ny = -dy / length * half, dx / length * half
    map:drawPolygon(nil, x1 + nx, y1 + ny, x2 + nx, y2 + ny,
        x2 - nx, y2 - ny, x1 - nx, y1 - ny, r, g, b, a)
end

-- Resolve overlapping map regions consistently: priority, segment area, then id.
-- Full-map selection spans its drawn floors; this is display, not access authority.
-- The tooltip name and bright border use the same winner.
function UnwrittenChroniclesDev.Map.getHoveredZone(wx, wy, pl, mini)
    local visuals = UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Visualization
    if not visuals or not visuals.zones or not wx or not wy or not pl then return nil end
    local winner, winnerPriority, winnerArea, winnerId
    local z = math.floor(pl:getZ())
    for _, zone in ipairs(visuals.zones) do
        if not mini or visuals.zoneOnLevel(zone, z) then
            for _, region in ipairs(zone.regions or {}) do
                if (not mini or visuals.regionNearPlayer(region, pl, visuals.VISIBLE_RADIUS))
                    and visuals.regionContains(region, wx, wy) then
                    local priority = tonumber(zone.priority) or 0
                    local area = (region.xMax - region.xMin) * (region.yMax - region.yMin)
                    local id = tostring(zone.id or "")
                    if not winner or priority > winnerPriority
                        or (priority == winnerPriority and area < winnerArea)
                        or (priority == winnerPriority and area == winnerArea and id < winnerId) then
                        winner, winnerPriority, winnerArea, winnerId = zone, priority, area, id
                    end
                end
            end
        end
    end
    return winner
end

local function drawZoneOverlay(map, mini)
    if not map or not map.mapAPI then return end
    local visuals = UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Visualization
    if not visuals or not visuals.zones then return end
    local pl = mapPlayer(map)
    if not pl then return end
    local prefs = UnwrittenChroniclesDev.MapPreferences.get(pl)
    if mini and not prefs.applyToMinimap then return end
    if not prefs.zoneVisibility and not prefs.zoneHighlight then return end
    if not visuals.canRenderMap or not visuals.canRenderMap(pl) then return end
    local width, height = map:getWidth(), map:getHeight()
    local mx, my = map:getMouseX(), map:getMouseY()
    local wx, wy, hoveredZone
    if mx >= 0 and my >= 0 and mx <= width and my <= height then
        wx, wy = map.mapAPI:uiToWorldX(mx, my), map.mapAPI:uiToWorldY(mx, my)
    end
    local z = math.floor(pl:getZ())
    local function visibleRegion(zone, region)
        return not mini or (visuals.zoneOnLevel(zone, z)
            and visuals.regionNearPlayer(region, pl, visuals.VISIBLE_RADIUS))
    end
    if prefs.zoneHighlight and wx and wy then
        hoveredZone = UnwrittenChroniclesDev.Map.getHoveredZone(wx, wy, pl, mini)
    end
    for _, zone in ipairs(visuals.zones) do
        for _, region in ipairs(zone.regions or {}) do
            if visibleRegion(zone, region) then
                local api = map.mapAPI
                local x1, y1 = api:worldToUIX(region.xMin, region.yMin), api:worldToUIY(region.xMin, region.yMin)
                local x2, y2 = api:worldToUIX(region.xMax, region.yMin), api:worldToUIY(region.xMax, region.yMin)
                local x3, y3 = api:worldToUIX(region.xMax, region.yMax), api:worldToUIY(region.xMax, region.yMax)
                local x4, y4 = api:worldToUIX(region.xMin, region.yMax), api:worldToUIY(region.xMin, region.yMax)
                if x1 and y1 and x2 and y2 and x3 and y3 and x4 and y4
                    and math.max(x1, x2, x3, x4) >= -2 and math.min(x1, x2, x3, x4) <= width + 2
                    and math.max(y1, y2, y3, y4) >= -2 and math.min(y1, y2, y3, y4) <= height + 2 then
                    local r, g, b = mapZoneColor(zone)
                    if prefs.zoneVisibility then
                        map:drawPolygon(nil, x1, y1, x2, y2, x3, y3, x4, y4, r, g, b, 0.11)
                    end
                    if prefs.zoneHighlight then
                        local a, half = zone == hoveredZone and 0.95 or 0.50, mini and 1.0 or 1.5
                        drawMapLine(map, x1, y1, x2, y2, r, g, b, a, half)
                        drawMapLine(map, x2, y2, x3, y3, r, g, b, a, half)
                        drawMapLine(map, x3, y3, x4, y4, r, g, b, a, half)
                        drawMapLine(map, x4, y4, x1, y1, r, g, b, a, half)
                    end
                end
            end
        end
    end
end

local function isSuspectMarkerViewer()
    local pl = getPlayer and getPlayer() or nil
    return UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) or false
end

local function getSuspectPlayers()
    local result = {}
    local cell = getCell and getCell() or nil
    local objects = cell and cell:getObjectListForLua() or nil
    if not objects then return result end
    for index = 0, objects:size() - 1 do
        local target = objects:get(index)
        if target and instanceof(target, "IsoPlayer") then
            local role = target.getRole and target:getRole() or nil
            if role and string.lower(tostring(role:getName())) == "suspect" then result[#result + 1] = target end
        end
    end
    return result
end

local function screenMarkerClip()
    local core = getCore and getCore() or nil
    if not core or not core.getScreenWidth or not core.getScreenHeight then return nil end
    return { left = -1, top = -1, right = core:getScreenWidth() + 1, bottom = core:getScreenHeight() + 1 }
end

local function markerOutsideClip(x, y, radius, clip)
    return clip and (x + radius < clip.left or x - radius > clip.right
        or y + radius < clip.top or y - radius > clip.bottom)
end

-- Only geometric constants are retained; target identity and position stay fresh.
local suspectCircle = {}
for index = 1, 24 do
    local angle = (math.pi * 2 * index) / 24
    suspectCircle[index] = { math.cos(angle), math.sin(angle) }
end

local function drawSuspectCircle(api, target, radius, alpha, clip)
    local function line(x1, y1, x2, y2)
        local dx, dy = x2 - x1, y2 - y1
        local length = math.sqrt(dx * dx + dy * dy)
        if length <= 0 then return end
        local half = 1.5
        local nx, ny = -dy / length * half, dx / length * half
        getRenderer():renderPoly(x1 + nx, y1 + ny, x2 + nx, y2 + ny,
            x2 - nx, y2 - ny, x1 - nx, y1 - ny, 1, 0, 0, alpha)
    end
    local x, y = target:getX(), target:getY()
    local cx, cy = api:worldToUIX(x, y), api:worldToUIY(x, y)
    local px = api:worldToUIX(x + radius, y)
    if not cx or not cy or not px then return end
    local screenRadius = math.abs(px - cx)
    if screenRadius < 2 then screenRadius = 2 end
    -- The stroke extends 1.5 pixels beyond the centre line. Clip bounds retain
    -- a further pixel for integer stencil rounding and edge rasterization.
    if markerOutsideClip(cx, cy, screenRadius + 1.5, clip) then return end
    local lastX, lastY = cx + screenRadius, cy
    for index = 1, 24 do
        local point = suspectCircle[index]
        local nextX = cx + point[1] * screenRadius
        local nextY = cy + point[2] * screenRadius
        line(lastX, lastY, nextX, nextY)
        lastX, lastY = nextX, nextY
    end
end

local function drawSuspectMarkers(map, targets, clip)
    if not map or not map.mapAPI or not isSuspectMarkerViewer() then return end
    clip = clip or screenMarkerClip()
    for _, target in ipairs(targets or getSuspectPlayers()) do
        drawSuspectCircle(map.mapAPI, target, 4, 0.9, clip)
    end
end

local function collectMarkerTargets(tracker)
    local suspects, tracked = {}, {}
    local checkingTracked = false
    local ok, err = pcall(function()
        local cell = getCell and getCell() or nil
        local objects = cell and cell:getObjectListForLua() or nil
        if not objects then return end
        for index = 0, objects:size() - 1 do
            local target = objects:get(index)
            if target and instanceof(target, "IsoPlayer") then
                local role = target.getRole and target:getRole() or nil
                if role and string.lower(tostring(role:getName())) == "suspect" then suspects[#suspects + 1] = target end
            end
            checkingTracked = true
            if tracker.isTrackedTarget(target) then tracked[#tracked + 1] = target end
            checkingTracked = false
        end
    end)
    if not ok then
        if not checkingTracked then error(err) end
        -- Previously suspect markers finished before the tracker began. Preserve
        -- that failure boundary without protected calls for every object.
        return getSuspectPlayers(), nil, err
    end
    return suspects, tracked
end

local function drawPlayerMarkers(map, clip)
    if not map or not map.mapAPI then return end
    local tracker = UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.DeadTracker
    if tracker and tracker.canViewerSee and tracker.isTrackedTarget
        and isSuspectMarkerViewer() and tracker.canViewerSee() then
        -- The native getter allocates a list snapshot. Share one fresh scan only
        -- within this draw; each consumer still checks its own visibility.
        local suspects, tracked, trackerError = collectMarkerTargets(tracker)
        clip = clip or screenMarkerClip()
        drawSuspectMarkers(map, suspects, clip)
        if trackerError and tracker.canViewerSee() then error(trackerError) end
        tracker.drawMapMarkers(map, tracked, clip)
    else
        drawSuspectMarkers(map, nil, clip)
        if tracker then tracker.drawMapMarkers(map, nil, clip) end
    end
end

local function drawMinimapOverlays(map, cx, cy, cw, ch)
    drawZoneOverlay(map, true)
    local clip
    if cx and cy and cw and ch and map.getAbsoluteX and map.getAbsoluteY then
        -- renderPoly uses screen coordinates. Use the actual active stencil,
        -- not an assumed map-local viewport; full-map draws stay screen-clipped.
        local x, y = map:getAbsoluteX() + cx, map:getAbsoluteY() + cy
        clip = { left = x - 1, top = y - 1, right = x + cw + 1, bottom = y + ch + 1 }
    end
    drawPlayerMarkers(map, clip)
    UnwrittenChroniclesDev.Map.drawOverlayHooks(map, clip, true)
end

local function withMapStencil(map, draw)
    local cx, cy, cw, ch = map:clampStencilRectToParent(0, 0, map:getWidth(), map:getHeight())
    local ok, err = pcall(draw, map, cx, cy, cw, ch)
    -- This stencil is shared with parent panels; restore it even if an overlay fails.
    map:clearStencilRect()
    map:repaintStencilRect(cx, cy, cw, ch)
    if not ok then error(err) end
end

if ISMiniMapInner and not UnwrittenChroniclesDev.Map.miniMapHooked then
    UnwrittenChroniclesDev.Map.miniMapHooked = true
    UnwrittenChroniclesDev.Map.miniMapRender = ISMiniMapInner.render
    function ISMiniMapInner:render(...)
        UnwrittenChroniclesDev.Map.miniMapRender(self, ...)
        withMapStencil(self, drawMinimapOverlays)
    end

end

function UnwrittenChroniclesDev.Map.drawZoneBorders(self)
    drawZoneOverlay(self, false)
    UnwrittenChroniclesDev.Map.drawOverlayHooks(self, nil, false)
end

function UnwrittenChroniclesDev.Map.drawCoordinates(self)
    if not UnwrittenChroniclesDev.MapPreferences.get(mapPlayer(self)).coordinates then return end
    local mx, my = self:getMouseX(), self:getMouseY()
    if mx < 0 or my < 0 or mx > self:getWidth() or my > self:getHeight() then return end
    local wx, wy = self.mapAPI:uiToWorldX(mx, my), self.mapAPI:uiToWorldY(mx, my)
    if not wx or not wy then return end
    local text = "X: " .. tostring(math.floor(wx)) .. "  |  Y: " .. tostring(math.floor(wy))
    local zone = UnwrittenChroniclesDev.Map.getHoveredZone(wx, wy, mapPlayer(self), false)
    if zone then
        -- Zone names are plain tooltip text, never map annotations/rich text.
        local name = tostring(zone.name or zone.id or ""):gsub("%c", " ")
        if name ~= "" then text = name .. "  |  " .. text end
    end
    self:drawText(text, mx + 14, my + 38, 1, 1, 1, 1, UIFont.Small)
end

function UnwrittenChroniclesDev.Map.addContextOptions(context, pl)
    local prefs = UnwrittenChroniclesDev.MapPreferences.get(pl)
    local function add(label, key, description)
        local option = context:addOption(label, pl, function(player)
            UnwrittenChroniclesDev.MapPreferences.toggle(key, player)
        end)
        context:setOptionChecked(option, prefs[key])
        local tooltip = ISToolTip:new()
        tooltip:initialise()
        tooltip:setDescription(description)
        option.toolTip = tooltip
    end
    add("Coordinate tool-tip", "coordinates", "Show coordinates and the hovered zone name on the full map.")
    add("Zone visibility", "zoneVisibility", "Light fill inside zones.")
    add("Zone highlight", "zoneHighlight", "Zone borders, brighter under the pointer.")
    add("Apply zone settings to mini-map", "applyToMinimap",
        "Show the same zone fill and borders on the mini-map; off hides its zone overlay.")
    if UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.DeadTracker and UnwrittenChroniclesRestore.DeadTracker.isAdminViewer() then
        local option = context:addOption("Hide DeadTracker Dots", nil, UnwrittenChroniclesRestore.DeadTracker.toggleVisibility)
        context:setOptionChecked(option, not UnwrittenChroniclesRestore.DeadTracker.visible)
    end
end

local function callMapRightMouseUp(vanilla, map, x, y)
    -- Vanilla returns true both for a consumed symbols-tool click and an admin menu.
    -- Observe the single native tool dispatch, then restore the instance even if it fails.
    if not vanilla then return nil, false end
    local symbols = map.symbolsUI
    local original = symbols and symbols.onRightMouseUpMap
    if not original then return vanilla(map, x, y), false end
    local ownMethod, consumed = rawget(symbols, "onRightMouseUpMap"), false
    symbols.onRightMouseUpMap = function(self, ...)
        local result = original(self, ...)
        if result then consumed = true end
        return result
    end
    local ok, result = pcall(vanilla, map, x, y)
    symbols.onRightMouseUpMap = ownMethod
    if not ok then error(result) end
    return result, consumed
end

function UnwrittenChroniclesDev.Map.hookWorldMap()
    if UnwrittenChroniclesDev.Map.worldMapHooked then return end
    UnwrittenChroniclesDev.Map.worldMapHooked = true

    local vanillaMapRender = ISWorldMap.render
    ISWorldMap.render = function(self, ...)
        vanillaMapRender(self, ...)
        withMapStencil(self, UnwrittenChroniclesDev.Map.drawZoneBorders)
        UnwrittenChroniclesDev.Map.drawCoordinates(self)
        drawPlayerMarkers(self)
    end

    local vanillaMapRightMouseUp = ISWorldMap.onRightMouseUp
    function ISWorldMap:onRightMouseUp(x, y)
        local result, consumed = callMapRightMouseUp(vanillaMapRightMouseUp, self, x, y)
        if consumed then return result end
        local pl = getSpecificPlayer(0)
        if not pl then return result end
        local context
        if result == true then
            context = getPlayerContextMenu(0)
        else
            context = ISContextMenu.get(0, x + self:getAbsoluteX(), y + self:getAbsoluteY())
        end
        if not context then return result end
        UnwrittenChroniclesDev.Map.addContextOptions(context, pl)
        return true
    end
end

Events.OnCreatePlayer.Remove(UnwrittenChroniclesDev.Map.hookWorldMap)
Events.OnCreatePlayer.Add(UnwrittenChroniclesDev.Map.hookWorldMap)
