if isClient and isClient() then return end
require "UnwrittenChroniclesSpecialEvents"

UnwrittenChroniclesSpecialEvents = UnwrittenChroniclesSpecialEvents or {}
UnwrittenChroniclesSpecialEvents.Modes = UnwrittenChroniclesSpecialEvents.Modes or {}
local M = UnwrittenChroniclesSpecialEvents.Modes
local C = UnwrittenChroniclesSpecialEvents

M.pendingPvp = M.pendingPvp or {}
M.creditedZombies = M.creditedZombies or {}
M.eventId = M.eventId or ""

local function currentState()
    local state = C.Server.getStore().state
    local eventId = tostring(state.eventId or "")
    if M.eventId ~= eventId then
        M.eventId = eventId
        M.pendingPvp = {}
        M.creditedZombies = {}
    end
    return state
end

local function now()
    return tonumber(C.now()) or 0
end

local function finishStamp(state)
    if state.phase == C.PHASES.END then return tonumber(state.phaseAt) or now() end
    return now()
end

local function onlinePlayer(key)
    if not key or not getOnlinePlayers then return nil end
    local online = getOnlinePlayers()
    for index = 0, online:size() - 1 do
        local pl = online:get(index)
        if C.identityKey(pl) == key then return pl end
    end
    return nil
end

local function activeEntry(state, key)
    local entry = state and state.participants and state.participants[key]
    if not entry or entry.returned == true or entry.eliminated == true or entry.alive ~= true then return nil end
    return entry
end

local function scoringState(state)
    return state and state.phase == C.PHASES.LAUNCH and state.finished ~= true and state.config ~= nil
end

local function slotTeam(state, entry)
    local slot = entry and entry.slotId and state.slots and state.slots[entry.slotId]
    return slot and tonumber(slot.team) or 0
end

function M.isFriendly(killerKey, victimKey)
    local state = currentState()
    if not state.config or state.config.mode ~= C.MODES.TEAM_BATTLE or killerKey == victimKey then return false end
    local killer = state.participants and state.participants[killerKey]
    local victim = state.participants and state.participants[victimKey]
    if not killer or not victim then return false end
    local team = slotTeam(state, killer)
    return team > 0 and team == slotTeam(state, victim)
end

local function persist()
    C.Server.save()
    C.Server.broadcast()
end

function M.recordPvpKill(killerKey, victimKey)
    local state = currentState()
    if not scoringState(state) or not killerKey or not victimKey or killerKey == victimKey then return false end
    if M.pendingPvp[victimKey] then return false end
    local killer = activeEntry(state, killerKey)
    local victim = activeEntry(state, victimKey)
    if not killer or not victim or M.isFriendly(killerKey, victimKey) then return false end
    if not onlinePlayer(killerKey) or not onlinePlayer(victimKey) then return false end
    M.pendingPvp[victimKey] = killerKey
    killer.kills = (tonumber(killer.kills) or 0) + 1
    killer.pvpKills = (tonumber(killer.pvpKills) or 0) + 1
    killer.score = (tonumber(killer.score) or 0) + 1
    persist()
    return true
end

function M.recordZombieKill(killerKey)
    local state = currentState()
    local mode = state.config and state.config.mode
    if not scoringState(state) or (mode ~= C.MODES.HIGHEST_ZED_KILLS and mode ~= C.MODES.LAST_MAN_STANDING) then return false end
    local entry = activeEntry(state, killerKey)
    if not entry or not onlinePlayer(killerKey) then return false end
    entry.kills = (tonumber(entry.kills) or 0) + 1
    entry.zombieKills = (tonumber(entry.zombieKills) or 0) + 1
    entry.score = (tonumber(entry.score) or 0) + 1
    persist()
    return true
end

local function survivalStart(state, entry)
    local startedAt = tonumber(state.startedAt) or now()
    local joinedAt = tonumber(entry.joinedAt) or startedAt
    return math.max(startedAt, joinedAt)
end

local function ensureSurvival(state, entry)
    entry.joinedAt = tonumber(entry.joinedAt) or survivalStart(state, entry)
    entry.survivalSeconds = math.max(0, tonumber(entry.survivalSeconds) or 0)
end

local function survivalValue(state, entry, stamp)
    ensureSurvival(state, entry)
    local seconds = entry.survivalSeconds
    local anchor = tonumber(entry.survivalAnchor)
    if anchor then
        seconds = seconds + math.max(0, stamp - anchor)
    elseif entry.survivalFinalized ~= true then
        local endStamp = tonumber(entry.eliminatedAt) or tonumber(entry.returnedAt) or stamp
        seconds = seconds + math.max(0, endStamp - survivalStart(state, entry))
    end
    return seconds
end

local function freezeSurvival(state, entry, stamp)
    ensureSurvival(state, entry)
    entry.survivalSeconds = survivalValue(state, entry, stamp)
    entry.survivalAnchor = nil
    entry.survivalFinalized = true
end

local function syncSurvival(state, stamp)
    if state.config.mode ~= C.MODES.LAST_MAN_STANDING or state.phase ~= C.PHASES.LAUNCH then return false end
    local changed = false
    for _, entry in pairs(state.participants or {}) do
        if entry.returned ~= true and entry.eliminated ~= true and entry.alive == true then
            ensureSurvival(state, entry)
            local start = math.min(stamp, survivalStart(state, entry))
            local anchor = tonumber(entry.survivalAnchor)
            if not anchor or anchor < start then
                entry.survivalAnchor = start
                changed = true
            end
        end
    end
    return changed
