if isClient and isClient() then return end

require "UnwrittenChroniclesSpecialEvents"
require "UnwrittenChroniclesSpecialEvents_Zones"
require "UnwrittenChroniclesSpecialEvents_Damage"
require "UnwrittenChroniclesSpecialEvents_Modes"
require "UnwrittenChroniclesSpecialEvents_Rewards"

UnwrittenChroniclesSpecialEvents = UnwrittenChroniclesSpecialEvents or {}
UnwrittenChroniclesSpecialEvents.Server = UnwrittenChroniclesSpecialEvents.Server or {}
local S = UnwrittenChroniclesSpecialEvents.Server
local C = UnwrittenChroniclesSpecialEvents

function S.getStore()
    local store = ModData.getOrCreate(C.STORE_NAME)
    store.state = store.state or C.newState()
    store.state.schema = C.SCHEMA
    store.state.config = C.normalizeConfig(store.state.config) or C.defaultConfig()
    store.state.objectives = C.normalizeObjectives(store.state.config.mode, store.state.objectives) or C.defaultObjectives()
    store.state.lobby = store.state.lobby or {}
    store.state.slots = store.state.slots or {}
    store.state.participants = store.state.participants or {}
    store.state.returnPending = math.max(0, tonumber(store.state.returnPending) or 0)
    store.state.winners = store.state.winners or {}
    store.state.rewardLedger = store.state.rewardLedger or {}
    store.state.schedulerAt = tonumber(store.state.schedulerAt) or 0
    store.state.revision = tonumber(store.state.revision) or 0
    store.state.rewardRetryAt = tonumber(store.state.rewardRetryAt) or 0
    if not store.state.eventId or store.state.eventId == "" then
        store.state.eventId = C.newEventId()
    end
    return store
end

function S.copyReturn(point)
    if not point then return nil end
    local x, y, z = tonumber(point.x), tonumber(point.y), tonumber(point.z)
    if not x or not y then return nil end
    return { x = x, y = y, z = z or 0 }
end

local function validRecoveryPoint(point)
    if type(point) ~= "table" then return false end
    local x, y, z = point.x, point.y, point.z
    return type(x) == "number" and type(y) == "number" and type(z) == "number"
        and x == x and y == y and z == z and math.abs(x) < 10000000 and math.abs(y) < 10000000
        and z == math.floor(z) and z >= -32 and z < 32
end

function S.save()
    local state = S.getStore().state
    state.revision = state.revision + 1
    if ModData.transmit then ModData.transmit(C.STORE_NAME) end
end

function S.publish(pl)
    if not pl then return end
    local state = S.getStore().state
    local key = C.identityKey(pl)
    local isAdmin = UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) == true
    local snap = C.snapshot(state, key, isAdmin)
    snap.viewerEligible, snap.viewerBlocked = S.eligibility(pl, state)
    if isAdmin then
        snap.rallyZones = {}
        for _, zone in ipairs(UnwrittenChroniclesSpecialEvents.Zones.rallyZones()) do
            snap.rallyZones[#snap.rallyZones + 1] = { id = zone.id, name = zone.name }
        end
    end
    sendServerCommand(pl, C.MODULE, "state", snap)
end

function S.broadcast()
    local online = getOnlinePlayers()
    for i = 0, online:size() - 1 do S.publish(online:get(i)) end
end

function S.reply(pl, ok, message)
    sendServerCommand(pl, C.MODULE, "result", { ok = ok == true, message = tostring(message or "") })
end

function S.isAdmin(pl)
    return UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) == true
end

function S.eligibility(pl, state)
    state = state or S.getStore().state
    if state.config.pvpOnly and UnwrittenChroniclesDev and UnwrittenChroniclesDev.LifeProfilesServer
        and UnwrittenChroniclesDev.LifeProfilesServer.getPvEContext then
        local context = UnwrittenChroniclesDev.LifeProfilesServer.getPvEContext(pl)
        if context and context.pve == true then return false, C.MESSAGES.REQUIRES_PVP end
    end
    return true, nil
