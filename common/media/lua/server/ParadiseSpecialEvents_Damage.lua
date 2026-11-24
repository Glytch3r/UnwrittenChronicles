if isClient and isClient() then return end
require "ParadiseSpecialEvents"

ParadiseSpecialEvents = ParadiseSpecialEvents or {}
ParadiseSpecialEvents.Damage = ParadiseSpecialEvents.Damage or {}
local C = ParadiseSpecialEvents
local D = ParadiseSpecialEvents.Damage

D.RESPAWN_DELAY = 5
D.RECONCILE_INTERVAL = 1
D.RESEND_INTERVAL = 5
D.defaultShotguns = {
    ["Base.Shotgun"] = true, ["Base.Spas12"] = true, ["Base.Spas12Folded"] = true,
    ["Base.ShotgunSemi"] = true, ["Base.Shotgun2"] = true, ["Base.ShotgunSawnoff"] = true,
    ["Base.ShotgunSawnoffNoStock"] = true, ["Base.DoubleBarrelShotgun"] = true,
    ["Base.DoubleBarrelShotgunSawnoff"] = true, ["Base.DoubleBarrelShotgunSawnoffNoStock"] = true,
    ["SpoonEngineerStuff.ScrappyBlunderbuss"] = true, ["Base.AssaultRifleMasterkeyShotgun"] = true,
    ["Base.M2400_Shotgun"] = true,
}
D.baselines = D.baselines or {}
D.reconciledAt = D.reconciledAt or {}
D.reportAt = D.reportAt or {}
D.sentAt = D.sentAt or {}

local function eventState()
    local server = C.Server
    if not server or not server.getStore then return nil end
    local store = server.getStore()
    return store and store.state or nil
end

local function activeEntry(pl)
    local state = eventState()
    local key = C.identityKey(pl)
    local entry = state and key and state.participants and state.participants[key]
    if not entry or entry.returned == true or entry.eliminated == true then return nil end
    return entry
end

local function onlinePlayer(key)
    local online = getOnlinePlayers()
    for index = 0, online:size() - 1 do
        local pl = online:get(index)
        if C.identityKey(pl) == key then return pl end
    end
    return nil
end

local function finite(value)
    return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function health(pl)
    local value = pl and pl.getHealth and pl:getHealth()
    return tonumber(value) or 0
end

local function bodyDamage(pl)
    return pl and pl.getBodyDamage and pl:getBodyDamage() or nil
end

local function copyParts(bd)
    local parts = {}
    local list = bd and bd.getBodyParts and bd:getBodyParts()
    if not list or not list.size or not list.get then return parts end
    for index = 0, list:size() - 1 do
        local part = list:get(index)
        local value = part and part.getHealth and part:getHealth()
        if finite(tonumber(value)) then parts[index + 1] = tonumber(value) end
    end
    return parts
end

function D.captureBaseline(pl)
    local key = C.identityKey(pl)
    if not key or not pl then return nil end
    local bd = bodyDamage(pl)
    D.baselines[key] = {
        key = key,
        pl = pl,
        health = health(pl),
        overall = bd and bd.getOverallBodyHealth and tonumber(bd:getOverallBodyHealth()) or nil,
        parts = copyParts(bd),
    }
    return D.baselines[key]
end

function D.restore(pl)
    local key = C.identityKey(pl)
    local baseline = key and D.baselines[key]
    if not baseline or baseline.pl ~= pl then return false end
    local bd = bodyDamage(pl)
    if bd then
        local list = bd.getBodyParts and bd:getBodyParts()
        if list and list.size and list.get then
            for index = 0, list:size() - 1 do
                local part = list:get(index)
                local value = baseline.parts[index + 1]
                if part and part.SetHealth and finite(value) then part:SetHealth(value) end
            end
        end
        if finite(baseline.overall) and bd.setOverallBodyHealth then bd:setOverallBodyHealth(baseline.overall) end
    end
    if finite(baseline.health) and pl.setHealth then pl:setHealth(baseline.health) end
    return true
