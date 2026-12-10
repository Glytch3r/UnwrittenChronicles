UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.TP = UnwrittenChroniclesDev.TP or {}
UnwrittenChroniclesDev.Debug = UnwrittenChroniclesDev.Debug or {}
UnwrittenChroniclesDev.POI = UnwrittenChroniclesDev.POI or {}



UnwrittenChroniclesDev.TP.module = "UnwrittenChroniclesDevTP"
UnwrittenChroniclesDev.Debug.module = "UnwrittenChroniclesDevDebug"
UnwrittenChroniclesDev.POI.module = "UnwrittenChroniclesPOI"
function UnwrittenChroniclesDev.Debug.onClientCommand(module, command, pl, args)
    if module ~= UnwrittenChroniclesDev.Debug.module or command ~= "testDmg" then return end
    if not pl or not UnwrittenChroniclesRestore.isAdm(pl) then return end
    local targ = args and getPlayerByOnlineID(args.targId) or nil
    if not targ then return end
    local dmg = math.min(100, math.max(0, tonumber(args.dmg) or 15))
    sendServerCommand(targ, UnwrittenChroniclesDev.Debug.module, "testDmg", { dmg = dmg, pushedDir = args.pushedDir })
end

function UnwrittenChroniclesDev.POI.onClientCommand(module, command, pl, args)
    if module ~= UnwrittenChroniclesDev.POI.module then return end

    if command == "requestSync" then
        if not UnwrittenChroniclesRestore.isAdm(pl) then return end
        local data = ModData.getOrCreate("UnwrittenChroniclesPOI_Data")
        sendServerCommand(pl, UnwrittenChroniclesDev.POI.module, "sync", { data = data })
        return
    end

    if not UnwrittenChroniclesRestore.isAdm(pl) then return end

    if command == "save" and args and args.label then
        local label = tostring(args.label):gsub("^%s*(.-)%s*$", "%1")
        if label == "" then return end
        local data = ModData.getOrCreate("UnwrittenChroniclesPOI_Data")
        data[label] = { x = args.x, y = args.y, z = args.z, desc = args.desc }
        ModData.transmit("UnwrittenChroniclesPOI_Data")
        sendServerCommand(UnwrittenChroniclesDev.POI.module, "sync", { data = data })
    elseif command == "delete" and args and args.label and args.label ~= "" then
        local data = ModData.getOrCreate("UnwrittenChroniclesPOI_Data")
        data[args.label] = nil
        ModData.transmit("UnwrittenChroniclesPOI_Data")
        sendServerCommand(UnwrittenChroniclesDev.POI.module, "sync", { data = data })
    end
end

function UnwrittenChroniclesDev.TP.validCoordinates(x, y, z)
    local function finite(value)
        local n = tonumber(value)
        return n ~= nil and n == n and n ~= math.huge and n ~= -math.huge
    end
    return finite(x) and finite(y) and finite(z)
end

-- One native transfer in flight per player. Native Teleport is reliable but not
-- ordered; wait for its resulting position before sending a different target.
UnwrittenChroniclesDev.TP.pendingTeleports = UnwrittenChroniclesDev.TP.pendingTeleports or {}

local function sameDestination(a, b)
    return a.x == b.x and a.y == b.y and a.z == b.z
end

local function arrived(pl, point)
    return not pl:getVehicle() and math.abs(pl:getX() - point.x) <= 1.25 and
        math.abs(pl:getY() - point.y) <= 1.25 and math.floor(pl:getZ()) == math.floor(point.z)
end

local function complete(point)
    if point.onArrive then
        local ok = pcall(point.onArrive)
        if not ok then print('[UnwrittenChroniclesTP] Transfer arrived; completion callback failed.') end
    end
end

local function sendLua(pl, point)
    sendServerCommand(pl, UnwrittenChroniclesDev.TP.module, "teleport", {
        x = point.x, y = point.y, z = point.z,
    })
    return true
end

-- The paired Java bridge owns transfers while Steam is active. A no-Steam server
-- runs without it, so the transfer falls back to this mod's own client-side move.
function UnwrittenChroniclesDev.TP.useLuaTeleport()
    return true
