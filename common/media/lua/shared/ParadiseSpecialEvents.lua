ParadiseSpecialEvents = ParadiseSpecialEvents or {}
local S = ParadiseSpecialEvents

S.MODULE = "ParadiseSpecialEvents"
S.STORE_NAME = "ParadiseSpecialEvents"
S.SCHEMA = 1
S.PHASES = { SETUP = "setup", ENLIST = "enlist", LOBBY = "lobby", LAUNCH = "launch", END = "end" }
S.MODES = {
    TEAM_BATTLE = "team_battle",
    HIGHEST_PVP_KILLS = "highest_pvp_kills",
    LAST_MAN_STANDING = "last_man_standing",
    HIGHEST_ZED_KILLS = "highest_zed_kills",
}
S.MODE_SET = {}
for _, mode in pairs(S.MODES) do S.MODE_SET[mode] = true end
S.MESSAGES = {
    INVALID_TITLE = "IGUI_ParadiseSE_InvalidTitle",
    UNSUPPORTED_MODE = "IGUI_ParadiseSE_UnsupportedMode",
    INVALID_TEAM_SIZE = "IGUI_ParadiseSE_InvalidTeamSize",
    INVALID_REWARD_ACCOUNT = "IGUI_ParadiseSE_InvalidRewardAccount",
    REQUIRES_PVP = "IGUI_ParadiseSE_RequiresPvP",
    SLOT_UNAVAILABLE = "IGUI_ParadiseSE_SlotUnavailable",
    JOINED_EVENT = "IGUI_ParadiseSE_JoinedEvent",
    NO_REGISTRATION = "IGUI_ParadiseSE_NoRegistration",
    TRANSFER_PENDING = "IGUI_ParadiseSE_TransferPending",
    LATE_JOIN_DISABLED = "IGUI_ParadiseSE_LateJoinDisabled",
    TELEPORT_NOT_READY = "IGUI_ParadiseSE_TeleportNotReady",
    DEPARTURE_NOT_READY = "IGUI_ParadiseSE_DepartureNotReady",
    PERMISSIONS_NOT_READY = "IGUI_ParadiseSE_PermissionsNotReady",
    NO_RALLY_DESTINATION = "IGUI_ParadiseSE_NoRallyDestination",
    RALLY_TRANSFER_REJECTED = "IGUI_ParadiseSE_RallyTransferRejected",
}

