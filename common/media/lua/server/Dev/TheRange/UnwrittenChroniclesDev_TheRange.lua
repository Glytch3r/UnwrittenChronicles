UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.TheRange = UnwrittenChroniclesDev.TheRange or {}



UnwrittenChroniclesDev.TheRange.module = "UnwrittenChroniclesDevTheRange"
UnwrittenChroniclesDev.TheRange.cardType = "UnwrittenChroniclesZ.TheRangeCard"
UnwrittenChroniclesDev.TheRange.vendorSprites = {
    UnwrittenChroniclesTiles_12 = true,
    UnwrittenChroniclesTiles_13 = true,
    UnwrittenChroniclesTiles_14 = true,
    UnwrittenChroniclesTiles_15 = true,
}
UnwrittenChroniclesDev.TheRange.lastHourly = UnwrittenChroniclesDev.TheRange.lastHourly or {}

function UnwrittenChroniclesDev.TheRange.isCard(card)
    return card and instanceof(card, "InventoryItem") and card:getFullType() == UnwrittenChroniclesDev.TheRange.cardType
end

function UnwrittenChroniclesDev.TheRange.getOwner(card)
    if not UnwrittenChroniclesDev.TheRange.isCard(card) then return "" end
    return tostring(card:getModData().CardOwner or "")
end

function UnwrittenChroniclesDev.TheRange.getCredits(card)
    if not UnwrittenChroniclesDev.TheRange.isCard(card) then return 0 end
    return math.max(0, tonumber(card:getModData().CardCredits) or 0)
end

function UnwrittenChroniclesDev.TheRange.getPoints(card)
    if not UnwrittenChroniclesDev.TheRange.isCard(card) then return 0 end
    return math.max(0, tonumber(card:getModData().CardPoints) or 0)
end

function UnwrittenChroniclesDev.TheRange.setCredits(card, amount)
    if not UnwrittenChroniclesDev.TheRange.isCard(card) then return end
    card:getModData().CardCredits = math.max(0, math.floor(tonumber(amount) or 0))
end

function UnwrittenChroniclesDev.TheRange.setPoints(card, amount)
    if not UnwrittenChroniclesDev.TheRange.isCard(card) then return end
    card:getModData().CardPoints = math.max(0, math.floor(tonumber(amount) or 0))
end

function UnwrittenChroniclesDev.TheRange.normalizeCard(card)
    if not UnwrittenChroniclesDev.TheRange.isCard(card) then return false end
    local modData = card:getModData()
    local changed = false
    if modData.CardOwner == nil then
        modData.CardOwner = ""
        changed = true
    end
    if modData.CardCredits == nil then
        modData.CardCredits = 0
        changed = true
    end
    if modData.CardPoints == nil then
        modData.CardPoints = 0
        changed = true
    end
    return changed
end

function UnwrittenChroniclesDev.TheRange.getCard(pl, cardId)
    if not pl or not cardId then return nil end
    local card = pl:getInventory():getItemById(tonumber(cardId))
    if UnwrittenChroniclesDev.TheRange.isCard(card) then return card end
    return nil
end

function UnwrittenChroniclesDev.TheRange.getMemberCard(pl)
    if not pl then return nil end
    local username = pl:getUsername()
    local items = pl:getInventory():getItems()
    for index = 0, items:size() - 1 do
        local card = items:get(index)
        if UnwrittenChroniclesDev.TheRange.isCard(card) and UnwrittenChroniclesDev.TheRange.getOwner(card) == username then return card end
    end
    return nil
end

function UnwrittenChroniclesDev.TheRange.isStaff(pl)
    if not pl then return false end
    if UnwrittenChroniclesRestore.isAdm(pl) then return true end
    local staff = SandboxVars and SandboxVars.TheRange and SandboxVars.TheRange.Staff or ""
    for username in string.gmatch(tostring(staff), "[^;]+") do
        if username == pl:getUsername() then return true end
    end
    return UnwrittenChroniclesDev.hasTrait(pl, "UnwrittenChroniclesDev:TheRangeStaff") or UnwrittenChroniclesDev.hasTrait(pl, "TheRangeStaff")
end

function UnwrittenChroniclesDev.TheRange.canHunt(pl)
    if UnwrittenChroniclesDev.TheRange.isStaff(pl) then return true end
    local card = UnwrittenChroniclesDev.TheRange.getMemberCard(pl)
    return card and UnwrittenChroniclesDev.TheRange.getCredits(card) > 0 or false
end

function UnwrittenChroniclesDev.TheRange.syncCard(pl, card)
    if not pl or not card then return end
    if syncItemModData then syncItemModData(pl, card) end
    if syncItemFields then syncItemFields(pl, card) end