end

function S.buildSlots()
    local state = S.getStore().state
    state.slots = {}
    local teamSize = state.config.teamSize
    local teamMode = state.config.mode == C.MODES.TEAM_BATTLE or state.config.mode == C.MODES.CAPTURE_THE_FLAG
    local count = teamMode and teamSize * 2 or state.config.playerSlots
    for index = 1, count do
        state.slots[#state.slots + 1] = {
            id = index,
            team = teamMode and (index <= teamSize and 1 or 2) or 0,
            rallyId = "random",
            open = state.config.slotsOpen,
            occupant = nil,
        }
    end
end

function S.setConfig(pl, args)
    if not S.isAdmin(pl) then return false end
    local state = S.getStore().state
    if state.phase ~= C.PHASES.SETUP then return false end
    local cfg, err = C.normalizeConfig(args)
    if not cfg then S.reply(pl, false, err); return false end
    local previousMode = state.config.mode
    state.config = cfg
    if previousMode ~= cfg.mode then state.objectives = C.defaultObjectives() end
    S.buildSlots()
    S.save()
    S.broadcast()
    return true
end

function S.setObjectives(pl, args)
    if not S.isAdmin(pl) then return false end
    local state = S.getStore().state
    if state.phase ~= C.PHASES.SETUP then return false end
    args = type(args) == "table" and args or {}
    if tostring(args.eventId or "") ~= tostring(state.eventId) then
        S.reply(pl, false, C.MESSAGES.STALE_EVENT)
        return false
    end
    if tostring(args.mode or "") ~= tostring(state.config.mode) then
        S.reply(pl, false, C.MESSAGES.INVALID_OBJECTIVES)
        return false
    end
    local objectives, err = C.normalizeObjectives(state.config.mode, args.objectives)
    if not objectives then S.reply(pl, false, err or C.MESSAGES.INVALID_OBJECTIVES); return false end
    local previous = state.objectives
    state.objectives = objectives
    if C.Zones.validateObjectives(state, false) ~= true then
        state.objectives = previous
        S.reply(pl, false, C.MESSAGES.INVALID_OBJECTIVES)
        return false
    end
    S.save()
    S.broadcast()
    return true
end