end

local function sendNative(pl, point)
    return sendLua(pl, point)
end

-- Only automatic recovery opts into redirection. Explicit authenticated admin
-- and spectate transfers retain their requested destination and existing policy.
-- No client command is allowed to supply this server-owned recovery context.
local function prepareTransfer(pl,point)
    if not point.recovery then return "safe" end
    local safe=UnwrittenChroniclesDev.SafePlacement
    if not safe then return "abort","Safe placement service is unavailable" end
    local context=safe.fromPlayer(pl)
    if context.ready~=true then return "pending",context.reason or "Character permissions are loading" end
    if point.contextId and context.contextId~=point.contextId then return "abort","The active profile changed; recovery was cancelled" end
    point.contextId=point.contextId or context.contextId
    if context.caged then
        local engine=UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Engine
        local key=engine and engine.playerSteamId(pl)
        -- assignCage validates the cage before the first transfer and persists
        -- the assignment only after acceptance; its explicit ID is trusted.
        local assigned=(key and engine.cageAssignments[key]) or point.requiredZoneId or context.requiredZoneId
        if not assigned then return "abort","Recovery requires a valid assigned cage" end
        point.requiredZoneId=assigned
    end
    context.requiredZoneId=point.requiredZoneId or context.requiredZoneId
    context.eventRequiredZoneId=point.eventRequiredZoneId or context.eventRequiredZoneId
    context.eventReturnOutside=point.eventReturnOutside==true or context.eventReturnOutside==true
    local result=safe.evaluate(point,context)
    if result.status=="denied" then
        if point.requiredZoneId then
            local engine=UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Engine
            local zone=engine and engine.zones[point.requiredZoneId]
            result=safe.findCage(pl,zone,point.origin)
        elseif point.eventRequiredZoneId then
            local engine=UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Engine
            local zone=engine and engine.zones[point.eventRequiredZoneId]
            result=safe.findRally(pl,zone,point.origin)
        else
            result=safe.find(point.origin,context)
        end
    end
    if result.status=="safe" then
        point.x,point.y,point.z=result.location.x,result.location.y,result.location.z
        return "safe"
    end
    if result.status=="pending" then safe.prepare(result);return "pending",result.reason end
    return "abort",result.reason or "No verified safe destination is available"
end

local function transferWarning(pl,pending,reason)
    local now=getTimestampMs()
    if not pending.noticeAt or now-pending.noticeAt>=10000 then
        pending.noticeAt=now
        sendServerCommand(pl,UnwrittenChroniclesDev.TP.module,'message',{text=reason or 'Waiting for a verified safe recovery location.'})
    end
end

local function verifiedArrival(pl,point)
    if not arrived(pl,point) then return false end
    if not point.recovery then return true end
    local safe=UnwrittenChroniclesDev.SafePlacement
    local context=safe.fromPlayer(pl)
    context.requiredZoneId=point.requiredZoneId
    context.eventRequiredZoneId=point.eventRequiredZoneId or context.eventRequiredZoneId
    context.eventReturnOutside=point.eventReturnOutside==true
    -- Native synchronization has a small positional tolerance. Do not mistake
    -- an adjacent water/blocked tile for a successfully reached safe endpoint.
    return safe.evaluate({x=pl:getX(),y=pl:getY(),z=math.floor(pl:getZ())},context).status=="safe"
end

-- The mod's own move, used when neither the Java bridge nor a connected client
-- can carry the transfer. Mirrors UnwrittenChroniclesDev.TP.applyTeleport on the client.
function UnwrittenChroniclesDev.TP.applyLocalMove(pl, x, y, z)
    if not pl or not UnwrittenChroniclesDev.TP.validCoordinates(x, y, z) then return false end
    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    pl:setX(x)
    pl:setY(y)
    pl:setZ(z)
    pl:setLastX(x)
    pl:setLastY(y)
    pl:setLastZ(z)
    pl:setCurrentSquareFromPosition()
    return true
end