end

function UnwrittenChroniclesDev.TheRange.reply(pl, text)
    if pl then sendServerCommand(pl, UnwrittenChroniclesDev.TheRange.module, "result", { text = text }) end
end

function UnwrittenChroniclesDev.TheRange.sendPayout(pl, amount, reason)
    if not pl or amount <= 0 then return end
    sendServerCommand(pl, UnwrittenChroniclesDev.TheRange.module, "payout", {
        targetUsername = pl:getUsername(),
        currency = "cash_primary",
        amount = amount,
        accountCurrency = "primary",
        reason = reason,
    })
end

function UnwrittenChroniclesDev.TheRange.updateAccess(pl, sync)
    if not pl or not UnwrittenChroniclesDev.Zones or not UnwrittenChroniclesDev.Zones.Engine then return end
    local engine = UnwrittenChroniclesDev.Zones.Engine
    local username = pl:getUsername()
    if not username or username == "" then return end
    local profile = engine.profiles[username] or { tags = {} }
    profile.tags = profile.tags or {}
    if UnwrittenChroniclesDev.TheRange.isStaff(pl) then profile.tags.range_staff = true end
    if UnwrittenChroniclesDev.TheRange.canHunt(pl) then
        profile.tags.can_hunt = true
    else
        profile.tags.can_hunt = nil
    end
    engine.profiles[username] = profile
    if sync then engine.syncBoundaryState(pl) end
end

function UnwrittenChroniclesDev.TheRange.getHuntZone(pl)
    if not pl or not UnwrittenChroniclesDev.Zones or not UnwrittenChroniclesDev.Zones.Engine then return nil, nil end
    local engine = UnwrittenChroniclesDev.Zones.Engine
    local zone, region = engine.getAuthority(pl:getX(), pl:getY(), pl:getZ(), 0)
    if zone and zone.features and zone.features.isHunt == true then return zone, region end
    return nil, nil
end

function UnwrittenChroniclesDev.TheRange.rebound(pl, zone, region)
    if not pl or not zone or not region or not UnwrittenChroniclesDev.Zones or not UnwrittenChroniclesDev.Zones.Engine then return end
    UnwrittenChroniclesDev.Zones.Engine.reboundPlayer(pl, zone, region, pl:getX(), pl:getY(), pl:getZ())
end

function UnwrittenChroniclesDev.TheRange.getSpriteName(obj)
    if not obj or not obj.getSprite then return nil end
    local sprite = obj:getSprite()
    return sprite and sprite:getName() or nil
end

function UnwrittenChroniclesDev.TheRange.getVendor(args)
    local x = math.floor(tonumber(args and args.x) or -1)
    local y = math.floor(tonumber(args and args.y) or -1)
    local z = math.floor(tonumber(args and args.z) or -1)
    if x < 0 or y < 0 or z < 0 then return nil end
    local sq = getCell():getGridSquare(x, y, z)
    if not sq then return nil end
    local objects = sq:getObjects()
    for index = 0, objects:size() - 1 do
        local obj = objects:get(index)
        if UnwrittenChroniclesDev.TheRange.vendorSprites[UnwrittenChroniclesDev.TheRange.getSpriteName(obj)] then return obj end
    end
    return nil
end

function UnwrittenChroniclesDev.TheRange.isNear(pl, obj)
    if not pl or not obj or not obj.getSquare then return false end
    local sq = obj:getSquare()
    if not sq then return false end
    local dx = pl:getX() - sq:getX()
    local dy = pl:getY() - sq:getY()
    return dx * dx + dy * dy <= 9
end

function UnwrittenChroniclesDev.TheRange.getEarnings(obj)
    if not obj then return 0 end
    return math.max(0, tonumber(obj:getModData().TheRangeEarnings) or 0)
end

function UnwrittenChroniclesDev.TheRange.setEarnings(obj, amount)
    if not obj then return end
    obj:getModData().TheRangeEarnings = math.max(0, math.floor(tonumber(amount) or 0))
    obj:transmitModData()
end

function UnwrittenChroniclesDev.TheRange.register(pl, args)
    local card = UnwrittenChroniclesDev.TheRange.getCard(pl, args and args.cardId)
    if not card then return UnwrittenChroniclesDev.TheRange.reply(pl, "The Range card was not found.") end
    UnwrittenChroniclesDev.TheRange.normalizeCard(card)
    local owner = UnwrittenChroniclesDev.TheRange.getOwner(card)
    if owner ~= "" and owner ~= pl:getUsername() then return UnwrittenChroniclesDev.TheRange.reply(pl, "That card belongs to another player.") end
    card:getModData().CardOwner = pl:getUsername()
    UnwrittenChroniclesDev.TheRange.syncCard(pl, card)
    UnwrittenChroniclesDev.TheRange.updateAccess(pl, true)
    UnwrittenChroniclesDev.TheRange.reply(pl, "The Range card registered.")