end

local function saveEntry()
    local server = C.Server
    if server and server.save then server.save() end
    if server and server.broadcast then server.broadcast() end
end

local function respawnToken(state, entry)
    return tostring(state.eventId) .. ":" .. tostring(entry.key) .. ":" .. tostring(getTimestampMs and getTimestampMs() or getTimestamp())
        .. ":" .. tostring(math.random(100000, 999999))
end

local function eliminateEntry(state, entry, pl, force, source)
    if not state or state.phase ~= C.PHASES.LAUNCH or not entry or entry.returned == true or entry.eliminated == true then return false end
    local key = entry.key
    entry.health = 0
    entry.alive = false
    entry.eliminated = true
    entry.eliminatedAt = tonumber(getTimestamp()) or 0
    entry.deaths = (tonumber(entry.deaths) or 0) + 1
    entry.eliminationSource = tostring(source or "damage")
    entry.respawnAt = nil
    entry.respawnToken = nil
    entry.respawnPoint = nil
    if force == true or state.config.permaDeath == true or state.config.respawn == false then
        entry.returnRequested = true
        if C.Zones and C.Zones.returnParticipant then C.Zones.returnParticipant(key, true) end
    else
        entry.returnRequested = nil
        entry.respawnAt = (tonumber(getTimestamp()) or 0) + D.RESPAWN_DELAY
        entry.respawnToken = respawnToken(state, entry)
        entry.respawnPoint = C.Zones and C.Zones.rallyPoint and C.Zones.rallyPoint(entry.rallyId) or nil
    end
    if C.Modes and C.Modes.onElimination then C.Modes.onElimination(pl, entry.eliminationSource, entry) end
    saveEntry()
    return true
end

function D.eliminate(pl, force, source)
    return eliminateEntry(eventState(), activeEntry(pl), pl, force, source)
end

function D.eliminateKey(key, force, source)
    local state = eventState()
    local entry = state and state.participants and state.participants[key]
    return eliminateEntry(state, entry, onlinePlayer(key), force, source)
end

function D.apply(pl, amount, source, atkr)
    local state = eventState()
    local entry = activeEntry(pl)
    amount = tonumber(amount)
    if not state or state.phase ~= C.PHASES.LAUNCH or not entry or not finite(amount) or amount <= 0 then return false end
    if atkr and source == "pvp" and C.Modes and C.Modes.isFriendly
        and C.Modes.isFriendly(C.identityKey(atkr), C.identityKey(pl)) then return false end
    entry.health = math.max(0, (tonumber(entry.health) or 100) - amount)
    if entry.health <= 0 then
        if atkr and source == "pvp" and C.Modes and C.Modes.recordPvpKill then
            C.Modes.recordPvpKill(C.identityKey(atkr), C.identityKey(pl))
        end
        D.eliminate(pl, false, source)
    else
        saveEntry()
    end
    return true
end

function D.getShotguns()
    local pvp = SandboxVars and SandboxVars.ParadiseZpvp or {}
    local list = pvp.ShotgunList
    if type(list) ~= "string" or list == "" then return D.defaultShotguns end
    local shotguns = {}
    for fullType in list:gmatch("[^;]+") do
        fullType = fullType:match("^%s*(.-)%s*$")
        if fullType ~= "" then shotguns[fullType] = true end
    end
    return shotguns
end

function D.pvpDamage(atkr, targ, wpn)
    if not atkr then return 0 end
    local pvp = SandboxVars and SandboxVars.ParadiseZpvp or {}
    local weaponType = WeaponType and WeaponType.getWeaponType and WeaponType.getWeaponType(atkr)
    if tostring(weaponType) == "barehand" then return 0 end
    wpn = wpn or (atkr.getPrimaryHandItem and atkr:getPrimaryHandItem())
    if atkr.IsInMeleeAttack and atkr:IsInMeleeAttack() then return tonumber(pvp.MeleePvpDmg) or 10 end
    local item = wpn and wpn.getScriptItem and wpn:getScriptItem()
    if not item or not item.isRanged or not item:isRanged() then return tonumber(pvp.MeleePvpDmg) or 10 end
    if item.getSwingAnim and item:getSwingAnim() == "Rifle" then
        local fullType = wpn.getFullType and wpn:getFullType() or ""
        return D.getShotguns()[fullType] and (tonumber(pvp.ShotgunPvpDmg) or 25) or (tonumber(pvp.RiflePvpDmg) or 20)
    end
    return tonumber(pvp.PistolPvpDmg) or 15
