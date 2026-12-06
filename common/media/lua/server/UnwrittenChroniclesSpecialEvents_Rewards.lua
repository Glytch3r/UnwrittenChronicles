if isClient and isClient() then return end

UnwrittenChroniclesSpecialEvents = UnwrittenChroniclesSpecialEvents or {}
UnwrittenChroniclesSpecialEvents.Rewards = UnwrittenChroniclesSpecialEvents.Rewards or {}
local R = UnwrittenChroniclesSpecialEvents.Rewards
local C = UnwrittenChroniclesSpecialEvents
local currencies = { "unbux", "survivorvoucher" }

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

local function sourceAccountId(state)
    local cfg = state and state.config or {}
    local accountId
    if state and state.sourceAccountId ~= nil then
        accountId = state.sourceAccountId
    elseif cfg.sourceAccountId ~= nil then
        accountId = cfg.sourceAccountId
    else
        accountId = cfg.coinAccountId
    end
    return UnwrittenChroniclesEconomy.normalizeSourceAccountId(accountId)
end

function R.account(state)
    if not UnwrittenChroniclesEconomy then return nil end
    local accountId = sourceAccountId(state)
    if not accountId then return nil end
    return UnwrittenChroniclesEconomy.resolveSourceAccount(accountId)
end

function R.totals(state, recipients, maximum)
    state = state or {}
    recipients = math.max(0, math.floor(tonumber(recipients) or count(state.participants)))
    return C.rewardTotals(state.config or {}, recipients, maximum and recipients or count(winnerSet(state)))
end

function R.preflight(state, recipients, maximum, ledger)
    local target = ledger or state or {}
    local current = state or target
    local source = R.account(target)
    local totals = {}
    local fullTotals = ledger and R.totals(current) or R.totals(current, recipients, maximum)
    for _, currency in ipairs(currencies) do
        totals[currency] = ledger and ledger.debited and ledger.debited[currency] == true and 0 or fullTotals[currency]
    end
    local allowed, reason = UnwrittenChroniclesEconomy.canAccountFund(source, totals)
    if not allowed then
        if reason == "Insufficient funds" then return false, "Insufficient reward funds" end
        return false, reason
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
        sourceAccountId = sourceAccountId(state) or "server",
        status = "prepared",
        config = C.copyDeep(state.config or {}),
        participants = C.copyDeep(state.participants or {}),
        winners = {},
        maximum = R.totals(state, capacity, true),
        debited = {},
        delivered = {},
        createdAt = C.now(),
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
        if UnwrittenChroniclesMail and UnwrittenChroniclesMail.transmitAll then UnwrittenChroniclesMail.transmitAll() end
        return false
    end

    local source = R.account(ledger)
    local totals = R.totals(ledger)
    local allowed, reason = R.preflight(ledger, nil, false, ledger)
    if not allowed then return fail(reason or "Reward account not found") end
    ledger.debited = ledger.debited or {}
    local remaining = {}
    for _, currency in ipairs(currencies) do
        remaining[currency] = ledger.debited[currency] == true and 0 or totals[currency]
    end
    local debited, bucket = UnwrittenChroniclesEconomy.debitAccount(source, remaining)
    if not debited then return fail("Reward debit failed") end
    for _, currency in ipairs(currencies) do
        if remaining[currency] > 0 then
            ledger.debited[currency] = true
            UnwrittenChroniclesEconomy.record(nil, "special event debit", currency, remaining[currency], source.id, "event", ledger.eventId,
                { accountId = source.id, bucket = bucket })
        end
    end
    save()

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
            local queued = UnwrittenChroniclesMail.queue(entry.username, {
                deliveryId = ledger.eventId .. ":" .. tostring(key),
                title = winner and "Special Event Winner" or "Special Event Participation",
                from = "UnwrittenChronicles Special Events",
                message = "Thank you for participating in " .. tostring(ledger.config.title or "the special event"),
                items = items,
                money = money,
            })
            if not queued then return fail("Mail queue unavailable") end
            ledger.delivered[key] = true
            save()
        end
    end
    if UnwrittenChroniclesMail and UnwrittenChroniclesMail.transmitAll then UnwrittenChroniclesMail.transmitAll() end
    ledger.status = "paid"
    ledger.reason = nil
    ledger.paidAt = C.now()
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
