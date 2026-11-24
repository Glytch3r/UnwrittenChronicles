if isClient and isClient() then return end

ParadiseSpecialEvents = ParadiseSpecialEvents or {}
ParadiseSpecialEvents.Rewards = ParadiseSpecialEvents.Rewards or {}
local R = ParadiseSpecialEvents.Rewards
local C = ParadiseSpecialEvents
local currencies = { "jimoleon", "paradisium" }

local function count(tab)
    local total = 0
    for _ in pairs(tab or {}) do total = total + 1 end
    return total
end

local function amount(value)
    local number = tonumber(value)
    if not number or number ~= number or number < 0 or number == math.huge then return 0 end
    return math.floor(number)
end

local function winnerSet(state)
    local winners = {}
    for _, key in ipairs(state.winners or {}) do
        key = tostring(key or "")
        if state.participants and state.participants[key] then winners[key] = true end
    end
    return winners
end

local function save()
    if C.Server and C.Server.save then C.Server.save() end
end

function R.account(state)
    local cfg = state and state.config or {}
    local accountId = tostring(cfg.coinAccountId or "server")
    if not ParadiseEconomy then return nil end
    if accountId == "server" then return ParadiseEconomy.getServerAccount() end
    return ParadiseEconomy.getAccountById(accountId)
end

function R.totals(state, recipients, maximum)
    state = state or {}
    local cfg = state.config or {}
    recipients = math.max(0, math.floor(tonumber(recipients) or count(state.participants)))
    local winners = maximum and recipients or count(winnerSet(state))
    local totals = {}
    for _, currency in ipairs(currencies) do
        local participation = amount(cfg.participationCoins and cfg.participationCoins[currency])
        local winner = amount(cfg.winnerCoins and cfg.winnerCoins[currency])
        totals[currency] = participation * recipients + winner * winners
    end
    return totals
end

function R.preflight(state, recipients, maximum)
    local source = R.account(state)
    if not source then return false, "Reward account not found" end
    local totals = R.totals(state, recipients, maximum)
    for _, currency in ipairs(currencies) do
        if totals[currency] > 0 and ParadiseEconomy.getAccountBalance(source, currency) < totals[currency] then
            return false, "Insufficient reward funds"
        end
    end
    return true
end

function R.prepare(state)
    if not state or not state.eventId or state.eventId == "" then return nil end
    state.rewardLedger = state.rewardLedger or {}
    local eventId = tostring(state.eventId)
    local existing = state.rewardLedger[eventId]
    if existing then return existing end
    local capacity = #(state.slots or {})
    if capacity == 0 then capacity = count(state.participants or {}) end
    local ledger = {
        eventId = eventId,
        status = "prepared",
        config = C.copyDeep(state.config or {}),
        participants = C.copyDeep(state.participants or {}),
        winners = {},
        maximum = R.totals(state, capacity, true),
        debited = {},
        delivered = {},
        createdAt = getTimestamp(),
    }
    state.rewardLedger[eventId] = ledger
    save()
    return ledger
end

function R.deliver(state)
    if not state or not state.eventId then return false end
    local store = C.Server and C.Server.getStore and C.Server.getStore()
    local current = store and store.state or nil
    if not current then return false end
    current.rewardLedger = current.rewardLedger or {}
    local eventId = tostring(state.eventId)
    local ledger = current.rewardLedger[eventId]
    if not ledger then
        if state ~= current then return false end
        ledger = R.prepare(current)
    end
    if not ledger then return false end
    if ledger.status == "paid" then return true end
    if ledger.status == "prepared" then
        ledger.participants = C.copyDeep(current.participants or {})
        ledger.winners = C.copyDeep(current.winners or {})
    end
    ledger.status = "pending"
    ledger.reason = nil
    save()

    local function fail(reason)
        ledger.reason = reason
        save()
        if ParadiseMail and ParadiseMail.transmitAll then ParadiseMail.transmitAll() end
        return false
    end

    local source = R.account(ledger)
    if not source then return fail("Reward account not found") end
    local totals = R.totals(ledger)
    local bucket = ParadiseEconomy.getPrimaryBucket and ParadiseEconomy.getPrimaryBucket(source) or "digital"
    for _, currency in ipairs(currencies) do
        local total = totals[currency]
        if total > 0 and ledger.debited[currency] ~= true
            and ParadiseEconomy.getAccountBalance(source, currency, bucket) < total then
            return fail("Insufficient reward funds")
        end
    end
    for _, currency in ipairs(currencies) do
        local total = totals[currency]
        if total > 0 and ledger.debited[currency] ~= true then
            if not ParadiseEconomy.takeAccountBalance(source, currency, total, bucket) then
                return fail("Reward debit failed")
            end
            ledger.debited[currency] = true
            ParadiseEconomy.record(nil, "special event debit", currency, total, source.id, "event", ledger.eventId,
                { accountId = source.id, bucket = bucket })
            save()
        end
    end

    local winners = winnerSet(ledger)
    for key, entry in pairs(ledger.participants or {}) do
        if ledger.delivered[key] ~= true then
            local winner = winners[tostring(key)] == true
            local items = C.copyDeep(ledger.config.participationItems or {})
            if winner then
                for _, item in ipairs(ledger.config.winnerItems or {}) do items[#items + 1] = C.copyDeep(item) end
            end
            local money = {}
            for _, currency in ipairs(currencies) do
                money[currency] = amount(ledger.config.participationCoins and ledger.config.participationCoins[currency])
                    + (winner and amount(ledger.config.winnerCoins and ledger.config.winnerCoins[currency]) or 0)
            end
            local queued = ParadiseMail.queue(entry.username, {
                deliveryId = ledger.eventId .. ":" .. tostring(key),
                title = winner and "Special Event Winner" or "Special Event Participation",
                from = "Paradise Special Events",
                message = "Thank you for participating in " .. tostring(ledger.config.title or "the special event"),
                items = items,
                money = money,
            })
            if not queued then return fail("Mail queue unavailable") end
            ledger.delivered[key] = true
            save()
        end
    end
    if ParadiseMail and ParadiseMail.transmitAll then ParadiseMail.transmitAll() end
    ledger.status = "paid"
    ledger.reason = nil
    ledger.paidAt = getTimestamp()
    save()
    return true
end

function R.retryPending()
    local store = C.Server and C.Server.getStore and C.Server.getStore()
    local state = store and store.state or nil
    if not state then return false end
    local paid = false
    for _, ledger in pairs(state.rewardLedger or {}) do
        if ledger.status == "pending" then
            paid = R.deliver(ledger) or paid
        end
    end
    return paid
end
