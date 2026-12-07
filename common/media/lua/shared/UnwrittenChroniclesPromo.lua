UnwrittenChroniclesPromo = UnwrittenChroniclesPromo or {}
UnwrittenChroniclesPromo.data = UnwrittenChroniclesPromo.data or {}

function UnwrittenChroniclesPromo.getCodes()
    return ModData.getOrCreate("UnwrittenChroniclesPromo_Codes")
end

function UnwrittenChroniclesPromo.getRedemptions()
    return ModData.getOrCreate("UnwrittenChroniclesPromo_Redemptions")
end

function UnwrittenChroniclesPromo.getDailyRedemptions()
    return ModData.getOrCreate("UnwrittenChroniclesPromo_DailyRedemptions")
end

function UnwrittenChroniclesPromo.getCharacterID(pl)
    local modData = pl:getModData()
    if not modData.UnwrittenChroniclesPromoCharID then
        modData.UnwrittenChroniclesPromoCharID = tostring(getTimestampMs and getTimestampMs() or os.time()) .. "_" .. tostring(ZombRand(1000000))
    end
    return modData.UnwrittenChroniclesPromoCharID
end

function UnwrittenChroniclesPromo.normalizeCode(code)
    code = tostring(code or ""):match("^%s*(.-)%s*$")
    if code == "" then return nil end
    return code
end

function UnwrittenChroniclesPromo.normalizeMoney(money)
    return UnwrittenChroniclesEconomy.normalizeMoney(money)
end

function UnwrittenChroniclesPromo.parseItems(itemsString)
    local list = {}
    if not itemsString or itemsString == "" then return list end
    for entry in itemsString:gmatch("([^;]+)") do
        local itemType, count = entry:match("^%s*(.-)%s*:%s*(%d+)%s*$")
        count = tonumber(count)
        if itemType and count and count > 0 then
            table.insert(list, { itemType = itemType, count = count })
        end
    end
    return list
end

function UnwrittenChroniclesPromo.removeAddedItems(inventory, items)
    for i = #items, 1, -1 do
        inventory:Remove(items[i])
        sendRemoveItemFromContainer(inventory, items[i])
    end
end

