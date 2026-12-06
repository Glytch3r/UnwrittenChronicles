UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.TheRange = UnwrittenChroniclesDev.TheRange or {}


UnwrittenChroniclesDev.TheRange.module = "UnwrittenChroniclesDevTheRange"
UnwrittenChroniclesDev.TheRange.cardType = "UnwrittenChroniclesZ.TheRangeCard"
UnwrittenChroniclesDev.TheRange.staffTrait = "UnwrittenChroniclesDev:TheRangeStaff"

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

function UnwrittenChroniclesDev.TheRange.getCardId(card)
    if not UnwrittenChroniclesDev.TheRange.isCard(card) then return nil end
    return card:getID()
end

function UnwrittenChroniclesDev.TheRange.getCards(items)
    local cards = {}
    local found = {}
    local function addCard(card)
        if not UnwrittenChroniclesDev.TheRange.isCard(card) then return end
        local id = card:getID()
        if found[id] then return end
        found[id] = true
        cards[#cards + 1] = card
    end
    if UnwrittenChroniclesDev.TheRange.isCard(items) then
        addCard(items)
        return cards
    end
    for _, entry in ipairs(items or {}) do
        if UnwrittenChroniclesDev.TheRange.isCard(entry) then
            addCard(entry)
        elseif type(entry) == "table" and entry.items then
            for _, item in ipairs(entry.items) do
                addCard(item)
            end
        end
    end
    return cards
end

function UnwrittenChroniclesDev.TheRange.getCard(pl)
    pl = pl or getPlayer()
    if not pl then return nil end
    local username = pl:getUsername()
    local inventory = pl:getInventory()
    if not inventory then return nil end
    local items = inventory:getItems()
    for index = 0, items:size() - 1 do
        local card = items:get(index)
        if UnwrittenChroniclesDev.TheRange.isCard(card) and UnwrittenChroniclesDev.TheRange.getOwner(card) == username then return card end
    end
    return nil
end

function UnwrittenChroniclesDev.TheRange.getTotalsString(pl)
    local card = UnwrittenChroniclesDev.TheRange.getCard(pl)
    if not card then return "Credits: 0\nPoints: 0" end
    return "Credits: " .. tostring(UnwrittenChroniclesDev.TheRange.getCredits(card)) .. "\nPoints: " .. tostring(UnwrittenChroniclesDev.TheRange.getPoints(card))
end

function UnwrittenChroniclesDev.TheRange.isStaff(pl)
    pl = pl or getPlayer()
    if not pl then return false end
    if UnwrittenChroniclesRestore.isAdm(pl) then return true end
    if UnwrittenChroniclesDev.hasTrait(pl, UnwrittenChroniclesDev.TheRange.staffTrait) or UnwrittenChroniclesDev.hasTrait(pl, "TheRangeStaff") then return true end
    local staff = SandboxVars.TheRange and SandboxVars.TheRange.Staff or ""
    for username in string.gmatch(tostring(staff), "[^;]+") do
        if username == pl:getUsername() then return true end
    end
    return false
end

function UnwrittenChroniclesDev.TheRange.isMember(pl)
    return UnwrittenChroniclesDev.TheRange.getCard(pl) ~= nil
end

function UnwrittenChroniclesDev.TheRange.isHuntZone(pl)
    if not pl or not UnwrittenChroniclesDev.Zones or not UnwrittenChroniclesDev.Zones.Border or not UnwrittenChroniclesDev.Zones.Border.getAuthorityAt then return false end
    local zone = UnwrittenChroniclesDev.Zones.Border.getAuthorityAt(pl:getX(), pl:getY(), pl:getZ(), 0)
    return zone and zone.features and zone.features.isHunt == true or false
end

function UnwrittenChroniclesDev.TheRange.request(command, args)
    if not sendClientCommand then return end
    sendClientCommand(UnwrittenChroniclesDev.TheRange.module, command, args or {})
end

function UnwrittenChroniclesDev.TheRange.requestRegister(card)
    local cardId = UnwrittenChroniclesDev.TheRange.getCardId(card)
    if not cardId then return end
    UnwrittenChroniclesDev.TheRange.request("register", { cardId = cardId })
end

function UnwrittenChroniclesDev.TheRange.requestCredit(card, amount)
    local cardId = UnwrittenChroniclesDev.TheRange.getCardId(card)
    if not cardId then return end
    UnwrittenChroniclesDev.TheRange.request("credit", { cardId = cardId, amount = amount })
end

function UnwrittenChroniclesDev.TheRange.requestPoints(card, amount)
    local cardId = UnwrittenChroniclesDev.TheRange.getCardId(card)
    if not cardId then return end
    UnwrittenChroniclesDev.TheRange.request("points", { cardId = cardId, amount = amount })
end

function UnwrittenChroniclesDev.TheRange.requestHourly()
    local pl = getPlayer()
    local card = UnwrittenChroniclesDev.TheRange.getCard(pl)
    if not card or not UnwrittenChroniclesDev.TheRange.isHuntZone(pl) then return end
    UnwrittenChroniclesDev.TheRange.request("hourly", { cardId = UnwrittenChroniclesDev.TheRange.getCardId(card) })
end

function UnwrittenChroniclesDev.TheRange.requestPreyReward(zed)
    local pl = getPlayer()
    local card = UnwrittenChroniclesDev.TheRange.getCard(pl)
    if not card or not zed or not UnwrittenChroniclesDev.TheRange.isHuntZone(pl) then return end
    UnwrittenChroniclesDev.TheRange.request("prey", { cardId = UnwrittenChroniclesDev.TheRange.getCardId(card) })
end

function UnwrittenChroniclesDev.TheRange.requestSync()
    UnwrittenChroniclesDev.TheRange.request("sync", {})
end

function UnwrittenChroniclesDev.TheRange.onServerCommand(module, command, args)
    if module ~= UnwrittenChroniclesDev.TheRange.module then return end
    if command == "result" and args and args.text then
        local pl = getPlayer()
        if pl then pl:setHaloNote(tostring(args.text), 150, 250, 150, 900) end
    elseif command == "payout" and args and sendClientCommand then
        sendClientCommand("btse_economy", "sendPayment", args)
    end
end

Events.OnServerCommand.Remove(UnwrittenChroniclesDev.TheRange.onServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesDev.TheRange.onServerCommand)
Events.OnCreatePlayer.Remove(UnwrittenChroniclesDev.TheRange.requestSync)
Events.OnCreatePlayer.Add(UnwrittenChroniclesDev.TheRange.requestSync)
Events.EveryHours.Remove(UnwrittenChroniclesDev.TheRange.requestHourly)
Events.EveryHours.Add(UnwrittenChroniclesDev.TheRange.requestHourly)
