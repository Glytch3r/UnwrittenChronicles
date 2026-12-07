UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}
UnwrittenChroniclesMail = UnwrittenChroniclesMail or {}

UnwrittenChroniclesMail.module = "UnwrittenChroniclesMail"
UnwrittenChroniclesMail.storeName = "UnwrittenChroniclesMail"
UnwrittenChroniclesMail.boxStoreName = "UnwrittenChroniclesMail_Boxes"
UnwrittenChroniclesMail.maxRows = 200
UnwrittenChroniclesMail.maxQty = 99
UnwrittenChroniclesMail.maxRecipients = 300
UnwrittenChroniclesMail.maxTitleLength = 48
UnwrittenChroniclesMail.maxTemplateName = 40
UnwrittenChroniclesMail.maxMessageLength = 300

function UnwrittenChroniclesMail.userKey(user)
    user = tostring(user or ""):match("^%s*(.-)%s*$")
    if user == "" or #user > 64 then return nil end
    return string.lower(user)
end

function UnwrittenChroniclesMail.normalizeTitle(title)
    title = tostring(title or ""):gsub("[%c]", ""):match("^%s*(.-)%s*$")
    if title == "" then return nil end
    if #title > UnwrittenChroniclesMail.maxTitleLength then title = title:sub(1, UnwrittenChroniclesMail.maxTitleLength) end
    return title
end

function UnwrittenChroniclesMail.normalizeTemplateName(name)
    name = tostring(name or ""):gsub("[%c%[%]\"']", ""):match("^%s*(.-)%s*$")
    if name == "" then return nil end
    if #name > UnwrittenChroniclesMail.maxTemplateName then return nil end
    return name
end

function UnwrittenChroniclesMail.normalizeText(message)
    message = tostring(message or ""):gsub("[%c]", " "):match("^%s*(.-)%s*$")
    if message == "" then return nil end
    if #message > UnwrittenChroniclesMail.maxMessageLength then message = message:sub(1, UnwrittenChroniclesMail.maxMessageLength) end
    return message
end

function UnwrittenChroniclesMail.trimAmount(amount)
    amount = tostring(amount or ""):match("^%s*(.-)%s*$")
    if not amount:match("^%d+$") then return nil end
    return tonumber(amount)
end