function UnwrittenChroniclesDev.TP.teleportPlayer(pl, x, y, z, onArrive, intent)
    if not pl or not pl:isAlive() or not UnwrittenChroniclesDev.TP.validCoordinates(x, y, z) then return false end
    local point = { x = tonumber(x), y = tonumber(y), z = tonumber(z), onArrive = onArrive }
    if type(intent)=="table" and intent.recovery==true then
        point.recovery=true
        point.requiredZoneId=intent.requiredZoneId
        point.eventRequiredZoneId=intent.eventRequiredZoneId
        point.eventReturnOutside=intent.eventReturnOutside==true
        point.origin={x=point.x,y=point.y,z=point.z}
        local safe=UnwrittenChroniclesDev.SafePlacement
        local context=safe and safe.fromPlayer(pl)
        if not context or context.ready~=true or type(context.contextId)~="string" or context.contextId=="" then
            sendServerCommand(pl,UnwrittenChroniclesDev.TP.module,'message',{text=context and context.reason or 'Character permissions are not ready for recovery.'})
            return false
        end
        point.contextId=context.contextId
    end
    if not isServer() then
        if prepareTransfer(pl,point)~="safe" then return false end
        if pl.teleportTo then
            pl:teleportTo(point.x, point.y, point.z)
        elseif not UnwrittenChroniclesDev.TP.useLuaTeleport() then
            return false
        elseif not UnwrittenChroniclesDev.TP.applyLocalMove(pl, point.x, point.y, point.z) then
            return false
        end
        complete(point)
        return true, true
    end
    local pending = UnwrittenChroniclesDev.TP.pendingTeleports[pl]
    if pending then
        if pending.sent==false and sameDestination(pending.current,point)
            and pending.current.contextId==point.contextId and pending.current.requiredZoneId==point.requiredZoneId
            and pending.current.eventRequiredZoneId==point.eventRequiredZoneId
            and pending.current.eventReturnOutside==point.eventReturnOutside
            and pending.current.recovery==point.recovery then
            if onArrive then pending.current.onArrive=onArrive end
        elseif pending.sent==false then
            pending.current,pending.next,pending.started,pending.retryAt=point,nil,getTimestampMs(),nil
        elseif sameDestination(pending.current, point) and pending.current.contextId==point.contextId
            and pending.current.requiredZoneId==point.requiredZoneId
            and pending.current.eventRequiredZoneId==point.eventRequiredZoneId
            and pending.current.eventReturnOutside==point.eventReturnOutside
            and pending.current.recovery==point.recovery then
            if onArrive then pending.current.onArrive = onArrive end
            pending.next = nil
        elseif pending.next and sameDestination(pending.next, point)
            and pending.next.contextId==point.contextId and pending.next.requiredZoneId==point.requiredZoneId
            and pending.next.eventRequiredZoneId==point.eventRequiredZoneId
            and pending.next.eventReturnOutside==point.eventReturnOutside
            and pending.next.recovery==point.recovery then
            if onArrive then pending.next.onArrive = onArrive end
        else
            pending.next = point
        end
        return true, false
    end
    local status,reason=prepareTransfer(pl,point)
    if status=="abort" then
        sendServerCommand(pl,UnwrittenChroniclesDev.TP.module,'message',{text=reason})
        return false
    end
    if status=="pending" then
        pending={current=point,started=getTimestampMs(),sent=false,retryAt=getTimestampMs()+1000}
        UnwrittenChroniclesDev.TP.pendingTeleports[pl]=pending
        transferWarning(pl,pending,reason)
        return true,false
    end
    if verifiedArrival(pl, point) then complete(point); return true, false end
    if not sendNative(pl, point) then
        local now = getTimestampMs()
        if not UnwrittenChroniclesDev.TP.lastBridgeWarning or now - UnwrittenChroniclesDev.TP.lastBridgeWarning >= 30000 then
            UnwrittenChroniclesDev.TP.lastBridgeWarning = now
            print('[UnwrittenChroniclesTP] Native transfer unavailable; verify the UnwrittenChronicles life bridge installation.')
        end
        return false
    end
    UnwrittenChroniclesDev.TP.pendingTeleports[pl] = { current = point, started = getTimestampMs(),sent=true }
    return true, true
