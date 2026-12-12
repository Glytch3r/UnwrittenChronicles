UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.TrailerBrake = UnwrittenChroniclesDev.TrailerBrake or {}
UnwrittenChroniclesDev.TrailerBrake.distanceByVehicle = UnwrittenChroniclesDev.TrailerBrake.distanceByVehicle or {}

function UnwrittenChroniclesDev.TrailerBrake.moveVehicle(vehicle, x, y, z)
    if not vehicle or not x or not y or not z then return false end
    local transform = BaseVehicle.allocTransform()
    vehicle:getWorldTransform(transform)
    local origin = transform:getOrigin()
    origin:set(origin:x() + (x - vehicle:getX()), origin:y() + (z - vehicle:getZ()), origin:z() + (y - vehicle:getY()))
    vehicle:setWorldTransform(transform)
    BaseVehicle.releaseTransform(transform)
    pcall(vehicle.update, vehicle)
    pcall(vehicle.updateControls, vehicle)
    pcall(vehicle.updateBulletStats, vehicle)
    pcall(vehicle.updatePhysics, vehicle)
    pcall(vehicle.updatePhysicsNetwork, vehicle)
    return true
end

function UnwrittenChroniclesDev.TrailerBrake.onTick()
    local pl = getPlayer()
    local car = pl and pl:getVehicle() or nil
    if not car or car:getDriver() ~= pl then return end

    local car2 = car:getVehicleTowing()
    if not car2 then return end

    local dx = car2:getX() - car:getX()
    local dy = car2:getY() - car:getY()
    local dz = car2:getZ() - car:getZ()
    local distance = dx * dx + dy * dy + dz * dz
    local carId = car:getId()
    local previousDistance = UnwrittenChroniclesDev.TrailerBrake.distanceByVehicle[carId]
    local fix = SandboxVars and SandboxVars.UnwrittenChroniclesZ and SandboxVars.UnwrittenChroniclesZ.TrailerBrakeFix or 1

    if isKeyDown("Brake") and fix == 2 then
        car2:setForceBrake()
    elseif isKeyDown("Brake") and fix == 3 and previousDistance and distance < previousDistance.distance then
        UnwrittenChroniclesDev.TrailerBrake.moveVehicle(car2, car:getX() + previousDistance.x, car:getY() + previousDistance.y, car:getZ() + previousDistance.z)
        return
    end

    UnwrittenChroniclesDev.TrailerBrake.distanceByVehicle[carId] = { x = dx, y = dy, z = dz, distance = distance }
end

--Events.OnTick.Remove(UnwrittenChroniclesDev.TrailerBrake.onTick)
--Events.OnTick.Add(UnwrittenChroniclesDev.TrailerBrake.onTick)


--[[ 
UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.TrailerBrake = UnwrittenChroniclesDev.TrailerBrake or {}

function UnwrittenChroniclesDev.TrailerBrake.onTick()
    local pl = getPlayer()
    local car = pl and pl:getVehicle() or nil
    if not car or car:getDriver() ~= pl then return end

    local car2 = car:getVehicleTowing()
    local controller = car:getController()
    if not car2 or not controller or not controller:isBrakePedalPressed() then return end
    if car2.getController then
        car2:setForceBrake()
    end
end

Events.OnTick.Remove(UnwrittenChroniclesDev.TrailerBrake.onTick)
Events.OnTick.Add(UnwrittenChroniclesDev.TrailerBrake.onTick)
 ]]
