UnwrittenChroniclesSpecialEvents = UnwrittenChroniclesSpecialEvents or {}
local S = UnwrittenChroniclesSpecialEvents

S.MODULE = "UnwrittenChroniclesSpecialEvents"
S.STORE_NAME = "UnwrittenChroniclesSpecialEvents"
S.SCHEMA = 1
S.idSequence = tonumber(S.idSequence) or 0
S.PHASES = { SETUP = "setup", ENLIST = "enlist", LOBBY = "lobby", LAUNCH = "launch", END = "end" }
S.MODES = {
    TEAM_BATTLE = "team_battle",
    CAPTURE_THE_FLAG = "capture_the_flag",
    HIGHEST_PVP_KILLS = "highest_pvp_kills",
    MANHUNT = "manhunt",
    BATTLE_ROYALE = "battle_royale",
    LAST_MAN_STANDING = "last_man_standing",
    HIGHEST_ZED_KILLS = "highest_zed_kills",
    ITEM_RETRIEVAL = "item_retrieval",
    PROTECT_VIP = "protect_vip",
    KING_OF_THE_HILL = "king_of_the_hill",
    REACH_DESTINATION = "reach_destination",
    EXTRACTION = "extraction",
    ITEM_COLLECTION = "item_collection",
}
S.MODE_SET = {}
for _, mode in pairs(S.MODES) do S.MODE_SET[mode] = true end
S.PLAYABLE_MODE_SET = {
    [S.MODES.TEAM_BATTLE] = true,
    [S.MODES.HIGHEST_PVP_KILLS] = true,
    [S.MODES.LAST_MAN_STANDING] = true,
    [S.MODES.HIGHEST_ZED_KILLS] = true,
}
function S.isPlayableMode(mode)
    return S.PLAYABLE_MODE_SET[mode] == true
end
function S.now()
    local stamp = getTimestamp
    if type(stamp) == "function" then
        local ok, value = pcall(stamp)
        if ok then
            local now = tonumber(value)
            if now then return now end
        end
    end
    local clock = os and os.time
    if type(clock) == "function" then
        local ok, value = pcall(clock)
        if ok then
            local now = tonumber(value)
            if now then return now end
        end
    end
    return 0
end
function S.nowMs()
    local stamp = getTimestampMs
    if type(stamp) == "function" then
        local ok, value = pcall(stamp)
        if ok then
            local now = tonumber(value)
            if now then return now end
        end
    end
    return S.now() * 1000
end
function S.newEventId()
    S.idSequence = S.idSequence + 1
    return tostring(S.now()) .. "-" .. tostring(S.idSequence)
end
S.MESSAGES = {
    INVALID_TITLE = "IGUI_UnwrittenChroniclesSE_InvalidTitle",
    UNSUPPORTED_MODE = "IGUI_UnwrittenChroniclesSE_UnsupportedMode",
    INVALID_TEAM_SIZE = "IGUI_UnwrittenChroniclesSE_InvalidTeamSize",
    INVALID_REWARD_ACCOUNT = "IGUI_UnwrittenChroniclesSE_InvalidRewardAccount",
    REQUIRES_PVP = "IGUI_UnwrittenChroniclesSE_RequiresPvP",
    SLOT_UNAVAILABLE = "IGUI_UnwrittenChroniclesSE_SlotUnavailable",
    JOINED_EVENT = "IGUI_UnwrittenChroniclesSE_JoinedEvent",
    NO_REGISTRATION = "IGUI_UnwrittenChroniclesSE_NoRegistration",
    TRANSFER_PENDING = "IGUI_UnwrittenChroniclesSE_TransferPending",
    LATE_JOIN_DISABLED = "IGUI_UnwrittenChroniclesSE_LateJoinDisabled",
    TELEPORT_NOT_READY = "IGUI_UnwrittenChroniclesSE_TeleportNotReady",
    DEPARTURE_NOT_READY = "IGUI_UnwrittenChroniclesSE_DepartureNotReady",
    PERMISSIONS_NOT_READY = "IGUI_UnwrittenChroniclesSE_PermissionsNotReady",
    NO_RALLY_DESTINATION = "IGUI_UnwrittenChroniclesSE_NoRallyDestination",
    RALLY_TRANSFER_REJECTED = "IGUI_UnwrittenChroniclesSE_RallyTransferRejected",
    MODE_NOT_PLAYABLE = "IGUI_UnwrittenChroniclesSE_ModeNotPlayable",
    STALE_EVENT = "IGUI_UnwrittenChroniclesSE_StaleEvent",
    INVALID_OBJECTIVES = "IGUI_UnwrittenChroniclesSE_InvalidObjectives",
}

