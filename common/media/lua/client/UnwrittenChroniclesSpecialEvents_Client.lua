if isServer and isServer() then return end
require "UnwrittenChroniclesSpecialEvents"

UnwrittenChroniclesSpecialEvents = UnwrittenChroniclesSpecialEvents or {}
UnwrittenChroniclesSpecialEvents.Client = UnwrittenChroniclesSpecialEvents.Client or {}
local C = UnwrittenChroniclesSpecialEvents.Client
local S = UnwrittenChroniclesSpecialEvents

C.BIND = "UnwrittenChroniclesSpecialEvents"
C.state = nil
C.recovery = nil

function C.request(command, args)
    sendClientCommand(S.MODULE, command, args or {})
end

function C.localize(message)
    message = tostring(message or "")
    if message == "" then return "" end
    local value = getText and getText(message) or message
    if not value or value == "" then return message end
    return value
end

function C.visible()
    local state = C.state
    if not state or type(state.eventId) ~= "string" or state.eventId == "" then return false end
    return state.phase == S.PHASES.ENLIST or state.phase == S.PHASES.LOBBY or state.phase == S.PHASES.LAUNCH
        or state.phase == S.PHASES.END
end

function C.participant()
    local state = C.state
    if not state or state.viewerKey == nil then return nil end
    for _, entry in ipairs(state.participants or {}) do
        if entry.key == state.viewerKey then return entry end
    end
    return nil
end

function C.validRecoveryPoint(point)
    if type(point) ~= "table" then return false end
    for _, key in ipairs({ "x", "y", "z" }) do
        local value = point[key]
        if type(value) ~= "number" or value ~= value or math.abs(value) > 10000000 then return false end
    end
    return point.z == math.floor(point.z) and point.z >= -32 and point.z <= 31
end

function C.validRecovery(kind, args)
    local state = C.state
    local recovery = type(args) == "table" and args or nil
    if not state or not recovery or tostring(state.eventId or "") == "" or recovery.eventId ~= state.eventId then return false end
    if type(recovery.token) ~= "string" or recovery.token == "" or #recovery.token > 256 or not C.validRecoveryPoint(recovery.point) then return false end
    local entry = C.participant()
    if not entry then return false end
    if kind == "respawn" then
        if state.phase ~= S.PHASES.LAUNCH or entry.eliminated ~= true or recovery.token ~= entry.respawnToken then return false end
        local point = entry.respawnPoint
        return type(point) == "table" and math.abs(point.x - recovery.point.x) < 0.001
            and math.abs(point.y - recovery.point.y) < 0.001 and math.abs(point.z - recovery.point.z) < 0.001
    end
    if kind ~= "return" or (state.phase ~= S.PHASES.END and state.phase ~= S.PHASES.LAUNCH) then return false end
    return recovery.token == entry.returnToken
end

function C.clearInvalidRecovery()
    if not C.recovery then return end
    if not C.validRecovery(C.recovery.kind, C.recovery) then C.recovery = nil end
end

function C.receiveRecovery(kind, args)
    if not C.validRecovery(kind, args) then return false end
    local current = C.recovery
    if current and current.kind == kind and current.eventId == args.eventId and current.token == args.token then
        current.point = { x = args.point.x, y = args.point.y, z = args.point.z }
        current.readySent = nil
    else
        C.recovery = {
            kind = kind,
            eventId = args.eventId,
            token = args.token,
            point = { x = args.point.x, y = args.point.y, z = args.point.z },
        }
    end
    C.onTick()
    return true
end

function C.nearRecoveryPoint(pl, point)
    return pl ~= nil and pl.isAlive and pl:isAlive() and pl.getX and pl.getY and pl.getZ
        and math.abs(pl:getX() - point.x) <= 1.5 and math.abs(pl:getY() - point.y) <= 1.5
        and math.abs(pl:getZ() - point.z) <= 0.1
end

function C.onTick()
    C.clearInvalidRecovery()
    local recovery = C.recovery
    if not recovery then return false end
    local pl = getPlayer()
    if C.nearRecoveryPoint(pl, recovery.point) then
        if not recovery.readySent then
            C.request(recovery.kind == "respawn" and "respawnReady" or "returnReady", {
                eventId = recovery.eventId,
                token = recovery.token,
            })
            recovery.readySent = true
        end
        return true
    end
    if not pl or not pl.isDead or not pl:isDead() or not pl.getPlayerNum then return false end
    if CoopCharacterCreation and CoopCharacterCreation.instance then return false end
    local deathUI = ISPostDeathUI and ISPostDeathUI.instance and ISPostDeathUI.instance[pl:getPlayerNum()]
    if not deathUI or not deathUI.onRespawn then return false end
    deathUI:onRespawn()
    return true
end
Events.OnTick.Remove(C.onTick)
Events.OnTick.Add(C.onTick)

function C.onServerCommand(module, command, args)
    if module ~= S.MODULE then return end
    if command == "state" and type(args) == "table" then
        C.state = args
        C.clearInvalidRecovery()
    elseif command == "respawn" or command == "return" then
        C.receiveRecovery(command, args)
    elseif command == "result" and type(args) == "table" and type(args.message) == "string" and args.message ~= "" then
        local pl = getPlayer()
        if pl and pl.setHaloNote then pl:setHaloNote(C.localize(args.message), 250, 255, 255, 180) end
    end
end
Events.OnServerCommand.Remove(C.onServerCommand)
Events.OnServerCommand.Add(C.onServerCommand)

function C.onWeaponHit(char, targ)
    local pl = getPlayer()
    if targ ~= pl or not C.state or C.state.phase ~= S.PHASES.LAUNCH then return end
    local entry = C.participant()
    if not entry or entry.alive ~= true then return end
    pl:setAvoidDamage(true)
    C.request("reportDamage", {})
end
Events.OnWeaponHitCharacter.Remove(C.onWeaponHit)
Events.OnWeaponHitCharacter.Add(C.onWeaponHit)

function C.onKeyStart(key)
    if key == 0 or not C.visible() or not getCore():isKey(C.BIND, key) then return end
    if UnwrittenChroniclesSpecialEventsPanel and UnwrittenChroniclesSpecialEventsPanel.TogglePanel then
        UnwrittenChroniclesSpecialEventsPanel.TogglePanel()
    end
end
Events.OnKeyStartPressed.Remove(C.onKeyStart)
Events.OnKeyStartPressed.Add(C.onKeyStart)

function C.bind()
    getCore():addKeyBinding(C.BIND, Keyboard.KEY_LBRACKET, 0, false, false, false)
end
Events.OnGameStart.Remove(C.bind)
Events.OnGameStart.Add(C.bind)

function C.requestOnStart()
    C.request("request", {})
    C.onTick()
end
Events.OnCreatePlayer.Remove(C.requestOnStart)
Events.OnCreatePlayer.Add(C.requestOnStart)

function C.onRender()
    if C.visible() then return end
    if UnwrittenChroniclesSpecialEventsPanel and UnwrittenChroniclesSpecialEventsPanel.isPreviewOpen and UnwrittenChroniclesSpecialEventsPanel.isPreviewOpen() then return end
    if UnwrittenChroniclesSpecialEventsPanel and UnwrittenChroniclesSpecialEventsPanel.ClosePanel then
        UnwrittenChroniclesSpecialEventsPanel.ClosePanel()
    end
end
Events.OnRenderTick.Remove(C.onRender)
Events.OnRenderTick.Add(C.onRender)