end

function UnwrittenChroniclesDev.TP.observeTeleports()
    if not isServer() then return end
    local now = getTimestampMs()
    for pl, pending in pairs(UnwrittenChroniclesDev.TP.pendingTeleports) do
        if not pl:isAlive() or getPlayerByOnlineID(pl:getOnlineID()) ~= pl then
            UnwrittenChroniclesDev.TP.pendingTeleports[pl] = nil
        elseif pending.sent==false and now-pending.started>=30000 then
            transferWarning(pl,pending,'Safe recovery could not finish. Retry once the destination is available; character data was retained.')
            UnwrittenChroniclesDev.TP.pendingTeleports[pl]=nil
        elseif pending.sent==false or arrived(pl,pending.current) then
            if not pending.retryAt or now>=pending.retryAt then
                local status,reason=prepareTransfer(pl,pending.current)
                if status=="abort" then
                    transferWarning(pl,pending,reason)
                    UnwrittenChroniclesDev.TP.pendingTeleports[pl]=nil
                elseif status=="pending" then
                    pending.sent=false
                    pending.retryAt=now+1000
                    if now-pending.started>=30000 then
                        transferWarning(pl,pending,'Safe recovery could not finish. Retry once the destination is available; character data was retained.')
                        UnwrittenChroniclesDev.TP.pendingTeleports[pl]=nil
                    else transferWarning(pl,pending,reason) end
                elseif verifiedArrival(pl,pending.current) then
                    complete(pending.current)
                    if pending.next then
                        pending.current,pending.next,pending.sent=pending.next,nil,false
                        pending.started,pending.retryAt=now,nil
                    else UnwrittenChroniclesDev.TP.pendingTeleports[pl]=nil end
                elseif sendNative(pl,pending.current) then
                    pending.sent,pending.started,pending.retryAt,pending.warned=true,now,nil,nil
                else
                    pending.sent=false
                    pending.retryAt=now+5000
                    transferWarning(pl,pending,'Native recovery is unavailable; return location retained.')
                end
            end
        elseif now - pending.started >= 30000 and not pending.warned then
            pending.warned = true
            -- Do not send another unordered teleport on timeout. Keep watching
            -- for arrival or disconnect, preserving any cage return metadata.
            sendServerCommand(pl, UnwrittenChroniclesDev.TP.module, 'message', {
                text = 'Transfer is still awaiting synchronization. Reconnect if it does not finish.'
            })
        end
    end
end

function UnwrittenChroniclesDev.TP.saveRebound(pl, name)
    if not pl then return nil end
    local point = { x = pl:getX(), y = pl:getY(), z = pl:getZ(), name = name or "Rebound" }
    local modData = pl:getModData()
    modData.UnwrittenChroniclesZRebound = point
    modData.Rebound = point
    return point
end

function UnwrittenChroniclesDev.TP.reboundVehicle(vehicle, fromX, fromY, toX, toY, pl)
    if not vehicle or not fromX or not fromY or not toX or not toY then return false end
    local transform = BaseVehicle.allocTransform()
    vehicle:getWorldTransform(transform)
    local origin = transform:getOrigin()
    origin:set(origin:x() + (tonumber(toX) - tonumber(fromX)), origin:y(), origin:z() + (tonumber(toY) - tonumber(fromY)))
    vehicle:setWorldTransform(transform)
    BaseVehicle.releaseTransform(transform)
    if pl then sendServerCommand(pl, UnwrittenChroniclesDev.TP.module, "vehicleTeleport", {
        id = vehicle:getId(), x = tonumber(toX), y = tonumber(toY),
    }) end
    return true
end

function UnwrittenChroniclesDev.TP.teleportVehicle(vehicle, toX, toY, pl)
    if not vehicle or not UnwrittenChroniclesDev.TP.validCoordinates(toX, toY, 0) then return false end
    local transform = BaseVehicle.allocTransform()
    vehicle:getWorldTransform(transform)
    local origin = transform:getOrigin()
    origin:set(origin:x() + (tonumber(toX) - vehicle:getX()), origin:y(), origin:z() + (tonumber(toY) - vehicle:getY()))
    vehicle:setWorldTransform(transform)
    BaseVehicle.releaseTransform(transform)
    if pl then
        sendServerCommand(pl, UnwrittenChroniclesDev.TP.module, "vehicleTeleport", {
            id = vehicle:getId(), x = tonumber(toX), y = tonumber(toY),
        })
    end
    return true