function S.copyDeep(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, child in pairs(value) do copy[S.copyDeep(key)] = S.copyDeep(child) end
    return copy
end

function S.defaultConfig()
    return {
        title = "UnwrittenChronicles Special Event",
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
        participationCoins = { unbux = 0, survivorvoucher = 0 },
        winnerCoins = { unbux = 0, survivorvoucher = 0 },
        sourceAccountId = "server",
        announcements = {
            enlist = "\"$title\" enlistment is now open",
            lobby = "\"$title\" lobby is now open",
            launch = "\"$title\" has begun",
            finish = "\"$title\" has ended",
        },
    }
end

function S.defaultObjectives()
    return {
        hillArea = nil,
        checkpoints = {},
        teamOneRally = "random",
        teamTwoRally = "random",
        vipSlot = 0,
        extractionRally = "random",
        captureLimit = 3,
        laps = 1,
        objectiveItems = {},
    }
end

function S.newState()
    return {
        schema = S.SCHEMA,
        eventId = "",
        phase = S.PHASES.SETUP,
        config = S.defaultConfig(),
        objectives = S.defaultObjectives(),
        lobby = {},
        slots = {},
        participants = {},
        winners = {},
        startedAt = 0,
        phaseAt = 0,
        endsAt = 0,
        launchCountdown = 0,
        finished = false,
        abortRequested = false,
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

local function objectivePoint(input)
    if type(input) ~= "table" then return nil end
    local x, y, z = input.x, input.y, input.z
    if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number"
        or x ~= x or y ~= y or z ~= z or x == math.huge or x == -math.huge
        or y == math.huge or y == -math.huge or z == math.huge or z == -math.huge then return nil end
    if math.abs(x) >= 10000000 or math.abs(y) >= 10000000 then return nil end
    if z ~= math.floor(z) or z < -32 or z >= 32 then return nil end
    return { x = math.floor(x), y = math.floor(y), z = z }
end

local function objectiveArea(input)
    if type(input) ~= "table" then return nil end
    local first = objectivePoint({ x = input.x1, y = input.y1, z = input.z1 })
    local second = objectivePoint({ x = input.x2, y = input.y2, z = input.z2 })
    if not first or not second then return nil end
    return { x1 = first.x, y1 = first.y, z1 = first.z, x2 = second.x, y2 = second.y, z2 = second.z }
end

local function objectiveRally(input, default)
    local value = tostring(input or default):gsub("^%s+", ""):gsub("%s+$", "")
    if value == "" then return default end
    if #value > 128 then return nil end
    return value
end

local function boundedObjectiveInteger(input, default, minimum, maximum)
    local value = math.floor(tonumber(input) or default)
    return math.max(minimum, math.min(maximum, value))
end

function S.normalizeObjectives(mode, input)
    if not S.MODE_SET[mode] then return nil, S.MESSAGES.UNSUPPORTED_MODE end
    input = type(input) == "table" and input or {}
    local objectives = {}
    if mode == S.MODES.CAPTURE_THE_FLAG then
        objectives.teamOneRally = objectiveRally(input.teamOneRally, "random")
        objectives.teamTwoRally = objectiveRally(input.teamTwoRally, "random")
        objectives.captureLimit = boundedObjectiveInteger(input.captureLimit, 3, 1, 99)
        if not objectives.teamOneRally or not objectives.teamTwoRally then return nil, S.MESSAGES.INVALID_OBJECTIVES end
    elseif mode == S.MODES.MANHUNT then
        objectives.vipSlot = boundedObjectiveInteger(input.vipSlot, 0, 0, 64)
    elseif mode == S.MODES.PROTECT_VIP then
        objectives.vipSlot = boundedObjectiveInteger(input.vipSlot, 0, 0, 64)
        objectives.extractionRally = objectiveRally(input.extractionRally, "random")
        if not objectives.extractionRally then return nil, S.MESSAGES.INVALID_OBJECTIVES end
    elseif mode == S.MODES.KING_OF_THE_HILL then
        if input.hillArea ~= nil then
            objectives.hillArea = objectiveArea(input.hillArea)
            if not objectives.hillArea then return nil, S.MESSAGES.INVALID_OBJECTIVES end
        end
    elseif mode == S.MODES.REACH_DESTINATION then
        objectives.checkpoints = {}
        if type(input.checkpoints) == "table" then
            for _, raw in ipairs(input.checkpoints) do
                local point = objectivePoint(raw)
                if not point or #objectives.checkpoints >= 64 then return nil, S.MESSAGES.INVALID_OBJECTIVES end
                objectives.checkpoints[#objectives.checkpoints + 1] = point
            end
        end
        objectives.laps = boundedObjectiveInteger(input.laps, 1, 1, 100)
    elseif mode == S.MODES.EXTRACTION then
        objectives.extractionRally = objectiveRally(input.extractionRally, "random")
        if not objectives.extractionRally then return nil, S.MESSAGES.INVALID_OBJECTIVES end
    elseif mode == S.MODES.ITEM_RETRIEVAL or mode == S.MODES.ITEM_COLLECTION then
        objectives.objectiveItems = normalizeItems(input.objectiveItems)
    end
    return objectives
end

local function normalizeCoins(input, currency)
    if type(input) ~= "table" then return 0 end
    return math.max(0, math.floor(tonumber(input[currency]) or 0))
end

function S.rewardTotals(config, recipients, winners)
    config = type(config) == "table" and config or {}
    recipients = math.max(0, math.floor(tonumber(recipients) or 0))
    winners = math.max(0, math.floor(tonumber(winners) or 0))
    local totals = {}
    for _, currency in ipairs({ "unbux", "survivorvoucher" }) do
        local participation = normalizeCoins(config.participationCoins, currency)
        local winner = normalizeCoins(config.winnerCoins, currency)
        totals[currency] = participation * recipients + winner * winners
    end
    return totals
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
        unbux = normalizeCoins(input.participationCoins, "unbux"),
        survivorvoucher = normalizeCoins(input.participationCoins, "survivorvoucher"),
    }
    cfg.winnerCoins = {
        unbux = normalizeCoins(input.winnerCoins, "unbux"),
        survivorvoucher = normalizeCoins(input.winnerCoins, "survivorvoucher"),
    }
    local sourceAccountId
    if input.sourceAccountId ~= nil then
        sourceAccountId = input.sourceAccountId
    elseif input.coinAccountId ~= nil then
        sourceAccountId = input.coinAccountId
    else
        sourceAccountId = UnwrittenChroniclesEconomy.serverAccountId
    end
    cfg.sourceAccountId = UnwrittenChroniclesEconomy.normalizeSourceAccountId(sourceAccountId)
    if not cfg.sourceAccountId then return nil, S.MESSAGES.INVALID_REWARD_ACCOUNT end
    local defaults = S.defaultConfig().announcements
    local announcements = type(input.announcements) == "table" and input.announcements or {}
    for _, key in ipairs({ "enlist", "lobby", "launch", "finish" }) do
        cfg.announcements[key] = tostring(announcements[key] or defaults[key])
    end
    return cfg
end

local function rewardSummary(state)
    local recipients = 0
    for _ in pairs(state.participants or {}) do recipients = recipients + 1 end
    local winners = {}
    for _, key in ipairs(state.winners or {}) do
        key = tostring(key or "")
        if state.participants and state.participants[key] then winners[key] = true end
    end
    local winnerCount = 0
    for _ in pairs(winners) do winnerCount = winnerCount + 1 end
    local capacity = #(state.slots or {})
    if capacity == 0 then capacity = recipients end
    local current = S.rewardTotals(state.config, recipients, winnerCount)
    local currentRemaining = S.copyDeep(current)
    local ledger = state.rewardLedger and state.rewardLedger[state.eventId]
    if ledger then
        for currency in pairs(currentRemaining) do
            if ledger.debited and ledger.debited[currency] == true then currentRemaining[currency] = 0 end
        end
    end
    return {
        maximum = S.rewardTotals(state.config, capacity, capacity),
        current = current,
        currentRemaining = currentRemaining,
        recipients = recipients,
        winners = winnerCount,
    }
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
        snap.playableMode = S.isPlayableMode(state.config.mode)
        snap.objectives = S.copyDeep(state.objectives or S.defaultObjectives())
        snap.rewardSummary = rewardSummary(state)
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
        snap.config.sourceAccountId = "server"
        snap.config.coinAccountId = nil
        snap.config.announcements = nil
    end
    return snap
end