function UnwrittenChroniclesMail.itemLabel(data)
    if type(data) ~= "table" or not data.fullType then return "?" end
    local label = (data.name and data.name ~= "") and data.name or tostring(data.fullType)
    if data.containedItems and #data.containedItems > 0 then
        label = label .. " [" .. tostring(#data.containedItems) .. "]"
    end
    return label
end

function UnwrittenChroniclesMail.describeSet(set)
    if type(set) ~= "table" then return "empty" end
    local parts = {}
    local money = set.money or {}
    local unbux = tonumber(money.unbux) or 0
    local survivorvoucher = tonumber(money.survivorvoucher) or 0
    if #set.items > 0 then parts[#parts + 1] = tostring(#set.items) .. " lines" end
    if unbux > 0 then parts[#parts + 1] = tostring(unbux) .. " Unbux" end
    if survivorvoucher > 0 then parts[#parts + 1] = tostring(survivorvoucher) .. " para" end
    if #parts == 0 then return "empty" end
    return table.concat(parts, ", ")
end

function UnwrittenChroniclesMail.hasItems(set)
    for _, entry in ipairs(type(set) == "table" and set.items or {}) do
        if type(entry) == "table" and (tonumber(entry.qty) or 0) > 0 then return true end
    end
    return false
end

function UnwrittenChroniclesMail.hasMoney(set)
    local money = type(set) == "table" and set.money or nil
    return type(money) == "table" and ((tonumber(money.unbux) or 0) + (tonumber(money.survivorvoucher) or 0)) > 0
end

function UnwrittenChroniclesMail.validVehicle(vehicle)
    if type(vehicle) ~= "table" or type(vehicle.name) ~= "string" or type(vehicle.script) ~= "string" or vehicle.script == "" or type(vehicle.state) ~= "table" then
        return false
    end
    if UnwrittenChroniclesWhips and UnwrittenChroniclesWhips.validate then return UnwrittenChroniclesWhips.validate(vehicle) == true end
    return true
end

function UnwrittenChroniclesMail.validateSet(set)
    if type(set) ~= "table" then return false, "No item set" end
    local items = set.items or {}
    if type(items) ~= "table" then return false, "No item set" end
    if #items > UnwrittenChroniclesMail.maxRows then return false, "Too many lines in the set" end
    local copies = 0
    for _, entry in ipairs(items) do
        if type(entry) ~= "table" or type(entry.data) ~= "table" or not entry.data.fullType then
            return false, "Invalid item line"
        end
        local qty = math.floor(tonumber(entry.qty) or 0)
        if qty < 1 or qty > UnwrittenChroniclesMail.maxQty then return false, "Quantity must be between 1 and " .. UnwrittenChroniclesMail.maxQty end
        copies = copies + qty
    end
    if copies > UnwrittenChroniclesMail.maxRows * UnwrittenChroniclesMail.maxQty then return false, "Set is too large" end
    local money = set.money
    if type(money) == "table" then
        local unbux = tonumber(money.unbux) or 0
        local survivorvoucher = tonumber(money.survivorvoucher) or 0
        if unbux < 0 or survivorvoucher < 0 or unbux > UnwrittenChroniclesEconomy.maxBalance or survivorvoucher > UnwrittenChroniclesEconomy.maxBalance then
            return false, "Invalid money amount"
        end
    end
    if set.vehicle ~= nil and not UnwrittenChroniclesMail.validVehicle(set.vehicle) then return false, "Invalid vehicle attachment" end
    if not UnwrittenChroniclesMail.hasItems(set) and not UnwrittenChroniclesMail.hasMoney(set) and set.vehicle == nil then
        return false, "Set has no items, money, or vehicle"
    end
    return true
end

function UnwrittenChroniclesMail.componentPresent(msg, component)
    if type(msg) ~= "table" then return false end
    if component == "items" then return UnwrittenChroniclesMail.hasItems(msg) end
    if component == "money" then return UnwrittenChroniclesMail.hasMoney(msg) end
    if component == "vehicle" then return type(msg.vehicle) == "table" end
    return false
end

function UnwrittenChroniclesMail.normalizeMessage(msg)
    if type(msg) ~= "table" then return nil end
    msg.items = type(msg.items) == "table" and msg.items or {}
    msg.money = type(msg.money) == "table" and msg.money or {}
    msg.claims = type(msg.claims) == "table" and msg.claims or {}
    for _, component in ipairs({ "items", "money", "vehicle" }) do
        if msg.claims[component] == nil then msg.claims[component] = not UnwrittenChroniclesMail.componentPresent(msg, component) end
    end
    return msg
end

function UnwrittenChroniclesMail.hasComponent(msg, component)
    UnwrittenChroniclesMail.normalizeMessage(msg)
    return UnwrittenChroniclesMail.componentPresent(msg, component) and msg.claims[component] ~= true
end

function UnwrittenChroniclesMail.isPending(msg)
    UnwrittenChroniclesMail.normalizeMessage(msg)
    return UnwrittenChroniclesMail.hasComponent(msg, "items") or UnwrittenChroniclesMail.hasComponent(msg, "money") or UnwrittenChroniclesMail.hasComponent(msg, "vehicle")
end

function UnwrittenChroniclesMail.countPending(box)
    local count = 0
    for _, msg in ipairs(box or {}) do
        if UnwrittenChroniclesMail.isPending(msg) then count = count + 1 end
    end
    return count
end

-- client only below

UnwrittenChroniclesMail.working = nil
UnwrittenChroniclesMail.workingMoney = nil
UnwrittenChroniclesMail.workingSourceAccountId = UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.serverAccountId or "server"
UnwrittenChroniclesMail.workingWhip = nil
UnwrittenChroniclesMail.workingVehicleTemplate = nil
UnwrittenChroniclesMail.adminData = nil
UnwrittenChroniclesMail.mailData = nil
UnwrittenChroniclesMail.pendingCount = 0
UnwrittenChroniclesMail.AdminPanel = UnwrittenChroniclesMail.AdminPanel or {}
UnwrittenChroniclesMail.PlayerPanel = UnwrittenChroniclesMail.PlayerPanel or {}

function UnwrittenChroniclesMail.resetWorking()
    UnwrittenChroniclesMail.working = {}
    UnwrittenChroniclesMail.workingMoney = { unbux = 0, survivorvoucher = 0 }
    UnwrittenChroniclesMail.workingSourceAccountId = UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.serverAccountId or "server"
    UnwrittenChroniclesMail.workingWhip = nil
    UnwrittenChroniclesMail.workingVehicleTemplate = nil
end
UnwrittenChroniclesMail.resetWorking()

function UnwrittenChroniclesMail.addCapturedData(data)
    if not data then return false end
    if #UnwrittenChroniclesMail.working >= UnwrittenChroniclesMail.maxRows then return false end
    UnwrittenChroniclesMail.working[#UnwrittenChroniclesMail.working + 1] = { data = data, qty = 1 }
    return true
end

function UnwrittenChroniclesMail.captureInventory()
    local pl = getPlayer()
    if not pl or not UnwrittenChroniclesEconomy or not UnwrittenChroniclesEconomy.ItemData then return 0 end
    local added = 0
    local inv = pl:getInventory()
    local list = inv:getItems()
    for i = 0, list:size() - 1 do
        local data = UnwrittenChroniclesEconomy.ItemData.toData(list:get(i))
        if data and UnwrittenChroniclesMail.addCapturedData(data) then added = added + 1 end
    end
    return added
end

function UnwrittenChroniclesMail.captureFromInventoryContext(items)
    local added = 0
    for _, entry in ipairs(items or {}) do
        local item = entry.items and entry.items[1] or entry
        if instanceof(item, "InventoryItem") and UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.ItemData then
            local data = UnwrittenChroniclesEconomy.ItemData.toData(item)
            if data and UnwrittenChroniclesMail.addCapturedData(data) then added = added + 1 end
        end
    end
    return added
end

function UnwrittenChroniclesMail.buildSet()
    return {
        items = UnwrittenChroniclesMail.working,
        money = UnwrittenChroniclesMail.workingMoney,
        sourceAccountId = UnwrittenChroniclesMail.workingSourceAccountId,
        vehicle = UnwrittenChroniclesMail.workingWhip,
    }
end

function UnwrittenChroniclesMail.buildWorkingArgs()
    local args = { set = UnwrittenChroniclesMail.buildSet() }
    if UnwrittenChroniclesMail.workingVehicleTemplate then args.vehicleTemplate = UnwrittenChroniclesMail.workingVehicleTemplate end
    return args
end

function UnwrittenChroniclesMail.send(command, args)
    local pl = getPlayer()
    if not pl then return false end
    sendClientCommand(pl, UnwrittenChroniclesMail.module, command, args or {})
    return true
end

function UnwrittenChroniclesMail.halo(text, bad)
    local pl = getPlayer()
    if not pl then return end
    if bad then
        pl:setHaloNote(tostring(text), 250, 60, 60, 900)
    else
        pl:setHaloNote(tostring(text), 150, 250, 150, 900)
    end
end

function UnwrittenChroniclesMail.notifyPending(count)
    if not getPlayer() then
        UnwrittenChroniclesMail.pendingNotify = count
        return
    end
    UnwrittenChroniclesMail.pendingNotify = nil
    if count and count > 0 then
        UnwrittenChroniclesMail.halo("New mail: " .. tostring(count) .. " (type /mail)")
    else
        UnwrittenChroniclesMail.halo("Package delivered")
    end
end

function UnwrittenChroniclesMail.flushPendingNotify()
    if not UnwrittenChroniclesMail.pendingNotify then return end
    local count = UnwrittenChroniclesMail.pendingNotify
    UnwrittenChroniclesMail.pendingNotify = nil
    UnwrittenChroniclesMail.notifyPending(count)
    UnwrittenChroniclesMail.send("requestMailbox")
end

function UnwrittenChroniclesMail.installAlertIcon(button)
    if not button or button._unwrittenchroniclesMailAlert then return end
    button._unwrittenchroniclesMailAlert = true
    local base = button.prerender
    button.prerender = function(self)
        base(self)
        local count = UnwrittenChroniclesMail.pendingCount or 0
        if count <= 0 then return end
        local t = (getTimestampMs and getTimestampMs() or 0) / 1000
        local pulse = 0.5 + 0.5 * math.sin(t * 4.5)
        local bw, bh = 36, 15
        local bx = self.width - bw - 4
        local by = 3
        self:drawRect(bx, by, bw, bh, 0.75 + 0.25 * pulse, 0.85, 0.15 + 0.25 * pulse, 0.1)
        self:drawRectBorder(bx, by, bw, bh, 0.9, 0.1, 0.1, 0.1)
        self:drawTextCentre("!" .. tostring(count), bx + bw / 2, by + 2, 1, 1, 1, 0.85 + 0.15 * pulse, UIFont.Small)
    end
end

function UnwrittenChroniclesMail.onServerCommand(module, command, args)
    if module ~= UnwrittenChroniclesMail.module or type(args) ~= "table" then return end

    if command == "adminState" then
        UnwrittenChroniclesMail.adminData = args
        local panel = UnwrittenChroniclesMail.adminInstance
        if panel and panel.refreshFromData then panel:refreshFromData() end

    elseif command == "mailbox" then
        UnwrittenChroniclesMail.mailData = args.messages or {}
        UnwrittenChroniclesMail.pendingCount = UnwrittenChroniclesMail.countPending(UnwrittenChroniclesMail.mailData)
        local panel = UnwrittenChroniclesMail.playerInstance
        if panel and panel.refreshFromData then panel:refreshFromData() end

    elseif command == "notify" then
        UnwrittenChroniclesMail.pendingCount = tonumber(args.count) or 0
        UnwrittenChroniclesMail.notifyPending(UnwrittenChroniclesMail.pendingCount)
        UnwrittenChroniclesMail.send("requestMailbox")
        local panel = UnwrittenChroniclesMail.playerInstance
        if panel and panel.refreshFromData then panel:refreshFromData() end

    elseif command == "sendResult" or command == "saved" or command == "deleted" then
        local message = tostring(args.message or "Done")
        local pl = getPlayer()
        if pl then pl:setHaloNote(message, args.ok == false and 250 or 150, args.ok == false and 60 or 250, args.ok == false and 60 or 150, 900) end
        local panel = UnwrittenChroniclesMail.adminInstance
        if panel and panel.setStatus then panel:setStatus(message) end
        if panel then UnwrittenChroniclesMail.send("requestAdminState") end

    elseif command == "claimResult" then
        local ok = args.ok == true
        local message = tostring(args.message or "")
        local panel = UnwrittenChroniclesMail.playerInstance
        if panel and panel.setStatus then panel:setStatus(message, ok) end
        UnwrittenChroniclesMail.halo(message, not ok)
    end
end
Events.OnServerCommand.Remove(UnwrittenChroniclesMail.onServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesMail.onServerCommand)

if isClient and isClient() then
    function UnwrittenChroniclesMail.onClientCreatePlayer()
        UnwrittenChroniclesMail.flushPendingNotify()
    end
    Events.OnCreatePlayer.Remove(UnwrittenChroniclesMail.onClientCreatePlayer)
    Events.OnCreatePlayer.Add(UnwrittenChroniclesMail.onClientCreatePlayer)
end
