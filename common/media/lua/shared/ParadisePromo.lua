ParadisePromo = ParadisePromo or {}
ParadisePromo.data = ParadisePromo.data or {}

function ParadisePromo.getCodes()
    return ModData.getOrCreate("ParadisePromo_Codes")
end

function ParadisePromo.getRedemptions()
    return ModData.getOrCreate("ParadisePromo_Redemptions")
end

function ParadisePromo.getDailyRedemptions()
    return ModData.getOrCreate("ParadisePromo_DailyRedemptions")
end

function ParadisePromo.getCharacterID(pl)
    local modData = pl:getModData()
    if not modData.ParadisePromoCharID then
        modData.ParadisePromoCharID = tostring(getTimestampMs and getTimestampMs() or os.time()) .. "_" .. tostring(ZombRand(1000000))
    end
    return modData.ParadisePromoCharID
end

function ParadisePromo.normalizeCode(code)
    code = tostring(code or ""):match("^%s*(.-)%s*$")
    if code == "" then return nil end
    return code
end

function ParadisePromo.normalizeMoney(money)
    return ParadiseEconomy.normalizeMoney(money)
end

function ParadisePromo.parseItems(itemsString)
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

function ParadisePromo.removeAddedItems(inventory, items)
    for i = #items, 1, -1 do
        inventory:Remove(items[i])
        sendRemoveItemFromContainer(inventory, items[i])
    end
end