end

function UnwrittenChroniclesDev.TheRange.credit(pl, args)
    if not UnwrittenChroniclesRestore.isAdm(pl) then return end
    local card = UnwrittenChroniclesDev.TheRange.getCard(pl, args and args.cardId)
    if not card then return UnwrittenChroniclesDev.TheRange.reply(pl, "The Range card was not found.") end
    UnwrittenChroniclesDev.TheRange.normalizeCard(card)
    local amount = math.floor(tonumber(args and args.amount) or 0)
    if amount == 0 then return end
    UnwrittenChroniclesDev.TheRange.setCredits(card, UnwrittenChroniclesDev.TheRange.getCredits(card) + amount)
    UnwrittenChroniclesDev.TheRange.syncCard(pl, card)
    UnwrittenChroniclesDev.TheRange.updateAccess(pl, true)
end

function UnwrittenChroniclesDev.TheRange.points(pl, args)
    if not UnwrittenChroniclesRestore.isAdm(pl) then return end
    local card = UnwrittenChroniclesDev.TheRange.getCard(pl, args and args.cardId)
    if not card then return UnwrittenChroniclesDev.TheRange.reply(pl, "The Range card was not found.") end
    UnwrittenChroniclesDev.TheRange.normalizeCard(card)
    local amount = math.floor(tonumber(args and args.amount) or 0)
    if amount == 0 then return end
    UnwrittenChroniclesDev.TheRange.setPoints(card, UnwrittenChroniclesDev.TheRange.getPoints(card) + amount)
    UnwrittenChroniclesDev.TheRange.syncCard(pl, card)
end

function UnwrittenChroniclesDev.TheRange.hourly(pl, args)
    local card = UnwrittenChroniclesDev.TheRange.getCard(pl, args and args.cardId)
    if not card or UnwrittenChroniclesDev.TheRange.getOwner(card) ~= pl:getUsername() then return end
    local zone, region = UnwrittenChroniclesDev.TheRange.getHuntZone(pl)
    if not zone then return end
    local hour = math.floor(getGameTime():getWorldAgeHours())
    if UnwrittenChroniclesDev.TheRange.lastHourly[pl:getUsername()] == hour then return end
    UnwrittenChroniclesDev.TheRange.lastHourly[pl:getUsername()] = hour
    UnwrittenChroniclesDev.TheRange.setCredits(card, UnwrittenChroniclesDev.TheRange.getCredits(card) - 1)
    UnwrittenChroniclesDev.TheRange.syncCard(pl, card)
    UnwrittenChroniclesDev.TheRange.updateAccess(pl, true)
    if UnwrittenChroniclesDev.TheRange.getCredits(card) <= 0 then
        UnwrittenChroniclesDev.TheRange.rebound(pl, zone, region)
        UnwrittenChroniclesDev.TheRange.reply(pl, "The Range credit expired.")
    end
end

function UnwrittenChroniclesDev.TheRange.prey(pl, args)
    local card = UnwrittenChroniclesDev.TheRange.getCard(pl, args and args.cardId)
    if not card or UnwrittenChroniclesDev.TheRange.getOwner(card) ~= pl:getUsername() then return end
    if not UnwrittenChroniclesDev.TheRange.getHuntZone(pl) or UnwrittenChroniclesDev.TheRange.getCredits(card) <= 0 then return end
    local amount = math.floor(tonumber(SandboxVars and SandboxVars.TheRange and SandboxVars.TheRange.PointsPerKill) or 3)
    if amount <= 0 then return end
    UnwrittenChroniclesDev.TheRange.setPoints(card, UnwrittenChroniclesDev.TheRange.getPoints(card) + amount)
    UnwrittenChroniclesDev.TheRange.syncCard(pl, card)
    UnwrittenChroniclesDev.TheRange.reply(pl, "The Range points: " .. tostring(UnwrittenChroniclesDev.TheRange.getPoints(card)))
end

