UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}
UnwrittenChroniclesRestore.Prism = UnwrittenChroniclesRestore.Prism or {}

UnwrittenChroniclesRestore.Prism.module = "UnwrittenChroniclesRestore_Prism"
UnwrittenChroniclesRestore.Prism.command = "cast"
UnwrittenChroniclesRestore.Prism.activeLights = UnwrittenChroniclesRestore.Prism.activeLights or {}
UnwrittenChroniclesRestore.Prism.nextID = UnwrittenChroniclesRestore.Prism.nextID or 0
UnwrittenChroniclesRestore.Prism.weaponDefaults = UnwrittenChroniclesRestore.Prism.weaponDefaults or {}
UnwrittenChroniclesRestore.Prism.weaponDefaults.a = 1
UnwrittenChroniclesRestore.Prism.weaponDefaults.rad = 6
UnwrittenChroniclesRestore.Prism.weaponDefaults.decay = 2.5
UnwrittenChroniclesRestore.Prism.weaponDefaults.isFade = true

function UnwrittenChroniclesRestore.Prism.clamp(var, min, max)
    var = tonumber(var) or min
    if var < min then return min end
    if var > max then return max end
    return var
end

function UnwrittenChroniclesRestore.Prism.normalize(args)
    if type(args) ~= "table" then return nil end
    if tonumber(args.x) == nil or tonumber(args.y) == nil or tonumber(args.z) == nil then return nil end
    return {
        id = args.id and tostring(args.id) or nil,
        x = math.floor(tonumber(args.x)),
        y = math.floor(tonumber(args.y)),
        z = math.floor(UnwrittenChroniclesRestore.Prism.clamp(args.z, -32, 31)),
        r = UnwrittenChroniclesRestore.Prism.clamp(args.r, 0, 1),
        g = UnwrittenChroniclesRestore.Prism.clamp(args.g, 0, 1),
        b = UnwrittenChroniclesRestore.Prism.clamp(args.b, 0, 1),
        a = UnwrittenChroniclesRestore.Prism.clamp(args.a, 0, 1),
        rad = math.floor(UnwrittenChroniclesRestore.Prism.clamp(args.rad, 1, 30)),
        decay = UnwrittenChroniclesRestore.Prism.clamp(args.decay, 0.05, 3600),
        isFade = args.isFade == true,
    }
end

function UnwrittenChroniclesRestore.Prism.remove(id)
    local entry = UnwrittenChroniclesRestore.Prism.activeLights[id]
    if not entry then return end
    local cell = getCell and getCell() or nil
    if cell and entry.light then
        cell:removeLamppost(entry.light)
    end
    UnwrittenChroniclesRestore.Prism.activeLights[id] = nil
end

function UnwrittenChroniclesRestore.Prism.addLocal(args)
    args = UnwrittenChroniclesRestore.Prism.normalize(args)
    if not args then return nil end

    UnwrittenChroniclesRestore.Prism.nextID = UnwrittenChroniclesRestore.Prism.nextID + 1
    local id = args.id or "local:" .. tostring(getTimestampMs()) .. ":" .. tostring(UnwrittenChroniclesRestore.Prism.nextID)
    UnwrittenChroniclesRestore.Prism.remove(id)

    local cell = getCell and getCell() or nil
    if not cell then return nil end

    local light = cell:addLamppost(args.x, args.y, args.z, args.r * args.a, args.g * args.a, args.b * args.a, args.rad)
    if not light then return nil end

    UnwrittenChroniclesRestore.Prism.activeLights[id] = {
        id = id,
        light = light,
        args = args,
        startedAt = getTimestampMs(),
        expiresAt = getTimestampMs() + (args.decay * 1000),
        lastFactor = 1,
    }
    return id
end

function UnwrittenChroniclesRestore.Prism.refresh(entry, factor)
    local cell = getCell and getCell() or nil
    if not cell then return end
    if entry.light then
        cell:removeLamppost(entry.light)
    end
    local args = entry.args
    entry.light = cell:addLamppost(args.x, args.y, args.z, args.r * args.a * factor, args.g * args.a * factor, args.b * args.a * factor, args.rad)
    entry.lastFactor = factor
end

