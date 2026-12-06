UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesZ = UnwrittenChroniclesZ or {}

UnwrittenChroniclesDev.TP = UnwrittenChroniclesDev.TP or {}

UnwrittenChroniclesDev.TP.module = "UnwrittenChroniclesDevTP"



function UnwrittenChroniclesDev.TP.parseCoords()
    if UnwrittenChroniclesZ.coords then
        return UnwrittenChroniclesZ.coords[1], UnwrittenChroniclesZ.coords[2], UnwrittenChroniclesZ.coords[3]
    end

    local strList = SandboxVars.UnwrittenChroniclesZ.Coords
    local tx, ty, tz = strList:match("^(-?%d+)[;:](-?%d+)[;:](-?%d+)")
    tx, ty, tz = tonumber(tx), tonumber(ty), tonumber(tz)

    UnwrittenChroniclesZ.coords = { tx, ty, tz }
    return tx, ty, tz
end


function UnwrittenChroniclesDev.TP.validCoordinates(x, y, z)
    return tonumber(x) ~= nil and tonumber(y) ~= nil and tonumber(z) ~= nil
end

function UnwrittenChroniclesDev.TP.applyTeleport(pl, x, y, z)
    if not pl or not UnwrittenChroniclesDev.TP.validCoordinates(x, y, z) then return false end
    x, y, z = tonumber(x), tonumber(y), tonumber(z)
    if pl.teleportTo then
        pl:teleportTo(x, y, z)
        return true
    end
    pl:setX(x)
    pl:setY(y)
    pl:setZ(z)
    pl:setLastX(x)
    pl:setLastY(y)
    pl:setLastZ(z)
    pl:setCurrentSquareFromPosition()
    return true
end

function UnwrittenChroniclesDev.TP.requestTeleport(x, y, z)
    local pl = getPlayer()
    if not pl or not UnwrittenChroniclesDev.TP.validCoordinates(x, y, z) then return false end
    if isClient() then
        sendClientCommand(UnwrittenChroniclesDev.TP.module, "teleport", { x = tonumber(x), y = tonumber(y), z = tonumber(z) })
        return true
    end
    return UnwrittenChroniclesDev.TP.applyTeleport(pl, x, y, z)
end

function UnwrittenChroniclesDev.TP.saveRebound(pl, name)
    pl = pl or getPlayer()
    if not pl then return nil end
    local point = { x = pl:getX(), y = pl:getY(), z = pl:getZ(), name = name or "Rebound" }
    local modData = pl:getModData()
    modData.UnwrittenChroniclesZRebound = point
    modData.Rebound = point
    if isClient() then sendClientCommand(UnwrittenChroniclesDev.TP.module, "saveRebound", { name = point.name }) end
    return point
end

function UnwrittenChroniclesDev.TP.getRebound(pl)
    pl = pl or getPlayer()
    local modData = pl and pl:getModData() or nil
    local point = modData and (modData.UnwrittenChroniclesZRebound or modData.Rebound) or nil
    return point and UnwrittenChroniclesDev.TP.validCoordinates(point.x, point.y, point.z) and point or nil
end

function UnwrittenChroniclesDev.TP.getReboundXYZ(pl)
    local point = UnwrittenChroniclesDev.TP.getRebound(pl)
    if not point then return UnwrittenChroniclesDev.TP.parseCoords() end
    return point.x, point.y, point.z
end

function UnwrittenChroniclesDev.TP.rebound(pl)
    pl = pl or getPlayer()
    if isClient() then
        sendClientCommand(UnwrittenChroniclesDev.TP.module, "rebound", {})
        return true
    end
    local x, y, z = UnwrittenChroniclesDev.TP.getReboundXYZ(pl)
    if not UnwrittenChroniclesDev.TP.validCoordinates(x, y, z) then return false end
    UnwrittenChroniclesDev.TP.forceExitCar(pl)
    return UnwrittenChroniclesDev.TP.requestTeleport(x, y, z)
end