function UnwrittenChroniclesPromo.giveItems(pl, itemsString, randomized)
    local list = UnwrittenChroniclesPromo.parseItems(itemsString)
    if #list == 0 then return true, {} end
    local inventory = pl:getInventory()
    if not inventory then return false, "Inventory unavailable" end
    local added = {}

    if randomized then
        local pick = list[ZombRand(#list) + 1]
        for i = 1, pick.count do
            local item = inventory:AddItem(pick.itemType)
            if not item then
                UnwrittenChroniclesPromo.removeAddedItems(inventory, added)
                return false, "Unable to create promo item"
            end
            added[#added + 1] = item
            if UnwrittenChroniclesDev.Inventory and UnwrittenChroniclesDev.Inventory.syncAddedItem then
                UnwrittenChroniclesDev.Inventory.syncAddedItem(inventory, item)
            end
        end
    else
        for _, entry in ipairs(list) do
            for i = 1, entry.count do
                local item = inventory:AddItem(entry.itemType)
                if not item then
                    UnwrittenChroniclesPromo.removeAddedItems(inventory, added)
                    return false, "Unable to create promo item"
                end
                added[#added + 1] = item
                if UnwrittenChroniclesDev.Inventory and UnwrittenChroniclesDev.Inventory.syncAddedItem then
                    UnwrittenChroniclesDev.Inventory.syncAddedItem(inventory, item)
                end
            end
        end
    end
    return true, added
end

function UnwrittenChroniclesPromo.resolveReward(entry)
    if entry.money ~= nil and type(entry.money) ~= "table" then return false, "Invalid money attachment" end
    if not UnwrittenChroniclesEconomy.normalizeMoney or not UnwrittenChroniclesEconomy.normalizeSourceAccountId or not UnwrittenChroniclesEconomy.resolveSourceAccount then
        return false, "Economy services are unavailable"
    end
    local money = UnwrittenChroniclesEconomy.normalizeMoney(entry.money)
    if not money then return false, "Invalid money attachment" end
    local sourceAccountId = UnwrittenChroniclesEconomy.normalizeSourceAccountId(entry.sourceAccountId)
    if not sourceAccountId then return false, "Invalid reward account" end
    local source
    if money.unbux > 0 or money.survivorvoucher > 0 then
        source = UnwrittenChroniclesEconomy.resolveSourceAccount(sourceAccountId)
        if not source then return false, "Reward account not found" end
        local allowed, reason = UnwrittenChroniclesEconomy.canAccountFund(source, money)
        if not allowed then return false, reason or "Insufficient funds" end
    end
    return true, money, sourceAccountId, source
end

function UnwrittenChroniclesPromo.prepareReward(pl, entry)
    local allowed, money, sourceAccountId, source = UnwrittenChroniclesPromo.resolveReward(entry)
    if not allowed then return false, money end
    local personal
    if money.unbux > 0 or money.survivorvoucher > 0 then
        if not UnwrittenChroniclesEconomy.getPersonalAccount or not UnwrittenChroniclesEconomy.canAccountReceive or not UnwrittenChroniclesEconomy.creditAccount then
            return false, "Economy services are unavailable"
        end
        personal = UnwrittenChroniclesEconomy.getPersonalAccount(pl:getUsername(), true)
        if not personal then return false, "Personal account unavailable" end
        local canReceive, reason = true, nil
        if sourceAccountId ~= personal.id then
            canReceive, reason = UnwrittenChroniclesEconomy.canAccountReceive(personal, money, "digital")
        end
        if not canReceive then return false, reason or "Personal account unavailable" end
    end
    return true, money, source, personal
end

function UnwrittenChroniclesPromo.replyFailure(pl, message)
    sendServerCommand(pl, "UnwrittenChroniclesPromo", "redeemResult", { success = false, message = message })
end

function UnwrittenChroniclesPromo.canRedeem(pl, code, entry)
    if not entry.active then
        return false, "The code is disabled or expired"
    end
    local username = pl:getUsername()
    if entry.mode == 1 then
        local redemptions = UnwrittenChroniclesPromo.getRedemptions()
        local record = redemptions[code] and redemptions[code][username]
        if record then
            return false, "You have already unlocked this code."
        end
        return true
    elseif entry.mode == 2 then
        local redemptions = UnwrittenChroniclesPromo.getRedemptions()
        local charID = UnwrittenChroniclesPromo.getCharacterID(pl)
        local record = redemptions[code] and redemptions[code][username]
        if record and record.charID == charID then
            return false, "You have already used this code on this character."
        end
        return true
    elseif entry.mode == 3 then
        return true
    elseif entry.mode == 4 then
        local daily = UnwrittenChroniclesPromo.getDailyRedemptions()
        local record = daily[code] and daily[code][username]
        if record then
            return false, "Already used code for the day."
        end
        return true
    end
    return false, "Invalid code mode."
end

function UnwrittenChroniclesPromo.recordRedemption(pl, code, entry)
    local username = pl:getUsername()
    if entry.mode == 1 then
        local redemptions = UnwrittenChroniclesPromo.getRedemptions()
        redemptions[code] = redemptions[code] or {}
        redemptions[code][username] = { used = true }
    elseif entry.mode == 2 then
        local redemptions = UnwrittenChroniclesPromo.getRedemptions()
        redemptions[code] = redemptions[code] or {}
        redemptions[code][username] = { charID = UnwrittenChroniclesPromo.getCharacterID(pl) }
    elseif entry.mode == 4 then
        local daily = UnwrittenChroniclesPromo.getDailyRedemptions()
        daily[code] = daily[code] or {}
        daily[code][username] = { used = true }
    end
end

function UnwrittenChroniclesPromo.resetDailyData()
    local daily = UnwrittenChroniclesPromo.getDailyRedemptions()
    for k in pairs(daily) do
        daily[k] = nil
    end
    ModData.transmit("UnwrittenChroniclesPromo_DailyRedemptions")
end

function UnwrittenChroniclesPromo.OnMidnightCheck()
    if not isServer() then return end
    local gameTime = getGameTime()
    local hour = gameTime:getHour()
    local day = gameTime:getDay() + (gameTime:getMonth() * 100) + (gameTime:getYear() * 10000)
    if hour == 0 then
        if UnwrittenChroniclesPromo.midnightLastDay ~= day then
            UnwrittenChroniclesPromo.midnightLastDay = day
            UnwrittenChroniclesPromo.resetDailyData()
        end
    end
end

Events.EveryHours.Remove(UnwrittenChroniclesPromo.OnMidnightCheck)
Events.EveryHours.Add(UnwrittenChroniclesPromo.OnMidnightCheck)

function UnwrittenChroniclesPromo.seedBuiltInCodes()
    local codes = UnwrittenChroniclesPromo.getCodes()
    local builtins = {
        glytch = {
            active = true,
            mode = 1,
            items = "Hat_StrawHat:1;Mov_Scarecrow:1;HayTuft:2",
            randomized = false,
            money = nil,
            sourceAccountId = nil,
        },
        glytch3r = {
            active = true,
            mode = 1,
            items = "Mov_Scarecrow:1;HayTuft:3",
            randomized = false,
            money = nil,
            sourceAccountId = nil,
        },
    }
    local added = false
    for code, entry in pairs(builtins) do
        if not codes[code] then codes[code] = entry; added = true end
    end
    if added then ModData.transmit("UnwrittenChroniclesPromo_Codes") end
end

function UnwrittenChroniclesPromo.saveCode(pl, args)
    if not UnwrittenChroniclesRestore.isAdm(pl) then return end
    local code = UnwrittenChroniclesPromo.normalizeCode(args.code)
    if not code then
        sendServerCommand(pl, "UnwrittenChroniclesPromo", "saveResult", { ok = false, message = "Invalid code." })
        return
    end
    local entry = {
        active = args.active,
        mode = args.mode,
        items = tostring(args.items or ""),
        randomized = args.randomized,
        money = args.money,
        sourceAccountId = args.sourceAccountId,
    }
    local allowed, money, sourceAccountId = UnwrittenChroniclesPromo.resolveReward(entry)
    if not allowed then
        sendServerCommand(pl, "UnwrittenChroniclesPromo", "saveResult", { ok = false, message = money })
        return
    end
    entry.money = money
    entry.sourceAccountId = sourceAccountId
    if #UnwrittenChroniclesPromo.parseItems(entry.items) == 0 and money.unbux == 0 and money.survivorvoucher == 0 then
        sendServerCommand(pl, "UnwrittenChroniclesPromo", "saveResult", { ok = false, message = "Add at least one item or money reward." })
        return
    end
    local codes = UnwrittenChroniclesPromo.getCodes()
    codes[code] = entry
    ModData.transmit("UnwrittenChroniclesPromo_Codes")
    sendServerCommand(pl, "UnwrittenChroniclesPromo", "sync", { data = codes })
    sendServerCommand(pl, "UnwrittenChroniclesPromo", "saveResult", { ok = true, message = "Promo code saved." })
end

function UnwrittenChroniclesPromo.deleteCode(pl, args)
    if not UnwrittenChroniclesRestore.isAdm(pl) then return end
    local code = UnwrittenChroniclesPromo.normalizeCode(args.code)
    if not code then return end
    local codes = UnwrittenChroniclesPromo.getCodes()
    codes[code] = nil
    ModData.transmit("UnwrittenChroniclesPromo_Codes")
    sendServerCommand(pl, "UnwrittenChroniclesPromo", "sync", { data = codes })
end

function UnwrittenChroniclesPromo.checkCode(pl, args)
    local code = UnwrittenChroniclesPromo.normalizeCode(args.code)
    local entry = code and UnwrittenChroniclesPromo.getCodes()[code] or nil
    if type(entry) ~= "table" then
        sendServerCommand(pl, "UnwrittenChroniclesPromo", "checkResult", { code = code or "", eligible = false, message = "Invalid code." })
        return
    end
    local redeemable, reason = UnwrittenChroniclesPromo.canRedeem(pl, code, entry)
    if not redeemable then
        sendServerCommand(pl, "UnwrittenChroniclesPromo", "checkResult", { code = code, eligible = false, message = reason })
        return
    end
    local allowed, money = UnwrittenChroniclesPromo.resolveReward(entry)
    sendServerCommand(pl, "UnwrittenChroniclesPromo", "checkResult", {
        code = code,
        eligible = allowed == true,
        message = allowed == true and "Ready" or money,
    })
end

function UnwrittenChroniclesPromo.recordReward(pl, code, money, source, personal, sourceBucket, personalBucket)
    for _, currency in ipairs({ "unbux", "survivorvoucher" }) do
        local amount = money[currency]
        if amount > 0 then
            UnwrittenChroniclesEconomy.record(pl, "promo debit", currency, amount, source.id, "", "Promo code " .. code,
                { accountId = source.id, bucket = sourceBucket })
            UnwrittenChroniclesEconomy.record(pl, "promo grant", currency, amount, source.id, pl:getUsername(), "Promo code " .. code,
                { accountId = personal.id, bucket = personalBucket })
        end
    end
end

function UnwrittenChroniclesPromo.redeemCode(pl, args)
    local code = UnwrittenChroniclesPromo.normalizeCode(args.code)
    local entry = code and UnwrittenChroniclesPromo.getCodes()[code] or nil
    if type(entry) ~= "table" then
        UnwrittenChroniclesPromo.replyFailure(pl, "Invalid code.")
        return
    end
    local redeemable, reason = UnwrittenChroniclesPromo.canRedeem(pl, code, entry)
    if not redeemable then
        UnwrittenChroniclesPromo.replyFailure(pl, reason)
        return
    end
    local prepared, money, source, personal = UnwrittenChroniclesPromo.prepareReward(pl, entry)
    if not prepared then
        UnwrittenChroniclesPromo.replyFailure(pl, money)
        return
    end
    local given, added = UnwrittenChroniclesPromo.giveItems(pl, tostring(entry.items or ""), entry.randomized)
    if not given then
        UnwrittenChroniclesPromo.replyFailure(pl, added)
        return
    end
    if money.unbux > 0 or money.survivorvoucher > 0 then
        local debited, sourceBucket, debitErr = UnwrittenChroniclesEconomy.debitAccount(source, money)
        if not debited then
            UnwrittenChroniclesPromo.removeAddedItems(pl:getInventory(), added)
            UnwrittenChroniclesPromo.replyFailure(pl, debitErr or "Unable to debit the reward account")
            return
        end
        local credited, personalBucket, creditErr = UnwrittenChroniclesEconomy.creditAccount(personal, money, "digital")
        if not credited then
            local refunded = UnwrittenChroniclesEconomy.refundAccount(source, money, sourceBucket)
            UnwrittenChroniclesPromo.removeAddedItems(pl:getInventory(), added)
            UnwrittenChroniclesPromo.replyFailure(pl, refunded and (creditErr or "Unable to credit the money reward") or "Unable to refund the reward account")
            return
        end
        UnwrittenChroniclesPromo.recordReward(pl, code, money, source, personal, sourceBucket, personalBucket)
    end
    UnwrittenChroniclesPromo.recordRedemption(pl, code, entry)
    sendServerCommand(pl, "UnwrittenChroniclesPromo", "redeemResult", { success = true, message = "Code redeemed successfully!" })
end

function UnwrittenChroniclesPromo.OnClientCommand(module, command, player, args)
    if module ~= "UnwrittenChroniclesPromo" then return end
    args = type(args) == "table" and args or {}

    if command == "requestSync" then
        sendServerCommand(player, "UnwrittenChroniclesPromo", "sync", { data = UnwrittenChroniclesPromo.getCodes() })

    elseif command == "redeemBuiltin" then
        local code = UnwrittenChroniclesPromo.normalizeCode(args.code)
        if not code then return end
        UnwrittenChroniclesPromo.redeemCode(player, { code = code })

    elseif command == "save" then
        UnwrittenChroniclesPromo.saveCode(player, args)

    elseif command == "delete" then
        UnwrittenChroniclesPromo.deleteCode(player, args)

    elseif command == "check" then
        UnwrittenChroniclesPromo.checkCode(player, args)

    elseif command == "redeem" then
        UnwrittenChroniclesPromo.redeemCode(player, args)
    end
end

function UnwrittenChroniclesPromo.OnServerCommand(module, command, args)
    if module ~= "UnwrittenChroniclesPromo" or type(args) ~= "table" then return end

    if command == "sync" then
        UnwrittenChroniclesPromo.data = args.data or {}
        if UnwrittenChroniclesPromo.adminInstance then
            UnwrittenChroniclesPromo.adminInstance:refreshCodeList()
        end

    elseif command == "saveResult" then
        local panel = UnwrittenChroniclesPromo.adminInstance
        if panel and panel.statusLabel then
            panel.statusLabel:setName(tostring(args.message or ""))
            panel.statusLabel:setColor(args.ok == true and 0.2 or 1, args.ok == true and 1 or 0.2, args.ok == true and 0.2 or 0.2, 1)
        end

    elseif command == "checkResult" then
        if UnwrittenChroniclesPromo.playerInstance and UnwrittenChroniclesPromo.playerInstance.onCheckResult then
            UnwrittenChroniclesPromo.playerInstance:onCheckResult(args.eligible, args.code, args.message)
        end

    elseif command == "redeemResult" then
        if UnwrittenChroniclesPromo.playerInstance then
            UnwrittenChroniclesPromo.playerInstance:onRedeemResult(args.success, args.message)
        end
        if not args.success then
            local pl = getPlayer()
            if pl then
                pl:setHaloNote(tostring(args.message), 150, 250, 150, 900)
            end
        end
    end
end

Events.OnClientCommand.Remove(UnwrittenChroniclesPromo.OnClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesPromo.OnClientCommand)
Events.OnServerCommand.Remove(UnwrittenChroniclesPromo.OnServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesPromo.OnServerCommand)

function UnwrittenChroniclesPromo.onInit()
    UnwrittenChroniclesPromo.seedBuiltInCodes()
end

Events.OnInitGlobalModData.Remove(UnwrittenChroniclesPromo.onInit)
Events.OnInitGlobalModData.Add(UnwrittenChroniclesPromo.onInit)