end

local function isPlayer(value)
    return value and instanceof and instanceof(value, "IsoPlayer") or false
end

local function isFirearm(wpn)
    local item = wpn and wpn.getScriptItem and wpn:getScriptItem()
    return item and item.isRanged and item:isRanged() or false
end

function D.onValidatedHit(atkr, targ, wpn, bonus)
    if not activeEntry(targ) or not isPlayer(atkr) or not activeEntry(atkr) then return false end
    local amount = D.pvpDamage(atkr, targ, wpn) + math.max(0, tonumber(bonus) or 0)
    return D.apply(targ, amount, "pvp", atkr)
end

function D.onWeaponHit(atkr, targ, wpn, damageSplit)
    if not activeEntry(targ) then return false end
    targ:setAvoidDamage(true)
    if isPlayer(atkr) then
        if isFirearm(wpn) then return true end
        if not activeEntry(atkr) then return false end
        local pvp = SandboxVars and SandboxVars.ParadiseZpvp or {}
        local bonus = targ.isCriticalHit and targ:isCriticalHit() and ZombRand(0, (tonumber(pvp.pvpDmgMult) or 0) + 1) or 0
        return D.apply(targ, D.pvpDamage(atkr, targ, wpn) + bonus, "pvp", atkr)
    end
    return D.apply(targ, tonumber(damageSplit) or 0, "weapon")
end

function D.reconcile(pl)
    local entry = activeEntry(pl)
    if not entry then return false end
    local key = entry.key
    local baseline = D.baselines[key]
    if not baseline or baseline.pl ~= pl then
        D.captureBaseline(pl)
        return false
    end
    local currentHealth = health(pl)
    local bd = bodyDamage(pl)
    local currentOverall = bd and bd.getOverallBodyHealth and tonumber(bd:getOverallBodyHealth()) or currentHealth
    local loss = math.max(0, baseline.health - currentHealth)
    if finite(baseline.overall) then loss = math.max(loss, baseline.overall - currentOverall) end
    local parts = copyParts(bd)
    for index, value in pairs(baseline.parts) do
        local current = parts[index]
        if finite(current) then loss = math.max(loss, value - current) end
    end
    if pl:isDead() then
        D.eliminate(pl, false, "death")
        return true
    end
    local restored = D.restore(pl)
    if loss > 0 then
        D.apply(pl, loss, "environment")
    elseif not restored then
        D.captureBaseline(pl)
    end
    return loss > 0
end

function D.onPlayerGetDamage(pl)
    return D.reconcile(pl)
end

function D.report(pl)
    local key = C.identityKey(pl)
    if not key or not activeEntry(pl) then return false end
    local now = getTimestampMs and getTimestampMs() or (tonumber(getTimestamp()) or 0) * 1000
    local last = D.reportAt[key] or 0
    if now - last < 250 then return false end
    D.reportAt[key] = now
    return D.reconcile(pl)
end

local function nearPoint(pl, point)
    if not point or not pl then return false end
    local dx, dy = pl:getX() - point.x, pl:getY() - point.y
    return dx * dx + dy * dy <= 2.25 and math.abs(pl:getZ() - point.z) < 0.1
end