function S.enlist(pl)
    local state = S.getStore().state
    local late = state.phase == C.PHASES.LAUNCH and state.config.allowLateJoin == true
    if state.phase ~= C.PHASES.ENLIST and not late then return false end
    if late and UnwrittenChroniclesSpecialEvents.Rewards.preflight(state, #state.slots, true) ~= true then return false end
    local key = C.identityKey(pl)
    if not key or state.lobby[key] or state.participants[key] then return false end
    if S.eligibility(pl, state) ~= true then return false end
    state.lobby[key] = { key = key, username = pl:getUsername() or key, late = late }
    S.save()
    S.broadcast()
    return true
end

function S.slotOccupant(slotId)
    local state = S.getStore().state
    for key, entry in pairs(state.participants) do
        if entry.returned ~= true and entry.slotId == slotId then return key end
    end
    for key, entry in pairs(state.lobby) do
        if entry.slotId == slotId then return key end
    end
    return nil
end

function S.slotSelectionAllowed(state, entry)
    if state.phase == C.PHASES.ENLIST then return true end
    return state.phase == C.PHASES.LAUNCH and state.config.allowLateJoin == true
        and entry ~= nil and entry.late == true
end

function S.slotOpenControlAllowed(state)
    return state.phase == C.PHASES.SETUP or state.phase == C.PHASES.ENLIST or state.phase == C.PHASES.LOBBY
        or (state.phase == C.PHASES.LAUNCH and state.config.allowLateJoin == true)
end

function S.chooseSlot(pl, slotId)
    local state = S.getStore().state
    local key = C.identityKey(pl)
    local entry = key and state.lobby[key]
    local slot = state.slots[tonumber(slotId)]
    local occupant = slot and S.slotOccupant(slot.id) or nil
    if not entry or not S.slotSelectionAllowed(state, entry) or not slot or not slot.open
        or (occupant and occupant ~= key) then return false end
    if entry.slotId and state.slots[entry.slotId] then state.slots[entry.slotId].occupant = nil end
    entry.slotId = slot.id
    slot.occupant = key
    S.save()
    S.broadcast()
    return true
end

function S.leaveLobby(pl)
    local state = S.getStore().state
    local key = C.identityKey(pl)
    local entry = key and state.lobby[key]
    if not entry then return false end
    if entry.slotId and state.slots[entry.slotId] then state.slots[entry.slotId].occupant = nil end
    state.lobby[key] = nil
    S.save()
    S.broadcast()
    return true
end

function S.assignSlot(pl, targetKey, slotId)
    if not S.isAdmin(pl) then return false end
    local state = S.getStore().state
    local entry = state.lobby[tostring(targetKey)]
    local slot = state.slots[tonumber(slotId)]
    if not entry or not S.slotSelectionAllowed(state, entry) or not slot then return false end
    local occupant = S.slotOccupant(slot.id)
    if occupant and occupant ~= entry.key then return false end
    if entry.slotId and state.slots[entry.slotId] then state.slots[entry.slotId].occupant = nil end
    entry.slotId = slot.id
    slot.occupant = entry.key
    S.save()
    S.broadcast()
    return true
end

local function countEntries(tab)
    local count = 0
    for _ in pairs(tab or {}) do count = count + 1 end
    return count
end

function S.canTransition(state, phase)
    if phase == C.PHASES.ENLIST then
        return state.phase == C.PHASES.SETUP and C.isPlayableMode(state.config.mode)
            and UnwrittenChroniclesSpecialEvents.Zones.validateGeometry()
            and UnwrittenChroniclesSpecialEvents.Zones.validateObjectives(state, true) == true
            and UnwrittenChroniclesSpecialEvents.Rewards.preflight(state, #state.slots, true) == true
    end
    if phase == C.PHASES.LOBBY then
        if state.phase ~= C.PHASES.ENLIST then return false end
        if countEntries(state.lobby) == 0 then return false end
        for key, entry in pairs(state.lobby) do
            local slot = entry.slotId and state.slots[entry.slotId]
            if not slot or S.slotOccupant(slot.id) ~= key then return false end
        end
        return UnwrittenChroniclesSpecialEvents.Rewards.preflight(state, #state.slots, true) == true
    end
    if phase == C.PHASES.LAUNCH then
        if state.phase ~= C.PHASES.LOBBY or countEntries(state.participants) == 0 then return false end
        for key, entry in pairs(state.lobby) do
            if not state.participants[key] then return false end
        end
        for key, entry in pairs(state.participants) do
            local slot = entry.slotId and state.slots[entry.slotId]
            if not slot or S.slotOccupant(slot.id) ~= key then return false end
        end
        return UnwrittenChroniclesSpecialEvents.Rewards.preflight(state, #state.slots, true) == true
    end
    if phase == C.PHASES.END then return state.phase == C.PHASES.LAUNCH end
    if phase == C.PHASES.SETUP then return state.phase == C.PHASES.END end
    return false
end

function S.announce(state, phase)
    local key = phase == C.PHASES.LOBBY and "lobby" or phase == C.PHASES.LAUNCH and "launch"
        or phase == C.PHASES.END and "finish" or "enlist"
    local message = tostring(state.config.announcements[key] or ""):gsub("%$title", state.config.title)
    if message ~= "" then
        local online = getOnlinePlayers()
        for i = 0, online:size() - 1 do
            local pl = online:get(i)
            if pl and pl.Say then pl:Say(message) end
        end
    end
end

function S.remind()
    local state = S.getStore().state
    if state.config.reminder == "" then return end
    local online = getOnlinePlayers()
    for i = 0, online:size() - 1 do
        local pl = online:get(i)
        if pl and pl.setHaloNote then pl:setHaloNote(state.config.reminder, 250, 255, 255, 180) end
    end
end

function S.resetToSetup(preserveSetup)
    local state = S.getStore().state
    state.eventId = C.newEventId()
    state.phase = C.PHASES.SETUP
    state.phaseAt = C.now()
    state.lobby = {}
    state.participants = {}
    state.winners = {}
    state.startedAt = 0
    state.endsAt = 0
    state.launchCountdown = 0
    state.finished = false
    state.abortRequested = false
    state.returnPending = 0
    if preserveSetup then
        for _, slot in ipairs(state.slots or {}) do slot.occupant = nil end
        if #(state.slots or {}) == 0 then S.buildSlots() end
    else
        state.objectives = C.defaultObjectives()
        S.buildSlots()
    end
    state.pendingPhase = nil
    state.nextTransitionAt = 0
    state.lastReminderAt = 0
    state.schedulerAt = C.now() + 1
    S.save()
    S.broadcast()
    if UnwrittenChroniclesSpecialEvents.Zones then
        UnwrittenChroniclesSpecialEvents.Zones.transfers = {}
        UnwrittenChroniclesSpecialEvents.Zones.returns = {}
        UnwrittenChroniclesSpecialEvents.Zones.refreshBoundary()
    end
end

function S.setPhase(pl, phase, force)
    if not S.isAdmin(pl) then return false end
    if phase == C.PHASES.END then
        local state = S.getStore().state
        local ledger = state and state.rewardLedger and state.rewardLedger[state.eventId]
        if not UnwrittenChroniclesSpecialEvents.Rewards.preflight(state, nil, false, ledger) then return false end
        return S.transitionSystem(phase)
    end
    local state = S.getStore().state
    if not S.canTransition(state, phase) then return false end
    local schedule = state.config.schedule or {}
    local scheduledAt = tonumber(schedule[phase]) or 0
    if not force and scheduledAt > C.now() then
        state.pendingPhase = phase
        state.nextTransitionAt = scheduledAt
        S.save()
        S.broadcast()
        return true
    end
    return S.transitionSystem(phase)
end

function S.abort(pl)
    if not S.isAdmin(pl) then return false end
    local state = S.getStore().state
    if state.phase ~= C.PHASES.LAUNCH then return false end
    state.abortRequested = true
    local ledger = state.rewardLedger and state.rewardLedger[state.eventId]
    if ledger and ledger.status == "prepared" then ledger.status = "cancelled" end
    return S.transitionSystem(C.PHASES.END)
end

function S.transitionSystem(phase)
    local state = S.getStore().state
    if phase == C.PHASES.END then
        if state.phase ~= C.PHASES.LAUNCH and state.phase ~= C.PHASES.END then return false end
        local aborted = state.abortRequested == true
        local entered = state.phase ~= C.PHASES.END
        state.phase = C.PHASES.END
        state.phaseAt = entered and C.now() or state.phaseAt
        state.pendingPhase = nil
        state.nextTransitionAt = 0
        if not aborted and not state.finished then UnwrittenChroniclesSpecialEvents.Modes.finish() end
        if not aborted then UnwrittenChroniclesSpecialEvents.Rewards.deliver(state) end
        if entered then S.announce(state, phase) end
        if entered and UnwrittenChroniclesSpecialEvents.Zones.returnAll then
            UnwrittenChroniclesSpecialEvents.Zones.returnAll()
        elseif UnwrittenChroniclesSpecialEvents.Zones.retryReturns then
            UnwrittenChroniclesSpecialEvents.Zones.retryReturns()
        end
        S.save()
        S.broadcast()
        if C.activeParticipantCount(state) == 0 then S.resetToSetup(aborted) end
        return true
    end
    if not S.canTransition(state, phase) then return false end
    if phase == C.PHASES.LAUNCH then UnwrittenChroniclesSpecialEvents.Rewards.prepare(state) end
    state.phase = phase
    state.phaseAt = C.now()
    state.pendingPhase = nil
    state.nextTransitionAt = 0
    if phase == C.PHASES.LOBBY then
        state.launchCountdown = 30
    elseif phase == C.PHASES.LAUNCH then
        state.startedAt = C.now()
        state.endsAt = state.config.duration > 0 and state.startedAt + state.config.duration * 60 or 0
        UnwrittenChroniclesSpecialEvents.Zones.launch()
    elseif phase == C.PHASES.ENLIST then
        state.lastReminderAt = C.now()
    end
    UnwrittenChroniclesSpecialEvents.Zones.refreshBoundary()
    S.announce(state, phase)
    if phase == C.PHASES.ENLIST then S.remind() end
    S.save()
    S.broadcast()
    return true
end

function S.tick()
    local state = S.getStore().state
    local now = tonumber(C.now()) or 0
    if state.pendingPhase and now >= (tonumber(state.nextTransitionAt) or 0)
        and S.canTransition(state, state.pendingPhase) then
        S.transitionSystem(state.pendingPhase)
    end
    if now < state.schedulerAt then return end
    state.schedulerAt = now + 1
    if state.finished and state.phase ~= C.PHASES.SETUP then
        S.transitionSystem(C.PHASES.END)
    elseif state.phase == C.PHASES.LOBBY then
        state.launchCountdown = math.max(0, state.launchCountdown - 1)
        S.broadcast()
        if state.launchCountdown == 0 and S.canTransition(state, C.PHASES.LAUNCH) then
            S.transitionSystem(C.PHASES.LAUNCH)
        end
    elseif state.phase == C.PHASES.LAUNCH then
        UnwrittenChroniclesSpecialEvents.Damage.tick()
        UnwrittenChroniclesSpecialEvents.Modes.tick()
        if state.phase == C.PHASES.LAUNCH and state.endsAt > 0 and now >= state.endsAt then
            S.transitionSystem(C.PHASES.END)
        end
    elseif state.phase == C.PHASES.END then
        S.transitionSystem(C.PHASES.END)
    elseif state.phase == C.PHASES.ENLIST and state.config.reminder ~= ""
        and now - (tonumber(state.lastReminderAt) or 0) >= 900 then
        state.lastReminderAt = now
        S.remind()
        S.save()
    end
    if now >= state.rewardRetryAt then
        state.rewardRetryAt = now + 60
        UnwrittenChroniclesSpecialEvents.Rewards.retryPending()
        S.save()
    end
end

function S.onClientCommand(module, command, pl, args)
    if module ~= C.MODULE or not pl then return end
    args = type(args) == "table" and args or {}
    if command == "request" then S.publish(pl); return end
    if command == "enlist" then S.enlist(pl); return end
    if command == "leaveLobby" then S.leaveLobby(pl); return end
    if command == "chooseSlot" then S.chooseSlot(pl, args.slotId); return end
    if command == "acceptLobby" then UnwrittenChroniclesSpecialEvents.Zones.acceptLobby(pl); return end
    if command == "reportDamage" then UnwrittenChroniclesSpecialEvents.Damage.report(pl); return end
    if command == "respawnReady" then UnwrittenChroniclesSpecialEvents.Damage.respawnReady(pl, args); return end
    if command == "returnReady" then UnwrittenChroniclesSpecialEvents.Zones.returnReady(pl, args); return end
    if command == "setConfig" then S.setConfig(pl, args); return end
    if command == "setObjectives" then S.setObjectives(pl, args); return end
    if command == "assignSlot" then S.assignSlot(pl, args.key, args.slotId); return end
    if command == "setSlotsOpen" then
        if not S.isAdmin(pl) then return end
        local state = S.getStore().state
        if not S.slotOpenControlAllowed(state) then return end
        state.config.slotsOpen = args.open == true
        for _, slot in ipairs(state.slots) do slot.open = args.open == true end
        S.save()
        S.broadcast()
        return
    end
    if command == "setSlotRally" then
        if not S.isAdmin(pl) then return end
        local state = S.getStore().state
        if state.phase ~= C.PHASES.SETUP then return end
        local slot = state.slots[tonumber(args.slotId)]
        if slot and UnwrittenChroniclesSpecialEvents.Zones.validRally(args.rallyId) then
            slot.rallyId = args.rallyId
            S.save()
            S.broadcast()
        end
        return
    end
    if command == "setPhase" then S.setPhase(pl, args.phase, args.force == true); return end
    if command == "abort" then S.abort(pl); return end
end

function S.onInitGlobalModData()
    local state = S.getStore().state
    if state.phase == C.PHASES.END or (state.finished and state.phase ~= C.PHASES.SETUP) then
        S.transitionSystem(C.PHASES.END)
    elseif state.phase == C.PHASES.SETUP and #state.slots == 0 then
        S.buildSlots()
        S.save()
    end
end
Events.OnInitGlobalModData.Remove(S.onInitGlobalModData)
Events.OnInitGlobalModData.Add(S.onInitGlobalModData)
Events.OnClientCommand.Remove(S.onClientCommand)
Events.OnClientCommand.Add(S.onClientCommand)
Events.OnTick.Remove(S.tick)
Events.OnTick.Add(S.tick)

function S.onCreatePlayer(_, pl)
    S.publish(pl)
    local state = S.getStore().state
    local key = C.identityKey(pl)
    local entry = key and state.participants and state.participants[key]
    if entry and entry.returned ~= true and entry.returnRequested == true and UnwrittenChroniclesSpecialEvents.Zones then
        UnwrittenChroniclesSpecialEvents.Zones.returnParticipant(key, entry.returnForced == true)
    end
end
Events.OnCreatePlayer.Remove(S.onCreatePlayer)
Events.OnCreatePlayer.Add(S.onCreatePlayer)

function S.onNewGame(pl)
    if not pl then return false end
    local state = S.getStore().state
    local key = C.identityKey(pl)
    local entry = key and state.participants and state.participants[key]
    local zones = C.Zones
    local transfer = zones and key and zones.returns and zones.returns[key]
    local tp = UnwrittenChroniclesDev and UnwrittenChroniclesDev.TP
    if not entry or entry.returned == true or not tp or not tp.applyLocalMove then return false end
    if transfer and transfer.eventId == state.eventId and transfer.native == true then
        if entry.returnRequested ~= true or entry.returnToken ~= transfer.token
            or not validRecoveryPoint(transfer.point) then return false end
        if not tp.applyLocalMove(pl, transfer.point.x, transfer.point.y, transfer.point.z) then return false end
        transfer.pl = pl
        return zones.returnReady(pl, { eventId = state.eventId, token = transfer.token }) == true
    end
    if state.phase ~= C.PHASES.LAUNCH or entry.eliminated ~= true or entry.returnRequested == true
        or type(entry.respawnToken) ~= "string" or not validRecoveryPoint(entry.respawnPoint) then return false end
    if entry.respawnToken:sub(1, #tostring(state.eventId) + 1) ~= tostring(state.eventId) .. ":" then return false end
    if (tonumber(C.now()) or 0) < (tonumber(entry.respawnAt) or math.huge) then return false end
    if not tp.applyLocalMove(pl, entry.respawnPoint.x, entry.respawnPoint.y, entry.respawnPoint.z) then return false end
    if C.Damage and C.Damage.captureBaseline then C.Damage.captureBaseline(pl) end
    S.save()
    S.broadcast()
    return true
end
Events.OnNewGame.Remove(S.onNewGame)
Events.OnNewGame.Add(S.onNewGame)
