UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}
UnwrittenChroniclesRestore.DeadTracker = UnwrittenChroniclesRestore.DeadTracker or {}


UnwrittenChroniclesRestore.DeadTracker.usernameKey = "UnwrittenChroniclesRestoreDeadPlayerUsername"
UnwrittenChroniclesRestore.DeadTracker.visible = UnwrittenChroniclesRestore.DeadTracker.visible ~= false
UnwrittenChroniclesRestore.DeadTracker.defaultCorpseColor = { r = 0.82, g = 0.18, b = 1.0 }
UnwrittenChroniclesRestore.DeadTracker.defaultZombieColor = { r = 0.58, g = 0.08, b = 0.78 }
UnwrittenChroniclesRestore.DeadTracker.dotRadius = 5

local function clamp(value, fallback)
    value = tonumber(value)
    if value == nil then return fallback end
    return math.max(0, math.min(1, value))
end

function UnwrittenChroniclesRestore.DeadTracker.getMarkerColor(isZombie)
    local options = SandboxVars and SandboxVars.UnwrittenChroniclesZ or nil
    local prefix = isZombie and "UnwrittenChroniclesRestore.DeadTrackerZombieColor" or "UnwrittenChroniclesRestore.DeadTrackerCorpseColor"
    local fallback = isZombie and UnwrittenChroniclesRestore.DeadTracker.defaultZombieColor or UnwrittenChroniclesRestore.DeadTracker.defaultCorpseColor
    return clamp(options and options[prefix .. "R"], fallback.r),
        clamp(options and options[prefix .. "G"], fallback.g),
        clamp(options and options[prefix .. "B"], fallback.b)
end

function UnwrittenChroniclesRestore.DeadTracker.rememberDeath(player)
    if not player or not player.getModData or not player.getUsername then return end
    local username = player:getUsername()
    if not username or username == "" then return end
    player:getModData()[UnwrittenChroniclesRestore.DeadTracker.usernameKey] = tostring(username)
    if player.transmitModData then player:transmitModData() end
end

function UnwrittenChroniclesRestore.DeadTracker.onCreatePlayer(playerNum)
    local player = getSpecificPlayer and getSpecificPlayer(playerNum) or nil
    UnwrittenChroniclesRestore.DeadTracker.rememberDeath(player)
end

function UnwrittenChroniclesRestore.DeadTracker.getOwnerUsername(target)
    local data = target and target.getModData and target:getModData() or nil
    local username = data and data[UnwrittenChroniclesRestore.DeadTracker.usernameKey] or nil
    if username == nil or username == "" then return nil end
    return tostring(username)
end

function UnwrittenChroniclesRestore.DeadTracker.isTrackedTarget(target)
    if not target or not instanceof then return false end
    if instanceof(target, "IsoDeadBody") then
        return target.isPlayer and target:isPlayer() == true
    end
    return instanceof(target, "IsoZombie") and target.isReanimatedPlayer and target:isReanimatedPlayer() == true
end

function UnwrittenChroniclesRestore.DeadTracker.isAdminViewer()
    local pl = getPlayer and getPlayer() or nil
    return pl ~= nil and UnwrittenChroniclesDev and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) == true or false
end

function UnwrittenChroniclesRestore.DeadTracker.canViewerSee()
    return UnwrittenChroniclesRestore.DeadTracker.visible == true and UnwrittenChroniclesRestore.DeadTracker.isAdminViewer()
end

function UnwrittenChroniclesRestore.DeadTracker.getTrackedTargets()
    local result = {}
    local cell = getCell and getCell() or nil
    local objects = cell and cell.getObjectListForLua and cell:getObjectListForLua() or nil
    if not objects then return result end
    for index = 0, objects:size() - 1 do
        local target = objects:get(index)
        if UnwrittenChroniclesRestore.DeadTracker.isTrackedTarget(target) then result[#result + 1] = target end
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

local dotPoints = { { 0, -1 }, { 0.7, -0.7 }, { 1, 0 }, { 0.7, 0.7 },
    { 0, 1 }, { -0.7, 0.7 }, { -1, 0 }, { -0.7, -0.7 } }

local function drawDot(cx, cy, radius, r, g, b, clip)
    if markerOutsideClip(cx, cy, math.abs(radius), clip) then return end
    local renderer = getRenderer and getRenderer() or nil
    if not renderer then return end
    -- Fixed UI-pixel octagon: it remains readable at every map zoom level.
    for index = 1, #dotPoints do
        local point = dotPoints[index]
        local nextPoint = dotPoints[index == #dotPoints and 1 or index + 1]
        renderer:renderPoly(cx, cy, cx + point[1] * radius, cy + point[2] * radius,
            cx + nextPoint[1] * radius, cy + nextPoint[2] * radius, cx, cy, r, g, b, 0.95)
    end
end

function UnwrittenChroniclesRestore.DeadTracker.drawMapMarkers(map, targets, clip)
    if not map or not map.mapAPI or not UnwrittenChroniclesRestore.DeadTracker.canViewerSee() then return end
    clip = clip or screenMarkerClip()
    for _, target in ipairs(targets or UnwrittenChroniclesRestore.DeadTracker.getTrackedTargets()) do
        local isZombie = instanceof(target, "IsoZombie") and target:isReanimatedPlayer() == true
        local r, g, b = UnwrittenChroniclesRestore.DeadTracker.getMarkerColor(isZombie)
        local x, y = target:getX(), target:getY()
        local uiX, uiY = map.mapAPI:worldToUIX(x, y), map.mapAPI:worldToUIY(x, y)
        if uiX and uiY then drawDot(uiX, uiY, UnwrittenChroniclesRestore.DeadTracker.dotRadius, r, g, b, clip) end
    end
end

function UnwrittenChroniclesRestore.DeadTracker.toggleVisibility()
    UnwrittenChroniclesRestore.DeadTracker.visible = not UnwrittenChroniclesRestore.DeadTracker.visible
end

if Events and Events.OnPlayerDeath then
    Events.OnPlayerDeath.Remove(UnwrittenChroniclesRestore.DeadTracker.rememberDeath)
    Events.OnPlayerDeath.Add(UnwrittenChroniclesRestore.DeadTracker.rememberDeath)
end

-- Seed the key while the player is alive so IsoDeadBody's mod-data copy retains it.
if Events and Events.OnCreatePlayer then
    Events.OnCreatePlayer.Remove(UnwrittenChroniclesRestore.DeadTracker.onCreatePlayer)
    Events.OnCreatePlayer.Add(UnwrittenChroniclesRestore.DeadTracker.onCreatePlayer)
end