function S.copyDeep(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, child in pairs(value) do copy[S.copyDeep(key)] = S.copyDeep(child) end
    return copy
end

function S.defaultConfig()
    return {
        title = "Paradise Special Event",
        mode = S.MODES.TEAM_BATTLE,
        teamSize = 2,
        playerSlots = 8,
        reminder = "",
        duration = 0,
        specialDuration = 0,
        permaDeath = false,
        pvpOnly = false,
        allowLateJoin = false,
        respawn = true,
        slotsOpen = false,
        schedule = { enlist = 0, lobby = 0, launch = 0 },
        participationItems = {},
        winnerItems = {},
        participationCoins = { jimoleon = 0, paradisium = 0 },
        winnerCoins = { jimoleon = 0, paradisium = 0 },
        coinAccountId = "server",
        announcements = {
            enlist = "\"$title\" enlistment is now open",
            lobby = "\"$title\" lobby is now open",
            launch = "\"$title\" has begun",
            finish = "\"$title\" has ended",
        },
    }
end

function S.newState()
    return {
        schema = S.SCHEMA,
        eventId = "",
        phase = S.PHASES.SETUP,
        config = S.defaultConfig(),
        lobby = {},
        slots = {},
        participants = {},
        winners = {},
        startedAt = 0,
        phaseAt = 0,
        endsAt = 0,
        launchCountdown = 0,
        finished = false,
        returnPending = 0,
        rewardLedger = {},
        schedulerAt = 0,
        revision = 0,
        pendingPhase = false,
        nextTransitionAt = 0,
        lastReminderAt = 0,
        rewardRetryAt = 0,
    }
end

function S.identityKey(pl)
    if not pl then return nil end
    if getSteamModeActive and getSteamModeActive() and pl.getSteamID then
        local id = tostring(pl:getSteamID() or "")
        if id ~= "" and id ~= "0" then return id end
    end
    local user = pl.getUsername and tostring(pl:getUsername() or "") or ""
    return user ~= "" and string.lower(user) or nil
end

function S.isParticipant(pl)
    if not ModData or not ModData.get then return false end
    local store = ModData.get(S.STORE_NAME)
    local state = store and store.state
    local key = S.identityKey(pl)
    local entry = state and key and state.participants and state.participants[key]
    return entry ~= nil and entry.returned ~= true
end

function S.activeParticipantCount(state)
    local count = 0
    for _, entry in pairs(state and state.participants or {}) do
        if entry.returned ~= true then count = count + 1 end
    end
    return count
end

local function normalizeItems(input)
    local items = {}
    if type(input) ~= "table" then return items end
    for _, entry in pairs(input) do
        if type(entry) == "table" and type(entry.data) == "table" then
            local fullType = tostring(entry.data.fullType or ""):gsub("^%s+", ""):gsub("%s+$", "")
            local qty = math.floor(tonumber(entry.qty) or 0)
            if fullType:match("^[%a_][%w_]*%.[%a_][%w_]*$") and qty > 0 and qty <= 10000 then
                items[#items + 1] = { data = { fullType = fullType }, qty = qty }
            end
        end
    end
    return items
end

local function normalizeCoins(input, currency)
    if type(input) ~= "table" then return 0 end
    return math.max(0, math.floor(tonumber(input[currency]) or 0))
end

function S.normalizeConfig(input)
    input = type(input) == "table" and input or {}
    local cfg = S.defaultConfig()
    cfg.title = tostring(input.title or cfg.title):gsub("^%s+", ""):gsub("%s+$", "")
    if #cfg.title == 0 or #cfg.title > 80 then return nil, S.MESSAGES.INVALID_TITLE end
    cfg.mode = tostring(input.mode or cfg.mode)
    if not S.MODE_SET[cfg.mode] then return nil, S.MESSAGES.UNSUPPORTED_MODE end
    cfg.teamSize = math.floor(tonumber(input.teamSize) or 2)
    if cfg.teamSize ~= 2 and cfg.teamSize ~= 3 and cfg.teamSize ~= 5 then return nil, S.MESSAGES.INVALID_TEAM_SIZE end
    cfg.playerSlots = math.max(1, math.min(64, math.floor(tonumber(input.playerSlots) or 8)))
    cfg.reminder = tostring(input.reminder or "")
    cfg.duration = math.max(0, math.floor(tonumber(input.duration) or 0))
    cfg.specialDuration = math.max(0, math.floor(tonumber(input.specialDuration) or 0))
    cfg.permaDeath = input.permaDeath == true
    cfg.pvpOnly = input.pvpOnly == true
    cfg.allowLateJoin = input.allowLateJoin == true
    cfg.respawn = input.respawn ~= false
    cfg.slotsOpen = input.slotsOpen == true
    local schedule = type(input.schedule) == "table" and input.schedule or {}
    for _, phase in ipairs({ "enlist", "lobby", "launch" }) do
        cfg.schedule[phase] = math.max(0, math.floor(tonumber(schedule[phase]) or 0))
    end
    cfg.participationItems = normalizeItems(input.participationItems)
    cfg.winnerItems = normalizeItems(input.winnerItems)
    cfg.participationCoins = {
        jimoleon = normalizeCoins(input.participationCoins, "jimoleon"),
        paradisium = normalizeCoins(input.participationCoins, "paradisium"),
    }
    cfg.winnerCoins = {
        jimoleon = normalizeCoins(input.winnerCoins, "jimoleon"),
        paradisium = normalizeCoins(input.winnerCoins, "paradisium"),
    }
    cfg.coinAccountId = tostring(input.coinAccountId or "server"):gsub("^%s+", ""):gsub("%s+$", "")
    if #cfg.coinAccountId == 0 or #cfg.coinAccountId > 128 then return nil, S.MESSAGES.INVALID_REWARD_ACCOUNT end
    local defaults = S.defaultConfig().announcements
    local announcements = type(input.announcements) == "table" and input.announcements or {}
    for _, key in ipairs({ "enlist", "lobby", "launch", "finish" }) do
        cfg.announcements[key] = tostring(announcements[key] or defaults[key])
    end
    return cfg
end

function S.snapshot(state, viewerKey, isAdmin)
    local snap = {
        eventId = state.eventId,
        revision = state.revision or 0,
        phase = state.phase,
        config = S.copyDeep(state.config),
        slots = S.copyDeep(state.slots or {}),
        lobby = {},
        participants = {},
        winners = S.copyDeep(state.winners or {}),
        startedAt = state.startedAt,
        phaseAt = state.phaseAt,
        endsAt = state.endsAt,
        launchCountdown = state.launchCountdown,
        pendingPhase = state.pendingPhase or nil,
        nextTransitionAt = state.nextTransitionAt or 0,
        isAdmin = isAdmin == true,
        viewerKey = viewerKey,
    }
    for key, entry in pairs(state.lobby or {}) do
        local visible = isAdmin == true or key == viewerKey
        snap.lobby[#snap.lobby + 1] = {
            key = key,
            username = entry.username,
            slotId = visible and entry.slotId or nil,
            late = visible and entry.late == true or nil,
        }
    end
    for key, entry in pairs(state.participants or {}) do
        if entry.returned ~= true then
            snap.participants[#snap.participants + 1] = {
                key = key,
                username = entry.username,
                slotId = entry.slotId,
                health = entry.health,
                alive = entry.alive,
                score = entry.score,
                eliminated = entry.eliminated == true,
                respawnAt = entry.respawnAt,
                respawnToken = key == viewerKey and entry.respawnToken or nil,
                respawnPoint = key == viewerKey and S.copyDeep(entry.respawnPoint) or nil,
                returnToken = key == viewerKey and entry.returnToken or nil,
            }
        end
    end
    for _, slot in ipairs(snap.slots) do slot.occupant = nil end
    for _, entry in pairs(state.lobby or {}) do
        local slot = entry.slotId and snap.slots[entry.slotId]
        if slot then slot.occupant = entry.username; slot.reserved = true end
    end
    for _, entry in pairs(state.participants or {}) do
        local slot = entry.slotId and snap.slots[entry.slotId]
        if entry.returned ~= true and slot then slot.occupant = entry.username; slot.reserved = false end
    end
    if isAdmin then
        snap.pendingRewardLedgers = {}
        for _, ledger in pairs(state.rewardLedger or {}) do
            if ledger.status ~= "paid" then
                local cfg = ledger.config or {}
                snap.pendingRewardLedgers[#snap.pendingRewardLedgers + 1] = {
                    eventId = ledger.eventId,
                    title = cfg.title,
                    status = ledger.status,
                    reason = ledger.reason,
                }
            end
        end
        table.sort(snap.pendingRewardLedgers, function(a, b) return tostring(a.eventId) < tostring(b.eventId) end)
    else
        snap.config.coinAccountId = "server"
        snap.config.announcements = nil
    end
    return snap
end