end

function UnwrittenChroniclesDev.TP.teleportVehicleTo(vehicle, toX, toY, toZ, pl)
    if not vehicle or not UnwrittenChroniclesDev.TP.validCoordinates(toX, toY, toZ) then return false end
    local transform = BaseVehicle.allocTransform()
    vehicle:getWorldTransform(transform)
    local origin = transform:getOrigin()
    origin:set(origin:x() + (tonumber(toX) - vehicle:getX()), origin:y(), origin:z() + (tonumber(toZ) - vehicle:getZ()))
    vehicle:setWorldTransform(transform)
    BaseVehicle.releaseTransform(transform)
    if pl then
        sendServerCommand(pl, UnwrittenChroniclesDev.TP.module, "vehicleTeleport", {
            id = vehicle:getId(), x = tonumber(toX), y = tonumber(toY),
        })
    end
    return true
end

function UnwrittenChroniclesDev.TP.exitVehicleAndTeleport(pl, x, y, z, passengerOnly, onArrive, intent)
    if not pl then return false end
    local vehicle = pl:getVehicle()
    if vehicle then
        local seat = vehicle:getSeat(pl)
        if seat < 0 or (passengerOnly and seat <= 0) then return false end
    end
    -- The native teleport exits the owning client and its player update clears
    -- the server seat. Do not detach only the server copy before that packet.
    return UnwrittenChroniclesDev.TP.teleportPlayer(pl, x, y, z, onArrive, intent)
end

function UnwrittenChroniclesDev.TP.parseFallbackRebound()
    local options = SandboxVars and SandboxVars.UnwrittenChroniclesZ
    local value = options and options.Coords
    local x, y, z = type(value) == "string" and value:match("^%s*(-?%d+)%s*[;:]%s*(-?%d+)%s*[;:]%s*(-?%d+)%s*$")
    return tonumber(x), tonumber(y), tonumber(z)
end

function UnwrittenChroniclesDev.TP.getReboundXYZ(pl)
    local modData = pl and pl:getModData()
    local point = modData and (modData.UnwrittenChroniclesZRebound or modData.Rebound)
    if point and UnwrittenChroniclesDev.TP.validCoordinates(point.x, point.y, point.z) then return point.x, point.y, point.z end
    return UnwrittenChroniclesDev.TP.parseFallbackRebound()
end

function UnwrittenChroniclesDev.TP.isInKosZone(pl)
    local engine = UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Engine
    local zone = engine and engine.getAuthority and engine.getAuthority(pl:getX(), pl:getY(), pl:getZ())
    return zone and zone.features and zone.features.isKos == true
end

function UnwrittenChroniclesDev.TP.reboundPlayer(pl)
    if not pl then return false end
    local engine=UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Engine
    local requiredZoneId
    if UnwrittenChroniclesDev.Cage and UnwrittenChroniclesDev.Cage.isCaged(pl) then
        local key=engine and engine.playerSteamId(pl)
        requiredZoneId=key and engine.cageAssignments[key]
        if not requiredZoneId then
            UnwrittenChroniclesDev.TP.reply(pl,"Cage recovery needs a valid assigned cage. Contact an administrator.")
            return false
        end
    end
    local x, y, z = UnwrittenChroniclesDev.TP.getReboundXYZ(pl)
    if not UnwrittenChroniclesDev.TP.validCoordinates(x, y, z) then return false end
    return UnwrittenChroniclesDev.TP.exitVehicleAndTeleport(pl, x, y, z, false,nil,
        {recovery=true,requiredZoneId=requiredZoneId})
end

