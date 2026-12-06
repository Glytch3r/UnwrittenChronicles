UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.TheRange = UnwrittenChroniclesDev.TheRange or {}
UnwrittenChroniclesDev.TheRange.Context = UnwrittenChroniclesDev.TheRange.Context or {}


UnwrittenChroniclesDev.TheRange.Context.vendorSprites = {
    UnwrittenChroniclesTiles_12 = true,
    UnwrittenChroniclesTiles_13 = true,
    UnwrittenChroniclesTiles_14 = true,
    UnwrittenChroniclesTiles_15 = true,
}

function UnwrittenChroniclesDev.TheRange.Context.getSpriteName(obj)
    if not obj or not obj.getSprite then return nil end
    local sprite = obj:getSprite()
    return sprite and sprite:getName() or nil
end

function UnwrittenChroniclesDev.TheRange.Context.isVendor(obj)
    return UnwrittenChroniclesDev.TheRange.Context.vendorSprites[UnwrittenChroniclesDev.TheRange.Context.getSpriteName(obj)] == true
end

function UnwrittenChroniclesDev.TheRange.Context.getClickedSquare()
    if ISWorldObjectContextMenu and ISWorldObjectContextMenu.fetchVars then
        return ISWorldObjectContextMenu.fetchVars.clickedSquare
    end
    return clickedSquare
end

function UnwrittenChroniclesDev.TheRange.Context.findVendor()
    local sq = UnwrittenChroniclesDev.TheRange.Context.getClickedSquare()
    if not sq then return nil end
    local objects = sq:getObjects()
    for index = 0, objects:size() - 1 do
        local obj = objects:get(index)
        if UnwrittenChroniclesDev.TheRange.Context.isVendor(obj) then return obj end
    end
    return nil
end

function UnwrittenChroniclesDev.TheRange.Context.getVendorArgs(obj)
    if not obj or not obj.getSquare then return nil end
    local sq = obj:getSquare()
    if not sq then return nil end
    return { x = sq:getX(), y = sq:getY(), z = sq:getZ() }
end

function UnwrittenChroniclesDev.TheRange.Context.getEarnings(obj)
    if not obj or not obj.getModData then return 0 end
    return math.max(0, tonumber(obj:getModData().TheRangeEarnings) or 0)
end

function UnwrittenChroniclesDev.TheRange.Context.close(context)
    if context and context.hideAndChildren then context:hideAndChildren() end
end

function UnwrittenChroniclesDev.TheRange.Context.onWithdrawAmount(target, button, vendor)
    if not button or button.internal ~= "OK" or not button.parent or not button.parent.entry or not vendor then return end
    local value = math.floor(tonumber(button.parent.entry:getText()) or 0)
    if value <= 0 then return end
    UnwrittenChroniclesDev.TheRange.request("withdraw", { x = vendor.x, y = vendor.y, z = vendor.z, amount = value })
end

function UnwrittenChroniclesDev.TheRange.Context.onExchangeAmount(target, button, args)
    if not button or button.internal ~= "OK" or not button.parent or not button.parent.entry or not args then return end
    local value = math.floor(tonumber(button.parent.entry:getText()) or 0)
    if value <= 0 then return end
    UnwrittenChroniclesDev.TheRange.request("exchange", {
        cardId = args.cardId,
        x = args.x,
        y = args.y,
        z = args.z,
        amount = value,
    })
end

function UnwrittenChroniclesDev.TheRange.Context.withdrawPrompt(pl, obj)
    local vendor = UnwrittenChroniclesDev.TheRange.Context.getVendorArgs(obj)
    local earnings = UnwrittenChroniclesDev.TheRange.Context.getEarnings(obj)
    if not pl or not vendor or earnings <= 0 then return end
    local modal = ISTextBox:new(0, 0, 300, 150, "Withdraw Amount", tostring(earnings), UnwrittenChroniclesDev.TheRange.Context, UnwrittenChroniclesDev.TheRange.Context.onWithdrawAmount, pl:getPlayerNum(), vendor)
    modal:initialise()
    modal:setOnlyNumbers(true)
    modal:addToUIManager()
end

function UnwrittenChroniclesDev.TheRange.Context.exchangePrompt(pl, obj)
    local card = UnwrittenChroniclesDev.TheRange.getCard(pl)
    local vendor = UnwrittenChroniclesDev.TheRange.Context.getVendorArgs(obj)
    local points = UnwrittenChroniclesDev.TheRange.getPoints(card)
    if not pl or not card or not vendor or points <= 0 then return end
    local args = { cardId = UnwrittenChroniclesDev.TheRange.getCardId(card), x = vendor.x, y = vendor.y, z = vendor.z }
    local modal = ISTextBox:new(0, 0, 300, 150, "Points Exchange", tostring(points), UnwrittenChroniclesDev.TheRange.Context, UnwrittenChroniclesDev.TheRange.Context.onExchangeAmount, pl:getPlayerNum(), args)
    modal:initialise()
    modal:setOnlyNumbers(true)
    modal:addToUIManager()
end