function ParadisePromo.giveItems(pl, itemsString, randomized)
    local list = ParadisePromo.parseItems(itemsString)
    if #list == 0 then return true, {} end
    local inventory = pl:getInventory()
    if not inventory then return false, "Inventory unavailable" end
    local added = {}

    if randomized then
        local pick = list[ZombRand(#list) + 1]
        for i = 1, pick.count do
            local item = inventory:AddItem(pick.itemType)
            if not item then
                ParadisePromo.removeAddedItems(inventory, added)
                return false, "Unable to create promo item"
            end
            added[#added + 1] = item
            if ParadiseDev.Inventory and ParadiseDev.Inventory.syncAddedItem then
                ParadiseDev.Inventory.syncAddedItem(inventory, item)
            end
        end
    else
        for _, entry in ipairs(list) do
            for i = 1, entry.count do
                local item = inventory:AddItem(entry.itemType)
                if not item then
                    ParadisePromo.removeAddedItems(inventory, added)
                    return false, "Unable to create promo item"
                end
                added[#added + 1] = item
                if ParadiseDev.Inventory and ParadiseDev.Inventory.syncAddedItem then
                    ParadiseDev.Inventory.syncAddedItem(inventory, item)
                end
            end
        end
    end
    return true, added
end

function ParadisePromo.resolveReward(entry)
    if entry.money ~= nil and type(entry.money) ~= "table" then return false, "Invalid money attachment" end
    if not ParadiseEconomy.normalizeMoney or not ParadiseEconomy.normalizeSourceAccountId or not ParadiseEconomy.resolveSourceAccount then
        return false, "Economy services are unavailable"
    end
    local money = ParadiseEconomy.normalizeMoney(entry.money)
    if not money then return false, "Invalid money attachment" end
    local sourceAccountId = ParadiseEconomy.normalizeSourceAccountId(entry.sourceAccountId)
    if not sourceAccountId then return false, "Invalid reward account" end
    local source
    if money.jimoleon > 0 or money.paradisium > 0 then
        source = ParadiseEconomy.resolveSourceAccount(sourceAccountId)
        if not source then return false, "Reward account not found" end
        local allowed, reason = ParadiseEconomy.canAccountFund(source, money)
        if not allowed then return false, reason or "Insufficient funds" end
    end
    return true, money, sourceAccountId, source
end

function ParadisePromo.prepareReward(pl, entry)
    local allowed, money, sourceAccountId, source = ParadisePromo.resolveReward(entry)
    if not allowed then return false, money end
    local personal
    if money.jimoleon > 0 or money.paradisium > 0 then
        if not ParadiseEconomy.getPersonalAccount or not ParadiseEconomy.canAccountReceive or not ParadiseEconomy.creditAccount then
            return false, "Economy services are unavailable"
        end
        personal = ParadiseEconomy.getPersonalAccount(pl:getUsername(), true)
        if not personal then return false, "Personal account unavailable" end
        local canReceive, reason = true, nil
        if sourceAccountId ~= personal.id then
            canReceive, reason = ParadiseEconomy.canAccountReceive(personal, money, "digital")
        end
        if not canReceive then return false, reason or "Personal account unavailable" end
    end
    return true, money, source, personal
end

function ParadisePromo.replyFailure(pl, message)
    sendServerCommand(pl, "ParadisePromo", "redeemResult", { success = false, message = message })
end

function ParadisePromo.canRedeem(pl, code, entry)
    if not entry.active then
        return false, "The code is disabled or expired"
    end
    local username = pl:getUsername()
    if entry.mode == 1 then
        local redemptions = ParadisePromo.getRedemptions()
        local record = redemptions[code] and redemptions[code][username]
        if record then
            return false, "You have already unlocked this code."
        end
        return true
    elseif entry.mode == 2 then
        local redemptions = ParadisePromo.getRedemptions()
        local charID = ParadisePromo.getCharacterID(pl)
        local record = redemptions[code] and redemptions[code][username]
        if record and record.charID == charID then
            return false, "You have already used this code on this character."
        end
        return true
    elseif entry.mode == 3 then
        return true
    elseif entry.mode == 4 then
        local daily = ParadisePromo.getDailyRedemptions()
        local record = daily[code] and daily[code][username]
        if record then
            return false, "Already used code for the day."
        end
        return true
    end
    return false, "Invalid code mode."
end

function ParadisePromo.recordRedemption(pl, code, entry)
    local username = pl:getUsername()
    if entry.mode == 1 then
        local redemptions = ParadisePromo.getRedemptions()
        redemptions[code] = redemptions[code] or {}
        redemptions[code][username] = { used = true }
    elseif entry.mode == 2 then
        local redemptions = ParadisePromo.getRedemptions()
        redemptions[code] = redemptions[code] or {}
        redemptions[code][username] = { charID = ParadisePromo.getCharacterID(pl) }
    elseif entry.mode == 4 then
        local daily = ParadisePromo.getDailyRedemptions()
        daily[code] = daily[code] or {}
        daily[code][username] = { used = true }
    end
end

function ParadisePromo.resetDailyData()
    local daily = ParadisePromo.getDailyRedemptions()
    for k in pairs(daily) do
        daily[k] = nil
    end
    ModData.transmit("ParadisePromo_DailyRedemptions")
end

function ParadisePromo.OnMidnightCheck()
    if not isServer() then return end
    local gameTime = getGameTime()
    local hour = gameTime:getHour()
    local day = gameTime:getDay() + (gameTime:getMonth() * 100) + (gameTime:getYear() * 10000)
    if hour == 0 then
        if ParadisePromo.midnightLastDay ~= day then
            ParadisePromo.midnightLastDay = day
            ParadisePromo.resetDailyData()
        end
    end
end

Events.EveryHours.Remove(ParadisePromo.OnMidnightCheck)
Events.EveryHours.Add(ParadisePromo.OnMidnightCheck)

function ParadisePromo.saveCode(pl, args)
    if not ParadiseRestore.isAdm(pl) then return end
    local code = ParadisePromo.normalizeCode(args.code)
    if not code then
        sendServerCommand(pl, "ParadisePromo", "saveResult", { ok = false, message = "Invalid code." })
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
    local allowed, money, sourceAccountId = ParadisePromo.resolveReward(entry)
    if not allowed then
        sendServerCommand(pl, "ParadisePromo", "saveResult", { ok = false, message = money })
        return
    end
    entry.money = money
    entry.sourceAccountId = sourceAccountId
    if #ParadisePromo.parseItems(entry.items) == 0 and money.jimoleon == 0 and money.paradisium == 0 then
        sendServerCommand(pl, "ParadisePromo", "saveResult", { ok = false, message = "Add at least one item or money reward." })
        return
    end
    local codes = ParadisePromo.getCodes()
    codes[code] = entry
    ModData.transmit("ParadisePromo_Codes")
    sendServerCommand(pl, "ParadisePromo", "sync", { data = codes })
    sendServerCommand(pl, "ParadisePromo", "saveResult", { ok = true, message = "Promo code saved." })
end

function ParadisePromo.deleteCode(pl, args)
    if not ParadiseRestore.isAdm(pl) then return end
    local code = ParadisePromo.normalizeCode(args.code)
    if not code then return end
    local codes = ParadisePromo.getCodes()
    codes[code] = nil
    ModData.transmit("ParadisePromo_Codes")
    sendServerCommand(pl, "ParadisePromo", "sync", { data = codes })
end

function ParadisePromo.checkCode(pl, args)
    local code = ParadisePromo.normalizeCode(args.code)
    local entry = code and ParadisePromo.getCodes()[code] or nil
    if type(entry) ~= "table" then
        sendServerCommand(pl, "ParadisePromo", "checkResult", { code = code or "", eligible = false, message = "Invalid code." })
        return
    end
    local redeemable, reason = ParadisePromo.canRedeem(pl, code, entry)
    if not redeemable then
        sendServerCommand(pl, "ParadisePromo", "checkResult", { code = code, eligible = false, message = reason })
        return
    end
    local allowed, money = ParadisePromo.resolveReward(entry)
    sendServerCommand(pl, "ParadisePromo", "checkResult", {
        code = code,
        eligible = allowed == true,
        message = allowed == true and "Ready" or money,
    })
end

function ParadisePromo.recordReward(pl, code, money, source, personal, sourceBucket, personalBucket)
    for _, currency in ipairs({ "jimoleon", "paradisium" }) do
        local amount = money[currency]
        if amount > 0 then
            ParadiseEconomy.record(pl, "promo debit", currency, amount, source.id, "", "Promo code " .. code,
                { accountId = source.id, bucket = sourceBucket })
            ParadiseEconomy.record(pl, "promo grant", currency, amount, source.id, pl:getUsername(), "Promo code " .. code,
                { accountId = personal.id, bucket = personalBucket })
        end
    end
end

function ParadisePromo.redeemCode(pl, args)
    local code = ParadisePromo.normalizeCode(args.code)
    local entry = code and ParadisePromo.getCodes()[code] or nil
    if type(entry) ~= "table" then
        ParadisePromo.replyFailure(pl, "Invalid code.")
        return
    end
    local redeemable, reason = ParadisePromo.canRedeem(pl, code, entry)
    if not redeemable then
        ParadisePromo.replyFailure(pl, reason)
        return
    end
    local prepared, money, source, personal = ParadisePromo.prepareReward(pl, entry)
    if not prepared then
        ParadisePromo.replyFailure(pl, money)
        return
    end
    local given, added = ParadisePromo.giveItems(pl, tostring(entry.items or ""), entry.randomized)
    if not given then
        ParadisePromo.replyFailure(pl, added)
        return
    end
    if money.jimoleon > 0 or money.paradisium > 0 then
        local debited, sourceBucket, debitErr = ParadiseEconomy.debitAccount(source, money)
        if not debited then
            ParadisePromo.removeAddedItems(pl:getInventory(), added)
            ParadisePromo.replyFailure(pl, debitErr or "Unable to debit the reward account")
            return
        end
        local credited, personalBucket, creditErr = ParadiseEconomy.creditAccount(personal, money, "digital")
        if not credited then
            local refunded = ParadiseEconomy.refundAccount(source, money, sourceBucket)
            ParadisePromo.removeAddedItems(pl:getInventory(), added)
            ParadisePromo.replyFailure(pl, refunded and (creditErr or "Unable to credit the money reward") or "Unable to refund the reward account")
            return
        end
        ParadisePromo.recordReward(pl, code, money, source, personal, sourceBucket, personalBucket)
    end
    ParadisePromo.recordRedemption(pl, code, entry)
    sendServerCommand(pl, "ParadisePromo", "redeemResult", { success = true, message = "Code redeemed successfully!" })
end

function ParadisePromo.OnClientCommand(module, command, player, args)
    if module ~= "ParadisePromo" then return end
    args = type(args) == "table" and args or {}

    if command == "requestSync" then
        sendServerCommand(player, "ParadisePromo", "sync", { data = ParadisePromo.getCodes() })

    elseif command == "save" then
        ParadisePromo.saveCode(player, args)

    elseif command == "delete" then
        ParadisePromo.deleteCode(player, args)

    elseif command == "check" then
        ParadisePromo.checkCode(player, args)

    elseif command == "redeem" then
        ParadisePromo.redeemCode(player, args)
    end
end

function ParadisePromo.OnServerCommand(module, command, args)
    if module ~= "ParadisePromo" or type(args) ~= "table" then return end

    if command == "sync" then
        ParadisePromo.data = args.data or {}
        if ParadisePromo.adminInstance then
            ParadisePromo.adminInstance:refreshCodeList()
        end

    elseif command == "saveResult" then
        local panel = ParadisePromo.adminInstance
        if panel and panel.statusLabel then
            panel.statusLabel:setName(tostring(args.message or ""))
            panel.statusLabel:setColor(args.ok == true and 0.2 or 1, args.ok == true and 1 or 0.2, args.ok == true and 0.2 or 0.2, 1)
        end

    elseif command == "checkResult" then
        if ParadisePromo.playerInstance and ParadisePromo.playerInstance.onCheckResult then
            ParadisePromo.playerInstance:onCheckResult(args.eligible, args.code, args.message)
        end

    elseif command == "redeemResult" then
        if ParadisePromo.playerInstance then
            ParadisePromo.playerInstance:onRedeemResult(args.success, args.message)
        end
        if not args.success then
            local pl = getPlayer()
            if pl then
                pl:setHaloNote(tostring(args.message), 150, 250, 150, 900)
            end
        end
    end
end

Events.OnClientCommand.Remove(ParadisePromo.OnClientCommand)
Events.OnClientCommand.Add(ParadisePromo.OnClientCommand)
Events.OnServerCommand.Remove(ParadisePromo.OnServerCommand)
Events.OnServerCommand.Add(ParadisePromo.OnServerCommand)