function UnwrittenChroniclesDev.TP.findPlayer(username, fallback)
    if not username or username == "" then return fallback end
    local players = getOnlinePlayers and getOnlinePlayers() or nil
    if players then
        for index = 0, players:size() - 1 do
            local player = players:get(index)
            if player and player:getUsername() == username then return player end
        end
    end
    if fallback and fallback:getUsername() == username then return fallback end
    return nil
end

function UnwrittenChroniclesDev.TP.reply(pl, message)
    sendServerCommand(pl, UnwrittenChroniclesDev.TP.module, "message", { text = message })
end

function UnwrittenChroniclesDev.TP.selfDestruct(pl)
    if not pl or not pl:isAlive() then return end
    if pl:isGodMod() then pl:setGodMod(false) end
    pl:getBodyDamage():ReduceGeneralHealth(110)
end

function UnwrittenChroniclesDev.TP.onClientCommand(module, command, pl, args)
    if module ~= UnwrittenChroniclesDev.TP.module then return end
    if command == "saveRebound" then
        UnwrittenChroniclesDev.TP.saveRebound(pl, args and args.name)
    elseif command == "rebound" then
        if UnwrittenChroniclesDev.TP.isInKosZone(pl) then
            UnwrittenChroniclesDev.TP.reply(pl, "Cannot use /stuck inside a KoS zone.")
            return
        end
        UnwrittenChroniclesDev.TP.reboundPlayer(pl)
    elseif command == "die" then
        UnwrittenChroniclesDev.TP.selfDestruct(pl)
    elseif command == "dieTarget" and UnwrittenChroniclesRestore.isAdm(pl) then
        local target = UnwrittenChroniclesDev.TP.findPlayer(args and args.username, pl)
        if target then
            UnwrittenChroniclesDev.TP.selfDestruct(target)
        else
            UnwrittenChroniclesDev.TP.reply(pl, "Player not found.")
        end
    elseif command == "scare" and UnwrittenChroniclesRestore.isAdm(pl) then
        local target = UnwrittenChroniclesDev.TP.findPlayer(args and args.username, pl)
        if target then
            getSoundManager():PlayWorldSound("ZombieSurprisedPlayer", target:getSquare(), 0, 5, 5, false)
        else
            UnwrittenChroniclesDev.TP.reply(pl, "Player not found.")
        end
    elseif command == "adminRebound" and UnwrittenChroniclesRestore.isAdm(pl) then
        local target = UnwrittenChroniclesDev.TP.findPlayer(args and args.username, pl)
        if target then
            UnwrittenChroniclesDev.TP.reboundPlayer(target)
        else
            UnwrittenChroniclesDev.TP.reply(pl, "Player not found.")
        end
    elseif command == "teleport" and UnwrittenChroniclesRestore.isAdm(pl) then
        UnwrittenChroniclesDev.TP.exitVehicleAndTeleport(pl, args and args.x, args and args.y, args and args.z, false)
    elseif command == "teleportWithVehicle" and UnwrittenChroniclesRestore.isAdm(pl) then
        local x, y, z = args and args.x, args and args.y, args and args.z
        local vehicle = pl:getVehicle()
        if vehicle then
            UnwrittenChroniclesDev.TP.teleportVehicleTo(vehicle, x, y, z, pl)
        else
            UnwrittenChroniclesDev.TP.teleportPlayer(pl, x, y, z)
        end
    elseif command == "teleportVehicle" and UnwrittenChroniclesRestore.isAdm(pl) then
        local vehicle = pl:getVehicle()
        if vehicle then
            UnwrittenChroniclesDev.TP.teleportVehicle(vehicle, args and args.x, args and args.y, pl)
        end
    end
end

Events.OnClientCommand.Remove(UnwrittenChroniclesDev.TP.onClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesDev.TP.onClientCommand)
Events.OnClientCommand.Remove(UnwrittenChroniclesDev.Debug.onClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesDev.Debug.onClientCommand)
Events.OnClientCommand.Remove(UnwrittenChroniclesDev.POI.onClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesDev.POI.onClientCommand)

Events.OnTick.Remove(UnwrittenChroniclesDev.TP.observeTeleports)
Events.OnTick.Add(UnwrittenChroniclesDev.TP.observeTeleports)