function UnwrittenChroniclesDev.TheRange.exchange(pl, args)
    local card = UnwrittenChroniclesDev.TheRange.getCard(pl, args and args.cardId)
    local vendor = UnwrittenChroniclesDev.TheRange.getVendor(args)
    local amount = math.floor(tonumber(args and args.amount) or 0)
    if not card or UnwrittenChroniclesDev.TheRange.getOwner(card) ~= pl:getUsername() or not vendor or not UnwrittenChroniclesDev.TheRange.isNear(pl, vendor) or amount <= 0 then return end
    if amount > UnwrittenChroniclesDev.TheRange.getPoints(card) then return UnwrittenChroniclesDev.TheRange.reply(pl, "Not enough The Range points.") end
    local price = tonumber(SandboxVars and SandboxVars.TheRange and SandboxVars.TheRange.CreditPrice) or 1
    local percent = tonumber(SandboxVars and SandboxVars.TheRange and SandboxVars.TheRange.ExchangePercent) or 0
    percent = math.max(0, math.min(1, percent))
    local gross = amount * math.max(0, price)
    local tax = math.floor(gross * percent)
    local payout = math.floor(gross - tax)
    if payout <= 0 then return UnwrittenChroniclesDev.TheRange.reply(pl, "The exchange value is zero.") end
    UnwrittenChroniclesDev.TheRange.setPoints(card, UnwrittenChroniclesDev.TheRange.getPoints(card) - amount)
    UnwrittenChroniclesDev.TheRange.setEarnings(vendor, UnwrittenChroniclesDev.TheRange.getEarnings(vendor) + tax)
    UnwrittenChroniclesDev.TheRange.syncCard(pl, card)
    UnwrittenChroniclesDev.TheRange.sendPayout(pl, payout, "points_exchange")
end

function UnwrittenChroniclesDev.TheRange.withdraw(pl, args)
    local vendor = UnwrittenChroniclesDev.TheRange.getVendor(args)
    local amount = math.floor(tonumber(args and args.amount) or 0)
    if not UnwrittenChroniclesDev.TheRange.isStaff(pl) or not vendor or not UnwrittenChroniclesDev.TheRange.isNear(pl, vendor) or amount <= 0 then return end
    local earnings = UnwrittenChroniclesDev.TheRange.getEarnings(vendor)
    if earnings <= 0 then return UnwrittenChroniclesDev.TheRange.reply(pl, "No The Range earnings are available.") end
    amount = math.min(amount, earnings)
    UnwrittenChroniclesDev.TheRange.setEarnings(vendor, earnings - amount)
    UnwrittenChroniclesDev.TheRange.sendPayout(pl, amount, "paycheck")
end

function UnwrittenChroniclesDev.TheRange.sync(pl)
    UnwrittenChroniclesDev.TheRange.updateAccess(pl, true)
end

function UnwrittenChroniclesDev.TheRange.onClientCommand(module, command, pl, args)
    if module ~= UnwrittenChroniclesDev.TheRange.module or not pl then return end
    if command == "register" then
        UnwrittenChroniclesDev.TheRange.register(pl, args)
    elseif command == "credit" then
        UnwrittenChroniclesDev.TheRange.credit(pl, args)
    elseif command == "points" then
        UnwrittenChroniclesDev.TheRange.points(pl, args)
    elseif command == "hourly" then
        UnwrittenChroniclesDev.TheRange.hourly(pl, args)
    elseif command == "prey" then
        UnwrittenChroniclesDev.TheRange.prey(pl, args)
    elseif command == "exchange" then
        UnwrittenChroniclesDev.TheRange.exchange(pl, args)
    elseif command == "withdraw" then
        UnwrittenChroniclesDev.TheRange.withdraw(pl, args)
    elseif command == "sync" then
        UnwrittenChroniclesDev.TheRange.sync(pl)
    end
end

function UnwrittenChroniclesDev.TheRange.onPlayerMove(pl)
    UnwrittenChroniclesDev.TheRange.updateAccess(pl, false)
end

UnwrittenChroniclesDev.TheRange.moveWatch = UnwrittenChroniclesDev.TheRange.moveWatch or {}
function UnwrittenChroniclesDev.TheRange.onMoveTick()
    if isClient and isClient() and not (isServer and isServer()) then return end
    local now = getTimestampMs()
    if UnwrittenChroniclesDev.TheRange.moveTickAt and now >= UnwrittenChroniclesDev.TheRange.moveTickAt
        and now - UnwrittenChroniclesDev.TheRange.moveTickAt < 500 then return end
    UnwrittenChroniclesDev.TheRange.moveTickAt = now
    UnwrittenChroniclesRestore.forEachMovedPlayer(UnwrittenChroniclesDev.TheRange.moveWatch, UnwrittenChroniclesDev.TheRange.onPlayerMove)
end

Events.OnClientCommand.Remove(UnwrittenChroniclesDev.TheRange.onClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesDev.TheRange.onClientCommand)
Events.OnTick.Remove(UnwrittenChroniclesDev.TheRange.onMoveTick)
Events.OnTick.Add(UnwrittenChroniclesDev.TheRange.onMoveTick)