function UnwrittenChroniclesDev.TP.moveVehicle(vehicle, x, y)
    if not vehicle or not x or not y then return false end
    local cell = vehicle:getCell()
    local square = cell and cell:getGridSquare(math.floor(x), math.floor(y), vehicle:getZ()) or nil
    if not square then return false end
    local otherVehicle = square:getVehicleContainer()
    if otherVehicle and otherVehicle ~= vehicle then return false end
    if square:has(IsoFlagType.collideN) or square:has(IsoFlagType.collideW) then return false end
    local transform = BaseVehicle.allocTransform()
    vehicle:getWorldTransform(transform)
    local origin = transform:getOrigin()
    origin:set(origin:x() + (x - vehicle:getX()), origin:y(), origin:z() + (y - vehicle:getY()))
    vehicle:setWorldTransform(transform)
    BaseVehicle.releaseTransform(transform)
    pcall(vehicle.update, vehicle)
    pcall(vehicle.updateControls, vehicle)
    pcall(vehicle.updateBulletStats, vehicle)
    pcall(vehicle.updatePhysics, vehicle)
    pcall(vehicle.updatePhysicsNetwork, vehicle)
    return true
end

function UnwrittenChroniclesDev.TP.spawnRebound(_, pl)
    pl = pl or getPlayer()
    local options = SandboxVars and SandboxVars.UnwrittenChroniclesZ or nil
    if not pl or not options or options.ReboundSystem == false or UnwrittenChroniclesDev.TP.getRebound(pl) then return end
    UnwrittenChroniclesDev.TP.saveRebound(pl, "Spawn")
end

function UnwrittenChroniclesDev.TP.reboundCountdown(isChat)
    local pl = getPlayer()
    if not pl then return false end

    isChat = isChat or false
    return UnwrittenChroniclesDev.TP.rebound(pl)
end


function UnwrittenChroniclesDev.TP.onServerCommand(module, command, args)
    if module ~= UnwrittenChroniclesDev.TP.module then return end
    if command == "teleport" and args then
        UnwrittenChroniclesDev.TP.applyTeleport(getPlayer(), args.x, args.y, args.z)
    elseif command == "vehicleTeleport" and args then
        local pl = getPlayer()
        local vehicle = getVehicleById and getVehicleById(args.id) or nil
        if not vehicle and pl then vehicle = pl:getVehicle() end
        UnwrittenChroniclesDev.TP.moveVehicle(vehicle, args.x, args.y)
    elseif command == "message" and args and args.text then
        local pl = getPlayer()
        if pl then pl:setHaloNote(args.text, 250, 0, 0, 180) end
    end
end

UnwrittenChroniclesZ.saveRebound = UnwrittenChroniclesDev.TP.saveRebound
UnwrittenChroniclesZ.getReboundXYZ = UnwrittenChroniclesDev.TP.getReboundXYZ
UnwrittenChroniclesZ.doRebound = UnwrittenChroniclesDev.TP.rebound
UnwrittenChroniclesDev.reboundCountdown = UnwrittenChroniclesDev.TP.reboundCountdown
UnwrittenChroniclesZ.reboundCountdown = UnwrittenChroniclesDev.TP.reboundCountdown

function UnwrittenChroniclesDev.TP.doRegularTp(pl, x, y, z)
    if pl and pl ~= getPlayer() then return false end
    UnwrittenChroniclesDev.TP.forceExitCar(pl)
    return UnwrittenChroniclesDev.TP.requestTeleport(x, y, z)
end

function UnwrittenChroniclesDev.TP.forceExitCar(pl)
    pl = pl or getPlayer()
    if not pl then return false end
    if not pl:getVehicle() then return true end
    if ISVehicleMenu and ISVehicleMenu.onExit then ISVehicleMenu.onExit(pl) end
    local vehicle = pl:getVehicle()
    if not vehicle then return true end
    local seat = vehicle:getSeat(pl)
    vehicle:exit(pl)
    if seat and seat >= 0 then
        vehicle:setCharacterPosition(pl, seat, "outside")
        vehicle:transmitCharacterPosition(seat, "outside")
    end
    pl:PlayAnim("Idle")
    triggerEvent("OnExitVehicle", pl)
    vehicle:updateHasExtendOffsetForExitEnd(pl)
    return true
end

UnwrittenChroniclesZ.doRegularTp = UnwrittenChroniclesDev.TP.doRegularTp
UnwrittenChroniclesZ.forceExitCar = UnwrittenChroniclesDev.TP.forceExitCar

Events.OnServerCommand.Remove(UnwrittenChroniclesDev.TP.onServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesDev.TP.onServerCommand)
Events.OnCreatePlayer.Remove(UnwrittenChroniclesDev.TP.spawnRebound)
Events.OnCreatePlayer.Add(UnwrittenChroniclesDev.TP.spawnRebound)
