UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}
UnwrittenChroniclesRestore.Immortality = UnwrittenChroniclesRestore.Immortality or {}

local Immortality = UnwrittenChroniclesRestore.Immortality

Immortality.MODULE = "UnwrittenChroniclesRestoreImmortality"
Immortality.StoreName = "UnwrittenChroniclesRestore_IsImmortal"
Immortality.ZoneFeatures = { isSafe = true, isRally = true }

function Immortality.isSteamMode()
    return getSteamModeActive and getSteamModeActive() or false
end

function Immortality.getUsername(pl)
    if not pl or not pl.getUsername then return nil end
    local user = pl:getUsername()
    if not user or tostring(user) == "" then return nil end
    return tostring(user)
end

function Immortality.getSteamId(pl)
    if not pl or not pl.getSteamID then return nil end
    local id = tostring(pl:getSteamID())
    if id == "" or id == "0" then return nil end
    return id
end

function Immortality.getKey(pl)
    if Immortality.isSteamMode() then return Immortality.getSteamId(pl) end
    return Immortality.getUsername(pl)
end

function Immortality.getUsernameKey(user)
    if not user or tostring(user) == "" then return nil end
    return string.lower(tostring(user))
end

function Immortality.getStore()
    if not ModData or not ModData.getOrCreate then return nil end
    local store = ModData.getOrCreate(Immortality.StoreName)
    store.players = store.players or {}
    store.names = store.names or {}
    store.pending = store.pending or {}
    store.pendingNames = store.pendingNames or {}
    return store
end

function Immortality.isImmortal(pl)
    if not pl then return false end
    local store = Immortality.getStore()
    if not store then return false end
    local key = Immortality.getKey(pl)
    local userKey = Immortality.getUsernameKey(Immortality.getUsername(pl))
    return (key and store.players[key] == true) or (userKey and store.pending[userKey] == true) or false
end

function Immortality.getZoneAt(x, y, z)
    if isClient and isClient() then
        local border = UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Border or nil
        if not border or not border.getAuthorityAt then return nil end
        return border.getAuthorityAt(x, y, z, 0)
    end
    local engine = UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Engine or nil
    if not engine or not engine.getAuthority then return nil end
    return engine.getAuthority(x, y, z, 0)
end

local function zoneContains(zone, x, y, z)
    if zone.zMode == "floor" and (z < zone.zMin or z >= zone.zMaxExclusive) then return false end
    for _, region in ipairs(zone.regions or {}) do
        if x >= region.xMin and x < region.xMax and y >= region.yMin and y < region.yMax then
            return true
        end
    end
    return false
end

function Immortality.isInEventZone(pl)
    if not pl then return false end
    local zones
    if isClient and isClient() then
        zones = UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Border
            and UnwrittenChroniclesDev.Zones.Border.zones or nil
    else
        zones = UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Engine
            and UnwrittenChroniclesDev.Zones.Engine.zones or nil
    end
    local x, y, z = pl:getX(), pl:getY(), pl:getZ()
    for _, zone in pairs(zones or {}) do
        local features = zone.features
        if features and (features.isSafe == true or features.isRally == true)
            and zoneContains(zone, x, y, z) then
            return true
        end
    end
    return false
end

function Immortality.isAllowed(pl)
    if not pl then return false end
    if UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) then return true end
    return Immortality.isInEventZone(pl)
end

function Immortality.isActive(pl)
    return Immortality.isImmortal(pl) and Immortality.isAllowed(pl)
end

function Immortality.enforceVitals(pl)
    if not pl then return end
    if not Immortality.isActive(pl) then return end
    local bd = pl:getBodyDamage()
    if not bd then return end
    bd:RestoreToFullHealth()
end