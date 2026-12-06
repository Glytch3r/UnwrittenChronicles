if isClient and isClient() then return end
UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}
UnwrittenChroniclesMail = UnwrittenChroniclesMail or {}

local function copyDeep(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, child in pairs(value) do copy[copyDeep(key)] = copyDeep(child) end
    return copy
end

function UnwrittenChroniclesMail.getStore()
    local store = ModData.getOrCreate(UnwrittenChroniclesMail.storeName)
    store.templates = store.templates or {}
    store.nextMailId = tonumber(store.nextMailId) or 1
    return store
end

function UnwrittenChroniclesMail.getBoxes()
    local data = ModData.getOrCreate(UnwrittenChroniclesMail.boxStoreName)
    data.boxes = type(data.boxes) == "table" and data.boxes or {}
    for user, box in pairs(data.boxes) do
        if type(box) ~= "table" then
            data.boxes[user] = {}
        else
            for index = #box, 1, -1 do
                if type(box[index]) ~= "table" then table.remove(box, index) end
            end
        end
    end
    return data.boxes
end

function UnwrittenChroniclesMail.getBox(user)
    local key = UnwrittenChroniclesMail.userKey(user)
    if not key then return nil end
    local boxes = UnwrittenChroniclesMail.getBoxes()
    boxes[key] = boxes[key] or {}
    return boxes[key]
end

function UnwrittenChroniclesMail.transmitAll()
    if ModData.transmit then
        ModData.transmit(UnwrittenChroniclesMail.storeName)
        ModData.transmit(UnwrittenChroniclesMail.boxStoreName)
    end
end

function UnwrittenChroniclesMail.describeMsg(msg)
    local items = type(msg.items) == "table" and msg.items or {}
    local copies = 0
    for _, entry in ipairs(items) do
        if type(entry) == "table" then copies = copies + (tonumber(entry.qty) or 0) end
    end
    local money = type(msg.money) == "table" and msg.money or {}
    local vehicle = type(msg.vehicle) == "table" and msg.vehicle or nil
    return {
        id = msg.id,
        title = msg.title,
        from = msg.from,
        sentAt = msg.sentAt,
        lines = #items,
        copies = copies,
        message = msg.message,
        unbux = tonumber(money.unbux) or 0,
        survivorvoucher = tonumber(money.survivorvoucher) or 0,
        vehicleName = vehicle and vehicle.name or nil,
        vehicleScript = vehicle and vehicle.script or nil,
        pending = UnwrittenChroniclesMail.isPending(msg),
    }
end

local function findOnline(user)
    local key = UnwrittenChroniclesMail.userKey(user)
    if not key then return nil end
    local online = getOnlinePlayers()
    for i = 0, online:size() - 1 do
        local pl = online:get(i)
        if pl and pl.getUsername and UnwrittenChroniclesMail.userKey(pl:getUsername()) == key then return pl end
    end
    return nil
end

local function creditMoney(user, money, title, actor)
    if type(money) ~= "table" then return false, "Invalid money attachment" end
    if not (UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.canAccountReceive and UnwrittenChroniclesEconomy.creditAccount and UnwrittenChroniclesEconomy.getPersonalAccount) then
        return false, "Economy services are unavailable"
    end
    local amounts = UnwrittenChroniclesEconomy.normalizeMoney(money)
    if not amounts then return false, "Invalid money attachment" end
    if amounts.unbux == 0 and amounts.survivorvoucher == 0 then return true end
    local personal = UnwrittenChroniclesEconomy.getPersonalAccount(user, true)
    local allowed, reason = UnwrittenChroniclesEconomy.canAccountReceive(personal, amounts, "digital")
    if not allowed then return false, reason or "Personal account unavailable" end
    local credited, bucket, creditErr = UnwrittenChroniclesEconomy.creditAccount(personal, amounts, "digital")
    if not credited then return false, creditErr or "Unable to credit the money attachment" end
    for _, currency in ipairs({ "unbux", "survivorvoucher" }) do
        if amounts[currency] > 0 then
            UnwrittenChroniclesEconomy.record(nil, "mail grant", currency, amounts[currency], "mail", user,
                tostring(title or "") .. " from " .. tostring(actor or ""), { accountId = personal.id, bucket = bucket or "digital" })
        end
    end
    return true
end

function UnwrittenChroniclesMail.deliverItems(pl, msg)
    if not (UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.spawnItemData and UnwrittenChroniclesEconomy.ItemData and UnwrittenChroniclesEconomy.ItemData.cloneItem) then
        return false, "Item services are unavailable"
    end
    local inv = pl:getInventory()
    if not inv or not inv.hasRoomFor then return false, "Inventory capacity verification unavailable" end
    local prepared, totalWeight, copies = {}, 0, 0
    for _, entry in ipairs(msg.items or {}) do
        if type(entry) ~= "table" or type(entry.data) ~= "table" then return false, "Invalid item attachment" end
        local qty = math.floor(tonumber(entry.qty) or 0)
        if qty < 1 then return false, "Invalid item quantity" end
        copies = copies + qty
        if copies > UnwrittenChroniclesMail.maxRows * UnwrittenChroniclesMail.maxQty then return false, "Item attachment is too large" end
        for _ = 1, qty do
            local item = UnwrittenChroniclesEconomy.ItemData.cloneItem(entry.data)
            if not item then return false, "Unable to create an attached item" end
            if not inv:hasRoomFor(pl, item) then return false, "Inventory does not have enough room" end
            totalWeight = totalWeight + (item.getUnequippedWeight and item:getUnequippedWeight() or 0)
            prepared[#prepared + 1] = entry.data
        end
    end
    if not inv:hasRoomFor(pl, totalWeight) then return false, "Inventory does not have enough room" end
    local added = {}
    for _, data in ipairs(prepared) do
        local item = UnwrittenChroniclesEconomy.spawnItemData(pl, data)
        if not item or not inv:contains(item) then
            local rollback = {}
            if item then rollback[#rollback + 1] = item end
            for _, done in ipairs(added) do rollback[#rollback + 1] = done end
            for _, spawned in ipairs(rollback) do
                inv:Remove(spawned)
                sendRemoveItemFromContainer(inv, spawned)
            end
            return false, "Unable to deliver the item attachment"
        end
        added[#added + 1] = item
    end
    return true
end

-- every mail is queued in the mailbox; online players get a notify and claim it from the panel themselves
function UnwrittenChroniclesMail.queue(user, msg)
    local box = UnwrittenChroniclesMail.getBox(user)
    if not box or type(msg) ~= "table" then return nil end
    local deliveryId = type(msg.deliveryId) == "string" and msg.deliveryId ~= "" and msg.deliveryId or nil
    if deliveryId then
        for _, existing in ipairs(box) do
            if existing.deliveryId == deliveryId then return existing end
        end
    end
    local store = UnwrittenChroniclesMail.getStore()
    local queued = copyDeep(msg)
    queued.id = store.nextMailId
    store.nextMailId = store.nextMailId + 1
    queued.sentAt = os.time()
    UnwrittenChroniclesMail.normalizeMessage(queued)
    box[#box + 1] = queued
    local pl = findOnline(user)
    if pl then
        sendServerCommand(pl, UnwrittenChroniclesMail.module, "notify", { count = UnwrittenChroniclesMail.countPending(box) })
    end
    return queued
end

local function deliverOrQueue(user, msg)
    return UnwrittenChroniclesMail.queue(user, msg) and "queued" or nil
end

local function onlineUsers()
    local list = {}
    local online = getOnlinePlayers()
    for i = 0, online:size() - 1 do
        local pl = online:get(i)
        if pl and pl.getUsername then list[#list + 1] = pl:getUsername() end
    end
    return list
end

local function knownUsers()
    local list = {}
    local seen = {}
    local online = getOnlinePlayers()
    for i = 0, online:size() - 1 do
        local pl = online:get(i)
        local user = pl and pl.getUsername and pl:getUsername() or nil
        local key = UnwrittenChroniclesMail.userKey(user)
        if key and not seen[key] then
            seen[key] = true
            list[#list + 1] = user
        end
    end
    if UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.getStore then
        for _, account in pairs(UnwrittenChroniclesEconomy.getStore().accounts or {}) do
            if account.type == "personal" and account.owner then
                local key = UnwrittenChroniclesMail.userKey(account.owner)
                if key and not seen[key] then
                    seen[key] = true
                    list[#list + 1] = account.owner
                end
            end
        end
    end
    for key in pairs(UnwrittenChroniclesMail.getBoxes()) do
        if not seen[key] then
            seen[key] = true
            list[#list + 1] = key
        end
    end
    table.sort(list, function(a, b) return UnwrittenChroniclesMail.userKey(a) < UnwrittenChroniclesMail.userKey(b) end)
    if #list > 1000 then
        local trimmed = {}
        for i = 1, 1000 do trimmed[i] = list[i] end
        return trimmed
    end
    return list
end

local function vehicleSnapshot(vehicle, allowSnapshot)
    if vehicle == nil then return nil end
    if type(vehicle) ~= "table" then return nil, "Invalid vehicle attachment" end
    if vehicle.id ~= nil then
        local stored = UnwrittenChroniclesWhips and UnwrittenChroniclesWhips.findWhip(vehicle.id)
        if not stored then return nil, "Whip not found" end
        local valid, err = UnwrittenChroniclesWhips.validate(stored)
        if not valid then return nil, err end
        return UnwrittenChroniclesWhips.copyForMail(stored)
    end
    if not allowSnapshot then return nil, "Select a stored Whip" end
    if not UnwrittenChroniclesWhips or not UnwrittenChroniclesWhips.validate then return nil, "Whip services are unavailable" end
    local valid, err = UnwrittenChroniclesWhips.validate(vehicle)
    if not valid then return nil, err or "Invalid vehicle attachment" end
    return UnwrittenChroniclesWhips.copyForMail(vehicle)
end

local function resolveVehicleReference(vehicle, args)
    if args.vehicleTemplate == nil then return vehicleSnapshot(vehicle, false) end
    local name = UnwrittenChroniclesMail.normalizeTemplateName(args.vehicleTemplate)
    local template = name and UnwrittenChroniclesMail.getStore().templates[name] or nil
    if type(template) ~= "table" or type(template.vehicle) ~= "table" then
        return nil, "Vehicle template not found"
    end
    local valid, err = UnwrittenChroniclesWhips.validate(template.vehicle)
    if not valid then return nil, err end
    return copyDeep(template.vehicle)
end

local function availableWhips()
    local list = {}
    if UnwrittenChroniclesWhips and UnwrittenChroniclesWhips.getList then
        for _, whip in ipairs(UnwrittenChroniclesWhips.getList()) do
            local valid = UnwrittenChroniclesWhips.validate(whip)
            if valid then list[#list + 1] = UnwrittenChroniclesWhips.copy(whip) end
        end
    end
    return list
end

function UnwrittenChroniclesMail.sendAdminState(pl)
    local boxes = UnwrittenChroniclesMail.getBoxes()
    local summaries = {}
    for user, box in pairs(boxes) do
        if #box > 0 then
            local messages = {}
            for _, msg in ipairs(box) do messages[#messages + 1] = UnwrittenChroniclesMail.describeMsg(msg) end
            summaries[#summaries + 1] = { user = user, count = #box, messages = messages }
        end
    end
    table.sort(summaries, function(a, b) return a.user < b.user end)
    sendServerCommand(pl, UnwrittenChroniclesMail.module, "adminState", {
        templates = copyDeep(UnwrittenChroniclesMail.getStore().templates),
        boxes = summaries,
        users = knownUsers(),
        online = onlineUsers(),
        whips = availableWhips(),
    })
end

function UnwrittenChroniclesMail.handleSaveTemplate(pl, args)
    local name = UnwrittenChroniclesMail.normalizeTemplateName(args.name)
    if not name then UnwrittenChroniclesMail.replySaved(pl, false, "Invalid template name") return true end
    local set = args.set
    if type(set) == "table" then
        local vehicle, vehicleErr = resolveVehicleReference(set.vehicle, args)
        if vehicleErr then UnwrittenChroniclesMail.replySaved(pl, false, vehicleErr) return true end
        set = copyDeep(set)
        set.vehicle = vehicle
        set.sourceAccountId = UnwrittenChroniclesEconomy.normalizeSourceAccountId(set.sourceAccountId)
        if not set.sourceAccountId then UnwrittenChroniclesMail.replySaved(pl, false, "Invalid reward account") return true end
    end
    local ok, err = UnwrittenChroniclesMail.validateSet(set)
    if not ok then UnwrittenChroniclesMail.replySaved(pl, false, err) return true end
    UnwrittenChroniclesMail.getStore().templates[name] = {
        items = copyDeep(set.items or {}),
        money = copyDeep(set.money or {}),
        sourceAccountId = set.sourceAccountId,
        vehicle = copyDeep(set.vehicle),
        createdBy = pl:getUsername(),
        createdAt = os.time(),
    }
    UnwrittenChroniclesMail.transmitAll()
    UnwrittenChroniclesMail.replySaved(pl, true, "Template saved: " .. name)
    return true
end

function UnwrittenChroniclesMail.replySaved(pl, ok, message)
    sendServerCommand(pl, UnwrittenChroniclesMail.module, ok and "saved" or "sendResult", { message = tostring(message or ""), ok = ok == true })
end

function UnwrittenChroniclesMail.handleDeleteTemplate(pl, args)
    local name = UnwrittenChroniclesMail.normalizeTemplateName(args.name)
    local store = UnwrittenChroniclesMail.getStore()
    if name and store.templates[name] then
        store.templates[name] = nil
        UnwrittenChroniclesMail.transmitAll()
        UnwrittenChroniclesMail.replySaved(pl, true, "Template deleted: " .. name)
    else
        UnwrittenChroniclesMail.replySaved(pl, false, "Template not found")
    end
    return true
end

function UnwrittenChroniclesMail.handleSend(pl, args)
    local title = UnwrittenChroniclesMail.normalizeTitle(args.title)
    if not title then UnwrittenChroniclesMail.replySaved(pl, false, "Invalid mail title") return true end
    local set = args.set
    local fromTemplate = false
    if type(set) ~= "table" and type(args.template) == "string" then
        local template = UnwrittenChroniclesMail.getStore().templates[UnwrittenChroniclesMail.normalizeTemplateName(args.template) or ""]
        if template then
            set = {
                items = copyDeep(template.items or {}),
                money = copyDeep(template.money or {}),
                sourceAccountId = template.sourceAccountId,
                vehicle = copyDeep(template.vehicle),
            }
            fromTemplate = true
        end
    end
    if type(set) == "table" then
        local vehicle, vehicleErr
        if fromTemplate then
            vehicle, vehicleErr = vehicleSnapshot(set.vehicle, true)
        else
            vehicle, vehicleErr = resolveVehicleReference(set.vehicle, args)
        end
        if vehicleErr then UnwrittenChroniclesMail.replySaved(pl, false, vehicleErr) return true end
        set = copyDeep(set)
        set.vehicle = vehicle
    end
    local ok, err = UnwrittenChroniclesMail.validateSet(set)
    if not ok then UnwrittenChroniclesMail.replySaved(pl, false, err) return true end
    local money = UnwrittenChroniclesEconomy.normalizeMoney(set.money)
    if not money then UnwrittenChroniclesMail.replySaved(pl, false, "Invalid money amount") return true end
    local sourceAccountId = UnwrittenChroniclesEconomy.normalizeSourceAccountId(set.sourceAccountId)
    if not sourceAccountId then UnwrittenChroniclesMail.replySaved(pl, false, "Invalid reward account") return true end
    set.money = money
    set.sourceAccountId = sourceAccountId
    if type(args.recipients) ~= "table" or #args.recipients == 0 then
        UnwrittenChroniclesMail.replySaved(pl, false, "No recipients")
        return true
    end
    if #args.recipients > UnwrittenChroniclesMail.maxRecipients then
        UnwrittenChroniclesMail.replySaved(pl, false, "Too many recipients")
        return true
    end
    local recipients, seen, invalid = {}, {}, 0
    for _, recipient in ipairs(args.recipients) do
        local key = UnwrittenChroniclesMail.userKey(recipient)
        local user = key and tostring(recipient):match("^%s*(.-)%s*$") or nil
        if user then
            if not seen[key] then
                seen[key] = true
                recipients[#recipients + 1] = user
            end
        else
            invalid = invalid + 1
        end
    end
    if #recipients == 0 then
        UnwrittenChroniclesMail.replySaved(pl, false, "No recipients")
        return true
    end
    local liability = { unbux = 0, survivorvoucher = 0 }
    for _, currency in ipairs({ "unbux", "survivorvoucher" }) do
        liability[currency] = money[currency] * #recipients
        if liability[currency] > UnwrittenChroniclesEconomy.maxBalance then
            UnwrittenChroniclesMail.replySaved(pl, false, "Invalid money amount")
            return true
        end
    end
    if liability.unbux > 0 or liability.survivorvoucher > 0 then
        local source = UnwrittenChroniclesEconomy.resolveSourceAccount(sourceAccountId)
        if not source then UnwrittenChroniclesMail.replySaved(pl, false, "Reward account not found") return true end
        local debited, bucket, debitErr = UnwrittenChroniclesEconomy.debitAccount(source, liability)
        if not debited then UnwrittenChroniclesMail.replySaved(pl, false, debitErr or "Unable to debit the reward account") return true end
        for _, currency in ipairs({ "unbux", "survivorvoucher" }) do
            if liability[currency] > 0 then
                UnwrittenChroniclesEconomy.record(pl, "mail debit", currency, liability[currency], source.id, "mail",
                    tostring(#recipients) .. " recipient(s): " .. title, { accountId = source.id, bucket = bucket })
            end
        end
    end
    local base = {
        from = pl:getUsername(),
        title = title,
        message = UnwrittenChroniclesMail.normalizeMessage(args.message),
        items = copyDeep(set.items or {}),
        money = copyDeep(money),
        sourceAccountId = sourceAccountId,
        escrow = copyDeep(money),
        vehicle = copyDeep(set.vehicle),
    }
    local queued, failed = 0, invalid
    for _, recipient in ipairs(recipients) do
        local result = deliverOrQueue(recipient, base)
        if result == "queued" then queued = queued + 1
        else failed = failed + 1 end
    end
    UnwrittenChroniclesMail.transmitAll()
    local message = "Mail sent: " .. tostring(queued) .. " queued"
    if failed > 0 then message = message .. ", " .. tostring(failed) .. " invalid" end
    UnwrittenChroniclesMail.replySaved(pl, true, message)
    return true
end

local function refundMessageEscrow(msg)
    if type(msg) ~= "table" or type(msg.escrow) ~= "table" then return true end
    if msg.claims and msg.claims.money == true then return true end
    local amounts = UnwrittenChroniclesEconomy.normalizeMoney(msg.escrow)
    if not amounts then return false, "Invalid mail escrow" end
    if amounts.unbux == 0 and amounts.survivorvoucher == 0 then return true end
    local source, sourceErr = UnwrittenChroniclesEconomy.resolveSourceAccount(msg.sourceAccountId)
    if not source then return false, sourceErr or "Reward account not found" end
    local refunded, bucket, refundErr = UnwrittenChroniclesEconomy.refundAccount(source, amounts)
    if not refunded then return false, refundErr or "Unable to refund the mail escrow" end
    for _, currency in ipairs({ "unbux", "survivorvoucher" }) do
        if amounts[currency] > 0 then
            UnwrittenChroniclesEconomy.record(nil, "mail refund", currency, amounts[currency], "mail", source.id,
                tostring(msg.title or ""), { accountId = source.id, bucket = bucket })
        end
    end
    msg.escrow.unbux = 0
    msg.escrow.survivorvoucher = 0
    return true
end

function UnwrittenChroniclesMail.handleDeleteMail(pl, args)
    local box = UnwrittenChroniclesMail.getBox(args.user)
    if not box then UnwrittenChroniclesMail.replySaved(pl, false, "Mailbox not found") return true end
    local id = tonumber(args.id)
    if id then
        for index, msg in ipairs(box) do
            if tonumber(msg.id) == id then
                local refunded, refundErr = refundMessageEscrow(msg)
                if not refunded then UnwrittenChroniclesMail.replySaved(pl, false, refundErr) return true end
                table.remove(box, index)
                UnwrittenChroniclesMail.transmitAll()
                UnwrittenChroniclesMail.replySaved(pl, true, "Queued mail deleted")
                return true
            end
        end
        UnwrittenChroniclesMail.replySaved(pl, false, "Package expired")
        return true
    end
    if args.all then
        local key = UnwrittenChroniclesMail.userKey(args.user)
        if key then
            local refundErr
            for _, msg in ipairs(box) do
                local refunded, reason = refundMessageEscrow(msg)
                if not refunded then refundErr = reason break end
            end
            UnwrittenChroniclesMail.transmitAll()
            if refundErr then
                UnwrittenChroniclesMail.replySaved(pl, false, refundErr)
                return true
            end
            UnwrittenChroniclesMail.getBoxes()[key] = nil
            UnwrittenChroniclesMail.transmitAll()
            UnwrittenChroniclesMail.replySaved(pl, true, "Mailbox cleared")
        end
    end
    return true
end

function UnwrittenChroniclesMail.deliverOne(pl, msg, component)
    -- money already granted; requeue without it so nothing doubles
    UnwrittenChroniclesMail.normalizeMessage(msg)
    if component ~= "items" and component ~= "money" and component ~= "vehicle" then return false, "Invalid attachment" end
    if not UnwrittenChroniclesMail.componentPresent(msg, component) then return false, "No attachment available" end
    if msg.claims[component] == true then return false, "Attachment already received" end
    local ok, err
    if component == "items" then
        ok, err = UnwrittenChroniclesMail.deliverItems(pl, msg)
    elseif component == "money" then
        ok, err = creditMoney(pl:getUsername(), msg.money, msg.title, msg.from)
    else
        if not (UnwrittenChroniclesWhips and UnwrittenChroniclesWhips.spawn) then return false, "Vehicle services are unavailable" end
        local vehicle, spawnErr = UnwrittenChroniclesWhips.spawn(pl, msg.vehicle, true)
        ok, err = vehicle ~= nil, spawnErr
    end
    if not ok then return false, err or "Unable to receive the attachment" end
    msg.claims[component] = true
    if component == "money" and type(msg.escrow) == "table" then
        msg.escrow.unbux = 0
        msg.escrow.survivorvoucher = 0
    end
    return true
end

function UnwrittenChroniclesMail.handleClaim(pl, args)
    local box = UnwrittenChroniclesMail.getBox(pl:getUsername())
    if not box or UnwrittenChroniclesMail.countPending(box) == 0 then
        sendServerCommand(pl, UnwrittenChroniclesMail.module, "claimResult", { ok = false, message = "No pending mail" })
        return true
    end
    local id = tonumber(args.id)
    local index = nil
    if id then
        for i, msg in ipairs(box) do
            if tonumber(msg.id) == id then index = i break end
        end
    end
    if not index then
        sendServerCommand(pl, UnwrittenChroniclesMail.module, "claimResult", { ok = false, message = "Package expired" })
        UnwrittenChroniclesMail.transmitAll()
        return true
    end
    local result, err = UnwrittenChroniclesMail.deliverOne(pl, box[index], args.component)
    UnwrittenChroniclesMail.transmitAll()
    sendServerCommand(pl, UnwrittenChroniclesMail.module, "mailbox", { messages = box })
    sendServerCommand(pl, UnwrittenChroniclesMail.module, "claimResult", {
        ok = result == true,
        message = result == true and "Attachment received" or tostring(err or "Unable to receive the attachment"),
    })
    return true
end

function UnwrittenChroniclesMail.handleClaimAll(pl)
    local box = UnwrittenChroniclesMail.getBox(pl:getUsername())
    if not box or UnwrittenChroniclesMail.countPending(box) == 0 then
        sendServerCommand(pl, UnwrittenChroniclesMail.module, "claimResult", { ok = false, message = "No pending mail" })
        return true
    end
    local claimed, pending = 0, 0
    for _, msg in ipairs(box) do
        for _, component in ipairs({ "items", "money", "vehicle" }) do
            if UnwrittenChroniclesMail.hasComponent(msg, component) then
                local result = UnwrittenChroniclesMail.deliverOne(pl, msg, component)
                if result == true then claimed = claimed + 1 else pending = pending + 1 end
            end
        end
    end
    UnwrittenChroniclesMail.transmitAll()
    sendServerCommand(pl, UnwrittenChroniclesMail.module, "mailbox", { messages = box })
    sendServerCommand(pl, UnwrittenChroniclesMail.module, "claimResult", {
        ok = claimed > 0,
        message = "Claimed " .. tostring(claimed) .. " attachment(s)" .. (pending > 0 and (" (" .. tostring(pending) .. " still pending)") or ""),
    })
    return true
end

function UnwrittenChroniclesMail.onClientCommand(module, command, pl, args)
    if module ~= UnwrittenChroniclesMail.module or not pl then return end
    args = type(args) == "table" and args or {}
    local isAdm = UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) or false

    if command == "requestAdminState" then
        if isAdm then UnwrittenChroniclesMail.sendAdminState(pl) end
        return
    end
    if command == "requestMailbox" then
        local box = UnwrittenChroniclesMail.getBox(pl:getUsername()) or {}
        for _, msg in ipairs(box) do UnwrittenChroniclesMail.normalizeMessage(msg) end
        sendServerCommand(pl, UnwrittenChroniclesMail.module, "mailbox", { messages = box })
        return
    end
    if command == "claim" then return UnwrittenChroniclesMail.handleClaim(pl, args) end
    if command == "claimAll" then return UnwrittenChroniclesMail.handleClaimAll(pl) end
    if not isAdm then return end
    if command == "saveTemplate" then return UnwrittenChroniclesMail.handleSaveTemplate(pl, args) end
    if command == "deleteTemplate" then return UnwrittenChroniclesMail.handleDeleteTemplate(pl, args) end
    if command == "send" then return UnwrittenChroniclesMail.handleSend(pl, args) end
    if command == "deleteMail" then return UnwrittenChroniclesMail.handleDeleteMail(pl, args) end
end
Events.OnClientCommand.Remove(UnwrittenChroniclesMail.onClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesMail.onClientCommand)

function UnwrittenChroniclesMail.onCreatePlayer(plNum, pl)
    if not pl then return end
    local box = UnwrittenChroniclesMail.getBox(pl:getUsername())
    local count = UnwrittenChroniclesMail.countPending(box)
    if count > 0 then
        sendServerCommand(pl, UnwrittenChroniclesMail.module, "notify", { count = count })
    end
end
Events.OnCreatePlayer.Remove(UnwrittenChroniclesMail.onCreatePlayer)
Events.OnCreatePlayer.Add(UnwrittenChroniclesMail.onCreatePlayer)