function UnwrittenChroniclesRestore.Prism.update()
    local now = getTimestampMs()
    local expired = {}
    for id, entry in pairs(UnwrittenChroniclesRestore.Prism.activeLights) do
        if now >= entry.expiresAt then
            expired[#expired + 1] = id
        elseif entry.args.isFade then
            local duration = entry.expiresAt - entry.startedAt
            local factor = UnwrittenChroniclesRestore.Prism.clamp((entry.expiresAt - now) / duration, 0, 1)
            if math.abs(factor - entry.lastFactor) >= 0.01 then
                UnwrittenChroniclesRestore.Prism.refresh(entry, factor)
            end
        end
    end
    for i = 1, #expired do
        UnwrittenChroniclesRestore.Prism.remove(expired[i])
    end
end

function UnwrittenChroniclesRestore.Prism.getActiveCount()
    local count = 0
    for _ in pairs(UnwrittenChroniclesRestore.Prism.activeLights) do
        count = count + 1
    end
    return count
end

function UnwrittenChroniclesRestore.Prism.cast(x, y, z, r, g, b, a, rad, decay, isFade)
    local args = UnwrittenChroniclesRestore.Prism.normalize({
        x = x,
        y = y,
        z = z,
        r = r,
        g = g,
        b = b,
        a = a,
        rad = rad,
        decay = decay,
        isFade = isFade,
    })
    if not args then return false end

    if isClient and isClient() then
        sendClientCommand(UnwrittenChroniclesRestore.Prism.module, UnwrittenChroniclesRestore.Prism.command, args)
        return true
    end
    if not (isServer and isServer()) then
        UnwrittenChroniclesRestore.Prism.addLocal(args)
        return true
    end
    return false
end

function UnwrittenChroniclesRestore.Prism.castOnPlayer(pl, r, g, b, a, rad, decay, isFade)
    pl = pl or getPlayer()
    if not pl then return false end
    return UnwrittenChroniclesRestore.Prism.cast(pl:getX(), pl:getY(), pl:getZ(), r, g, b, a, rad, decay, isFade)
end

function UnwrittenChroniclesRestore.Prism.parsePrismData(var)
    if type(var) ~= "string" then return nil end
    local params = {}
    for value in string.gmatch(var .. ":", "(.-):") do
        params[#params + 1] = string.match(value, "^%s*(.-)%s*$")
    end
    if #params < 3 or #params > 7 then return nil end
    local r, g, b = tonumber(params[1]), tonumber(params[2]), tonumber(params[3])
    if r == nil or g == nil or b == nil then return nil end
    local a = UnwrittenChroniclesRestore.Prism.weaponDefaults.a
    local rad = UnwrittenChroniclesRestore.Prism.weaponDefaults.rad
    local decay = UnwrittenChroniclesRestore.Prism.weaponDefaults.decay
    if params[4] ~= nil and params[4] ~= "" then
        a = tonumber(params[4])
    end
    if params[5] ~= nil and params[5] ~= "" then
        rad = tonumber(params[5])
    end
    if params[6] ~= nil and params[6] ~= "" then
        decay = tonumber(params[6])
    end
    local isFade = UnwrittenChroniclesRestore.Prism.weaponDefaults.isFade
    if params[7] ~= nil and params[7] ~= "" then
        if string.lower(params[7]) == "true" then
            isFade = true
        elseif string.lower(params[7]) == "false" then
            isFade = false
        else
            return nil
        end
    end
    if a == nil or rad == nil or decay == nil then return nil end
    return { r = r, g = g, b = b, a = a, rad = rad, decay = decay, isFade = isFade }
end

function UnwrittenChroniclesRestore.Prism.onWeaponSwing(pl, weapon)
    if not pl or not weapon or not weapon.getModData then return end
    local md = weapon:getModData()
    if not md then return end

    local prismData = UnwrittenChroniclesRestore.Prism.parsePrismData(md.PrismData)
    if not prismData then return end

    local x = round(pl:getX())
    local y = round(pl:getY())
    local z = round(pl:getZ()) or 0
    UnwrittenChroniclesRestore.Prism.cast(x, y, z, prismData.r, prismData.g, prismData.b, prismData.a, prismData.rad, prismData.decay, prismData.isFade)
end
if isClient and isClient() then
    Events.OnWeaponSwingHitPoint.Remove(UnwrittenChroniclesRestore.Prism.onWeaponSwing)
    Events.OnWeaponSwingHitPoint.Add(UnwrittenChroniclesRestore.Prism.onWeaponSwing)
end

function UnwrittenChroniclesRestore.Prism.debugTest()
    return UnwrittenChroniclesRestore.Prism.castOnPlayer(getPlayer(), 1, 1, 1, 1, 15, 5, true)
end

function UnwrittenChroniclesRestore.Prism.receive(module, command, args)
    if module ~= UnwrittenChroniclesRestore.Prism.module or command ~= UnwrittenChroniclesRestore.Prism.command then return end
    UnwrittenChroniclesRestore.Prism.addLocal(args)
end

UnwrittenChroniclesRestore.Prism.relayAt = UnwrittenChroniclesRestore.Prism.relayAt or {}

function UnwrittenChroniclesRestore.Prism.relay(module, command, sender, args)
    if module ~= UnwrittenChroniclesRestore.Prism.module or command ~= UnwrittenChroniclesRestore.Prism.command then return end
    if not sender or not args then return end
    local user = tostring(sender:getUsername() or sender:getOnlineID() or "")
    if user == "" then return end
    local now = getTimestampMs()
    local last = UnwrittenChroniclesRestore.Prism.relayAt[user] or 0
    if now - last < 200 then return end
    UnwrittenChroniclesRestore.Prism.relayAt[user] = now
    args = UnwrittenChroniclesRestore.Prism.normalize(args)
    if not args then return end
    args.x = round(sender:getX())
    args.y = round(sender:getY())
    args.z = round(sender:getZ())
    UnwrittenChroniclesRestore.Prism.nextID = UnwrittenChroniclesRestore.Prism.nextID + 1
    local plID = sender:getOnlineID()
    args.id = tostring(plID) .. ":" .. tostring(getTimestampMs()) .. ":" .. tostring(UnwrittenChroniclesRestore.Prism.nextID)
    sendServerCommand(UnwrittenChroniclesRestore.Prism.module, UnwrittenChroniclesRestore.Prism.command, args)
end

if isClient and isClient() then
    Events.OnTick.Remove(UnwrittenChroniclesRestore.Prism.update)
    Events.OnTick.Add(UnwrittenChroniclesRestore.Prism.update)
    Events.OnServerCommand.Remove(UnwrittenChroniclesRestore.Prism.receive)
    Events.OnServerCommand.Add(UnwrittenChroniclesRestore.Prism.receive)
elseif isServer and isServer() then
    Events.OnClientCommand.Remove(UnwrittenChroniclesRestore.Prism.relay)
    Events.OnClientCommand.Add(UnwrittenChroniclesRestore.Prism.relay)
end