function UnwrittenChroniclesDev.TheRange.Context.requestRegister(cards, context)
    for _, card in ipairs(cards) do UnwrittenChroniclesDev.TheRange.requestRegister(card) end
    UnwrittenChroniclesDev.TheRange.Context.close(context)
end

function UnwrittenChroniclesDev.TheRange.Context.requestCredit(cards, amount, context)
    for _, card in ipairs(cards) do UnwrittenChroniclesDev.TheRange.requestCredit(card, amount) end
    UnwrittenChroniclesDev.TheRange.Context.close(context)
end

function UnwrittenChroniclesDev.TheRange.Context.requestPoints(cards, amount, context)
    for _, card in ipairs(cards) do UnwrittenChroniclesDev.TheRange.requestPoints(card, amount) end
    UnwrittenChroniclesDev.TheRange.Context.close(context)
end

function UnwrittenChroniclesDev.TheRange.Context.addCardContext(plNum, context, items)
    local pl = getSpecificPlayer(plNum)
    local cards = UnwrittenChroniclesDev.TheRange.getCards(items)
    if not pl or #cards == 0 then return end
    local root = context:addOption("The Range")
    root.iconTexture = getTexture("media/textures/TheRange.png")
    local submenu = ISContextMenu:getNew(context)
    context:addSubMenu(root, submenu)
    local card = cards[1]
    local owner = UnwrittenChroniclesDev.TheRange.getOwner(card)
    local info = submenu:addOption(card:getDisplayName() .. " | Owner: " .. (owner ~= "" and owner or "None"))
    info.notAvailable = true
    local register = submenu:addOption("Register", cards, UnwrittenChroniclesDev.TheRange.Context.requestRegister, context)
    register.notAvailable = owner ~= "" and owner ~= pl:getUsername()
    if UnwrittenChroniclesRestore.isAdm(pl) then
        submenu:addOption("Add Credit", cards, UnwrittenChroniclesDev.TheRange.Context.requestCredit, 1, context)
        submenu:addOption("Reduce Credit", cards, UnwrittenChroniclesDev.TheRange.Context.requestCredit, -1, context)
        submenu:addOption("Add Points", cards, UnwrittenChroniclesDev.TheRange.Context.requestPoints, 1, context)
        submenu:addOption("Reduce Points", cards, UnwrittenChroniclesDev.TheRange.Context.requestPoints, -1, context)
    end
    local credit = submenu:addOption("Credits: " .. tostring(UnwrittenChroniclesDev.TheRange.getCredits(card)))
    credit.notAvailable = true
    local points = submenu:addOption("Points: " .. tostring(UnwrittenChroniclesDev.TheRange.getPoints(card)))
    points.notAvailable = true
end

function UnwrittenChroniclesDev.TheRange.Context.withdraw(pl, obj, context)
    UnwrittenChroniclesDev.TheRange.Context.withdrawPrompt(pl, obj)
    UnwrittenChroniclesDev.TheRange.Context.close(context)
end

function UnwrittenChroniclesDev.TheRange.Context.exchange(pl, obj, context)
    UnwrittenChroniclesDev.TheRange.Context.exchangePrompt(pl, obj)
    UnwrittenChroniclesDev.TheRange.Context.close(context)
end

function UnwrittenChroniclesDev.TheRange.Context.addWorldContext(plNum, context, worldobjects, test)
    if test then return end
    local pl = getSpecificPlayer(plNum)
    local obj = UnwrittenChroniclesDev.TheRange.Context.findVendor()
    if not pl or not obj then return end
    local root = context:addOptionOnTop("The Range")
    root.iconTexture = getTexture("media/ui/TheRangeMachine.png")
    local submenu = ISContextMenu:getNew(context)
    context:addSubMenu(root, submenu)
    if UnwrittenChroniclesDev.TheRange.isStaff(pl) then
        local earnings = submenu:addOption("Earnings: " .. tostring(UnwrittenChroniclesDev.TheRange.Context.getEarnings(obj)))
        earnings.notAvailable = true
        submenu:addOption("Withdraw", pl, UnwrittenChroniclesDev.TheRange.Context.withdraw, obj, context)
    end
    local card = UnwrittenChroniclesDev.TheRange.getCard(pl)
    if card then
        local points = submenu:addOption("Points: " .. tostring(UnwrittenChroniclesDev.TheRange.getPoints(card)))
        points.notAvailable = true
        submenu:addOption("Points Exchange", pl, UnwrittenChroniclesDev.TheRange.Context.exchange, obj, context)
    end
end

Events.OnFillInventoryObjectContextMenu.Remove(UnwrittenChroniclesDev.TheRange.Context.addCardContext)
Events.OnFillInventoryObjectContextMenu.Add(UnwrittenChroniclesDev.TheRange.Context.addCardContext)
Events.OnFillWorldObjectContextMenu.Remove(UnwrittenChroniclesDev.TheRange.Context.addWorldContext)
Events.OnFillWorldObjectContextMenu.Add(UnwrittenChroniclesDev.TheRange.Context.addWorldContext)