end

function M.onElimination(pl, source, entry)
    local state = currentState()
    entry = entry or (pl and state.participants and state.participants[C.identityKey(pl)])
    if not entry then return false end
    M.pendingPvp[entry.key] = nil
    if not state.config or state.config.mode ~= C.MODES.LAST_MAN_STANDING then return false end
    local stamp = now()
    entry.eliminatedAt = tonumber(entry.eliminatedAt) or stamp
    freezeSurvival(state, entry, entry.eliminatedAt)
    return true
end

function M.onRespawn(entry)
    local state = currentState()
    if not entry then return false end
    M.pendingPvp[entry.key] = nil
    if not state.config or state.config.mode ~= C.MODES.LAST_MAN_STANDING then return false end
    if state.phase ~= C.PHASES.LAUNCH or entry.returned == true or entry.eliminated == true or entry.alive ~= true then return false end
    ensureSurvival(state, entry)
    entry.eliminatedAt = nil
    entry.survivalFinalized = nil
    entry.survivalAnchor = now()
    return true
end

function M.winners()
    local state = currentState()
    local mode = state.config and state.config.mode
    local winners = {}
    if mode == C.MODES.TEAM_BATTLE then
        local teamScores, bestTeam = {}, nil
        for _, entry in pairs(state.participants or {}) do
            local team = slotTeam(state, entry)
            if team > 0 then
                teamScores[team] = (teamScores[team] or 0) + (tonumber(entry.pvpKills) or 0)
                if not bestTeam or teamScores[team] > bestTeam then bestTeam = teamScores[team] end
            end
        end
        if bestTeam then
            for key, entry in pairs(state.participants or {}) do
                local team = slotTeam(state, entry)
                if team > 0 and teamScores[team] == bestTeam then winners[#winners + 1] = key end
            end
        end
    elseif mode == C.MODES.HIGHEST_PVP_KILLS or mode == C.MODES.HIGHEST_ZED_KILLS then
        local field = mode == C.MODES.HIGHEST_PVP_KILLS and "pvpKills" or "zombieKills"
        local best = -1
        for _, entry in pairs(state.participants or {}) do
            local score = tonumber(entry[field]) or 0
            if score > best then best = score end
        end
        if best >= 0 then
            for key, entry in pairs(state.participants or {}) do
                if (tonumber(entry[field]) or 0) == best then winners[#winners + 1] = key end
            end
        end
    elseif mode == C.MODES.LAST_MAN_STANDING then
        local stamp = finishStamp(state)
        local bestSurvival, bestZombies = -1, -1
        for _, entry in pairs(state.participants or {}) do
            local survival = survivalValue(state, entry, stamp)
            local zombies = tonumber(entry.zombieKills) or 0
            if survival > bestSurvival or (survival == bestSurvival and zombies > bestZombies) then
                bestSurvival, bestZombies = survival, zombies
            end
        end
        if bestSurvival >= 0 then
            for key, entry in pairs(state.participants or {}) do
                if survivalValue(state, entry, stamp) == bestSurvival
                    and (tonumber(entry.zombieKills) or 0) == bestZombies then
                    winners[#winners + 1] = key
                end
            end
        end
    end
    table.sort(winners)
    return winners
end

function M.finish()
    local state = currentState()
    if state.finished == true or (state.phase ~= C.PHASES.LAUNCH and state.phase ~= C.PHASES.END) then return false end
    if state.config and state.config.mode == C.MODES.LAST_MAN_STANDING then
        local stamp = finishStamp(state)
        for _, entry in pairs(state.participants or {}) do freezeSurvival(state, entry, stamp) end
    end
    state.winners = M.winners()
    state.finished = true
    M.pendingPvp = {}
    M.creditedZombies = {}
    persist()
    return true
end

function M.tick()
    local state = currentState()
    if not scoringState(state) then return false end
    local changed = syncSurvival(state, now())
    if state.config.mode == C.MODES.LAST_MAN_STANDING then
        local active, respawning = 0, 0
        for _, entry in pairs(state.participants or {}) do
            if entry.returned ~= true then
                if entry.eliminated ~= true then
                    active = active + 1
                elseif entry.returnRequested ~= true and entry.respawnToken ~= nil and entry.respawnPoint ~= nil then
                    respawning = respawning + 1
                end
            end
        end
        if active <= 1 and respawning == 0 then
            C.Server.transitionSystem(C.PHASES.END)
            return true
        end
    end
    if changed then persist() end
    return changed
end

function M.onZombieDead(zed)
    local state = currentState()
    local mode = state.config and state.config.mode
    if not scoringState(state) or (mode ~= C.MODES.HIGHEST_ZED_KILLS and mode ~= C.MODES.LAST_MAN_STANDING) then return false end
    if not zed or not zed.getAttackedBy or M.creditedZombies[zed] then return false end
    local killer = zed:getAttackedBy()
    if not killer or not instanceof or not instanceof(killer, "IsoPlayer") then return false end
    local key = C.identityKey(killer)
    if not M.recordZombieKill(key) then return false end
    M.creditedZombies[zed] = true
    return true
end
Events.OnZombieDead.Remove(M.onZombieDead)
Events.OnZombieDead.Add(M.onZombieDead)