function D.respawnReady(pl, args)
    local state = eventState()
    local key = C.identityKey(pl)
    local entry = state and key and state.participants and state.participants[key]
    if not state or state.phase ~= C.PHASES.LAUNCH or not entry or entry.returned == true or not entry.eliminated then return false end
    local token = type(args) == "table" and args.token or args
    if type(token) ~= "string" or token ~= entry.respawnToken then return false end
    if type(args) == "table" and tostring(args.eventId or "") ~= tostring(state.eventId) then return false end
    if (tonumber(getTimestamp()) or 0) < (tonumber(entry.respawnAt) or math.huge) then return false end
    if not entry.respawnPoint or not pl:isAlive() or not nearPoint(pl, entry.respawnPoint) then return false end
    entry.health = 100
    entry.maxHealth = 100
    entry.alive = true
    entry.eliminated = false
    entry.eliminatedAt = nil
    entry.respawnAt = nil
    entry.respawnToken = nil
    entry.respawnPoint = nil
    entry.eliminationSource = nil
    if C.Modes and C.Modes.onRespawn then C.Modes.onRespawn(entry) end
    D.captureBaseline(pl)
    saveEntry()
    return true
end

function D.onRallyArrive(pl, eventId, token)
    local state = eventState()
    local key = C.identityKey(pl)
    local entry = state and key and state.participants and state.participants[key]
    if not state or tostring(state.eventId) ~= tostring(eventId) or not entry
        or entry.respawnToken ~= token or entry.returnRequested == true then return false end
    entry.respawnPoint = { x = pl:getX(), y = pl:getY(), z = pl:getZ() }
    return D.respawnReady(pl, { eventId = eventId, token = token })
end

function D.tick()
    local state = eventState()
    if not state or state.phase ~= C.PHASES.LAUNCH then return false end
    local now = tonumber(getTimestamp()) or 0
    local changed = false
    for key, entry in pairs(state.participants or {}) do
        if entry.returned ~= true then
            local pl = onlinePlayer(key)
            if pl and not entry.eliminated then
                local last = D.reconciledAt[key] or 0
                if now - last >= D.RECONCILE_INTERVAL then
                    D.reconciledAt[key] = now
                    D.reconcile(pl)
                end
            elseif entry.eliminated and entry.respawnToken and now >= (tonumber(entry.respawnAt) or math.huge) then
                local point = entry.respawnPoint or (C.Zones and C.Zones.rallyPoint and C.Zones.rallyPoint(entry.rallyId))
                if point then
                    entry.respawnPoint = { x = point.x, y = point.y, z = point.z }
                    local last = D.sentAt[entry.respawnToken] or 0
                    if now - last >= D.RESEND_INTERVAL then
                        D.sentAt[entry.respawnToken] = now
                        if pl then
                            if pl:isAlive() then
                                local tp = ParadiseDev and ParadiseDev.TP
                                if tp and tp.teleportPlayer then
                                    local token = entry.respawnToken
                                    local accepted = tp.teleportPlayer(pl, point.x, point.y, point.z, function()
                                        D.onRallyArrive(pl, state.eventId, token)
                                    end, { recovery = true, eventRequiredZoneId = entry.rallyId })
                                    if accepted then changed = true end
                                end
                            else
                                sendServerCommand(pl, C.MODULE, "respawn", {
                                    eventId = state.eventId,
                                    token = entry.respawnToken,
                                    point = C.copyDeep(entry.respawnPoint),
                                })
                                changed = true
                            end
                        else
                            changed = true
                        end
                    end
                end
            end
        end
    end
    if C.Zones and C.Zones.retryReturns then C.Zones.retryReturns() end
    if changed then saveEntry() end
    return changed
end

function D.onPlayerDeath(pl)
    if not activeEntry(pl) then return false end
    D.eliminate(pl, false, "death")
    return true
end

Events.OnWeaponHitCharacter.Remove(D.onWeaponHit)
Events.OnWeaponHitCharacter.Add(D.onWeaponHit)
Events.OnPlayerGetDamage.Remove(D.onPlayerGetDamage)
Events.OnPlayerGetDamage.Add(D.onPlayerGetDamage)
Events.OnPlayerDeath.Remove(D.onPlayerDeath)
Events.OnPlayerDeath.Add(D.onPlayerDeath)
