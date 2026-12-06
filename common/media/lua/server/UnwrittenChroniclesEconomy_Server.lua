if isClient() then return end

UnwrittenChroniclesEconomy = UnwrittenChroniclesEconomy or {}

local SCHEMA_VERSION = 10

UnwrittenChroniclesEconomy.schemaVersion = SCHEMA_VERSION

local function ensureBucket(tab)
    tab = tab or {}
    tab.unbux = math.max(0, math.floor(tonumber(tab.unbux) or 0))
    tab.survivorvoucher = math.max(0, math.floor(tonumber(tab.survivorvoucher) or 0))
    return tab
end

local function seedCurrency(bucket, currency)
    bucket[currency] = math.min(UnwrittenChroniclesEconomy.maxBalance, bucket[currency] + UnwrittenChroniclesEconomy.getServerStartBalance(currency))
end

function UnwrittenChroniclesEconomy.ensureServerAccount(store)
    store.accounts = store.accounts or {}
    local account = store.accounts[UnwrittenChroniclesEconomy.serverAccountId]
    if not account then
        account = {
            id = UnwrittenChroniclesEconomy.serverAccountId,
            type = "server",
            name = "Server",
            balances = { unbux = 0, survivorvoucher = 0 },
            createdAt = os.time(),
        }
        store.accounts[UnwrittenChroniclesEconomy.serverAccountId] = account
    end
    account.type = "server"
    account.name = account.name or "Server"
    account.balances = ensureBucket(account.balances)
    if account.startSeeded ~= true then
        seedCurrency(account.balances, "unbux")
        seedCurrency(account.balances, "survivorvoucher")
        account.startSeeded = true
    end
    return account
end

function UnwrittenChroniclesEconomy.ensureFinanceAccount(store, zone)
    store = store or UnwrittenChroniclesEconomy.getStore()
    if type(zone) ~= "table" then
        local zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zone)
        zone = zoneId and store.zones and store.zones[zoneId] or nil
    end
    if not zone or not zone.id then return nil end
    local id = zone.financeAccountId
    local account = id and store.accounts[id] or nil
    if account and account.type ~= "finance" then account = nil end
    if not account then
        for accountId, check in pairs(store.accounts) do
            if check.type == "finance" and UnwrittenChroniclesEconomy.normalizeZoneId(check.zoneId) == zone.id then
                id = accountId
                account = check
                break
            end
        end
    end
    if not account then
        id = UnwrittenChroniclesEconomy.generateAccountId(store)
        if not id then return nil end
        account = {
            id = id,
            type = "finance",
            zoneId = zone.id,
            zoneName = zone.name,
            tradeId = zone.name,
            title = tostring(zone.name or zone.id) .. " Finance",
            owner = zone.owner or UnwrittenChroniclesEconomy.serverAccountId,
            ownerType = zone.ownerType or "server",
            digital = { unbux = 0, survivorvoucher = 0 },
            createdAt = os.time(),
        }
        store.accounts[id] = account
    end
    account.type = "finance"
    account.zoneId = zone.id
    account.zoneName = account.zoneName or zone.name
    account.tradeId = account.tradeId or zone.name
    account.title = account.title or (tostring(zone.name or zone.id) .. " Finance")
    account.owner = zone.owner or account.owner or UnwrittenChroniclesEconomy.serverAccountId
    account.ownerType = zone.ownerType or account.ownerType or "server"
    account.digital = ensureBucket(account.digital)
    zone.financeAccountId = id
    return account
end

function UnwrittenChroniclesEconomy.ensureZoneFinances(store)
    store = store or UnwrittenChroniclesEconomy.getStore()
    store.zones = store.zones or {}
    for _, account in pairs(store.accounts or {}) do
        if account.type == "trade" and account.zoneId and not store.zones[account.zoneId] then
            store.zones[account.zoneId] = {
                id = account.zoneId,
                name = account.title or account.zoneName or account.zoneId,
                isTrade = true,
                createdAt = os.time(),
            }
        end
    end
    for _, zone in pairs(store.zones) do
        if zone.isTrade then
            if not UnwrittenChroniclesEconomy.normalizeUsername(zone.owner) then
                local trade = zone.tradeAccountId and store.accounts[zone.tradeAccountId] or nil
                zone.owner = trade and UnwrittenChroniclesEconomy.normalizeUsername(trade.owner) or UnwrittenChroniclesEconomy.serverAccountId
                zone.ownerType = UnwrittenChroniclesEconomy.usernameKey(zone.owner) == UnwrittenChroniclesEconomy.usernameKey(UnwrittenChroniclesEconomy.serverAccountId)
                    and "server" or "player"
            end
            zone.merchantDailyFee = UnwrittenChroniclesEconomy.normalizeMerchantDailyFee(zone.merchantDailyFee) or 0
            zone.merchantFeeCurrency = UnwrittenChroniclesEconomy.normalizeMerchantFeeCurrency(zone.merchantFeeCurrency) or "unbux"
            local finance = UnwrittenChroniclesEconomy.ensureFinanceAccount(store, zone)
            local trade = zone.tradeAccountId and store.accounts[zone.tradeAccountId] or nil
            if trade then
                trade.owner = zone.owner
                trade.ownerType = zone.ownerType
                trade.merchantDailyFee = zone.merchantDailyFee
                trade.merchantFeeCurrency = zone.merchantFeeCurrency
            end
            if finance then
                finance.owner = zone.owner
                finance.ownerType = zone.ownerType
            end
        end
    end
    return store
end

function UnwrittenChroniclesEconomy.normalizeZoneOwner(owner)
    owner = UnwrittenChroniclesEconomy.normalizeUsername(owner)
    if not owner or UnwrittenChroniclesEconomy.usernameKey(owner) == UnwrittenChroniclesEconomy.usernameKey(UnwrittenChroniclesEconomy.serverAccountId) then
        return UnwrittenChroniclesEconomy.serverAccountId, "server"
    end
    return owner, "player"
end

function UnwrittenChroniclesEconomy.getZoneOwnerName(zoneOrTrade)
    if type(zoneOrTrade) ~= "table" then return UnwrittenChroniclesEconomy.serverAccountId end
    return UnwrittenChroniclesEconomy.normalizeZoneOwner(zoneOrTrade.owner)
end

function UnwrittenChroniclesEconomy.getZoneForAccount(account)
    if type(account) ~= "table" or not account.zoneId then return nil end
    local store = UnwrittenChroniclesEconomy.getStore()
    return store.zones and store.zones[account.zoneId] or nil
end

function UnwrittenChroniclesEconomy.syncZoneOwnership(store, zone, owner)
    store = store or UnwrittenChroniclesEconomy.getStore()
    if type(zone) ~= "table" or not zone.id then return nil end
    local normalized, ownerType = UnwrittenChroniclesEconomy.normalizeZoneOwner(owner)
    zone.owner = normalized
    zone.ownerType = ownerType
    zone.merchantDailyFee = UnwrittenChroniclesEconomy.normalizeMerchantDailyFee(zone.merchantDailyFee) or 0
    zone.merchantFeeCurrency = UnwrittenChroniclesEconomy.normalizeMerchantFeeCurrency(zone.merchantFeeCurrency) or "unbux"
    local trade = zone.tradeAccountId and store.accounts[zone.tradeAccountId] or nil
    if trade then
        trade.owner = normalized
        trade.ownerType = ownerType
        trade.merchantDailyFee = zone.merchantDailyFee
        trade.merchantFeeCurrency = zone.merchantFeeCurrency
    end
    local finance = UnwrittenChroniclesEconomy.ensureFinanceAccount(store, zone)
    if finance then
        finance.owner = normalized
        finance.ownerType = ownerType
        finance.zoneName = zone.name or finance.zoneName
    end
    return normalized, ownerType
end

function UnwrittenChroniclesEconomy.isZoneOwner(pl, zoneOrTrade)
    if not pl then return false end
    if UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) then return true end
    local owner = UnwrittenChroniclesEconomy.getZoneOwnerName(zoneOrTrade)
    return UnwrittenChroniclesEconomy.usernameKey(pl:getUsername()) == UnwrittenChroniclesEconomy.usernameKey(owner)
end

function UnwrittenChroniclesEconomy.getZoneFinanceAccount(zoneId, create)
    local zoneIdNorm = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    if not zoneIdNorm then return nil end
    local store = UnwrittenChroniclesEconomy.getStore()
    local zone = store.zones and store.zones[zoneIdNorm] or nil
    if not zone then return nil end
    if create then return UnwrittenChroniclesEconomy.ensureFinanceAccount(store, zone) end
    local id = zone.financeAccountId
    local account = id and store.accounts[id] or nil
    if account and account.type == "finance" then return account end
    return nil
end

function UnwrittenChroniclesEconomy.getZoneFeeConfig(zoneOrTrade)
    return UnwrittenChroniclesEconomy.getMerchantDailyFee(zoneOrTrade), UnwrittenChroniclesEconomy.getMerchantFeeCurrency(zoneOrTrade)
end

function UnwrittenChroniclesEconomy.getStore()
    local store = ModData.getOrCreate(UnwrittenChroniclesEconomy.storeName)
    store.accounts = store.accounts or {}
    store.market = store.market or { tabs = {}, playerListings = {}, nextListingId = 1 }
    store.market.tabs = store.market.tabs or {}
    store.market.playerListings = store.market.playerListings or {}
    store.market.nextListingId = tonumber(store.market.nextListingId) or 1
    store.market.nextItemMartId = tonumber(store.market.nextItemMartId) or 1
    store.personalIndex = store.personalIndex or {}
    store.merchantIndex = store.merchantIndex or {}
    store.nextAccountSerial = tonumber(store.nextAccountSerial) or 1
    store.playerShops = store.playerShops or {}
    store.orphanedPlayerListings = store.orphanedPlayerListings or {}
    store.zones = store.zones or {}
    store.marts = store.marts or {}
    store.addressBooks = store.addressBooks or {}
    store.nextMartId = tonumber(store.nextMartId) or 1
    if not store.playerShopStorageMigrated then
        for _, listing in ipairs(store.market.playerListings) do
            store.orphanedPlayerListings[#store.orphanedPlayerListings + 1] = listing
        end
        store.market.playerListings = {}
        store.playerShopStorageMigrated = true
    end
    local version = tonumber(store.schemaVersion) or 1
    if version < SCHEMA_VERSION then
        if version < 4 then UnwrittenChroniclesEconomy.migrateStore(store) end
        if version < 6 then UnwrittenChroniclesEconomy.migrateAccountIds(store) end
        UnwrittenChroniclesEconomy.migrateMerchantLeases(store)
        if version < 7 then UnwrittenChroniclesEconomy.migrateShopSquares(store) end
        if version < 8 then UnwrittenChroniclesEconomy.migrateOwnershipModel(store) end
        if version < 9 then UnwrittenChroniclesEconomy.migrateLedger(store) end
        if version < 10 then UnwrittenChroniclesEconomy.migrateAddressBooks(store) end
        store.previousSchemaVersion = version
        store.schemaVersion = SCHEMA_VERSION
    end
    UnwrittenChroniclesEconomy.ensureServerAccount(store)
    UnwrittenChroniclesEconomy.ensureZoneFinances(store)
    UnwrittenChroniclesEconomy.ensureZoneMarts(store)
    return store
end

UnwrittenChroniclesEconomy.accountIdLength = 6
UnwrittenChroniclesEconomy.accountIdAlphabet = "abcdefghjkmnpqrstuvwxyz23456789"

function UnwrittenChroniclesEconomy.generateAccountId(store, taken)
    local alphabet = UnwrittenChroniclesEconomy.accountIdAlphabet
    for _ = 1, 200 do
        local chars = {}
        for int = 1, UnwrittenChroniclesEconomy.accountIdLength do
            local index = ZombRand(1, #alphabet + 1)
            chars[int] = string.sub(alphabet, index, index)
        end
        local id = table.concat(chars)
        if id ~= UnwrittenChroniclesEconomy.serverAccountId
            and not (store and store.accounts and store.accounts[id])
            and not (taken and taken[id]) then
            return id
        end
    end
    return nil
end

function UnwrittenChroniclesEconomy.squareKey(x, y, z)
    x = math.floor(tonumber(x) or 0)
    y = math.floor(tonumber(y) or 0)
    z = math.floor(tonumber(z) or 0)
    return tostring(x) .. "|" .. tostring(y) .. "|" .. tostring(z)
end

function UnwrittenChroniclesEconomy.normalizeSquare(x, y, z)
    x = math.floor(tonumber(x) or -1)
    y = math.floor(tonumber(y) or -1)
    z = math.floor(tonumber(z) or -1)
    if x < 0 or y < 0 or z < 0 then return nil end
    return x, y, z
end

function UnwrittenChroniclesEconomy.merchantIndexKey(zoneId, user)
    zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    local key = UnwrittenChroniclesEconomy.usernameKey(user)
    if not zoneId or not key then return nil end
    return zoneId .. "|" .. key
end

function UnwrittenChroniclesEconomy.getMerchantIndexKey(account)
    if type(account) ~= "table" then return nil end
    return UnwrittenChroniclesEconomy.merchantIndexKey(account.zoneId, account.owner)
end

function UnwrittenChroniclesEconomy.getZoneSquare(store, zoneId)
    zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    if not zoneId then return nil end
    local engine = UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Engine or nil
    local engineZone = engine and engine.zones and engine.zones[zoneId] or nil
    if not engineZone and engine and engine.zones then
        for id, check in pairs(engine.zones) do
            if UnwrittenChroniclesEconomy.normalizeZoneId(id) == zoneId then engineZone = check break end
        end
    end
    local region = engineZone and engineZone.regions and engineZone.regions[1] or nil
    if region and engine and engine.regionCenter then
        local x, y = engine.regionCenter(region)
        local z = math.floor(tonumber(engineZone.zMin) or 0)
        return math.floor(x), math.floor(y), z
    end
    local record = store and store.zones and store.zones[zoneId] or nil
    if record then
        local x, y, z = UnwrittenChroniclesEconomy.normalizeSquare(record.x, record.y, record.z)
        if x then return x, y, z end
    end
    return nil
end

function UnwrittenChroniclesEconomy.getSquareTradeZone(x, y, z)
    local sx, sy, sz = UnwrittenChroniclesEconomy.normalizeSquare(x, y, z)
    if not sx then return nil end
    local engine = UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Engine or nil
    if not engine or not engine.getAuthority then return nil end
    local zone = engine.getAuthority(sx + 0.5, sy + 0.5, sz, 0)
    if zone and zone.features and zone.features.isTrade == true then return zone end
    for _, candidate in ipairs(engine.getCandidateZones and engine.getCandidateZones(sx + 0.5, sy + 0.5, 0) or {}) do
        if candidate.features and candidate.features.isTrade == true
            and engine.zoneContains and engine.zoneContains(candidate, sx + 0.5, sy + 0.5, sz, 0) then
            return candidate
        end
    end
    return nil
end

function UnwrittenChroniclesEconomy.isPlayerNearSquare(pl, x, y, z, maxDist)
    local sx, sy, sz = UnwrittenChroniclesEconomy.normalizeSquare(x, y, z)
    if not pl or not sx then return false end
    if math.floor(tonumber(pl:getZ()) or -1) ~= sz then return false end
    return pl:DistTo(sx + 0.5, sy + 0.5) <= (tonumber(maxDist) or 3.0)
end

function UnwrittenChroniclesEconomy.addMartCategory(mart, category)
    if type(mart) ~= "table" then return end
    mart.categories = mart.categories or {}
    category = tostring(category or "General"):match("^%s*(.-)%s*$")
    if category == "" then category = "General" end
    if #category > 32 then category = category:sub(1, 32) end
    for _, existing in ipairs(mart.categories) do
        if existing == category then return end
    end
    mart.categories[#mart.categories + 1] = category
    table.sort(mart.categories)
end

function UnwrittenChroniclesEconomy.createMartRecord(store, zoneId, x, y, z, title)
    store = store or UnwrittenChroniclesEconomy.getStore()
    zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    if not zoneId then return nil end
    store.marts = store.marts or {}
    local int = tonumber(store.nextMartId) or 1
    local id
    repeat
        id = "mart-" .. tostring(int)
        int = int + 1
    until not store.marts[id]
    store.nextMartId = int
    local zone = store.zones and store.zones[zoneId] or nil
    title = UnwrittenChroniclesEconomy.normalizeTradeZoneTitle(title) or (zone and zone.name) or zoneId
    local sx, sy, sz = UnwrittenChroniclesEconomy.normalizeSquare(x, y, z)
    if not sx then sx, sy, sz = UnwrittenChroniclesEconomy.getZoneSquare(store, zoneId) end
    local trade = zone and zone.tradeAccountId and store.accounts[zone.tradeAccountId] or nil
    local mart = {
        id = id,
        zoneId = zoneId,
        title = title,
        owner = zone and zone.owner or (trade and trade.owner) or UnwrittenChroniclesEconomy.serverAccountId,
        ownerAccountId = trade and trade.id or UnwrittenChroniclesEconomy.serverAccountId,
        categories = {},
        listings = {},
        createdAt = os.time(),
    }
    if sx then
        mart.x, mart.y, mart.z = sx, sy, sz
    else
        mart.unplaced = true
    end
    store.marts[id] = mart
    return mart
end

function UnwrittenChroniclesEconomy.ensureZoneMarts(store)
    store = store or UnwrittenChroniclesEconomy.getStore()
    store.marts = store.marts or {}
    store.nextMartId = tonumber(store.nextMartId) or 1
    store.merchantIndex = store.merchantIndex or {}
    for _, mart in pairs(store.marts) do
        if mart.archived ~= true and not UnwrittenChroniclesEconomy.normalizeSquare(mart.x, mart.y, mart.z) then
            local x, y, z = UnwrittenChroniclesEconomy.getZoneSquare(store, mart.zoneId)
            if x then
                mart.x, mart.y, mart.z = x, y, z
                mart.unplaced = nil
            end
        end
    end
    for _, account in pairs(store.accounts or {}) do
        if account.type == "merchant" then
            if account.archived ~= true and not UnwrittenChroniclesEconomy.normalizeSquare(account.x, account.y, account.z) then
                local x, y, z = UnwrittenChroniclesEconomy.getZoneSquare(store, account.zoneId)
                if x then
                    account.x, account.y, account.z = x, y, z
                    account.unplaced = nil
                end
            end
            local key = UnwrittenChroniclesEconomy.getMerchantIndexKey(account)
            if key and account.archived ~= true then store.merchantIndex[key] = account.id end
        end
    end
    return store
end

function UnwrittenChroniclesEconomy.migrateShopSquares(store)
    store.marts = store.marts or {}
    store.nextMartId = tonumber(store.nextMartId) or 1
    store.merchantIndex = {}
    local zoneMarts = {}
    for _, mart in pairs(store.marts) do
        if mart.zoneId and mart.archived ~= true and not zoneMarts[UnwrittenChroniclesEconomy.normalizeZoneId(mart.zoneId)] then
            zoneMarts[UnwrittenChroniclesEconomy.normalizeZoneId(mart.zoneId)] = mart
        end
    end
    for _, account in pairs(store.accounts or {}) do
        if account.type == "trade" and account.zoneId then
            local zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(account.zoneId)
            local mart = zoneMarts[zoneId]
            if not mart then
                mart = UnwrittenChroniclesEconomy.createMartRecord(store, zoneId, nil, nil, nil, account.title)
                zoneMarts[zoneId] = mart
            end
            mart.categories = mart.categories or {}
            mart.listings = mart.listings or {}
            for _, listing in ipairs(account.itemMart or {}) do
                local duplicate = false
                for _, existing in ipairs(mart.listings) do
                    if tostring(existing.id) == tostring(listing.id) then duplicate = true break end
                end
                if not duplicate then
                    mart.listings[#mart.listings + 1] = listing
                    UnwrittenChroniclesEconomy.addMartCategory(mart, listing.category)
                end
            end
            account.itemMart = {}
            account.itemMartSeeded = true
        end
    end
    for _, account in pairs(store.accounts or {}) do
        if account.type == "merchant" then
            if not UnwrittenChroniclesEconomy.normalizeSquare(account.x, account.y, account.z) then
                local x, y, z = UnwrittenChroniclesEconomy.getZoneSquare(store, account.zoneId)
                if x then
                    account.x, account.y, account.z = x, y, z
                    account.unplaced = nil
                end
            end
            local key = UnwrittenChroniclesEconomy.getMerchantIndexKey(account)
            if key then store.merchantIndex[key] = account.id end
        end
    end
    return store
end

function UnwrittenChroniclesEconomy.migrateOwnershipModel(store)
    store = store or UnwrittenChroniclesEconomy.getStore()
    store.zones = store.zones or {}
    store.accounts = store.accounts or {}
    store.marts = store.marts or {}
    store.merchantIndex = {}
    for _, zone in pairs(store.zones) do
        local trade = zone.tradeAccountId and store.accounts[zone.tradeAccountId] or nil
        local owner = zone.owner
        if not owner and trade then owner = trade.owner end
        zone.owner, zone.ownerType = UnwrittenChroniclesEconomy.normalizeZoneOwner(owner)
        zone.merchantDailyFee = UnwrittenChroniclesEconomy.normalizeMerchantDailyFee(zone.merchantDailyFee) or 0
        zone.merchantFeeCurrency = UnwrittenChroniclesEconomy.normalizeMerchantFeeCurrency(zone.merchantFeeCurrency) or "unbux"
        if trade then
            trade.owner = zone.owner
            trade.ownerType = zone.ownerType
            trade.merchantDailyFee = zone.merchantDailyFee
            trade.merchantFeeCurrency = zone.merchantFeeCurrency
        end
        if zone.isTrade then UnwrittenChroniclesEconomy.ensureFinanceAccount(store, zone) end
    end
    local groups = {}
    for id, account in pairs(store.accounts) do
        if account.type == "merchant" and account.archived ~= true then
            local key = UnwrittenChroniclesEconomy.usernameKey(account.owner)
            local zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(account.zoneId)
            if key and zoneId then
                local groupKey = zoneId .. "|" .. key
                groups[groupKey] = groups[groupKey] or {}
                groups[groupKey][#groups[groupKey] + 1] = id
            end
        end
    end
    for _, ids in pairs(groups) do
        if #ids > 1 then
            table.sort(ids, function(a, b)
                local accountA, accountB = store.accounts[a], store.accounts[b]
                local createdA = accountA and tonumber(accountA.createdAt) or math.huge
                local createdB = accountB and tonumber(accountB.createdAt) or math.huge
                if createdA == createdB then return tostring(a) < tostring(b) end
                return createdA < createdB
            end)
            local keep = store.accounts[ids[1]]
            for index = 2, #ids do
                local duplicate = store.accounts[ids[index]]
                keep.listings = keep.listings or {}
                for _, listing in ipairs(duplicate.listings or {}) do
                    listing.merchantAccountId = keep.id
                    listing.zoneId = listing.zoneId or keep.zoneId
                    listing.zoneTitle = listing.zoneTitle or keep.zoneName
                    keep.listings[#keep.listings + 1] = listing
                end
                keep.earnings = keep.earnings or { unbux = 0, survivorvoucher = 0 }
                for _, currency in ipairs({ "unbux", "survivorvoucher" }) do
                    local amount = UnwrittenChroniclesEconomy.getBalance(duplicate.earnings, currency)
                    if amount > 0 then
                        UnwrittenChroniclesEconomy.addBalance(keep.earnings, currency, amount)
                        UnwrittenChroniclesEconomy.setBalance(duplicate.earnings, currency, 0)
                    end
                end
                if not UnwrittenChroniclesEconomy.normalizeSquare(keep.x, keep.y, keep.z)
                    and UnwrittenChroniclesEconomy.normalizeSquare(duplicate.x, duplicate.y, duplicate.z) then
                    keep.x, keep.y, keep.z = duplicate.x, duplicate.y, duplicate.z
                end
                duplicate.archived = true
                duplicate.mergedInto = keep.id
                duplicate.listings = {}
            end
        end
    end
    for id, account in pairs(store.accounts) do
        if account.type == "merchant" and account.archived ~= true then
            local key = UnwrittenChroniclesEconomy.getMerchantIndexKey(account)
            if key then store.merchantIndex[key] = id end
        end
    end
    for _, mart in pairs(store.marts) do
        local zone = store.zones[UnwrittenChroniclesEconomy.normalizeZoneId(mart.zoneId)]
        local tradeId = zone and zone.tradeAccountId or nil
        if not mart.ownerAccountId or not store.accounts[mart.ownerAccountId] then
            mart.ownerAccountId = tradeId or UnwrittenChroniclesEconomy.serverAccountId
        end
        mart.owner = mart.owner or (zone and zone.owner) or UnwrittenChroniclesEconomy.serverAccountId
    end
    UnwrittenChroniclesEconomy.ensureZoneFinances(store)
    return store
end

function UnwrittenChroniclesEconomy.migrateAccountIds(store)
    store.accounts = store.accounts or {}
    store.zones = store.zones or {}
    store.orphanedPlayerListings = store.orphanedPlayerListings or {}
    store.market = store.market or {}
    store.market.playerListings = store.market.playerListings or {}
    local idMap = {}
    local accounts = {}
    for oldId, account in pairs(store.accounts) do
        if type(account) == "table" then
            oldId = tostring(oldId)
            local newId = oldId
            if oldId ~= UnwrittenChroniclesEconomy.serverAccountId then
                newId = UnwrittenChroniclesEconomy.generateAccountId(store, accounts) or oldId
            end
            account.id = newId
            accounts[newId] = account
            if newId ~= oldId then idMap[oldId] = newId end
        end
    end
    store.accounts = accounts
    local function remapListing(listing)
        if type(listing) == "table" and listing.merchantAccountId then
            local mapped = idMap[tostring(listing.merchantAccountId)]
            if mapped then listing.merchantAccountId = mapped end
        end
    end
    for _, account in pairs(store.accounts) do
        if account.taxRoute then
            local mapped = idMap[tostring(account.taxRoute)]
            if mapped then account.taxRoute = mapped end
        end
        for _, listing in ipairs(account.listings or {}) do remapListing(listing) end
    end
    for _, listing in ipairs(store.orphanedPlayerListings) do remapListing(listing) end
    for _, listing in ipairs(store.market.playerListings) do remapListing(listing) end
    for _, zone in pairs(store.zones) do
        if zone.tradeAccountId then
            local mapped = idMap[tostring(zone.tradeAccountId)]
            if mapped then zone.tradeAccountId = mapped end
        end
    end
    for _, mart in pairs(store.marts or {}) do
        if mart.ownerAccountId then
            local mapped = idMap[tostring(mart.ownerAccountId)]
            if mapped then mart.ownerAccountId = mapped end
        end
    end
    for _, tx in ipairs(store.transactions or {}) do
        if tx.accountId then
            local mapped = idMap[tostring(tx.accountId)]
            if mapped then tx.accountId = mapped end
        end
        if tx.counterpartyId then
            local mapped = idMap[tostring(tx.counterpartyId)]
            if mapped then tx.counterpartyId = mapped end
        end
    end
    for accountId, account in pairs(store.accounts) do
        if account.type == "trade" and account.zoneId then
            local zone = store.zones[account.zoneId]
            if zone and not store.accounts[tostring(zone.tradeAccountId or "")] then zone.tradeAccountId = accountId end
        end
    end
    store.personalIndex = {}
    store.merchantIndex = {}
    for accountId, account in pairs(store.accounts) do
        local key = UnwrittenChroniclesEconomy.usernameKey(account.owner)
        if key then
            if account.type == "personal" then
                if not store.personalIndex[key] then store.personalIndex[key] = accountId end
            elseif account.type == "merchant" and account.zoneId then
                local indexKey = UnwrittenChroniclesEconomy.getMerchantIndexKey(account)
                if indexKey then store.merchantIndex[indexKey] = accountId end
            end
        end
    end
    return store
end

function UnwrittenChroniclesEconomy.migrateLedger(store)
    local ledger = UnwrittenChroniclesEconomy.getLedger()
    local function resolveId(value)
        value = tostring(value or "")
        if value == "" then return nil end
        if store.accounts and store.accounts[value] then return value end
        local key = UnwrittenChroniclesEconomy.usernameKey(value)
        return key and store.personalIndex and store.personalIndex[key] or nil
    end
    for _, tx in ipairs(store.transactions or {}) do
        local rec = UnwrittenChroniclesEconomy.Ledger.fromLegacyTx(tx, resolveId)
        if rec then
            local day = UnwrittenChroniclesEconomy.Ledger.dayKey(rec.time)
            local bucket = ledger.days[day]
            if not bucket then
                bucket = {}
                ledger.days[day] = bucket
            end
            rec.day = day
            bucket[#bucket + 1] = UnwrittenChroniclesEconomy.Ledger.encode(rec)
        end
    end
    store.transactions = nil
end

function UnwrittenChroniclesEconomy.resolveZoneIdByTitle(title)
    local key = UnwrittenChroniclesEconomy.tradeZoneKey(title)
    if not key then return nil end
    local store = ModData.getOrCreate(UnwrittenChroniclesEconomy.storeName)
    for id, record in pairs(store.zones or {}) do
        if UnwrittenChroniclesEconomy.tradeZoneKey(record.name) == key then return id end
    end
    local engine = UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Engine or nil
    for id, zone in pairs(engine and engine.zones or {}) do
        if UnwrittenChroniclesEconomy.tradeZoneKey(zone.name) == key then return id end
    end
    return nil
end

function UnwrittenChroniclesEconomy.seedTradeItemMart(store, account)
    if type(store) ~= "table" or type(account) ~= "table" then return end
    account.itemMart = account.itemMart or {}
    if account.itemMartSeeded then return end
    store.market = store.market or {}
    local market = store.market
    market.nextItemMartId = tonumber(market.nextItemMartId) or 1
    for _, tab in ipairs(market.tabs or {}) do
        for _, listing in ipairs(tab.listings or {}) do
            local currency = UnwrittenChroniclesEconomy.normalizeCurrency(listing.currency)
            local price = UnwrittenChroniclesEconomy.normalizeAmount(listing.price)
            local direction = listing.direction == "sell" and "sell" or listing.direction == "buy" and "buy" or nil
            if listing.fullType and currency and price and direction then
                local int = tonumber(market.nextItemMartId) or 1
                market.nextItemMartId = int + 1
                account.itemMart[#account.itemMart + 1] = {
                    id = "item-" .. tostring(int),
                    category = tostring(tab.name or "General"),
                    fullType = listing.fullType,
                    direction = direction,
                    currency = currency,
                    price = price,
                }
            end
        end
    end
    account.itemMartSeeded = true
end

function UnwrittenChroniclesEconomy.migrateStore(store)
    store.accounts = store.accounts or {}
    store.market = store.market or { tabs = {} }
    store.market.tabs = store.market.tabs or {}
    store.market.nextItemMartId = tonumber(store.market.nextItemMartId) or 1
    store.zones = store.zones or {}
    store.transactions = store.transactions or {}
    store.personalIndex = {}
    local accounts = {}
    local idMap = {}
    local personals = {}

    local function mergeBucket(target, source)
        target = ensureBucket(target)
        if type(source) == "table" then
            target.unbux = target.unbux + UnwrittenChroniclesEconomy.getBalance(source, "unbux")
            target.survivorvoucher = target.survivorvoucher + UnwrittenChroniclesEconomy.getBalance(source, "survivorvoucher")
        end
        return target
    end

    local function legacyOwner(account, oldId)
        local owner = UnwrittenChroniclesEconomy.normalizeUsername(account.owner or account.username)
        if owner then return owner end
        local idString = tostring(oldId)
        local legacy = idString:match("^p:(.+)$") or idString
        return UnwrittenChroniclesEconomy.normalizeUsername(legacy)
    end

    for oldId, account in pairs(store.accounts) do
        if type(account) == "table" and (account.type == "personal" or not account.type) then
            local owner = legacyOwner(account, oldId)
            local key = UnwrittenChroniclesEconomy.usernameKey(owner)
            if key then
                local entry = personals[key]
                if not entry then
                    entry = {
                        owner = owner,
                        title = UnwrittenChroniclesEconomy.normalizeTradeZoneTitle(account.title) or owner,
                        digital = { unbux = 0, survivorvoucher = 0 },
                        onhand = { unbux = 0, survivorvoucher = 0 },
                        createdAt = tonumber(account.createdAt) or os.time(),
                        steamid = account.steamid,
                        oldIds = {},
                    }
                    personals[key] = entry
                end
                mergeBucket(entry.digital, account.digital)
                mergeBucket(entry.digital, account.online)
                mergeBucket(entry.digital, account)
                mergeBucket(entry.onhand, account.onhand)
                entry.oldIds[#entry.oldIds + 1] = tostring(oldId)
                local created = tonumber(account.createdAt)
                if created and created < entry.createdAt then entry.createdAt = created end
            end
        else
            accounts[tostring(oldId)] = account
        end
    end

    local keys = {}
    for key in pairs(personals) do keys[#keys + 1] = key end
    table.sort(keys)
    local serial = math.max(1, tonumber(store.nextAccountSerial) or 1)
    for _, key in ipairs(keys) do
        local entry = personals[key]
        local id
        repeat
            id = "p:" .. tostring(serial)
            serial = serial + 1
        until not accounts[id] and not store.accounts[id]
        local personal = {
            id = id,
            type = "personal",
            owner = entry.owner,
            title = entry.title,
            digital = entry.digital,
            onhand = entry.onhand,
            createdAt = entry.createdAt,
        }
        if entry.steamid then personal.steamid = entry.steamid end
        accounts[id] = personal
        store.personalIndex[key] = id
        for _, oldId in ipairs(entry.oldIds) do idMap[oldId] = id end
    end
    store.nextAccountSerial = serial
    store.accounts = accounts

    for _, tx in ipairs(store.transactions or {}) do
        if tx.accountId and idMap[tostring(tx.accountId)] then tx.accountId = idMap[tostring(tx.accountId)] end
        if tx.counterpartyId and idMap[tostring(tx.counterpartyId)] then tx.counterpartyId = idMap[tostring(tx.counterpartyId)] end
    end

    for zoneId, zone in pairs(store.zones) do
        if zone.taxAccountId then
            zone.tradeAccountId = zone.taxAccountId
            zone.taxAccountId = nil
        end
        if zone.isTrade and not zone.tradeAccountId then
            zone.tradeAccountId = UnwrittenChroniclesEconomy.tradeAccountId(zoneId)
        end
    end

    local defaultTax = UnwrittenChroniclesEconomy.getPlayerShopTaxPercent()
    for id, account in pairs(store.accounts) do
        if account.type == "personal" then
            account.title = UnwrittenChroniclesEconomy.normalizeTradeZoneTitle(account.title) or account.owner
            account.digital = ensureBucket(account.digital)
            account.onhand = ensureBucket(account.onhand)
            account.online = nil
        elseif account.type == "tax" or account.type == "trade" then
            local zone = account.zoneId and store.zones[account.zoneId] or nil
            local zoneName = (zone and zone.name) or account.zoneName or account.name or tostring(account.zoneId or id)
            account.type = "trade"
            account.zoneId = account.zoneId or (zone and zone.id)
            account.zoneName = zoneName
            account.tradeId = tostring(zoneName)
            account.title = UnwrittenChroniclesEconomy.normalizeTradeZoneTitle(account.title) or tostring(zoneName)
            account.owner = account.owner or UnwrittenChroniclesEconomy.serverAccountId
            account.tradeTax = UnwrittenChroniclesEconomy.normalizeTradeTaxPercent(account.tradeTax) or defaultTax
            account.digital = ensureBucket(account.digital or account.balances or account.earnings)
            account.itemMart = account.itemMart or {}
            if zone then zone.tradeAccountId = id end
        elseif account.type == "merchant" then
            local zone = account.zoneId and store.zones[account.zoneId] or nil
            local zoneName = tostring(account.zoneName or (zone and zone.name) or account.zoneId or "Trade Zone")
            account.title = UnwrittenChroniclesEconomy.normalizeTradeZoneTitle(account.title)
                or (tostring(account.owner or "Merchant") .. " @ " .. zoneName)
            account.taxRoute = account.taxRoute or (zone and zone.tradeAccountId)
                or (account.zoneId and UnwrittenChroniclesEconomy.tradeAccountId(account.zoneId))
                or UnwrittenChroniclesEconomy.serverAccountId
            account.earnings = ensureBucket(account.earnings)
            account.listings = account.listings or {}
        else
            account.balances = ensureBucket(account.balances)
        end
    end

    local tradeRenames = {}
    for id, account in pairs(store.accounts) do
        if account.type == "trade" and account.zoneId then
            local desired = UnwrittenChroniclesEconomy.tradeAccountId(account.zoneId)
            if desired and id ~= desired then
                tradeRenames[#tradeRenames + 1] = { id = id, desired = desired, account = account }
            end
        end
    end
    for _, entry in ipairs(tradeRenames) do
        local existing = store.accounts[entry.desired]
        if existing and existing ~= entry.account then
            existing.digital = ensureBucket(existing.digital)
            entry.account.digital = ensureBucket(entry.account.digital)
            existing.digital.unbux = existing.digital.unbux + entry.account.digital.unbux
            existing.digital.survivorvoucher = existing.digital.survivorvoucher + entry.account.digital.survivorvoucher
            existing.itemMart = existing.itemMart or {}
            for _, listing in ipairs(entry.account.itemMart or {}) do
                existing.itemMart[#existing.itemMart + 1] = listing
            end
            idMap[entry.id] = entry.desired
            store.accounts[entry.id] = nil
        else
            store.accounts[entry.desired] = entry.account
            store.accounts[entry.id] = nil
            idMap[entry.id] = entry.desired
            entry.account.id = entry.desired
        end
    end

    for zoneId, zone in pairs(store.zones) do
        if zone.tradeAccountId and idMap[zone.tradeAccountId] then
            zone.tradeAccountId = idMap[zone.tradeAccountId]
        end
        if zone.isTrade and zone.tradeAccountId and not store.accounts[zone.tradeAccountId] then
            zone.tradeAccountId = UnwrittenChroniclesEconomy.tradeAccountId(zoneId)
        end
    end

    for _, account in pairs(store.accounts) do
        if account.type == "merchant" and account.taxRoute and idMap[account.taxRoute] then
            account.taxRoute = idMap[account.taxRoute]
        end
    end

    for _, tx in ipairs(store.transactions or {}) do
        if tx.accountId and idMap[tostring(tx.accountId)] then tx.accountId = idMap[tostring(tx.accountId)] end
        if tx.counterpartyId and idMap[tostring(tx.counterpartyId)] then tx.counterpartyId = idMap[tostring(tx.counterpartyId)] end
    end

    for _, account in pairs(store.accounts) do
        if account.type == "trade" then
            UnwrittenChroniclesEconomy.seedTradeItemMart(store, account)
        end
    end

    for zoneKey, zoneRecord in pairs(store.playerShops or {}) do
        if type(zoneRecord) == "table" then
            local title = tostring(zoneRecord.title or zoneKey)
            local zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(UnwrittenChroniclesEconomy.resolveZoneIdByTitle(title))
                or ("legacy_" .. tostring(zoneKey))
            local zone = store.zones[zoneId]
            if not zone then
                zone = { id = zoneId, name = title, isTrade = true, legacy = true, createdAt = os.time() }
                store.zones[zoneId] = zone
            end
            zone.isTrade = true
            zone.tradeAccountId = zone.tradeAccountId or UnwrittenChroniclesEconomy.tradeAccountId(zoneId)
            for userKey, shop in pairs(zoneRecord.shops or {}) do
                if type(shop) == "table" then
                    local owner = UnwrittenChroniclesEconomy.normalizeUsername(shop.owner or userKey) or tostring(userKey)
                    local accountId = UnwrittenChroniclesEconomy.merchantAccountId(zoneId, owner)
                        or ("m:" .. tostring(zoneId) .. ":" .. tostring(userKey))
                    local merchant = store.accounts[accountId]
                    if not merchant then
                        merchant = {
                            id = accountId,
                            type = "merchant",
                            zoneId = zoneId,
                            zoneName = zone.name,
                            owner = owner,
                            title = owner .. " @ " .. tostring(zone.name),
                            taxRoute = zone.tradeAccountId or UnwrittenChroniclesEconomy.serverAccountId,
                            listings = {},
                            earnings = { unbux = 0, survivorvoucher = 0 },
                            createdAt = tonumber(shop.createdAt) or os.time(),
                        }
                        store.accounts[accountId] = merchant
                    end
                    merchant.taxRoute = merchant.taxRoute or zone.tradeAccountId or UnwrittenChroniclesEconomy.serverAccountId
                    for _, listing in ipairs(shop.listings or {}) do
                        listing.zoneId = listing.zoneId or zoneId
                        listing.zoneTitle = listing.zoneTitle or zone.name
                        listing.merchantAccountId = merchant.id
                        merchant.listings[#merchant.listings + 1] = listing
                    end
                end
            end
        end
    end
    store.playerShops = {}
    return store
end

function UnwrittenChroniclesEconomy.grantMerchantLease(account, days, now)
    if type(account) ~= "table" or account.type ~= "merchant" then return false end
    days = UnwrittenChroniclesEconomy.normalizeMerchantLeaseDays(days) or UnwrittenChroniclesEconomy.getDefaultMerchantLeaseDays()
    now = tonumber(now) or getTimestampMs()
    account.leaseDays = days
    if days > 0 then
        account.expiresAt = now + days * UnwrittenChroniclesEconomy.merchantLeaseDayMs
        account.leaseStartedAt = now
    else
        account.expiresAt = 0
        account.leaseStartedAt = nil
    end
    account.lastRenewedAt = now
    return true
end

function UnwrittenChroniclesEconomy.migrateMerchantLeases(store)
    store = store or {}
    store.accounts = store.accounts or {}
    local now = getTimestampMs()
    for _, account in pairs(store.accounts) do
        if account.type == "trade" then
            account.merchantLeaseDays = UnwrittenChroniclesEconomy.normalizeMerchantLeaseDays(account.merchantLeaseDays)
                or UnwrittenChroniclesEconomy.getDefaultMerchantLeaseDays()
        end
    end
    for _, account in pairs(store.accounts) do
        if account.type == "merchant" and tonumber(account.expiresAt) == nil then
            local zone = account.zoneId and store.zones and store.zones[account.zoneId] or nil
            local trade = zone and zone.tradeAccountId and store.accounts[zone.tradeAccountId] or nil
            if not trade and account.zoneId then
                local tradeId = UnwrittenChroniclesEconomy.findTradeAccountId(store, account.zoneId)
                trade = tradeId and store.accounts[tradeId] or nil
            end
            UnwrittenChroniclesEconomy.grantMerchantLease(account, UnwrittenChroniclesEconomy.getMerchantLeaseDays(trade), now)
        end
    end
    return store
end

function UnwrittenChroniclesEconomy.getMerchantZoneTrade(account)
    if type(account) ~= "table" or not account.zoneId then return nil end
    return UnwrittenChroniclesEconomy.getTradeAccount(account.zoneId, false)
end

function UnwrittenChroniclesEconomy.getMerchantFeeQuote(account, days)
    local trade = UnwrittenChroniclesEconomy.getMerchantZoneTrade(account)
    local zone = UnwrittenChroniclesEconomy.getZoneForAccount(account)
    local dailyFee, currency = UnwrittenChroniclesEconomy.getZoneFeeConfig(trade or zone)
    local due = UnwrittenChroniclesEconomy.getMerchantFeeDue(days or UnwrittenChroniclesEconomy.getMerchantLeaseDays(trade), dailyFee)
    return due, currency, trade
end

function UnwrittenChroniclesEconomy.payMerchantLeaseFee(account, days)
    if type(account) ~= "table" or account.type ~= "merchant" then return false, "Merchant account not found", 0 end
    local due, currency, trade = UnwrittenChroniclesEconomy.getMerchantFeeQuote(account, days)
    if due <= 0 then return true, nil, 0 end
    local treasury = trade
    if not treasury or treasury.type ~= "trade" then
        treasury = UnwrittenChroniclesEconomy.getTradeOrServerAccount(account.zoneId)
    end
    if UnwrittenChroniclesEconomy.isAccountFrozen(treasury) then
        return false, "The zone treasury is frozen; lease renewal cancelled.", due
    end
    local personal = UnwrittenChroniclesEconomy.getPersonalAccount(account.owner, false)
    if not personal then return false, "The merchant owner has no personal account.", due end
    if UnwrittenChroniclesEconomy.isAccountFrozen(personal) then
        return false, "The merchant owner's personal account is frozen; lease renewal cancelled.", due
    end
    if UnwrittenChroniclesEconomy.getBalance(personal.digital, currency) < due then
        return false, "Lease renewal needs " .. tostring(due) .. " " .. tostring(currency)
            .. "; transfer funds to your digital account first.", due
    end
    if not UnwrittenChroniclesEconomy.takeBalance(personal.digital, currency, due) then
        return false, "Lease renewal payment failed.", due
    end
    if not UnwrittenChroniclesEconomy.addAccountBalance(treasury, currency, due, "digital") then
        UnwrittenChroniclesEconomy.addBalance(personal.digital, currency, due)
        return false, "Lease renewal payment failed.", due
    end
    return true, nil, due, currency, treasury
end

function UnwrittenChroniclesEconomy.ensureMerchantLease(account, now)
    if type(account) ~= "table" or account.type ~= "merchant" then return false end
    if tonumber(account.expiresAt) ~= nil then
        account.expiresAt = math.max(0, math.floor(tonumber(account.expiresAt)))
        return false
    end
    local trade = UnwrittenChroniclesEconomy.getMerchantZoneTrade(account)
    return UnwrittenChroniclesEconomy.grantMerchantLease(account, UnwrittenChroniclesEconomy.getMerchantLeaseDays(trade), now)
end

function UnwrittenChroniclesEconomy.canManageMerchantLease(pl, account)
    if type(account) ~= "table" or account.type ~= "merchant" then return false end
    if UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) then return true end
    if UnwrittenChroniclesEconomy.isAccountOwner(pl, account) then return true end
    local trade = UnwrittenChroniclesEconomy.getMerchantZoneTrade(account)
    return trade ~= nil and UnwrittenChroniclesEconomy.canManageTradeAccount(pl, trade)
end

function UnwrittenChroniclesEconomy.setMerchantSuspended(account, suspended, actor, reason)
    if type(account) ~= "table" or account.type ~= "merchant" then return false, "Merchant account not found" end
    account.suspended = suspended == true or nil
    if suspended == true then
        account.suspendedAt = getTimestampMs()
        account.suspendedBy = actor and actor:getUsername() or tostring(actor or "")
        account.suspendReason = reason
    else
        account.suspendedAt = nil
        account.suspendedBy = nil
        account.suspendReason = nil
    end
    return true, suspended == true and "Merchant store suspended" or "Merchant store resumed"
end

function UnwrittenChroniclesEconomy.setTradeLeaseDays(trade, days)
    if type(trade) ~= "table" or trade.type ~= "trade" then return 0 end
    days = UnwrittenChroniclesEconomy.normalizeMerchantLeaseDays(days) or UnwrittenChroniclesEconomy.getDefaultMerchantLeaseDays()
    trade.merchantLeaseDays = days
    local now = getTimestampMs()
    local count = 0
    for _, account in pairs(UnwrittenChroniclesEconomy.getStore().accounts) do
        if account.type == "merchant" and account.zoneId == trade.zoneId then
            UnwrittenChroniclesEconomy.grantMerchantLease(account, days, now)
            count = count + 1
        end
    end
    return count
end

function UnwrittenChroniclesEconomy.renewMerchantLease(account, days, now, skipCharge)
    if type(account) ~= "table" or account.type ~= "merchant" then return false, "Merchant account not found" end
    local trade = UnwrittenChroniclesEconomy.getMerchantZoneTrade(account)
    days = UnwrittenChroniclesEconomy.normalizeMerchantLeaseDays(days) or UnwrittenChroniclesEconomy.getMerchantLeaseDays(trade)
    if days <= 0 then return false, "Merchant leases are disabled for this zone" end
    local paidAmount, paidCurrency, paidTo
    if not skipCharge then
        local paid, feeMessage, due, feeCurrency, treasury = UnwrittenChroniclesEconomy.payMerchantLeaseFee(account, days)
        if not paid then return false, feeMessage, due end
        paidAmount, paidCurrency, paidTo = due, feeCurrency, treasury
    end
    now = tonumber(now) or getTimestampMs()
    local base = math.max(now, tonumber(account.expiresAt) or 0)
    account.leaseDays = days
    account.expiresAt = base + days * UnwrittenChroniclesEconomy.merchantLeaseDayMs
    account.lastRenewedAt = now
    account.suspended = nil
    account.suspendedAt = nil
    account.suspendedBy = nil
    account.suspendReason = nil
    return true, "Merchant lease renewed for " .. UnwrittenChroniclesEconomy.formatMerchantLeaseDuration(account.expiresAt - now),
        paidAmount, paidCurrency, paidTo
end

function UnwrittenChroniclesEconomy.setMerchantLeaseState(account, action, now)
    if type(account) ~= "table" or account.type ~= "merchant" then return false, "Merchant account not found" end
    now = tonumber(now) or getTimestampMs()
    UnwrittenChroniclesEconomy.ensureMerchantLease(account, now)
    if action == "expire" then
        account.expiresAt = math.max(1, now - 1)
        if not tonumber(account.leaseDays) or tonumber(account.leaseDays) <= 0 then
            account.leaseDays = UnwrittenChroniclesEconomy.getMerchantLeaseDays(UnwrittenChroniclesEconomy.getMerchantZoneTrade(account))
        end
        return true, "Merchant lease expired"
    elseif action == "clear" then
        account.expiresAt = 0
        account.leaseDays = 0
        account.lastRenewedAt = now
        return true, "Merchant lease removed"
    end
    return false, "Unknown lease action"
end

function UnwrittenChroniclesEconomy.registerZone(zoneId, name, isTrade)
    zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    if not zoneId then return nil end
    local store = UnwrittenChroniclesEconomy.getStore()
    local zone = store.zones[zoneId] or { id = zoneId, createdAt = os.time() }
    name = tostring(name or ""):match("^%s*(.-)%s*$")
    if name ~= "" then zone.name = name end
    zone.name = zone.name or zoneId
    zone.isTrade = isTrade == true
    zone.removed = nil
    store.zones[zoneId] = zone
    zone.merchantDailyFee = UnwrittenChroniclesEconomy.normalizeMerchantDailyFee(zone.merchantDailyFee) or 0
    zone.merchantFeeCurrency = UnwrittenChroniclesEconomy.normalizeMerchantFeeCurrency(zone.merchantFeeCurrency) or "unbux"
    if zone.isTrade then
        zone.tradeAccountId = UnwrittenChroniclesEconomy.ensureTradeAccount(zoneId, zone.name)
    end
    local trade = zone.tradeAccountId and store.accounts[zone.tradeAccountId] or nil
    zone.owner, zone.ownerType = UnwrittenChroniclesEconomy.normalizeZoneOwner(zone.owner or (trade and trade.owner))
    local squareX, squareY, squareZ = UnwrittenChroniclesEconomy.getZoneSquare(store, zoneId)
    if squareX then
        zone.x, zone.y, zone.z = squareX, squareY, squareZ
    end
    if zone.isTrade then
        UnwrittenChroniclesEconomy.syncZoneOwnership(store, zone, zone.owner)
    end
    trade = zone.tradeAccountId and store.accounts[zone.tradeAccountId] or nil
    for _, account in pairs(store.accounts) do
        if account.type == "merchant" and account.zoneId == zoneId then
            account.zoneName = zone.name
            account.archived = nil
            if not account.taxRoute or not store.accounts[account.taxRoute] then
                account.taxRoute = zone.tradeAccountId or UnwrittenChroniclesEconomy.serverAccountId
            end
        end
    end
    if trade then
        trade.zoneName = zone.name
        trade.tradeId = zone.name
        trade.title = trade.title or zone.name
        trade.archived = nil
    end
    for _, mart in pairs(store.marts or {}) do
        if UnwrittenChroniclesEconomy.normalizeZoneId(mart.zoneId) == zoneId then
            mart.archived = nil
            if not mart.ownerAccountId or not store.accounts[mart.ownerAccountId] then
                mart.ownerAccountId = zone.tradeAccountId or UnwrittenChroniclesEconomy.serverAccountId
            end
            mart.owner = zone.owner
        end
    end
    return zone
end

function UnwrittenChroniclesEconomy.findTradeAccountId(store, zoneId)
    for accountId, account in pairs(store.accounts or {}) do
        if account.type == "trade" and account.zoneId == zoneId then return accountId end
    end
    return nil
end

function UnwrittenChroniclesEconomy.ensureTradeAccount(zoneId, zoneName)
    zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    if not zoneId then return nil end
    local store = UnwrittenChroniclesEconomy.getStore()
    local zone = store.zones[zoneId]
    zoneName = tostring(zoneName or ""):match("^%s*(.-)%s*$")
    if zoneName == "" then zoneName = zoneId end
    local id = zone and zone.tradeAccountId or nil
    local account = id and store.accounts[id] or nil
    if not account then
        id = UnwrittenChroniclesEconomy.findTradeAccountId(store, zoneId)
        account = id and store.accounts[id] or nil
    end
    if not account then
        id = UnwrittenChroniclesEconomy.generateAccountId(store)
        if not id then return nil end
        account = {
            id = id,
            type = "trade",
            zoneId = zoneId,
            zoneName = zoneName,
            tradeId = zoneName,
            title = zoneName,
            owner = UnwrittenChroniclesEconomy.serverAccountId,
            ownerType = "server",
            tradeTax = UnwrittenChroniclesEconomy.getPlayerShopTaxPercent(),
            merchantDailyFee = 0,
            merchantFeeCurrency = "unbux",
            digital = { unbux = 0, survivorvoucher = 0 },
            itemMart = {},
            createdAt = os.time(),
        }
        store.accounts[id] = account
    end
    if zone then zone.tradeAccountId = id end
    account.type = "trade"
    account.zoneId = zoneId
    account.zoneName = account.zoneName or zoneName
    account.tradeId = zoneName
    account.title = UnwrittenChroniclesEconomy.normalizeTradeZoneTitle(account.title) or zoneName
    account.owner = account.owner or UnwrittenChroniclesEconomy.serverAccountId
    account.tradeTax = UnwrittenChroniclesEconomy.normalizeTradeTaxPercent(account.tradeTax) or UnwrittenChroniclesEconomy.getPlayerShopTaxPercent()
    account.merchantLeaseDays = UnwrittenChroniclesEconomy.normalizeMerchantLeaseDays(account.merchantLeaseDays)
        or UnwrittenChroniclesEconomy.getDefaultMerchantLeaseDays()
    account.merchantDailyFee = UnwrittenChroniclesEconomy.normalizeMerchantDailyFee(account.merchantDailyFee)
        or (zone and UnwrittenChroniclesEconomy.normalizeMerchantDailyFee(zone.merchantDailyFee)) or 0
    account.merchantFeeCurrency = UnwrittenChroniclesEconomy.normalizeMerchantFeeCurrency(account.merchantFeeCurrency)
        or (zone and UnwrittenChroniclesEconomy.normalizeMerchantFeeCurrency(zone.merchantFeeCurrency)) or "unbux"
    account.digital = ensureBucket(account.digital)
    account.itemMart = account.itemMart or {}
    if zone then
        zone.merchantDailyFee = account.merchantDailyFee
        zone.merchantFeeCurrency = account.merchantFeeCurrency
        UnwrittenChroniclesEconomy.ensureFinanceAccount(store, zone)
    end
    return id
end

function UnwrittenChroniclesEconomy.onZoneChanged(zone)
    if not UnwrittenChroniclesEconomy.isEnabled() then return end
    if not zone or not zone.id then return end
    UnwrittenChroniclesEconomy.registerZone(zone.id, zone.name, zone.features and zone.features.isTrade == true)
    UnwrittenChroniclesEconomy.transmit()
end

function UnwrittenChroniclesEconomy.onZoneRemoved(zoneId)
    if not UnwrittenChroniclesEconomy.isEnabled() then return end
    zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    if not zoneId then return end
    local store = UnwrittenChroniclesEconomy.getStore()
    local zone = store.zones[zoneId]
    if zone then zone.removed = os.time() end
    local tradeId = zone and zone.tradeAccountId or UnwrittenChroniclesEconomy.findTradeAccountId(store, zoneId)
    local trade = tradeId and store.accounts[tradeId] or nil
    if trade then trade.archived = true end
    for _, account in pairs(store.accounts) do
        if account.type == "merchant" and account.zoneId == zoneId then account.archived = true end
    end
    for _, mart in pairs(store.marts or {}) do
        if UnwrittenChroniclesEconomy.normalizeZoneId(mart.zoneId) == zoneId then mart.archived = true end
    end
    UnwrittenChroniclesEconomy.transmit()
end

function UnwrittenChroniclesEconomy.ensureAllTradeZoneAccounts()
    local count = 0
    local engine = UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Engine or nil
    for id, zone in pairs(engine and engine.zones or {}) do
        if zone.features and zone.features.isTrade == true then
            UnwrittenChroniclesEconomy.registerZone(id, zone.name, true)
            count = count + 1
        end
    end
    local store = UnwrittenChroniclesEconomy.getStore()
    for id, zone in pairs(store.zones) do
        if zone.isTrade then
            zone.tradeAccountId = UnwrittenChroniclesEconomy.ensureTradeAccount(id, zone.name)
        end
    end
    for _, account in pairs(store.accounts) do
        if account.type == "merchant" then
            if not account.taxRoute or not store.accounts[account.taxRoute] then
                local zone = account.zoneId and store.zones[account.zoneId] or nil
                account.taxRoute = zone and zone.tradeAccountId or UnwrittenChroniclesEconomy.serverAccountId
            end
        end
    end
    UnwrittenChroniclesEconomy.ensureZoneMarts(store)
    UnwrittenChroniclesEconomy.rebuildAccountIndexes()
    UnwrittenChroniclesEconomy.transmit()
    return count
end

function UnwrittenChroniclesEconomy.refreshAccountOwnerCase(account, user)
    if type(account) ~= "table" or not account.owner then return end
    local owner = UnwrittenChroniclesEconomy.normalizeUsername(user)
    if not owner or owner == account.owner then return end
    if UnwrittenChroniclesEconomy.usernameKey(account.owner) ~= UnwrittenChroniclesEconomy.usernameKey(owner) then return end
    local previous = account.owner
    account.owner = owner
    if account.type == "personal" then
        if UnwrittenChroniclesEconomy.usernameKey(account.title) == UnwrittenChroniclesEconomy.usernameKey(previous) then
            account.title = owner
        end
    elseif account.type == "merchant" then
        local zoneName = tostring(account.zoneName or account.zoneId or "")
        if account.title == (tostring(previous) .. " @ " .. zoneName) then
            account.title = tostring(owner) .. " @ " .. zoneName
        end
    end
end

function UnwrittenChroniclesEconomy.getPersonalAccount(user, create)
    local key = UnwrittenChroniclesEconomy.usernameKey(user)
    if not key then return nil end
    local store = UnwrittenChroniclesEconomy.getStore()
    store.personalIndex = store.personalIndex or {}
    local id = store.personalIndex[key]
    local account = id and store.accounts[id] or nil
    if not account then
        for accountId, check in pairs(store.accounts) do
            if check.type == "personal" and UnwrittenChroniclesEconomy.usernameKey(check.owner) == key then
                id = accountId
                account = check
                store.personalIndex[key] = accountId
                break
            end
        end
    end
    if not account and create then
        id = UnwrittenChroniclesEconomy.generateAccountId(store)
        if not id then return nil end
        account = {
            id = id,
            type = "personal",
            owner = UnwrittenChroniclesEconomy.normalizeUsername(user),
            title = UnwrittenChroniclesEconomy.normalizeUsername(user),
            digital = { unbux = 0, survivorvoucher = 0 },
            onhand = { unbux = 0, survivorvoucher = 0 },
            -- expired: reserved for the future inactivity automation; nothing sets or enforces it yet.
            expired = nil,
            createdAt = os.time(),
        }
        store.accounts[id] = account
        store.personalIndex[key] = id
    end
    if account then
        account.digital = ensureBucket(account.digital or account.online)
        account.onhand = ensureBucket(account.onhand)
        account.owner = account.owner or UnwrittenChroniclesEconomy.normalizeUsername(user)
        UnwrittenChroniclesEconomy.refreshAccountOwnerCase(account, user)
        account.title = UnwrittenChroniclesEconomy.normalizeTradeZoneTitle(account.title) or account.owner
        account.online = nil
    end
    return account
end

function UnwrittenChroniclesEconomy.rebuildAccountIndexes()
    local store = UnwrittenChroniclesEconomy.getStore()
    store.personalIndex = {}
    store.merchantIndex = {}
    local candidates = {}
    local merchantCandidates = {}
    for accountId, account in pairs(store.accounts or {}) do
        local key = UnwrittenChroniclesEconomy.usernameKey(account.owner)
        if key and account.type == "personal" then
            candidates[key] = candidates[key] or {}
            candidates[key][#candidates[key] + 1] = accountId
        elseif key and account.type == "merchant" then
            local indexKey = UnwrittenChroniclesEconomy.getMerchantIndexKey(account)
            if indexKey then
                merchantCandidates[indexKey] = merchantCandidates[indexKey] or {}
                merchantCandidates[indexKey][#merchantCandidates[indexKey] + 1] = accountId
            end
        end
    end
    local indexed, duplicates = 0, 0
    local function pickOldest(ids)
        table.sort(ids, function(a, b)
            local accountA, accountB = store.accounts[a], store.accounts[b]
            local createdA = accountA and tonumber(accountA.createdAt) or math.huge
            local createdB = accountB and tonumber(accountB.createdAt) or math.huge
            if createdA == createdB then return a < b end
            return createdA < createdB
        end)
        return ids[1], #ids - 1
    end
    for key, ids in pairs(candidates) do
        local id, skipped = pickOldest(ids)
        store.personalIndex[key] = id
        indexed = indexed + 1
        duplicates = duplicates + skipped
    end
    for indexKey, ids in pairs(merchantCandidates) do
        local id, skipped = pickOldest(ids)
        store.merchantIndex[indexKey] = id
        indexed = indexed + 1
        duplicates = duplicates + skipped
    end
    return indexed, duplicates
end


function UnwrittenChroniclesEconomy.getMerchantForZone(zoneId, user, create, x, y, z)
    zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    local owner = UnwrittenChroniclesEconomy.normalizeUsername(user)
    if not zoneId or not owner then return nil end
    local key = UnwrittenChroniclesEconomy.usernameKey(owner)
    local store = UnwrittenChroniclesEconomy.getStore()
    store.merchantIndex = store.merchantIndex or {}
    local indexKey = UnwrittenChroniclesEconomy.merchantIndexKey(zoneId, owner)
    local id = indexKey and store.merchantIndex[indexKey] or nil
    local account = id and store.accounts[id] or nil
    if account and (account.type ~= "merchant" or UnwrittenChroniclesEconomy.normalizeZoneId(account.zoneId) ~= zoneId) then
        account = nil
    end
    if not account then
        local candidates = {}
        for accountId, check in pairs(store.accounts) do
            if check.type == "merchant" and UnwrittenChroniclesEconomy.normalizeZoneId(check.zoneId) == zoneId
                and UnwrittenChroniclesEconomy.usernameKey(check.owner) == key then
                candidates[#candidates + 1] = check
            end
        end
        table.sort(candidates, function(a, b)
            local archivedA, archivedB = a.archived == true and 1 or 0, b.archived == true and 1 or 0
            if archivedA ~= archivedB then return archivedA < archivedB end
            local createdA = tonumber(a.createdAt) or math.huge
            local createdB = tonumber(b.createdAt) or math.huge
            if createdA == createdB then return tostring(a.id) < tostring(b.id) end
            return createdA < createdB
        end)
        account = candidates[1]
        if account then
            id = account.id
            if indexKey then store.merchantIndex[indexKey] = id end
        end
    end
    local zone = store.zones[zoneId]
    if not zone then return nil end
    local zoneName = tostring(zone.name or zoneId)
    local sx, sy, sz = UnwrittenChroniclesEconomy.normalizeSquare(x, y, z)
    if not sx and create then sx, sy, sz = UnwrittenChroniclesEconomy.getZoneSquare(store, zoneId) end
    if not account and create then
        id = UnwrittenChroniclesEconomy.generateAccountId(store)
        if not id then return nil end
        account = {
            id = id,
            type = "merchant",
            zoneId = zoneId,
            zoneName = zoneName,
            x = sx,
            y = sy,
            z = sz,
            owner = owner,
            title = tostring(owner) .. " @ " .. zoneName,
            taxRoute = zone.tradeAccountId or UnwrittenChroniclesEconomy.serverAccountId,
            listings = {},
            earnings = { unbux = 0, survivorvoucher = 0 },
            createdAt = os.time(),
        }
        store.accounts[id] = account
        if indexKey then store.merchantIndex[indexKey] = id end
    end
    if account then
        account.zoneId = zoneId
        account.zoneName = zoneName
        if sx then
            account.x, account.y, account.z = sx, sy, sz
            account.unplaced = nil
        end
        account.listings = account.listings or {}
        account.earnings = ensureBucket(account.earnings)
        UnwrittenChroniclesEconomy.refreshAccountOwnerCase(account, owner)
        account.title = UnwrittenChroniclesEconomy.normalizeTradeZoneTitle(account.title)
            or (tostring(account.owner or owner or "Merchant") .. " @ " .. tostring(account.zoneName or zoneId))
        if not account.taxRoute or not store.accounts[account.taxRoute] then
            account.taxRoute = zone.tradeAccountId or UnwrittenChroniclesEconomy.serverAccountId
        end
        if indexKey then store.merchantIndex[indexKey] = account.id end
        if tonumber(account.expiresAt) == nil then
            local dailyFee = UnwrittenChroniclesEconomy.getZoneFeeConfig(zone)
            local trade = UnwrittenChroniclesEconomy.getMerchantZoneTrade(account)
            local leaseDays = UnwrittenChroniclesEconomy.getMerchantLeaseDays(trade)
            if dailyFee > 0 and leaseDays > 0 then
                account.expiresAt = 1
                account.leaseDays = 0
            else
                UnwrittenChroniclesEconomy.ensureMerchantLease(account)
            end
        end
    end
    return account
end

function UnwrittenChroniclesEconomy.getMerchantAtSquare(x, y, z, user, create, zoneId)
    local sx, sy, sz = UnwrittenChroniclesEconomy.normalizeSquare(x, y, z)
    if not sx then return nil end
    zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    if not zoneId then
        local engineZone = UnwrittenChroniclesEconomy.getSquareTradeZone(sx, sy, sz)
        zoneId = engineZone and UnwrittenChroniclesEconomy.normalizeZoneId(engineZone.id) or nil
        if not zoneId then return nil end
        local store = UnwrittenChroniclesEconomy.getStore()
        if not store.zones[zoneId] then UnwrittenChroniclesEconomy.registerZone(zoneId, engineZone.name, true) end
    end
    return UnwrittenChroniclesEconomy.getMerchantForZone(zoneId, user, create, sx, sy, sz)
end

function UnwrittenChroniclesEconomy.getMerchantAccount(zoneId, user, create)
    zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    if not zoneId then return nil end
    local store = UnwrittenChroniclesEconomy.getStore()
    if not store.zones[zoneId] then return nil end
    local x, y, z = UnwrittenChroniclesEconomy.getZoneSquare(store, zoneId)
    return UnwrittenChroniclesEconomy.getMerchantForZone(zoneId, user, create, x, y, z)
end

function UnwrittenChroniclesEconomy.getTradeAccount(zoneId, create)
    zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    if not zoneId then return nil end
    local store = UnwrittenChroniclesEconomy.getStore()
    local zone = store.zones[zoneId]
    local id = zone and zone.tradeAccountId or nil
    local account = id and store.accounts[id] or nil
    if not account then
        id = UnwrittenChroniclesEconomy.findTradeAccountId(store, zoneId)
        account = id and store.accounts[id] or nil
        if account and zone then zone.tradeAccountId = id end
    end
    if not account and create then
        local tradeId = UnwrittenChroniclesEconomy.ensureTradeAccount(zoneId, zone and zone.name or zoneId)
        account = tradeId and store.accounts[tradeId] or nil
    end
    return account
end

function UnwrittenChroniclesEconomy.getServerAccount()
    return UnwrittenChroniclesEconomy.ensureServerAccount(UnwrittenChroniclesEconomy.getStore())
end

function UnwrittenChroniclesEconomy.getTradeOrServerAccount(zoneId)
    local account = UnwrittenChroniclesEconomy.getTradeAccount(zoneId, false)
    if account then return account end
    local normalized = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    local zone = normalized and UnwrittenChroniclesEconomy.getStore().zones[normalized] or nil
    if zone and zone.isTrade then return UnwrittenChroniclesEconomy.getTradeAccount(normalized, true) end
    return UnwrittenChroniclesEconomy.getServerAccount()
end

function UnwrittenChroniclesEconomy.getAccount(user, create)
    return UnwrittenChroniclesEconomy.getPersonalAccount(user, create)
end

function UnwrittenChroniclesEconomy.getAccountById(accountId)
    return UnwrittenChroniclesEconomy.getStore().accounts[tostring(accountId or "")]
end

function UnwrittenChroniclesEconomy.getPlayerMerchants(user)
    local key = UnwrittenChroniclesEconomy.usernameKey(user)
    local list = {}
    if not key then return list end
    for _, account in pairs(UnwrittenChroniclesEconomy.getStore().accounts) do
        if account.type == "merchant" and UnwrittenChroniclesEconomy.usernameKey(account.owner) == key then
            UnwrittenChroniclesEconomy.refreshAccountOwnerCase(account, user)
            list[#list + 1] = account
        end
    end
    table.sort(list, function(a, b)
        return tostring(a.zoneName or a.zoneId) .. a.id < tostring(b.zoneName or b.zoneId) .. b.id
    end)
    return list
end

function UnwrittenChroniclesEconomy.getMerchantManagementView(account, now)
    if type(account) ~= "table" or account.type ~= "merchant" then return nil end
    now = tonumber(now) or getTimestampMs()
    return {
        id = account.id,
        zoneId = account.zoneId,
        zoneName = account.zoneName,
        owner = account.owner,
        title = account.title,
        x = math.floor(tonumber(account.x) or 0),
        y = math.floor(tonumber(account.y) or 0),
        z = math.floor(tonumber(account.z) or 0),
        taxRoute = account.taxRoute,
        earnings = account.earnings,
        listingCount = #(account.listings or {}),
        expiresAt = tonumber(account.expiresAt) or 0,
        leaseDays = tonumber(account.leaseDays) or 0,
        lastRenewedAt = tonumber(account.lastRenewedAt) or 0,
        leaseStatus = UnwrittenChroniclesEconomy.getMerchantLeaseStatus(account, now),
        leaseLabel = UnwrittenChroniclesEconomy.getMerchantLeaseLabel(account, now),
        status = UnwrittenChroniclesEconomy.getMerchantStatus(account, now),
        statusLabel = UnwrittenChroniclesEconomy.getMerchantStatusLabel(account, now),
        suspended = account.suspended == true,
        suspendedAt = tonumber(account.suspendedAt) or 0,
        suspendedBy = account.suspendedBy,
        suspendReason = account.suspendReason,
        closed = UnwrittenChroniclesEconomy.isMerchantClosed(account, now),
        active = not UnwrittenChroniclesEconomy.isMerchantClosed(account, now),
        archived = account.archived == true,
    }
end

function UnwrittenChroniclesEconomy.getZoneMerchantViews(zoneId, now)
    local views = {}
    zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    if not zoneId then return views end
    for _, account in pairs(UnwrittenChroniclesEconomy.getStore().accounts) do
        if account.type == "merchant" and account.zoneId == zoneId then
            local view = UnwrittenChroniclesEconomy.getMerchantManagementView(account, now)
            if view then views[#views + 1] = view end
        end
    end
    table.sort(views, function(a, b)
        return tostring(a.title or a.owner or a.id) < tostring(b.title or b.owner or b.id)
    end)
    return views
end

function UnwrittenChroniclesEconomy.isAccountOwner(pl, account)
    if not pl or type(account) ~= "table" or not account.owner then return false end
    local key = UnwrittenChroniclesEconomy.usernameKey(pl:getUsername())
    return key ~= nil and key == UnwrittenChroniclesEconomy.usernameKey(account.owner)
end

function UnwrittenChroniclesEconomy.canManageAccount(pl, account)
    if type(account) ~= "table" then return false end
    if UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) then return true end
    return UnwrittenChroniclesEconomy.isAccountOwner(pl, account)
end

function UnwrittenChroniclesEconomy.managesTradeAccount(pl, account, isAdm)
    if type(account) ~= "table" then return false end
    if account.type ~= "trade" and account.type ~= "finance" then return false end
    if isAdm then return true end
    return UnwrittenChroniclesEconomy.isAccountOwner(pl, account)
end

function UnwrittenChroniclesEconomy.canManageTradeAccount(pl, account)
    return UnwrittenChroniclesEconomy.managesTradeAccount(pl, account,
        UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) or false)
end

function UnwrittenChroniclesEconomy.canManageFinanceAccount(pl, account)
    return type(account) == "table" and account.type == "finance"
        and UnwrittenChroniclesEconomy.canManageAccount(pl, account)
end

function UnwrittenChroniclesEconomy.getTradePublicView(account, includeMartListings)
    if type(account) ~= "table" then return nil end
    local zone = UnwrittenChroniclesEconomy.getZoneForAccount(account)
    local finance = zone and UnwrittenChroniclesEconomy.getZoneFinanceAccount(zone.id, false) or nil
    return {
        id = account.id,
        zoneId = account.zoneId,
        tradeId = account.tradeId,
        title = account.title,
        owner = account.owner,
        ownerType = account.ownerType,
        tradeTax = UnwrittenChroniclesEconomy.getTradeTaxPercent(account),
        merchantLeaseDays = UnwrittenChroniclesEconomy.getMerchantLeaseDays(account),
        merchantDailyFee = UnwrittenChroniclesEconomy.getMerchantDailyFee(zone or account),
        merchantFeeCurrency = UnwrittenChroniclesEconomy.getMerchantFeeCurrency(zone or account),
        financeAccountId = finance and finance.id or nil,
        financeOwner = finance and finance.owner or nil,
        finance = UnwrittenChroniclesEconomy.getFinancePublicView(finance),
        digital = {
            unbux = UnwrittenChroniclesEconomy.getBalance(account.digital, "unbux"),
            survivorvoucher = UnwrittenChroniclesEconomy.getBalance(account.digital, "survivorvoucher"),
        },
        marts = UnwrittenChroniclesEconomy.getZoneMartViews(account.zoneId, includeMartListings == true),
    }
end

function UnwrittenChroniclesEconomy.getFinancePublicView(account)
    if type(account) ~= "table" then return nil end
    return {
        id = account.id,
        zoneId = account.zoneId,
        title = account.title,
        owner = account.owner,
        ownerType = account.ownerType,
        digital = {
            unbux = UnwrittenChroniclesEconomy.getBalance(account.digital, "unbux"),
            survivorvoucher = UnwrittenChroniclesEconomy.getBalance(account.digital, "survivorvoucher"),
        },
    }
end

function UnwrittenChroniclesEconomy.getMart(martId)
    local store = UnwrittenChroniclesEconomy.getStore()
    local mart = store.marts and store.marts[tostring(martId or "")] or nil
    if mart and mart.archived ~= true then return mart end
    return nil
end

function UnwrittenChroniclesEconomy.getZoneMarts(zoneId)
    local marts = {}
    zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    if not zoneId then return marts end
    for _, mart in pairs(UnwrittenChroniclesEconomy.getStore().marts or {}) do
        if mart.archived ~= true and UnwrittenChroniclesEconomy.normalizeZoneId(mart.zoneId) == zoneId then
            marts[#marts + 1] = mart
        end
    end
    table.sort(marts, function(a, b)
        return tostring(a.title or a.id) < tostring(b.title or b.id)
    end)
    return marts
end

function UnwrittenChroniclesEconomy.getSquareMarts(x, y, z)
    local marts = {}
    local sx, sy, sz = UnwrittenChroniclesEconomy.normalizeSquare(x, y, z)
    if not sx then return marts end
    for _, mart in pairs(UnwrittenChroniclesEconomy.getStore().marts or {}) do
        if mart.archived ~= true and math.floor(tonumber(mart.x) or -1) == sx
            and math.floor(tonumber(mart.y) or -1) == sy
            and math.floor(tonumber(mart.z) or -1) == sz then
            marts[#marts + 1] = mart
        end
    end
    table.sort(marts, function(a, b)
        return tostring(a.title or a.id) < tostring(b.title or b.id)
    end)
    return marts
end

function UnwrittenChroniclesEconomy.getMartView(mart, includeListings)
    if type(mart) ~= "table" then return nil end
    local categories = {}
    for _, category in ipairs(mart.categories or {}) do categories[#categories + 1] = category end
    table.sort(categories)
    local view = {
        id = mart.id,
        zoneId = mart.zoneId,
        title = mart.title,
        owner = mart.owner,
        ownerAccountId = mart.ownerAccountId,
        x = tonumber(mart.x) or 0,
        y = tonumber(mart.y) or 0,
        z = tonumber(mart.z) or 0,
        categories = categories,
        listingCount = #(mart.listings or {}),
        createdAt = tonumber(mart.createdAt) or 0,
    }
    if includeListings then
        local listings = {}
        for _, listing in ipairs(mart.listings or {}) do
            listings[#listings + 1] = {
                id = listing.id,
                category = listing.category,
                fullType = listing.fullType,
                direction = listing.direction,
                currency = listing.currency,
                price = listing.price,
            }
        end
        view.listings = listings
    end
    return view
end

function UnwrittenChroniclesEconomy.getZoneMartViews(zoneId, includeListings)
    local views = {}
    for _, mart in ipairs(UnwrittenChroniclesEconomy.getZoneMarts(zoneId)) do
        local view = UnwrittenChroniclesEconomy.getMartView(mart, includeListings)
        if view then views[#views + 1] = view end
    end
    return views
end

function UnwrittenChroniclesEconomy.getMerchantTaxRoute(store, merchant)
    if type(merchant) ~= "table" then return nil end
    store = store or UnwrittenChroniclesEconomy.getStore()
    local route = store.accounts[tostring(merchant.taxRoute or "")]
    if route then return route end
    local zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(merchant.zoneId)
    if not zoneId then return nil end
    local zone = store.zones and store.zones[zoneId] or nil
    local tradeId = zone and zone.tradeAccountId or nil
    if not tradeId then
        tradeId = UnwrittenChroniclesEconomy.findTradeAccountId(store, zoneId)
        if tradeId and zone then zone.tradeAccountId = tradeId end
    end
    return tradeId and store.accounts[tradeId] or nil
end

function UnwrittenChroniclesEconomy.getPublicShops(store)
    store = store or UnwrittenChroniclesEconomy.getStore()
    local shops = {}
    local now = getTimestampMs()
    for _, account in pairs(store.accounts or {}) do
        if account.type == "merchant" and account.archived ~= true
            and UnwrittenChroniclesEconomy.normalizeSquare(account.x, account.y, account.z) then
            local status = UnwrittenChroniclesEconomy.getMerchantStatus(account, now)
            local taxAccount = UnwrittenChroniclesEconomy.getMerchantTaxRoute(store, account)
            shops[#shops + 1] = {
                kind = "store",
                id = account.id,
                title = account.title or account.owner or account.id,
                owner = account.owner,
                zoneId = account.zoneId,
                x = math.floor(tonumber(account.x) or 0),
                y = math.floor(tonumber(account.y) or 0),
                z = math.floor(tonumber(account.z) or 0),
                status = status,
                statusLabel = UnwrittenChroniclesEconomy.getMerchantStatusLabel(account, now),
                closed = status ~= "active",
                taxAccountId = taxAccount and taxAccount.id or nil,
                taxAccountTitle = taxAccount and (taxAccount.title or taxAccount.name) or nil,
            }
        end
    end
    for _, mart in pairs(store.marts or {}) do
        if mart.archived ~= true and UnwrittenChroniclesEconomy.normalizeSquare(mart.x, mart.y, mart.z) then
            shops[#shops + 1] = {
                kind = "mart",
                id = mart.id,
                title = mart.title or mart.id,
                owner = mart.owner,
                zoneId = mart.zoneId,
                x = math.floor(tonumber(mart.x) or 0),
                y = math.floor(tonumber(mart.y) or 0),
                z = math.floor(tonumber(mart.z) or 0),
            }
        end
    end
    table.sort(shops, function(a, b)
        local kindA, kindB = tostring(a.kind), tostring(b.kind)
        if kindA ~= kindB then return kindA < kindB end
        return tostring(a.title or a.id) < tostring(b.title or b.id)
    end)
    return shops
end

function UnwrittenChroniclesEconomy.getMartOwnerAccount(mart)
    if type(mart) ~= "table" then return nil end
    local account = mart.ownerAccountId and UnwrittenChroniclesEconomy.getAccountById(mart.ownerAccountId) or nil
    if account then return account end
    return UnwrittenChroniclesEconomy.getTradeOrServerAccount(mart.zoneId)
end

function UnwrittenChroniclesEconomy.canManageMart(pl, mart)
    if type(mart) ~= "table" then return false end
    if UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) then return true end
    local owner = UnwrittenChroniclesEconomy.getMartOwnerAccount(mart)
    return owner ~= nil and UnwrittenChroniclesEconomy.canManageAccount(pl, owner)
end

function UnwrittenChroniclesEconomy.getShopState(pl, kind, shopId, asPlayer)
    local isAdm = UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) or false
    if asPlayer == true then isAdm = false end
    if kind == "store" then
        local merchant = UnwrittenChroniclesEconomy.getAccountById(shopId)
        if not merchant or merchant.type ~= "merchant" then return nil, "Merchant store not found" end
        local canManage = isAdm or UnwrittenChroniclesEconomy.isAccountOwner(pl, merchant)
        local status = UnwrittenChroniclesEconomy.getMerchantStatus(merchant)
        local closed = UnwrittenChroniclesEconomy.isMerchantClosed(merchant)
        local taxAccount = UnwrittenChroniclesEconomy.getMerchantTaxRoute(UnwrittenChroniclesEconomy.getStore(), merchant)
        local dailyFee, feeCurrency = UnwrittenChroniclesEconomy.getMerchantFeeQuote(merchant, tonumber(merchant.leaseDays))
        return {
            kind = "store",
            id = merchant.id,
            owner = merchant.owner,
            title = merchant.title,
            zoneId = merchant.zoneId,
            zoneTitle = merchant.zoneName,
            x = math.floor(tonumber(merchant.x) or 0),
            y = math.floor(tonumber(merchant.y) or 0),
            z = math.floor(tonumber(merchant.z) or 0),
            canManage = canManage,
            isOwner = UnwrittenChroniclesEconomy.isAccountOwner(pl, merchant),
            archived = merchant.archived == true,
            expired = UnwrittenChroniclesEconomy.isMerchantExpired(merchant),
            suspended = merchant.suspended == true,
            suspendedAt = canManage and (tonumber(merchant.suspendedAt) or 0) or nil,
            suspendedBy = canManage and merchant.suspendedBy or nil,
            suspendReason = canManage and merchant.suspendReason or nil,
            status = status,
            statusLabel = UnwrittenChroniclesEconomy.getMerchantStatusLabel(merchant),
            closed = closed,
            leaseStatus = UnwrittenChroniclesEconomy.getMerchantLeaseStatus(merchant),
            leaseLabel = UnwrittenChroniclesEconomy.getMerchantLeaseLabel(merchant),
            leaseDays = tonumber(merchant.leaseDays) or 0,
            expiresAt = tonumber(merchant.expiresAt) or 0,
            earnings = canManage and ensureBucket(merchant.earnings) or nil,
            taxPercent = taxAccount and UnwrittenChroniclesEconomy.getTradeTaxPercent(taxAccount) or 0,
            taxAccountId = taxAccount and taxAccount.id or nil,
            taxAccountTitle = taxAccount and (taxAccount.title or taxAccount.name) or nil,
            dailyFee = dailyFee or 0,
            feeCurrency = feeCurrency or "unbux",
            listings = UnwrittenChroniclesEconomy.getMerchantListingViews(merchant, canManage),
        }
    elseif kind == "mart" then
        local mart = UnwrittenChroniclesEconomy.getMart(shopId)
        if not mart then return nil, "Market not found" end
        local view = UnwrittenChroniclesEconomy.getMartView(mart)
        local trade = mart.zoneId and UnwrittenChroniclesEconomy.getTradeAccount(mart.zoneId, false) or nil
        local ownerAccount = mart.ownerAccountId and UnwrittenChroniclesEconomy.getAccountById(mart.ownerAccountId) or nil
        ownerAccount = ownerAccount or trade
        view.kind = "mart"
        view.zoneTitle = trade and trade.title or mart.zoneId
        local martOwner = UnwrittenChroniclesEconomy.getMartOwnerAccount(mart)
        view.canManage = isAdm or (martOwner ~= nil and UnwrittenChroniclesEconomy.isAccountOwner(pl, martOwner))
        view.ownerAccountId = ownerAccount and ownerAccount.id or nil
        view.ownerAccountTitle = ownerAccount and (ownerAccount.title or ownerAccount.name) or nil
        view.taxPercent = trade and UnwrittenChroniclesEconomy.getTradeTaxPercent(trade) or 0
        view.taxAccountId = trade and trade.id or nil
        view.taxAccountTitle = trade and (trade.title or trade.name) or nil
        view.listings = {}
        for _, listing in ipairs(mart.listings or {}) do view.listings[#view.listings + 1] = listing end
        return view
    end
    return nil, "Shop not found"
end

function UnwrittenChroniclesEconomy.sendShopState(pl, kind, shopId, asPlayer)
    local shop, message = UnwrittenChroniclesEconomy.getShopState(pl, tostring(kind or ""), shopId, asPlayer)
    sendServerCommand(pl, UnwrittenChroniclesEconomy.module, "shopState", {
        kind = tostring(kind or ""), id = shopId, shop = shop, message = message,
    })
end

function UnwrittenChroniclesEconomy.resolveMartArg(args)
    if type(args) ~= "table" then return nil end
    local mart = args.martId and UnwrittenChroniclesEconomy.getMart(args.martId) or nil
    if not mart and args.zoneId then
        for _, candidate in ipairs(UnwrittenChroniclesEconomy.getZoneMarts(args.zoneId)) do
            mart = candidate
            break
        end
    end
    return mart
end

function UnwrittenChroniclesEconomy.nextItemMartId()
    local market = UnwrittenChroniclesEconomy.getStore().market
    local int = tonumber(market.nextItemMartId) or 1
    market.nextItemMartId = int + 1
    return "item-" .. tostring(int)
end

function UnwrittenChroniclesEconomy.getMartItem(mart, listingId)
    if type(mart) ~= "table" then return nil end
    for _, listing in ipairs(mart.listings or {}) do
        if tostring(listing.id) == tostring(listingId) then return listing end
    end
    return nil
end

function UnwrittenChroniclesEconomy.saveMartItem(martId, listingId, fullType, direction, currency, price, category)
    local mart = UnwrittenChroniclesEconomy.getMart(martId)
    if not mart then return nil, "Market not found" end
    fullType = tostring(fullType or "")
    direction = direction == "sell" and "sell" or direction == "buy" and "buy" or nil
    currency = UnwrittenChroniclesEconomy.normalizeCurrency(currency)
    price = UnwrittenChroniclesEconomy.normalizeAmount(price)
    category = tostring(category or "General"):match("^%s*(.-)%s*$")
    if category == "" then category = "General" end
    if #category > 32 then category = category:sub(1, 32) end
    if not ScriptManager.instance:getItem(fullType) or not direction or not currency or not price then
        return nil, "Invalid market listing"
    end
    local listing
    for _, check in ipairs(mart.listings) do
        if listingId and tostring(check.id) == tostring(listingId) then listing = check end
    end
    if listingId and not listing then return nil, "Listing not found" end
    for _, check in ipairs(mart.listings) do
        if check ~= listing and check.fullType == fullType and check.direction == direction and check.category == category then
            return nil, "Duplicate item and action in this category"
        end
    end
    if not listing then
        listing = { id = UnwrittenChroniclesEconomy.nextItemMartId() }
        mart.listings[#mart.listings + 1] = listing
    end
    listing.fullType = fullType
    listing.direction = direction
    listing.currency = currency
    listing.price = price
    listing.category = category
    UnwrittenChroniclesEconomy.addMartCategory(mart, category)
    return listing, "Market listing saved"
end

function UnwrittenChroniclesEconomy.deleteMartItem(martId, listingId)
    local mart = UnwrittenChroniclesEconomy.getMart(martId)
    if not mart then return false, "Market not found" end
    for index, listing in ipairs(mart.listings) do
        if tostring(listing.id) == tostring(listingId) then
            table.remove(mart.listings, index)
            return true, "Market listing deleted"
        end
    end
    return false, "Listing not found"
end

function UnwrittenChroniclesEconomy.setMartTitle(martId, title)
    local mart = UnwrittenChroniclesEconomy.getMart(martId)
    title = UnwrittenChroniclesEconomy.normalizeTradeZoneTitle(title)
    if not mart or not title then return false, "Invalid market title" end
    mart.title = title
    return true, "Market renamed"
end

function UnwrittenChroniclesEconomy.setMartCategories(martId, categories)
    local mart = UnwrittenChroniclesEconomy.getMart(martId)
    if not mart or type(categories) ~= "table" then return false, "Invalid market categories" end
    local cleaned = {}
    for _, category in ipairs(categories) do
        category = tostring(category or ""):match("^%s*(.-)%s*$")
        if category ~= "" and #category <= 32 and #cleaned < 24 then
            local duplicate = false
            for _, existing in ipairs(cleaned) do
                if existing == category then duplicate = true break end
            end
            if not duplicate then cleaned[#cleaned + 1] = category end
        end
    end
    table.sort(cleaned)
    mart.categories = cleaned
    for _, listing in ipairs(mart.listings or {}) do
        UnwrittenChroniclesEconomy.addMartCategory(mart, listing.category)
    end
    return true, "Market categories updated"
end

function UnwrittenChroniclesEconomy.setTradeTitle(zoneId, title)
    local trade = UnwrittenChroniclesEconomy.getTradeAccount(zoneId, false)
    title = UnwrittenChroniclesEconomy.normalizeTradeZoneTitle(title)
    if not trade or not title then return false, "Invalid trade title" end
    trade.title = title
    return true, "Trade account renamed"
end

function UnwrittenChroniclesEconomy.setTradeTax(zoneId, percent)
    local trade = UnwrittenChroniclesEconomy.getTradeAccount(zoneId, false)
    percent = UnwrittenChroniclesEconomy.normalizeTradeTaxPercent(percent)
    if not trade or not percent then return false, "Invalid trade tax" end
    trade.tradeTax = percent
    return true, "Trade tax set to " .. tostring(percent) .. "%"
end

function UnwrittenChroniclesEconomy.setMerchantTitle(accountId, title)
    local account = UnwrittenChroniclesEconomy.getAccountById(accountId)
    title = UnwrittenChroniclesEconomy.normalizeTradeZoneTitle(title)
    if not account or account.type ~= "merchant" or not title then return false, "Invalid merchant title" end
    account.title = title
    return true, "Merchant renamed"
end

function UnwrittenChroniclesEconomy.findInventoryItem(pl, itemId)
    if not pl or not itemId then return nil end
    local inv = pl:getInventory()
    if inv.getItemById then
        local item = inv:getItemById(tonumber(itemId) or itemId)
        if item then return item end
    end
    local items = inv:getItems()
    for int = 0, items:size() - 1 do
        local item = items:get(int)
        if tostring(item:getID()) == tostring(itemId) then return item end
    end
    return nil
end

function UnwrittenChroniclesEconomy.findItemInContainer(container, itemId, visited)
    if not container then return nil end
    visited = visited or {}
    local key = tostring(container)
    if visited[key] then return nil end
    visited[key] = true
    local items = container:getItems()
    for int = 0, items:size() - 1 do
        local item = items:get(int)
        if tostring(item:getID()) == tostring(itemId) then return item end
        local nested = instanceof(item, "InventoryContainer") and item:getInventory() or nil
        if nested then
            local found = UnwrittenChroniclesEconomy.findItemInContainer(nested, itemId, visited)
            if found then return found end
        end
    end
    return nil
end

function UnwrittenChroniclesEconomy.findCarriedItem(pl, itemId)
    if not pl or not itemId then return nil end
    local item = UnwrittenChroniclesEconomy.findInventoryItem(pl, itemId)
    if item then return item end
    return UnwrittenChroniclesEconomy.findItemInContainer(pl:getInventory(), itemId, {})
end

function UnwrittenChroniclesEconomy.isEquipped(pl, item)
    if not pl or not item then return false end
    if pl:getPrimaryHandItem() == item or pl:getSecondaryHandItem() == item then return true end
    local worn = pl:getWornItems()
    for int = 0, worn:size() - 1 do
        if worn:get(int):getItem() == item then return true end
    end
    return false
end

function UnwrittenChroniclesEconomy.nextPlayerListingId()
    local market = UnwrittenChroniclesEconomy.getStore().market
    local id = tostring(os.time()) .. "-" .. tostring(market.nextListingId)
    market.nextListingId = market.nextListingId + 1
    return id
end

function UnwrittenChroniclesEconomy.getPlayerListingView(listing, merchant)
    if type(listing) ~= "table" then return nil end
    merchant = merchant or (listing.merchantAccountId and UnwrittenChroniclesEconomy.getAccountById(listing.merchantAccountId)) or nil
    local taxAccount = merchant and merchant.taxRoute and UnwrittenChroniclesEconomy.getAccountById(merchant.taxRoute) or nil
    local now = getTimestampMs()
    return {
        id = listing.id,
        seller = listing.seller,
        itemData = listing.itemData,
        fullType = listing.itemData and listing.itemData.fullType or listing.fullType,
        currency = listing.currency,
        price = listing.price,
        createdAt = listing.createdAt,
        zoneId = listing.zoneId or (merchant and merchant.zoneId),
        zoneTitle = listing.zoneTitle or (merchant and merchant.zoneName),
        merchantAccountId = merchant and merchant.id or listing.merchantAccountId,
        merchantTitle = merchant and merchant.title,
        merchantOwner = merchant and merchant.owner,
        merchantExpiresAt = merchant and tonumber(merchant.expiresAt) or 0,
        merchantLeaseDays = merchant and tonumber(merchant.leaseDays) or 0,
        merchantLeaseStatus = merchant and UnwrittenChroniclesEconomy.getMerchantLeaseStatus(merchant, now) or "none",
        merchantLeaseLabel = merchant and UnwrittenChroniclesEconomy.getMerchantLeaseLabel(merchant, now) or "No expiry",
        merchantArchived = merchant and merchant.archived == true or false,
        merchantSuspended = merchant and merchant.suspended == true or false,
        merchantStatus = merchant and UnwrittenChroniclesEconomy.getMerchantStatus(merchant, now) or nil,
        merchantStatusLabel = merchant and UnwrittenChroniclesEconomy.getMerchantStatusLabel(merchant, now) or nil,
        closed = merchant and UnwrittenChroniclesEconomy.isMerchantClosed(merchant, now) or false,
        expired = merchant and UnwrittenChroniclesEconomy.isMerchantExpired(merchant, now) or false,
        taxPercent = taxAccount and UnwrittenChroniclesEconomy.getTradeTaxPercent(taxAccount) or nil,
    }
end

function UnwrittenChroniclesEconomy.getMerchantListingViews(merchant, includeExpired)
    local listings = {}
    if type(merchant) ~= "table" or merchant.type ~= "merchant" then return listings end
    if not includeExpired and UnwrittenChroniclesEconomy.isMerchantClosed(merchant) then
        return listings
    end
    for _, listing in ipairs(merchant.listings or {}) do
        local view = UnwrittenChroniclesEconomy.getPlayerListingView(listing, merchant)
        if view then listings[#listings + 1] = view end
    end
    table.sort(listings, function(a, b)
        local left, right = tonumber(a.createdAt) or 0, tonumber(b.createdAt) or 0
        if left ~= right then return left > right end
        return tostring(a.id) < tostring(b.id)
    end)
    return listings
end

function UnwrittenChroniclesEconomy.getPlayerListingsForZone(zoneId, includeExpired)
    local listings = {}
    zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    if not zoneId then return listings end
    for _, account in pairs(UnwrittenChroniclesEconomy.getStore().accounts) do
        if account.type == "merchant" and account.zoneId == zoneId then
            for _, view in ipairs(UnwrittenChroniclesEconomy.getMerchantListingViews(account, includeExpired)) do
                listings[#listings + 1] = view
            end
        end
    end
    table.sort(listings, function(a, b)
        local left, right = tonumber(a.createdAt) or 0, tonumber(b.createdAt) or 0
        if left ~= right then return left > right end
        return tostring(a.id) < tostring(b.id)
    end)
    return listings
end

function UnwrittenChroniclesEconomy.findPlayerListing(listingId)
    if not listingId then return nil end
    for _, account in pairs(UnwrittenChroniclesEconomy.getStore().accounts) do
        if account.type == "merchant" then
            for index, listing in ipairs(account.listings or {}) do
                if tostring(listing.id) == tostring(listingId) then return listing, account, index end
            end
        end
    end
    return nil
end

function UnwrittenChroniclesEconomy.postPlayerListing(pl, merchantId, itemId, currency, price)
    local merchant = UnwrittenChroniclesEconomy.getAccountById(merchantId)
    if not merchant or merchant.type ~= "merchant" then return false, "Merchant store not found" end
    if UnwrittenChroniclesEconomy.usernameKey(merchant.owner) ~= UnwrittenChroniclesEconomy.usernameKey(pl:getUsername()) then
        return false, "You do not own this merchant store"
    end
    if not UnwrittenChroniclesEconomy.isPlayerNearSquare(pl, merchant.x, merchant.y, merchant.z) then
        return false, "You must stand at your merchant store square"
    end
    if UnwrittenChroniclesEconomy.isMerchantClosed(merchant) then
        if merchant.archived == true then return false, "This merchant store is closed" end
        if merchant.suspended == true then return false, "This merchant store is suspended" end
        return false, "Your merchant lease has expired. Renew it at your store."
    end
    local owner = UnwrittenChroniclesEconomy.getPersonalAccount(merchant.owner, false)
    if UnwrittenChroniclesEconomy.isAccountFrozen(owner) then
        return false, "Your account is frozen; transaction cancelled."
    end
    currency = UnwrittenChroniclesEconomy.normalizeCurrency(currency)
    price = UnwrittenChroniclesEconomy.normalizeListingPrice(price)
    local item = UnwrittenChroniclesEconomy.findCarriedItem(pl, itemId)
    if not item then return false, "Select a carried item to post" end
    if not currency or not price then return false, "Invalid listing currency or price" end
    if UnwrittenChroniclesEconomy.isEquipped(pl, item) then return false, "Equipped items cannot be listed" end
    if UnwrittenChroniclesEconomy.ItemData.isPerishable(item) then return false, "Perishable items cannot be listed" end
    local itemData = UnwrittenChroniclesEconomy.ItemData.toData(item)
    if not itemData then return false, "That item cannot be listed" end
    local zoneRecord = merchant.zoneId and UnwrittenChroniclesEconomy.registerZone(merchant.zoneId,
        merchant.zoneName, true) or nil
    local listing = UnwrittenChroniclesEconomy.newPlayerListing(
        UnwrittenChroniclesEconomy.nextPlayerListingId(), pl:getUsername(), itemData, currency, price, os.time(),
        merchant.zoneName or (zoneRecord and zoneRecord.name), merchant.zoneId, merchant.id)
    if not listing then return false, "That item cannot be listed" end
    local cont = item:getContainer()
    if not cont then return false, "That item has no container" end
    cont:Remove(item)
    sendRemoveItemFromContainer(cont, item)
    merchant.listings[#merchant.listings + 1] = listing
    return listing, merchant
end

function UnwrittenChroniclesEconomy.spawnItemData(pl, itemData, cont)
    local item = UnwrittenChroniclesEconomy.ItemData.cloneItem(itemData)
    if not item then return nil end
    local target = cont or pl:getInventory()
    target:AddItem(item)
    if item.SynchSpawn then item:SynchSpawn() end
    sendAddItemToContainer(target, item)
    return item, target
end

function UnwrittenChroniclesEconomy.resolvePurchaseDestination(pl, destination)
    local inv = pl:getInventory()
    if type(destination) ~= "table" then return inv, "your inventory" end
    local kind = tostring(destination.kind or "")
    if kind == "bag" and destination.itemId then
        local item = UnwrittenChroniclesEconomy.findCarriedItem(pl, destination.itemId)
        local cont = item and instanceof(item, "InventoryContainer") and item:getInventory() or nil
        if cont and cont:isInCharacterInventory(pl) then
            local name = tostring(item:getDisplayName() or item:getName() or "bag")
            return cont, "your " .. name
        end
    elseif kind == "object" then
        local x = math.floor(tonumber(destination.x) or -1)
        local y = math.floor(tonumber(destination.y) or -1)
        local z = math.floor(tonumber(destination.z) or -1)
        local index = tonumber(destination.index)
        local containerIndex = tonumber(destination.containerIndex)
        local sq = x >= 0 and y >= 0 and getSquare(x, y, z) or nil
        if sq and index and containerIndex and math.floor(pl:getZ()) == z and pl:DistTo(x, y) <= 2.5 then
            local objs = sq:getObjects()
            if index >= 0 and index < objs:size() then
                local obj = objs:get(index)
                local cont = obj and obj:getContainerByIndex(containerIndex) or nil
                if cont then return cont, tostring(cont:getType() or "container") end
            end
        end
    end
    return inv, "your inventory"
end

function UnwrittenChroniclesEconomy.buyPlayerListing(pl, listingId, opts)
    opts = type(opts) == "table" and opts or {}
    local listing, merchant, index = UnwrittenChroniclesEconomy.findPlayerListing(listingId)
    if not listing or not merchant then return false, "This listing is no longer available" end
    if UnwrittenChroniclesEconomy.isMerchantClosed(merchant) then
        if merchant.suspended == true then return false, "This merchant store is suspended" end
        return false, "This merchant listing has expired"
    end
    if (tonumber(listing.price) or 0) < 1 then
        return false, "This listing has no price yet"
    end
    if UnwrittenChroniclesEconomy.usernameKey(listing.seller) == UnwrittenChroniclesEconomy.usernameKey(pl:getUsername()) then
        return false, "You cannot buy your own listing"
    end
    if not UnwrittenChroniclesEconomy.isPlayerNearSquare(pl, merchant.x, merchant.y, merchant.z) then
        return false, "You must stand at the merchant store square"
    end
    local buyer = UnwrittenChroniclesEconomy.getPersonalAccount(pl:getUsername(), true)
    if not buyer then return false, "No personal account" end
    if UnwrittenChroniclesEconomy.isAccountFrozen(buyer) then
        return false, "Your account is frozen; transaction cancelled."
    end
    local useOnHand = opts.payFromOnHand == true
    local bucket = useOnHand and buyer.onhand or buyer.digital
    local bucketName = useOnHand and "onhand" or "digital"
    local balance = UnwrittenChroniclesEconomy.getBalance(bucket, listing.currency)
    if balance < listing.price then
        return false, "Not enough " .. tostring(listing.currency) .. " " .. (useOnHand and "on hand" or "digital")
            .. ". Need " .. tostring(listing.price) .. ", have " .. tostring(balance) .. "."
    end
    local taxAccount = merchant.taxRoute and UnwrittenChroniclesEconomy.getAccountById(merchant.taxRoute) or nil
    taxAccount = taxAccount or UnwrittenChroniclesEconomy.getTradeOrServerAccount(merchant.zoneId)
    local payout, tax = UnwrittenChroniclesEconomy.getPlayerShopPayout(listing.price, UnwrittenChroniclesEconomy.getTradeTaxPercent(taxAccount))
    if tax > 0 and UnwrittenChroniclesEconomy.isAccountFrozen(taxAccount) then
        return false, UnwrittenChroniclesEconomy.getFrozenMessage(taxAccount, "recipient")
    end
    local destination, destinationLabel = UnwrittenChroniclesEconomy.resolvePurchaseDestination(pl, opts.destination)
    if tax > 0 and not taxAccount then return false, "No tax account is attached to this zone" end
    if not UnwrittenChroniclesEconomy.takeBalance(bucket, listing.currency, listing.price) then
        return false, "Not enough " .. tostring(listing.currency)
    end
    if payout > 0 and not UnwrittenChroniclesEconomy.addAccountBalance(merchant, listing.currency, payout, "earnings") then
        UnwrittenChroniclesEconomy.addBalance(bucket, listing.currency, listing.price)
        return false, "The merchant store could not receive the funds"
    end
    if tax > 0 and not UnwrittenChroniclesEconomy.addAccountBalance(taxAccount, listing.currency, tax) then
        if payout > 0 then
            UnwrittenChroniclesEconomy.takeAccountBalance(merchant, listing.currency, payout, "earnings")
        end
        UnwrittenChroniclesEconomy.addBalance(bucket, listing.currency, listing.price)
        return false, "The tax account could not receive the funds"
    end
    local item = UnwrittenChroniclesEconomy.spawnItemData(pl, listing.itemData, destination)
    if not item then
        if tax > 0 then
            UnwrittenChroniclesEconomy.takeAccountBalance(taxAccount, listing.currency, tax)
        end
        if payout > 0 then
            UnwrittenChroniclesEconomy.takeAccountBalance(merchant, listing.currency, payout, "earnings")
        end
        UnwrittenChroniclesEconomy.addBalance(bucket, listing.currency, listing.price)
        return false, "Could not create the purchased item"
    end
    table.remove(merchant.listings, index)
    local info = {
        itemName = listing.itemData and listing.itemData.name or listing.itemData and listing.itemData.fullType or "item",
        price = listing.price,
        tax = tax,
        total = listing.price,
        currency = listing.currency,
        destination = destinationLabel,
        paidBucket = bucketName,
    }
    return listing, item, tax, payout, merchant, taxAccount, buyer, info
end

function UnwrittenChroniclesEconomy.setPlayerListingPrice(pl, listingId, currency, price)
    local listing, merchant = UnwrittenChroniclesEconomy.findPlayerListing(listingId)
    if not listing or not merchant then return false, "Listing not found" end
    if UnwrittenChroniclesEconomy.usernameKey(merchant.owner) ~= UnwrittenChroniclesEconomy.usernameKey(pl:getUsername()) then
        return false, "You do not own this merchant store"
    end
    if not UnwrittenChroniclesEconomy.isPlayerNearSquare(pl, merchant.x, merchant.y, merchant.z) then
        return false, "You must stand at your merchant store square"
    end
    if UnwrittenChroniclesEconomy.isMerchantClosed(merchant) then
        return false, "This merchant store is closed"
    end
    currency = UnwrittenChroniclesEconomy.normalizeCurrency(currency)
    price = UnwrittenChroniclesEconomy.normalizeListingPrice(price)
    if not currency or not price then return false, "Invalid listing price" end
    listing.currency = currency
    listing.price = price
    return listing, "Listing price updated"
end

function UnwrittenChroniclesEconomy.cancelPlayerListing(pl, listingId)
    local listing, merchant, index = UnwrittenChroniclesEconomy.findPlayerListing(listingId)
    if not listing or not merchant then return false end
    if UnwrittenChroniclesEconomy.usernameKey(listing.seller) ~= UnwrittenChroniclesEconomy.usernameKey(pl:getUsername()) then return false end
    if not UnwrittenChroniclesEconomy.isPlayerNearSquare(pl, merchant.x, merchant.y, merchant.z) then return false end
    local item = UnwrittenChroniclesEconomy.spawnItemData(pl, listing.itemData)
    if not item then return false end
    table.remove(merchant.listings, index)
    return listing, item, merchant
end

function UnwrittenChroniclesEconomy.collectMerchantEarnings(pl, merchantId)
    local personal = UnwrittenChroniclesEconomy.getPersonalAccount(pl:getUsername(), true)
    if not personal then return nil end
    if UnwrittenChroniclesEconomy.isAccountFrozen(personal) then
        return false, "Your account is frozen; transaction cancelled."
    end
    local merchant = merchantId and UnwrittenChroniclesEconomy.getAccountById(merchantId) or nil
    if not merchant or merchant.type ~= "merchant" then
        return false, "Merchant store not found"
    end
    if UnwrittenChroniclesEconomy.usernameKey(merchant.owner) ~= UnwrittenChroniclesEconomy.usernameKey(pl:getUsername()) then
        return false, "You do not own this merchant store"
    end
    if not UnwrittenChroniclesEconomy.isPlayerNearSquare(pl, merchant.x, merchant.y, merchant.z) then
        return false, "Stand at this merchant store to collect"
    end
    local collected = { unbux = 0, survivorvoucher = 0 }
    for _, currency in ipairs({ "unbux", "survivorvoucher" }) do
        local amount = UnwrittenChroniclesEconomy.getBalance(merchant.earnings or {}, currency)
        if amount > 0 and UnwrittenChroniclesEconomy.takeBalance(merchant.earnings, currency, amount) then
            if UnwrittenChroniclesEconomy.addAccountBalance(personal, currency, amount, "onhand") then
                collected[currency] = collected[currency] + amount
                UnwrittenChroniclesEconomy.record(pl, "merchant collected", currency, amount, pl:getUsername(), pl:getUsername(),
                    tostring(merchant.title or merchant.zoneName or merchant.zoneId), {
                        accountId = merchant.id,
                        counterpartyId = personal.id,
                        zoneId = merchant.zoneId,
                        bucket = "onhand",
                    })
            else
                UnwrittenChroniclesEconomy.addBalance(merchant.earnings, currency, amount)
            end
        end
    end
    return collected, merchant
end

function UnwrittenChroniclesEconomy.getSteamIdOrUser(pl)
    if getSteamModeActive and getSteamModeActive() then
        local id = pl and pl.getSteamID and pl:getSteamID() or nil
        if id and tostring(id) ~= "" and tostring(id) ~= "0" then return tostring(id) end
    end
    return pl and pl.getUsername and pl:getUsername() or nil
end

function UnwrittenChroniclesEconomy.transmit()
    if ModData.transmit then ModData.transmit(UnwrittenChroniclesEconomy.storeName) end
end

UnwrittenChroniclesEconomy.ledgerStoreName = "UnwrittenChroniclesEconomy_Ledger"

function UnwrittenChroniclesEconomy.getLedger()
    local ledger = ModData.getOrCreate(UnwrittenChroniclesEconomy.ledgerStoreName)
    ledger.version = tonumber(ledger.version) or 1
    ledger.days = ledger.days or {}
    return ledger
end

function UnwrittenChroniclesEconomy.appendLedger(rec)
    if type(rec) ~= "table" then return end
    local ledger = UnwrittenChroniclesEconomy.getLedger()
    local day = rec.day or UnwrittenChroniclesEconomy.Ledger.dayKey(rec.time or os.time())
    local bucket = ledger.days[day]
    if not bucket then
        bucket = {}
        ledger.days[day] = bucket
    end
    rec.day = day
    bucket[#bucket + 1] = UnwrittenChroniclesEconomy.Ledger.encode(rec)
end

function UnwrittenChroniclesEconomy.getLedgerDays()
    local ledger = UnwrittenChroniclesEconomy.getLedger()
    local days = {}
    for day, bucket in pairs(ledger.days) do
        days[#days + 1] = { d = day, n = #bucket }
    end
    table.sort(days, function(a, b) return a.d > b.d end)
    return days
end

function UnwrittenChroniclesEconomy.getLedgerPage(day, page, pageSize)
    local ledger = UnwrittenChroniclesEconomy.getLedger()
    local bucket = ledger.days[tostring(day or "")] or {}
    pageSize = math.max(1, math.floor(tonumber(pageSize) or 20))
    local total = #bucket
    local pages = math.max(1, math.ceil(total / pageSize))
    page = math.max(1, math.min(pages, math.floor(tonumber(page) or 1)))
    local rows = {}
    local first = (page - 1) * pageSize + 1
    for index = first, math.min(total, first + pageSize - 1) do
        rows[#rows + 1] = bucket[index]
    end
    return { day = tostring(day or ""), page = page, pages = pages, count = total, rows = rows }
end

function UnwrittenChroniclesEconomy.Ledger.debugDays()
    return UnwrittenChroniclesEconomy.getLedgerDays()
end

function UnwrittenChroniclesEconomy.Ledger.debugPage(day, page)
    return UnwrittenChroniclesEconomy.getLedgerPage(day, page, 20)
end

function UnwrittenChroniclesEconomy.getLedgerNames(store)
    local names = {}
    for id, account in pairs((store and store.accounts) or {}) do
        names[id] = account.title or account.name or account.owner or id
    end
    return names
end

function UnwrittenChroniclesEconomy.getLedgerZoneNames(store)
    local zones = {}
    for id, zone in pairs((store and store.zones) or {}) do
        zones[id] = zone.name or id
    end
    return zones
end

function UnwrittenChroniclesEconomy.getPlayerLedgerRows(user, accountId, limit, isAdm)
    limit = math.max(1, math.floor(tonumber(limit) or 200))
    local store = UnwrittenChroniclesEconomy.getStore()
    local accIds = {}
    if accountId then
        local account = store.accounts[tostring(accountId)]
        local owned = account and UnwrittenChroniclesEconomy.usernameKey(account.owner) == UnwrittenChroniclesEconomy.usernameKey(user)
        if account and (isAdm == true or owned) then accIds[account.id] = true end
    else
        local key = UnwrittenChroniclesEconomy.usernameKey(user)
        for id, account in pairs(store.accounts) do
            if UnwrittenChroniclesEconomy.usernameKey(account.owner) == key then accIds[id] = true end
        end
    end
    local ctx = {
        user = user,
        accIds = accIds,
        names = UnwrittenChroniclesEconomy.getLedgerNames(store),
        zones = UnwrittenChroniclesEconomy.getLedgerZoneNames(store),
    }
    local ledger = UnwrittenChroniclesEconomy.getLedger()
    local rows = {}
    for _, entry in ipairs(UnwrittenChroniclesEconomy.getLedgerDays()) do
        local bucket = ledger.days[entry.d] or {}
        for index = #bucket, 1, -1 do
            local rec = UnwrittenChroniclesEconomy.Ledger.decode(bucket[index], entry.d)
            if UnwrittenChroniclesEconomy.Ledger.involves(rec, accIds, accountId and nil or user) then
                local title, detail, colorKey, amountText = UnwrittenChroniclesEconomy.Ledger.playerText(rec, ctx)
                rows[#rows + 1] = {
                    t = rec.tod, d = rec.day, x = title, e = detail or "",
                    k = colorKey or "flat", m = amountText or "",
                    a = rec.a or "", b = rec.b or "",
                }
                if #rows >= limit then
                    return { rows = rows, count = #rows }
                end
            end
        end
    end
    return { rows = rows, count = #rows }
end

UnwrittenChroniclesEconomy.addressBookLimit = 20
UnwrittenChroniclesEconomy.bookmarkLimit = 50

function UnwrittenChroniclesEconomy.bookmarkUserKey(user)
    user = UnwrittenChroniclesEconomy.normalizeUsername(user)
    return user and ("u:" .. string.lower(user)) or nil
end

function UnwrittenChroniclesEconomy.canPayAccount(account)
    if type(account) ~= "table" then return false, "No account is tied to that name" end
    if account.archived == true then return false, "That account can't receive transfers" end
    if account.type == "personal" or account.type == "merchant" then return true end
    return false, "That account can't receive transfers"
end

function UnwrittenChroniclesEconomy.migrateAddressBooks(store)
    store.addressBooks = store.addressBooks or {}
    for _, book in pairs(store.addressBooks) do
        book.entries = book.entries or {}
        for key, entry in pairs(book.entries) do
            local k = tostring(key)
            entry.via = entry.via or ((k:find("^u:") and "user") or (k:find("^mart%-") and "mart") or "id")
        end
    end
end

function UnwrittenChroniclesEconomy.countBookmarks(store)
    local books, entries, pinned = 0, 0, 0
    for _, book in pairs((store or UnwrittenChroniclesEconomy.getStore()).addressBooks or {}) do
        books = books + 1
        for _, entry in pairs(book.entries or {}) do
            entries = entries + 1
            if entry.pinned then pinned = pinned + 1 end
        end
    end
    return books, entries, pinned
end

function UnwrittenChroniclesEconomy.debugSchema()
    local store = UnwrittenChroniclesEconomy.getStore()
    local books, entries, pinned = UnwrittenChroniclesEconomy.countBookmarks(store)
    local version = tonumber(store.schemaVersion) or 1
    print("[UnwrittenChroniclesEconomy] schema " .. tostring(version) .. " / running " .. tostring(UnwrittenChroniclesEconomy.schemaVersion)
        .. " / upgraded from " .. tostring(store.previousSchemaVersion or version))
    print("[UnwrittenChroniclesEconomy] address books " .. tostring(books) .. "  entries " .. tostring(entries)
        .. "  saved " .. tostring(pinned))
    print("[UnwrittenChroniclesEconomy] schema 10 only adds entry.via, entry.name and entry.pinned; an older build"
        .. " still reads this store, it just treats every entry as an auto contact")
    return version
end

function UnwrittenChroniclesEconomy.getOwnedAccountIds(store, user)
    local key = UnwrittenChroniclesEconomy.usernameKey(user)
    local accIds = {}
    if not key then return accIds end
    for id, account in pairs(store.accounts or {}) do
        if UnwrittenChroniclesEconomy.usernameKey(account.owner) == key then accIds[id] = true end
    end
    return accIds
end

function UnwrittenChroniclesEconomy.rememberContact(store, user, accountId, timestamp)
    local key = UnwrittenChroniclesEconomy.usernameKey(user)
    accountId = tostring(accountId or "")
    if not key or accountId == "" then return end
    if not UnwrittenChroniclesEconomy.canPayAccount(store.accounts[accountId]) then return end
    store.addressBooks = store.addressBooks or {}
    local book = store.addressBooks[key]
    if not book then
        book = { entries = {} }
        store.addressBooks[key] = book
    end
    book.entries = book.entries or {}
    local existing = book.entries[accountId]
    if existing and existing.pinned then
        existing.last = tonumber(timestamp) or os.time()
        return
    end
    book.entries[accountId] = {
        via = "id",
        last = tonumber(timestamp) or os.time(),
        name = existing and existing.name or nil,
    }
end

function UnwrittenChroniclesEconomy.rememberLedgerContacts(store, rec)
    if not rec then return end
    local a = store.accounts[rec.a]
    local b = store.accounts[rec.b]
    local aKey = a and UnwrittenChroniclesEconomy.usernameKey(a.owner) or nil
    local bKey = b and UnwrittenChroniclesEconomy.usernameKey(b.owner) or nil
    if aKey and b and UnwrittenChroniclesEconomy.canPayAccount(b) and aKey ~= bKey then
        UnwrittenChroniclesEconomy.rememberContact(store, a.owner, b.id)
    end
    if bKey and a and UnwrittenChroniclesEconomy.canPayAccount(a) and bKey ~= aKey then
        UnwrittenChroniclesEconomy.rememberContact(store, b.owner, a.id)
    end
end

function UnwrittenChroniclesEconomy.seedAddressBook(store, user, book)
    local own = UnwrittenChroniclesEconomy.getOwnedAccountIds(store, user)
    local rows = UnwrittenChroniclesEconomy.getPlayerLedgerRows(user, nil, 200, false).rows or {}
    local now = os.time()
    for index, row in ipairs(rows) do
        local other
        if row.a ~= "" and own[row.a] then
            other = row.b
        elseif row.b ~= "" and own[row.b] then
            other = row.a
        end
        if other and other ~= "" and not own[other]
            and UnwrittenChroniclesEconomy.canPayAccount(store.accounts[other]) then
            book.entries[other] = book.entries[other] or { via = "id", last = now - index }
        end
    end
end

function UnwrittenChroniclesEconomy.getAddressBook(store, user)
    local key = UnwrittenChroniclesEconomy.usernameKey(user)
    if not key then return { entries = {} } end
    store.addressBooks = store.addressBooks or {}
    local book = store.addressBooks[key]
    if not book then
        book = { entries = {} }
        store.addressBooks[key] = book
    end
    book.entries = book.entries or {}
    if not book.seeded then
        book.seeded = true
        UnwrittenChroniclesEconomy.seedAddressBook(store, user, book)
    end
    return book
end

function UnwrittenChroniclesEconomy.isBookmarkAlive(store, key, entry)
    local via = entry.via or "id"
    if via == "user" then return true end
    if via == "mart" then return UnwrittenChroniclesEconomy.getMart(key) ~= nil end
    return store.accounts[key] ~= nil
end

function UnwrittenChroniclesEconomy.pruneAddressBook(store, book)
    local auto, pinned = {}, {}
    for key, entry in pairs(book.entries) do
        if entry.pinned then
            pinned[#pinned + 1] = { key = key, last = tonumber(entry.last) or 0 }
        elseif not UnwrittenChroniclesEconomy.isBookmarkAlive(store, key, entry) then
            book.entries[key] = nil
        else
            auto[#auto + 1] = { key = key, last = tonumber(entry.last) or 0 }
        end
    end
    local byRecency = function(a, b)
        if a.last == b.last then return a.key < b.key end
        return a.last > b.last
    end
    table.sort(auto, byRecency)
    for index = UnwrittenChroniclesEconomy.addressBookLimit + 1, #auto do
        book.entries[auto[index].key] = nil
    end
    table.sort(pinned, byRecency)
    for index = UnwrittenChroniclesEconomy.bookmarkLimit + 1, #pinned do
        book.entries[pinned[index].key] = nil
    end
end

function UnwrittenChroniclesEconomy.resolveBookmarkRow(store, entry, key)
    local via = entry.via or "id"
    local row = {
        key = key,
        via = via,
        name = entry.name,
        last = tonumber(entry.last) or 0,
        pinned = entry.pinned == true,
        resolvable = false,
    }
    if via == "mart" then
        local mart = UnwrittenChroniclesEconomy.getMart(key)
        if mart then
            row.martId = tostring(mart.id)
            row.shopKind = "mart"
            row.kind = "mart"
            row.resolvable = true
            row.label = tostring(mart.title or mart.id)
        end
    else
        local account
        if via == "user" then
            account = UnwrittenChroniclesEconomy.getPersonalAccount(tostring(key):sub(3), false)
        else
            account = store.accounts[key]
        end
        if account then
            row.accountId = account.id
            row.kind = account.type
            row.user = account.owner
            row.resolvable = true
            if account.type == "merchant" then row.shopKind = "store" end
            row.label = tostring(account.owner or account.title or account.name or account.id)
        elseif via == "user" then
            row.user = tostring(key):sub(3)
            row.kind = "personal"
            row.label = row.user
        end
    end
    row.label = UnwrittenChroniclesEconomy.normalizeBookmarkName(entry.name) or row.label or tostring(key)
    return row
end

function UnwrittenChroniclesEconomy.getAddressBookView(user)
    local store = UnwrittenChroniclesEconomy.getStore()
    local book = UnwrittenChroniclesEconomy.getAddressBook(store, user)
    UnwrittenChroniclesEconomy.pruneAddressBook(store, book)
    local saved, recent = {}, {}
    for key, entry in pairs(book.entries) do
        local row = UnwrittenChroniclesEconomy.resolveBookmarkRow(store, entry, key)
        if row.pinned then saved[#saved + 1] = row else recent[#recent + 1] = row end
    end
    table.sort(saved, function(a, b)
        if a.label == b.label then return a.key < b.key end
        return tostring(a.label) < tostring(b.label)
    end)
    table.sort(recent, function(a, b)
        if a.last == b.last then return a.key < b.key end
        return a.last > b.last
    end)
    local contacts = {}
    for _, row in ipairs(saved) do contacts[#contacts + 1] = row end
    for _, row in ipairs(recent) do contacts[#contacts + 1] = row end
    return { contacts = contacts }
end

function UnwrittenChroniclesEconomy.debugBook(user)
    local rows = UnwrittenChroniclesEconomy.getAddressBookView(user).contacts or {}
    print("[UnwrittenChroniclesEconomy] bookmarks for " .. tostring(user) .. " (" .. tostring(#rows) .. ")")
    for index, row in ipairs(rows) do
        print(index, row.key, row.via, row.pinned and "PIN" or "auto",
            row.resolvable and "OK" or "no account found", row.label)
    end
    return rows
end

function UnwrittenChroniclesEconomy.writeLog(tx)
    local writer = getFileWriter("UnwrittenChroniclesEconomy/" .. os.date("%Y-%m-%d") .. ".log", true, true)
    if not writer then return false end
    writer:write("[UnwrittenChroniclesEconomy]|time:" .. tostring(tx.time) .. "|username:" .. tostring(tx.username or "")
        .. "|steamid:" .. tostring(tx.steamid or "") .. "|action:" .. tostring(tx.action or "")
        .. "|currency:" .. tostring(tx.currency or "") .. "|amount:" .. tostring(tx.amount or 0)
        .. "|from:" .. tostring(tx.from or "") .. "|to:" .. tostring(tx.to or "")
        .. "|accountId:" .. tostring(tx.accountId or "") .. "|counterpartyId:" .. tostring(tx.counterpartyId or "")
        .. "|zoneId:" .. tostring(tx.zoneId or "") .. "|detail:" .. tostring(tx.detail or "") .. "\n")
    writer:close()
    return true
end

function UnwrittenChroniclesEconomy.record(pl, action, currency, amount, fromUser, toUser, detail, meta)
    meta = type(meta) == "table" and meta or {}
    local now = os.time()
    local tx = {
        time = now,
        username = pl and pl:getUsername() or tostring(fromUser or "server"),
        steamid = pl and UnwrittenChroniclesEconomy.getSteamIdOrUser(pl) or "",
        action = tostring(action or ""),
        currency = tostring(currency or ""),
        amount = tonumber(amount) or 0,
        from = tostring(fromUser or ""),
        to = tostring(toUser or ""),
        detail = tostring(detail or ""),
    }
    if type(meta) == "table" then
        tx.accountId = meta.accountId and tostring(meta.accountId) or nil
        tx.counterpartyId = meta.counterpartyId and tostring(meta.counterpartyId) or nil
        tx.zoneId = meta.zoneId and tostring(meta.zoneId) or nil
        tx.bucket = meta.bucket and tostring(meta.bucket) or nil
    end
    local store = UnwrittenChroniclesEconomy.getStore()
    local function resolveId(value)
        value = tostring(value or "")
        if value == "" then return "" end
        if store.accounts[value] then return value end
        local account = UnwrittenChroniclesEconomy.getPersonalAccount(value, false)
        return account and account.id or ""
    end
    local mapped = UnwrittenChroniclesEconomy.Ledger.actions[tx.action] or { kind = "G" }
    local rec = {
        kind = mapped.kind,
        reason = mapped.reason,
        time = now,
        actor = tx.username,
        a = meta.accountId and tostring(meta.accountId) or resolveId(fromUser),
        b = meta.counterpartyId and tostring(meta.counterpartyId) or resolveId(toUser),
        cur = UnwrittenChroniclesEconomy.Ledger.currencyCode(currency),
        amount = tx.amount,
        item = meta.itemType and tostring(meta.itemType) or nil,
        qty = meta.quantity,
        tax = meta.tax,
        taxAcc = meta.taxAccountId and tostring(meta.taxAccountId) or nil,
        zone = meta.zoneId and tostring(meta.zoneId) or nil,
        note = meta.note and tostring(meta.note) or nil,
    }
    if mapped.kind == "G" then
        rec.action = tx.action
        rec.note = tx.detail
    elseif not rec.note then
        rec.note = tx.detail
    end
    UnwrittenChroniclesEconomy.appendLedger(rec)
    UnwrittenChroniclesEconomy.rememberLedgerContacts(store, rec)
    UnwrittenChroniclesEconomy.writeLog(tx)
    return tx
end

function UnwrittenChroniclesEconomy.resolvePayTarget(store, text)
    text = tostring(text or ""):match("^%s*(.-)%s*$")
    if text == "" or #text > 64 then return nil, "No account is tied to that name" end
    local account = store.accounts[text]
    if account then return account end
    account = UnwrittenChroniclesEconomy.getPersonalAccount(text, false)
    if account then return account end
    if UnwrittenChroniclesEconomy.getMart(text) then return nil, "Marts can't receive transfers" end
    return nil, "No account is tied to that name"
end

function UnwrittenChroniclesEconomy.isKnownPayTarget(store, user, fromAccount, target)
    if UnwrittenChroniclesEconomy.usernameKey(target.owner) == UnwrittenChroniclesEconomy.usernameKey(user) then return true end
    local book = store.addressBooks and store.addressBooks[UnwrittenChroniclesEconomy.usernameKey(user)] or nil
    if not book or not book.entries then return false end
    if book.entries[target.id] then return true end
    if target.type == "personal" then
        local key = UnwrittenChroniclesEconomy.bookmarkUserKey(target.owner)
        if key and book.entries[key] then return true end
    end
    return false
end

function UnwrittenChroniclesEconomy.canBookmark(pl, account, mart)
    if type(mart) == "table" then return mart.id ~= nil end
    if type(account) ~= "table" then return false end
    local kind = account.type
    if kind == "personal" or kind == "merchant" then return account.archived ~= true end
    if kind == "trade" or kind == "finance" then return UnwrittenChroniclesEconomy.canManageTradeAccount(pl, account) end
    return false
end

function UnwrittenChroniclesEconomy.bookmarkLabel(store, entry)
    if type(entry) ~= "table" then return "" end
    local saved = UnwrittenChroniclesEconomy.normalizeBookmarkName(entry.name)
    if saved then return saved end
    local via = entry.via or "id"
    if via == "mart" then
        local mart = UnwrittenChroniclesEconomy.getMart(entry.key)
        return mart and tostring(mart.title or mart.id) or tostring(entry.key)
    end
    if via == "user" then
        local account = UnwrittenChroniclesEconomy.getPersonalAccount(tostring(entry.key):sub(3), false)
        if account then return tostring(account.owner or account.id) end
        return tostring(entry.key):sub(3)
    end
    local account = store.accounts[tostring(entry.key)]
    if account then return tostring(account.owner or account.title or account.name or account.id) end
    return tostring(entry.key)
end

function UnwrittenChroniclesEconomy.resolveBookmarkTarget(store, pl, text)
    text = tostring(text or ""):match("^%s*(.-)%s*$")
    if text == "" or #text > 64 then return nil, "Nothing to save" end
    local account = store.accounts[text]
    local via = "id"
    if not account then
        account = UnwrittenChroniclesEconomy.getPersonalAccount(text, false)
        if account then via = "user" end
    end
    if account then
        if not UnwrittenChroniclesEconomy.canBookmark(pl, account, nil) then
            return nil, "That account can't be saved"
        end
        local key
        if via == "user" then key = UnwrittenChroniclesEconomy.bookmarkUserKey(account.owner) else key = account.id end
        if not key then return nil, "Nothing to save" end
        return { key = key, via = via, label = tostring(account.owner or account.title or account.id) }
    end
    local mart = UnwrittenChroniclesEconomy.getMart(text)
    if mart then
        if not UnwrittenChroniclesEconomy.canBookmark(pl, nil, mart) then return nil, "That mart can't be saved" end
        return { key = tostring(mart.id), via = "mart", label = tostring(mart.title or mart.id) }
    end
    local user = UnwrittenChroniclesEconomy.normalizeUsername(text)
    local key = user and UnwrittenChroniclesEconomy.bookmarkUserKey(user) or nil
    if key then
        return { key = key, via = "user", label = user }
    end
    return nil, "Nothing to save"
end

function UnwrittenChroniclesEconomy.getFrozenMessage(account, role)
    if not UnwrittenChroniclesEconomy.isAccountFrozen(account) then return nil end
    if role == "sender" then return "Your account is frozen; transaction cancelled." end
    local label = account.owner or account.name or account.title or account.id or "The account"
    return tostring(label) .. "'s account is frozen; transaction cancelled."
end

function UnwrittenChroniclesEconomy.canMoveFunds(fromAccount, toAccount, allowFrozen)
    if allowFrozen then return true end
    local message = UnwrittenChroniclesEconomy.getFrozenMessage(fromAccount, "sender")
    if message then return false, message end
    message = UnwrittenChroniclesEconomy.getFrozenMessage(toAccount, "recipient")
    if message then return false, message end
    return true
end

function UnwrittenChroniclesEconomy.transferBetweenAccounts(fromAccount, toAccount, currency, amount, fromBucket, toBucket, allowFrozen)
    if not fromAccount or not toAccount or fromAccount == toAccount then return false end
    currency = UnwrittenChroniclesEconomy.normalizeCurrency(currency)
    amount = UnwrittenChroniclesEconomy.normalizeAmount(amount)
    if not currency or not amount then return false end
    local allowed, frozenMessage = UnwrittenChroniclesEconomy.canMoveFunds(fromAccount, toAccount, allowFrozen)
    if not allowed then return false, nil, nil, frozenMessage end
    fromBucket = UnwrittenChroniclesEconomy.resolveBucket(fromAccount, fromBucket)
    toBucket = UnwrittenChroniclesEconomy.resolveBucket(toAccount, toBucket)
    if not UnwrittenChroniclesEconomy.takeAccountBalance(fromAccount, currency, amount, fromBucket) then
        return false, fromBucket, toBucket, "Insufficient funds"
    end
    if not UnwrittenChroniclesEconomy.addAccountBalance(toAccount, currency, amount, toBucket) then
        UnwrittenChroniclesEconomy.addAccountBalance(fromAccount, currency, amount, fromBucket)
        return false, fromBucket, toBucket, "Transaction failed"
    end
    return true, fromBucket, toBucket
end

function UnwrittenChroniclesEconomy.findWallet(inv, itemId, requireMoney)
    if not inv or not inv.getItems then return nil end
    local items = inv:getItems()
    for int = 0, items:size() - 1 do
        local item = items:get(int)
        if UnwrittenChroniclesEconomy.isWallet(item) and (not itemId or tostring(item:getID()) == tostring(itemId)) then
            local wallet = UnwrittenChroniclesEconomy.getWalletData(item)
            if not requireMoney or UnwrittenChroniclesEconomy.hasMoney(wallet) then return item, wallet end
        end
    end
    return nil
end

function UnwrittenChroniclesEconomy.findCoin(inv, itemId, requireMoney)
    if not inv or not inv.getItems then return nil end
    local items = inv:getItems()
    for int = 0, items:size() - 1 do
        local item = items:get(int)
        if UnwrittenChroniclesEconomy.isCoin(item) and (not itemId or tostring(item:getID()) == tostring(itemId)) then
            local coin = UnwrittenChroniclesEconomy.getWalletData(item)
            if not requireMoney or UnwrittenChroniclesEconomy.hasMoney(coin) then return item, coin end
        end
    end
    return nil
end

-- one coin per carrier: collapse any extras into the first one before returning it
function UnwrittenChroniclesEconomy.makeCoin(pl)
    local inv = pl:getInventory()
    local item, coin = UnwrittenChroniclesEconomy.findCoin(inv, nil, false)
    if not item then
        item = inv:AddItem("UnwrittenChroniclesZ.UnbuxCoin")
        if item then
            if item.SynchSpawn then item:SynchSpawn() end
            sendAddItemToContainer(inv, item)
        end
        return item, item and UnwrittenChroniclesEconomy.getWalletData(item) or nil
    end
    local items = inv:getItems()
    for int = items:size() - 1, 0, -1 do
        local other = items:get(int)
        if UnwrittenChroniclesEconomy.isCoin(other) and tostring(other:getID()) ~= tostring(item:getID()) then
            local data = UnwrittenChroniclesEconomy.getWalletData(other)
            for _, currency in ipairs({ "unbux", "survivorvoucher" }) do
                local amount = UnwrittenChroniclesEconomy.getBalance(data, currency)
                if amount > 0 then UnwrittenChroniclesEconomy.addBalance(coin, currency, amount) end
            end
            inv:Remove(other)
            sendRemoveItemFromContainer(inv, other)
        end
    end
    return item, coin
end

function UnwrittenChroniclesEconomy.migrateLegacyPlayerData(pl)
    if not pl or not pl.getModData then return end
    local md = pl:getModData()
    local legacy = md[UnwrittenChroniclesEconomy.playerKey]
    if type(legacy) ~= "table" then return end
    local account = UnwrittenChroniclesEconomy.getPersonalAccount(pl:getUsername(), true)
    local unbux = UnwrittenChroniclesEconomy.getBalance(legacy, "unbux")
    local survivorvoucher = UnwrittenChroniclesEconomy.getBalance(legacy, "survivorvoucher")
    if account and (unbux > 0 or survivorvoucher > 0) then
        local moved = true
        if unbux > 0 then moved = UnwrittenChroniclesEconomy.addAccountBalance(account, "unbux", unbux, "onhand") end
        if moved and survivorvoucher > 0 then
            moved = UnwrittenChroniclesEconomy.addAccountBalance(account, "survivorvoucher", survivorvoucher, "onhand")
        end
        if moved then
            UnwrittenChroniclesEconomy.record(pl, "migrated carried funds", "mixed", unbux + survivorvoucher,
                pl:getUsername(), pl:getUsername(), "legacy carried balance", { accountId = account.id, bucket = "onhand" })
            md[UnwrittenChroniclesEconomy.playerKey] = nil
        end
    else
        if unbux <= 0 and survivorvoucher <= 0 then
            md[UnwrittenChroniclesEconomy.playerKey] = nil
        end
    end
    UnwrittenChroniclesEconomy.syncPlayerData(pl)
end

function UnwrittenChroniclesEconomy.sendState(pl, message, extra, asPlayer)
    UnwrittenChroniclesEconomy.migrateLegacyPlayerData(pl)
    local user = pl:getUsername()
    local isAdm = UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) or false
    if asPlayer == true then isAdm = false end
    local store = UnwrittenChroniclesEconomy.getStore()
    local personal = UnwrittenChroniclesEconomy.getPersonalAccount(user, true)
    if personal and getSteamModeActive and getSteamModeActive() then
        personal.steamid = UnwrittenChroniclesEconomy.getSteamIdOrUser(pl)
    end
    local merchants = {}
    local myShops = {}
    for _, merchant in ipairs(UnwrittenChroniclesEconomy.getPlayerMerchants(user)) do
        local view = UnwrittenChroniclesEconomy.getMerchantManagementView(merchant)
        if view then
            view.listings = UnwrittenChroniclesEconomy.getMerchantListingViews(merchant, true)
            merchants[#merchants + 1] = view
            local square = UnwrittenChroniclesEconomy.normalizeSquare(merchant.x, merchant.y, merchant.z)
            myShops[#myShops + 1] = {
                kind = "store",
                id = view.id,
                title = view.title or view.owner or view.id,
                owner = view.owner,
                zoneId = view.zoneId,
                x = square and math.floor(tonumber(merchant.x) or 0) or nil,
                y = square and math.floor(tonumber(merchant.y) or 0) or nil,
                z = square and math.floor(tonumber(merchant.z) or 0) or nil,
                status = view.status,
                statusLabel = view.statusLabel,
                suspended = view.suspended,
                closed = view.closed,
                expired = view.status == "expired",
                archived = view.archived == true,
            }
        end
    end
    local market = {
        playerListings = {},
        taxDefault = UnwrittenChroniclesEconomy.getPlayerShopTaxPercent(),
    }
    local zone = UnwrittenChroniclesEconomy.getTradeZone(pl)
    if zone and zone.id then
        local zoneRecord = UnwrittenChroniclesEconomy.registerZone(zone.id, zone.name, zone.features and zone.features.isTrade == true)
        local trade = zoneRecord.tradeAccountId and store.accounts[zoneRecord.tradeAccountId] or nil
        local finance = zoneRecord.financeAccountId and store.accounts[zoneRecord.financeAccountId] or nil
        market.tradeZoneId = zoneRecord.id
        market.tradeZoneTitle = zoneRecord.name
        market.trade = trade and UnwrittenChroniclesEconomy.getTradePublicView(trade) or nil
        market.finance = finance and UnwrittenChroniclesEconomy.getFinancePublicView(finance) or nil
        market.zoneOwner = zoneRecord.owner
        market.zoneOwnerType = zoneRecord.ownerType
        market.merchantDailyFee = UnwrittenChroniclesEconomy.getMerchantDailyFee(trade or zoneRecord)
        market.merchantFeeCurrency = UnwrittenChroniclesEconomy.getMerchantFeeCurrency(trade or zoneRecord)
        market.marts = UnwrittenChroniclesEconomy.getZoneMartViews(zoneRecord.id)
        market.canManage = trade and UnwrittenChroniclesEconomy.managesTradeAccount(pl, trade, isAdm) or false
        market.leaseDays = trade and UnwrittenChroniclesEconomy.getMerchantLeaseDays(trade) or nil
        market.playerListings = UnwrittenChroniclesEconomy.getPlayerListingsForZone(zoneRecord.id)
        if market.canManage then
            market.managedMerchants = UnwrittenChroniclesEconomy.getZoneMerchantViews(zoneRecord.id)
            market.managedListings = UnwrittenChroniclesEconomy.getPlayerListingsForZone(zoneRecord.id, true)
        end
    end
    local managedZones = {}
    for _, account in pairs(store.accounts) do
        if account.type == "trade" and account.archived ~= true and UnwrittenChroniclesEconomy.managesTradeAccount(pl, account, isAdm) then
            local view = UnwrittenChroniclesEconomy.getTradePublicView(account, true)
            if view then
                view.managedMerchants = UnwrittenChroniclesEconomy.getZoneMerchantViews(account.zoneId)
                view.managedListings = UnwrittenChroniclesEconomy.getPlayerListingsForZone(account.zoneId, true)
                managedZones[#managedZones + 1] = view
            end
        end
    end
    table.sort(managedZones, function(a, b)
        return tostring(a.title or a.zoneId) < tostring(b.title or b.zoneId)
    end)
    market.managedZones = managedZones
    local payload = {
        personal = personal,
        merchants = merchants,
        addressBook = UnwrittenChroniclesEconomy.getAddressBookView(user),
        accounts = isAdm and store.accounts or nil,
        zones = isAdm and store.zones or nil,
        orphanedPlayerListings = isAdm and store.orphanedPlayerListings or nil,
        marts = isAdm and store.marts or nil,
        myShops = myShops,
        shops = UnwrittenChroniclesEconomy.getPublicShops(store),
        market = market,
        message = message,
    }
    if type(extra) == "table" then
        for key, value in pairs(extra) do payload[key] = value end
    end
    sendServerCommand(pl, UnwrittenChroniclesEconomy.module, "state", payload)
end

function UnwrittenChroniclesEconomy.sendStateToAll(sourcePl, message, extra, asPlayer)
    local players = getOnlinePlayers()
    for int = 0, players:size() - 1 do
        local pl = players:get(int)
        if pl == sourcePl then UnwrittenChroniclesEconomy.sendState(pl, message, extra, asPlayer)
        else UnwrittenChroniclesEconomy.sendState(pl, nil, nil, nil) end
    end
end

function UnwrittenChroniclesEconomy.syncPlayerData(pl)
    if pl and pl.transmitModData then pl:transmitModData() end
end

function UnwrittenChroniclesEconomy.movePlayerAccount(pl, currency, amount, toDigital)
    currency = UnwrittenChroniclesEconomy.normalizeCurrency(currency)
    amount = UnwrittenChroniclesEconomy.normalizeAmount(amount)
    local account = UnwrittenChroniclesEconomy.getPersonalAccount(pl:getUsername(), true)
    if not currency or not amount or not account then return false, "Invalid amount or currency" end
    if UnwrittenChroniclesEconomy.isAccountFrozen(account) then
        return false, "Your account is frozen; transaction cancelled."
    end
    local fromBucket = toDigital and "onhand" or "digital"
    local toBucket = toDigital and "digital" or "onhand"
    if not UnwrittenChroniclesEconomy.takeAccountBalance(account, currency, amount, fromBucket) then
        return false, "Insufficient funds"
    end
    if not UnwrittenChroniclesEconomy.addAccountBalance(account, currency, amount, toBucket) then
        UnwrittenChroniclesEconomy.addAccountBalance(account, currency, amount, fromBucket)
        return false, "Transaction failed"
    end
    return true
end

function UnwrittenChroniclesEconomy.removeItems(inv, fullType, amount)
    local found = {}
    local items = inv:getItems()
    for int = items:size() - 1, 0, -1 do
        local item = items:get(int)
        if item:getFullType() == fullType then found[#found + 1] = item end
        if #found >= amount then break end
    end
    if #found < amount then return false end
    for _, item in ipairs(found) do
        inv:Remove(item)
        sendRemoveItemFromContainer(inv, item)
    end
    return true
end

function UnwrittenChroniclesEconomy.resolveAccountArg(accountId, username)
    local account = accountId and UnwrittenChroniclesEconomy.getAccountById(accountId) or nil
    if account then return account end
    if username then
        return UnwrittenChroniclesEconomy.getPersonalAccount(username, false)
    end
    return nil
end

function UnwrittenChroniclesEconomy.deleteAccount(accountId)
    accountId = tostring(accountId or "")
    local store = UnwrittenChroniclesEconomy.getStore()
    local account = store.accounts[accountId]
    if not account then return false, "Account not found" end
    if accountId == UnwrittenChroniclesEconomy.serverAccountId then return false, "Server account cannot be deleted" end
    if account.type == "personal" then
        for key, id in pairs(store.personalIndex or {}) do
            if id == accountId then
                store.personalIndex[key] = nil
                break
            end
        end
    elseif account.type == "merchant" then
        for _, listing in ipairs(account.listings or {}) do
            store.orphanedPlayerListings[#store.orphanedPlayerListings + 1] = listing
        end
        for key, id in pairs(store.merchantIndex or {}) do
            if id == accountId then store.merchantIndex[key] = nil end
        end
    elseif account.type == "trade" then
        local zone = store.zones[account.zoneId]
        if zone and zone.tradeAccountId == accountId then zone.tradeAccountId = nil end
        for _, merchant in pairs(store.accounts) do
            if merchant.taxRoute == accountId then merchant.taxRoute = UnwrittenChroniclesEconomy.serverAccountId end
        end
    elseif account.type == "finance" then
        local zone = store.zones[account.zoneId]
        if zone and zone.financeAccountId == accountId then
            return false, "Finance accounts cannot be deleted while attached to a zone"
        end
    end
    store.accounts[accountId] = nil
    return true, "Account removed"
end

function UnwrittenChroniclesEconomy.createAccountOfType(accountType, owner, zoneId, name)
    local store = UnwrittenChroniclesEconomy.getStore()
    owner = UnwrittenChroniclesEconomy.normalizeUsername(owner)
    zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    name = tostring(name or ""):match("^%s*(.-)%s*$")
    if accountType == "personal" then
        if not owner then return nil, "Username is required" end
        local account = UnwrittenChroniclesEconomy.getPersonalAccount(owner, true)
        if not account then return nil, "Account could not be created" end
        return account, "Personal account " .. account.id .. " ready for " .. owner
    elseif accountType == "merchant" then
        if not owner then return nil, "Username is required" end
        local zone = zoneId and store.zones[zoneId] or nil
        if not zone or zone.isTrade ~= true then return nil, "A trade zone is required" end
        local account = UnwrittenChroniclesEconomy.getMerchantAccount(zoneId, owner, true)
        if not account then return nil, "Account could not be created" end
        account.zoneName = zone.name or zoneId
        account.archived = nil
        account.suspended = nil
        return account, "Merchant account ready for " .. owner .. " in " .. tostring(account.zoneName)
    elseif accountType == "trade" then
        local zone = zoneId and store.zones[zoneId] or nil
        if not zone or zone.isTrade ~= true then return nil, "A trade zone is required" end
        local id = UnwrittenChroniclesEconomy.ensureTradeAccount(zoneId, zone.name)
        zone.tradeAccountId = id
        local account = id and store.accounts[id] or nil
        if not account then return nil, "Account could not be created" end
        account.archived = nil
        return account, "Trade account ready for " .. tostring(zone.name or zoneId)
    end
    if name == "" then name = owner end
    if not name or name == "" then return nil, "Account name is required" end
    local id = UnwrittenChroniclesEconomy.generateAccountId(store)
    if not id then return nil, "Account could not be created" end
    local account = {
        id = id,
        type = "custom",
        owner = name,
        name = name,
        balances = { unbux = 0, survivorvoucher = 0 },
        createdAt = os.time(),
    }
    store.accounts[id] = account
    return account, "Created custom account " .. id
end

function UnwrittenChroniclesEconomy.onClientCommand(module, command, pl, args)
    if module ~= UnwrittenChroniclesEconomy.module or not pl then return end
    if not UnwrittenChroniclesEconomy.isEnabled() then return end
    args = args or {}
    local ctx = {
        command = command,
        pl = pl,
        args = args,
        user = pl:getUsername(),
        currency = UnwrittenChroniclesEconomy.normalizeCurrency(args.currency),
        amount = UnwrittenChroniclesEconomy.normalizeAmount(args.amount),
        listingPrice = UnwrittenChroniclesEconomy.normalizeListingPrice(args.amount),
        isAdm = UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) or false,
        asPlayer = args.asPlayer == true,
    }
    if (command == "marketBuy" or command == "marketSell" or command == "playerShopPost" or
        command == "playerShopBuy" or command == "playerShopPrice") and not UnwrittenChroniclesEconomy.canUsePlayerEconomy(pl) then
        if command == "playerShopBuy" and args.source == "drag" then
            ctx.purchaseResult = { ok = false, listingId = args.listingId,
                message = "UnwrittenChroniclesMart is only available in a Trade Zone" }
        end
        UnwrittenChroniclesEconomy.sendState(pl, "UnwrittenChroniclesMart is only available in a Trade Zone",
            { purchase = ctx.purchaseResult }, args.asPlayer == true)
        return
    end
    if UnwrittenChroniclesEconomy.handleLedgerCommand(ctx) then return end
    if command == "requestState" then
        UnwrittenChroniclesEconomy.sendState(pl, nil, nil, args.asPlayer == true)
        return
    elseif command == "requestShop" then
        UnwrittenChroniclesEconomy.sendShopState(pl, args.kind, args.id, args.asPlayer == true)
        return
    end
    local handled = false
    for _, handler in ipairs(UnwrittenChroniclesEconomy.commandGroups) do
        if handler(ctx) then
            handled = true
            break
        end
    end
    if ctx.stop then return end
    if not handled then return end
    UnwrittenChroniclesEconomy.transmit()
    local extra = nil
    if ctx.purchaseResult then extra = extra or {}; extra.purchase = ctx.purchaseResult end
    if ctx.shopResult then extra = extra or {}; extra.shopRequest = ctx.shopResult end
    if ctx.payConfirm then extra = extra or {}; extra.payConfirm = ctx.payConfirm end
    if ctx.syncAll then UnwrittenChroniclesEconomy.sendStateToAll(pl, ctx.message, extra, ctx.asPlayer)
    else UnwrittenChroniclesEconomy.sendState(pl, ctx.message or "Transaction rejected", extra, ctx.asPlayer) end
end
Events.OnClientCommand.Remove(UnwrittenChroniclesEconomy.onClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesEconomy.onClientCommand)

function UnwrittenChroniclesEconomy.handleLedgerCommand(ctx)
    local pl, args, user, isAdm = ctx.pl, ctx.args, ctx.user, ctx.isAdm
    local command = ctx.command
    if command == "ledgerDays" then
        if isAdm then
            sendServerCommand(pl, UnwrittenChroniclesEconomy.module, "ledgerDays",
                { days = UnwrittenChroniclesEconomy.getLedgerDays() })
        end
        return true
    elseif command == "ledgerPage" then
        if isAdm then
            sendServerCommand(pl, UnwrittenChroniclesEconomy.module, "ledgerPage",
                UnwrittenChroniclesEconomy.getLedgerPage(args.day, args.page, 20))
        end
        return true
    elseif command == "ledgerMine" then
        local scope = args.accountId and tostring(args.accountId) or nil
        sendServerCommand(pl, UnwrittenChroniclesEconomy.module, "ledgerMine",
            UnwrittenChroniclesEconomy.getPlayerLedgerRows(user, scope, 200, isAdm))
        return true
    end
    return false
end

function UnwrittenChroniclesEconomy.handleStoreCommand(ctx)
    local pl, args, user, isAdm = ctx.pl, ctx.args, ctx.user, ctx.isAdm
    local message, syncAll = ctx.message, ctx.syncAll
    local shopResult = ctx.shopResult
    local command = ctx.command
    if command == "registerStore" then
        local sx, sy, sz = UnwrittenChroniclesEconomy.normalizeSquare(args.x, args.y, args.z)
        if not sx then
            message = "Invalid square"
        elseif not UnwrittenChroniclesEconomy.isPlayerNearSquare(pl, sx, sy, sz) then
            message = "Stand at the square to register your merchant store"
        else
            local zone = UnwrittenChroniclesEconomy.getSquareTradeZone(sx, sy, sz)
            if not zone then
                message = "Merchant stores can only be registered inside a Trade Zone"
            else
                local zoneRecord = UnwrittenChroniclesEconomy.registerZone(zone.id, zone.name, true)
                local existing = UnwrittenChroniclesEconomy.getMerchantAccount(zoneRecord.id, user, false)
                local merchant = UnwrittenChroniclesEconomy.getMerchantAtSquare(sx, sy, sz, user, true, zoneRecord.id)
                if not merchant then
                    message = "Could not register the merchant store"
                else
                    local reopened = (existing and existing.archived == true) or false
                    merchant.archived = nil
                    merchant.zoneId = zoneRecord.id
                    merchant.zoneName = zoneRecord.name
                    merchant.x, merchant.y, merchant.z = sx, sy, sz
                    merchant.unplaced = nil
                    if not merchant.taxRoute or not UnwrittenChroniclesEconomy.getStore().accounts[merchant.taxRoute] then
                        merchant.taxRoute = zoneRecord.tradeAccountId or UnwrittenChroniclesEconomy.serverAccountId
                    end
                    local merchantTrade = UnwrittenChroniclesEconomy.getMerchantZoneTrade(merchant)
                    local leaseDays = UnwrittenChroniclesEconomy.getMerchantLeaseDays(merchantTrade)
                    local feeDue = UnwrittenChroniclesEconomy.getMerchantFeeQuote(merchant, leaseDays)
                    local registered = true
                    local registrationMessage = "Merchant store registered"
                    if (not existing or reopened) and leaseDays > 0 then
                        local chargePaid, chargeMessage, due, feeCurrency, feeTarget = true, nil, 0
                        if feeDue > 0 then
                            chargePaid, chargeMessage, due, feeCurrency, feeTarget =
                                UnwrittenChroniclesEconomy.payMerchantLeaseFee(merchant, leaseDays)
                        end
                        if chargePaid then
                            UnwrittenChroniclesEconomy.grantMerchantLease(merchant, leaseDays)
                            if due > 0 then
                                UnwrittenChroniclesEconomy.record(pl, "merchant lease paid", feeCurrency or "unbux", due, user,
                                    feeTarget and feeTarget.id or merchant.id, tostring(leaseDays) .. " days", {
                                        accountId = merchant.id,
                                        counterpartyId = feeTarget and feeTarget.id or nil,
                                        zoneId = merchant.zoneId,
                                        note = tostring(leaseDays) .. " days",
                                    })
                            end
                        else
                            if existing then
                                merchant.archived = true
                            else
                                UnwrittenChroniclesEconomy.deleteAccount(merchant.id)
                            end
                            registered = false
                            registrationMessage = chargeMessage
                        end
                    elseif not existing or reopened then
                        UnwrittenChroniclesEconomy.grantMerchantLease(merchant, 0)
                    elseif UnwrittenChroniclesEconomy.isMerchantExpired(merchant) and leaseDays > 0 then
                        local renewed, leaseMessage, paidAmount, paidCurrency, paidTo =
                            UnwrittenChroniclesEconomy.renewMerchantLease(merchant, leaseDays)
                        if renewed then
                            if paidAmount and paidAmount > 0 then
                                UnwrittenChroniclesEconomy.record(pl, "merchant lease paid", paidCurrency or "unbux",
                                    paidAmount, user, paidTo and paidTo.id or merchant.id,
                                    tostring(leaseDays) .. " days", {
                                        accountId = merchant.id,
                                        counterpartyId = paidTo and paidTo.id or nil,
                                        zoneId = merchant.zoneId,
                                        note = tostring(leaseDays) .. " days",
                                    })
                            end
                        else
                            registrationMessage = leaseMessage
                        end
                    end
                    message = registrationMessage
                    if registered then
                        shopResult = { kind = "store", id = merchant.id }
                        UnwrittenChroniclesEconomy.record(pl, "merchant store registered", "mixed", 0, user, merchant.id,
                            tostring(merchant.title or ""), { accountId = merchant.id, zoneId = merchant.zoneId })
                    end
                    syncAll = true
                end
            end
        end
    elseif command == "createMart" then
        local sx, sy, sz = UnwrittenChroniclesEconomy.normalizeSquare(args.x, args.y, args.z)
        local zone = sx and UnwrittenChroniclesEconomy.getSquareTradeZone(sx, sy, sz) or nil
        local trade = zone and UnwrittenChroniclesEconomy.getTradeAccount(zone.id, true) or nil
        if not sx then
            message = "Invalid square"
        elseif not UnwrittenChroniclesEconomy.isPlayerNearSquare(pl, sx, sy, sz) then
            message = "Stand at the square to create a market"
        elseif not zone then
            message = "Markets can only be created inside a Trade Zone"
        elseif not trade or not (isAdm or UnwrittenChroniclesEconomy.canManageTradeAccount(pl, trade)) then
            message = "Only the trade zone manager can create markets here"
        else
            local zoneRecord = UnwrittenChroniclesEconomy.registerZone(zone.id, zone.name, true)
            local title = tostring(args.title or ""):match("^%s*(.-)%s*$")
            if title == "" then
                title = tostring(zoneRecord.name or "Market") .. " Market "
                    .. tostring(#UnwrittenChroniclesEconomy.getZoneMarts(zoneRecord.id) + 1)
            end
            local mart = UnwrittenChroniclesEconomy.createMartRecord(UnwrittenChroniclesEconomy.getStore(), zoneRecord.id, sx, sy, sz, title)
            if not mart then
                message = "Could not create the market"
            else
                message = "Market created: " .. tostring(mart.title)
                shopResult = { kind = "mart", id = mart.id }
                syncAll = true
                UnwrittenChroniclesEconomy.record(pl, "market created", "mixed", 0, user, trade.id, tostring(mart.title), {
                    accountId = trade.id, zoneId = mart.zoneId,
                })
            end
        end
    elseif command == "renameMart" then
        local mart = UnwrittenChroniclesEconomy.resolveMartArg(args)
        if not mart then
            message = "Market not found"
        elseif not UnwrittenChroniclesEconomy.canManageMart(pl, mart) then
            message = "Not allowed to rename this market"
        else
            local saved, titleMessage = UnwrittenChroniclesEconomy.setMartTitle(mart.id, args.title)
            message = titleMessage
            syncAll = saved
            if saved then
                local trade = UnwrittenChroniclesEconomy.getTradeAccount(mart.zoneId, false)
                UnwrittenChroniclesEconomy.record(pl, "market renamed", "mixed", 0, user, trade and trade.id or mart.id,
                    tostring(mart.title), { accountId = trade and trade.id or nil, zoneId = mart.zoneId })
            end
        end
    elseif command == "martSetCategories" then
        local mart = UnwrittenChroniclesEconomy.resolveMartArg(args)
        if not mart then
            message = "Market not found"
        elseif not UnwrittenChroniclesEconomy.canManageMart(pl, mart) then
            message = "Not allowed to change this market"
        else
            local categories = args.categories
            if type(categories) ~= "table" then
                categories = {}
                for part in string.gmatch(tostring(args.text or ""), "[^;]+") do
                    categories[#categories + 1] = part
                end
            end
            local saved, categoryMessage = UnwrittenChroniclesEconomy.setMartCategories(mart.id, categories)
            message = categoryMessage
            syncAll = saved
        end
    else
        return false
    end
    ctx.message, ctx.syncAll = message, syncAll
    ctx.shopResult = shopResult
    return true
end

function UnwrittenChroniclesEconomy.handleFundsCommand(ctx)
    local pl, args, user, isAdm = ctx.pl, ctx.args, ctx.user, ctx.isAdm
    local currency, amount = ctx.currency, ctx.amount
    local message, syncAll = ctx.message, ctx.syncAll
    local command = ctx.command
    if command == "deposit" then
        local moved, moveMessage = UnwrittenChroniclesEconomy.movePlayerAccount(pl, currency, amount, true)
        if moved then
            local personal = UnwrittenChroniclesEconomy.getPersonalAccount(user, true)
            UnwrittenChroniclesEconomy.record(pl, "deposited", currency, amount, user, user, "carried to digital", {
                accountId = personal.id, bucket = "digital",
            })
            message = "Deposited " .. amount .. " " .. currency
        else
            message = moveMessage
        end
    elseif command == "withdraw" then
        local moved, moveMessage = UnwrittenChroniclesEconomy.movePlayerAccount(pl, currency, amount, false)
        if moved then
            local personal = UnwrittenChroniclesEconomy.getPersonalAccount(user, true)
            UnwrittenChroniclesEconomy.record(pl, "withdrew", currency, amount, user, user, "digital to carried", {
                accountId = personal.id, bucket = "onhand",
            })
            message = "Withdrew " .. amount .. " " .. currency
        else
            message = moveMessage
        end
    elseif command == "transfer" then
        local store = UnwrittenChroniclesEconomy.getStore()
        local target, payError = UnwrittenChroniclesEconomy.resolvePayTarget(store, args.username)
        local personal = UnwrittenChroniclesEconomy.getPersonalAccount(user, true)
        local payText = tostring(args.username or ""):match("^%s*(.-)%s*$")
        if not personal or not target then
            message = payError or "No account is tied to that name"
        elseif not UnwrittenChroniclesEconomy.canPayAccount(target) then
            message = "That account can't receive transfers"
        elseif target.type == "merchant"
            and not UnwrittenChroniclesEconomy.isPlayerNearSquare(pl, target.x, target.y, target.z) then
            message = "You must be at that merchant's zone to send funds"
        elseif personal == target then
            message = "Cannot transfer to your own account"
        elseif not UnwrittenChroniclesEconomy.isKnownPayTarget(store, user, personal, target)
            and args.confirm ~= true then
            ctx.payConfirm = {
                text = payText,
                label = UnwrittenChroniclesEconomy.bookmarkLabel(store, {
                    via = "id", key = target.id,
                }),
            }
            message = "Sending to " .. ctx.payConfirm.label .. ". Press SEND again to confirm."
        else
            local moved, _, _, frozen = UnwrittenChroniclesEconomy.transferBetweenAccounts(
                personal, target, currency, amount, "digital", nil)
            if moved then
                UnwrittenChroniclesEconomy.record(pl, "transferred", currency, amount, user, target.owner,
                    "account transfer", {
                        accountId = personal.id,
                        counterpartyId = target.id,
                        bucket = "digital",
                    })
                message = "Sent " .. amount .. " " .. currency .. " to "
                    .. UnwrittenChroniclesEconomy.bookmarkLabel(store, { via = "id", key = target.id })
                syncAll = true
            else
                message = frozen or "Transaction rejected"
            end
        end
    elseif command == "withdrawWallet" then
        local account = UnwrittenChroniclesEconomy.getPersonalAccount(user, true)
        if UnwrittenChroniclesEconomy.isAccountFrozen(account) then
            message = "Your account is frozen; transaction cancelled."
        elseif currency and amount and UnwrittenChroniclesEconomy.getBalance(account.digital, currency) >= amount then
            local item, wallet = UnwrittenChroniclesEconomy.makeCoin(pl)
            if item and wallet and UnwrittenChroniclesEconomy.takeBalance(account.digital, currency, amount) then
                if not UnwrittenChroniclesEconomy.addBalance(wallet, currency, amount) then
                    UnwrittenChroniclesEconomy.addBalance(account.digital, currency, amount)
                    message = "Could not create a coin"
                else
                    UnwrittenChroniclesEconomy.updateWalletIcon(item)
                    syncItemModData(pl, item)
                    UnwrittenChroniclesEconomy.record(pl, "withdrew to wallet", currency, amount, user, user, tostring(item:getID()), {
                        accountId = account.id, bucket = "onhand",
                    })
                    message = "Placed " .. amount .. " " .. currency .. " in a coin"
                end
            else
                message = "Could not create a coin"
            end
        end
    elseif command == "drop" then
        local account = UnwrittenChroniclesEconomy.getPersonalAccount(user, true)
        if UnwrittenChroniclesEconomy.isAccountFrozen(account) then
            message = "Your account is frozen; transaction cancelled."
        elseif currency and amount and UnwrittenChroniclesEconomy.getBalance(account.onhand, currency) >= amount then
            local item, wallet = UnwrittenChroniclesEconomy.makeCoin(pl)
            if item and wallet and UnwrittenChroniclesEconomy.takeBalance(account.onhand, currency, amount) then
                if not UnwrittenChroniclesEconomy.addBalance(wallet, currency, amount) then
                    UnwrittenChroniclesEconomy.addBalance(account.onhand, currency, amount)
                    message = "Could not create a coin"
                else
                    UnwrittenChroniclesEconomy.updateWalletIcon(item)
                    syncItemModData(pl, item)
                    UnwrittenChroniclesEconomy.record(pl, "withdrew to wallet", currency, amount, user, user, tostring(item:getID()), {
                        accountId = account.id, bucket = "onhand",
                    })
                    message = "Dropped " .. amount .. " " .. currency .. " into a coin"
                end
            else
                message = "Could not create a coin"
            end
        end
    elseif command == "pillage" then
        local item, wallet = UnwrittenChroniclesEconomy.findWallet(pl:getInventory(), args.itemId, true)
        local personal = UnwrittenChroniclesEconomy.getPersonalAccount(user, true)
        if UnwrittenChroniclesEconomy.isAccountFrozen(personal) then
            message = "Your account is frozen; transaction cancelled."
        elseif item and wallet then
            local unbux = UnwrittenChroniclesEconomy.getBalance(wallet, "unbux")
            local survivorvoucher = UnwrittenChroniclesEconomy.getBalance(wallet, "survivorvoucher")
            local movedJim = unbux <= 0 or UnwrittenChroniclesEconomy.addAccountBalance(personal, "unbux", unbux, "onhand")
            local movedPar = survivorvoucher <= 0 or UnwrittenChroniclesEconomy.addAccountBalance(personal, "survivorvoucher", survivorvoucher, "onhand")
            if movedJim and movedPar then
                UnwrittenChroniclesEconomy.setBalances(wallet, 0, 0)
                UnwrittenChroniclesEconomy.updateWalletIcon(item)
                syncItemModData(pl, item)
                UnwrittenChroniclesEconomy.record(pl, "pillaged wallet", "mixed", unbux + survivorvoucher, "wallet", user,
                    tostring(unbux) .. " Unbuxes, " .. tostring(survivorvoucher) .. " SurvivorVoucher", {
                        accountId = personal.id, bucket = "onhand",
                    })
                sendServerCommand(pl, UnwrittenChroniclesEconomy.module, "say", { message = "I pillaged " .. unbux .. " Unbuxes and " .. survivorvoucher .. " SurvivorVoucher." })
                message = "Wallet pillaged"
            else
                if movedJim and unbux > 0 then
                    UnwrittenChroniclesEconomy.takeAccountBalance(personal, "unbux", unbux, "onhand")
                end
                if movedPar and survivorvoucher > 0 then
                    UnwrittenChroniclesEconomy.takeAccountBalance(personal, "survivorvoucher", survivorvoucher, "onhand")
                end
                message = "Your account could not receive the funds"
            end
        end
    elseif command == "merchantCollect" then
        local collected, collectMessage = UnwrittenChroniclesEconomy.collectMerchantEarnings(pl, args.merchantId)
        if collected and (collected.unbux > 0 or collected.survivorvoucher > 0) then
            message = "Collected " .. collected.unbux .. " Unbuxes and " .. collected.survivorvoucher
                .. " SurvivorVoucher to on-hand"
        elseif collected == false then
            message = collectMessage
        else
            message = "No merchant earnings to collect"
        end
    else
        return false
    end
    ctx.message, ctx.syncAll = message, syncAll
    return true
end

function UnwrittenChroniclesEconomy.handleZoneCommand(ctx)
    local pl, args, user, isAdm = ctx.pl, ctx.args, ctx.user, ctx.isAdm
    local message, syncAll = ctx.message, ctx.syncAll
    local command = ctx.command
    if command == "tradeSetTitle" then
        local trade = UnwrittenChroniclesEconomy.getTradeAccount(args.zoneId, false)
        if not trade then
            message = "Trade account not found"
        elseif not UnwrittenChroniclesEconomy.canManageTradeAccount(pl, trade) then
            message = "Not allowed to rename this trade account"
        else
            local saved, titleMessage = UnwrittenChroniclesEconomy.setTradeTitle(args.zoneId, args.title)
            message = titleMessage
            syncAll = saved
            if saved then
                UnwrittenChroniclesEconomy.record(pl, "trade renamed", "mixed", 0, user, trade.id, tostring(trade.title), {
                    accountId = trade.id, zoneId = trade.zoneId,
                })
            end
        end
    elseif command == "tradeSetTax" then
        local trade = UnwrittenChroniclesEconomy.getTradeAccount(args.zoneId, false)
        if not trade then
            message = "Trade account not found"
        elseif not UnwrittenChroniclesEconomy.canManageTradeAccount(pl, trade) then
            message = "Not allowed to change this trade tax"
        else
            local saved, taxMessage = UnwrittenChroniclesEconomy.setTradeTax(args.zoneId, args.percent)
            message = taxMessage
            syncAll = saved
            if saved then
                UnwrittenChroniclesEconomy.record(pl, "trade tax set", "mixed", 0, user, trade.id, tostring(trade.tradeTax) .. "%", {
                    accountId = trade.id, zoneId = trade.zoneId,
                })
            end
        end
    elseif command == "tradeSetLeaseDays" then
        local trade = UnwrittenChroniclesEconomy.getTradeAccount(args.zoneId, false)
        local days = UnwrittenChroniclesEconomy.normalizeMerchantLeaseDays(args.days)
        if not trade then
            message = "Trade account not found"
        elseif not UnwrittenChroniclesEconomy.canManageTradeAccount(pl, trade) then
            message = "Not allowed to change this merchant lease"
        elseif days == nil then
            message = "Invalid lease days"
        else
            local count = UnwrittenChroniclesEconomy.setTradeLeaseDays(trade, days)
            message = days == 0 and "Merchant leases disabled for this zone"
                or "Merchant lease set to " .. tostring(days) .. " days for " .. tostring(count) .. " merchants"
            syncAll = true
            UnwrittenChroniclesEconomy.record(pl, "trade lease set", "mixed", 0, user, trade.id,
                tostring(days) .. " days", { accountId = trade.id, zoneId = trade.zoneId })
        end
    elseif command == "zoneSetDailyFee" then
        local zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(args.zoneId)
        local store = UnwrittenChroniclesEconomy.getStore()
        local zone = zoneId and store.zones[zoneId] or nil
        local trade = zone and UnwrittenChroniclesEconomy.getTradeAccount(zone.id, false) or nil
        local dailyFee = UnwrittenChroniclesEconomy.normalizeMerchantDailyFee(args.fee)
        local feeCurrency = UnwrittenChroniclesEconomy.normalizeMerchantFeeCurrency(args.currency)
        if not zone or not trade then
            message = "Trade zone not found"
        elseif not UnwrittenChroniclesEconomy.isZoneOwner(pl, trade) then
            message = "Only the zone owner can change merchant fees"
        elseif dailyFee == nil then
            message = "Invalid daily fee"
        elseif not feeCurrency then
            message = "Invalid fee currency"
        else
            zone.merchantDailyFee = dailyFee
            zone.merchantFeeCurrency = feeCurrency
            UnwrittenChroniclesEconomy.syncZoneOwnership(store, zone, zone.owner)
            message = "Merchant fee set to " .. tostring(dailyFee) .. " " .. feeCurrency .. " per day"
            syncAll = true
            UnwrittenChroniclesEconomy.record(pl, "zone daily fee set", feeCurrency, dailyFee, zone.owner, trade.id,
                tostring(dailyFee) .. " per day", {
                    accountId = trade.id, zoneId = zone.id,
                    note = tostring(dailyFee) .. " " .. tostring(feeCurrency),
                })
        end
    elseif command == "zoneSetOwner" then
        local zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(args.zoneId)
        local store = UnwrittenChroniclesEconomy.getStore()
        local zone = zoneId and store.zones[zoneId] or nil
        local owner = tostring(args.owner or ""):match("^%s*(.-)%s*$")
        if not isAdm then
            message = "Only admins can reassign zone ownership"
        elseif not zone or not zone.tradeAccountId then
            message = "Trade zone not found"
        elseif owner == "" then
            message = "Invalid owner"
        else
            local ownerName, ownerType = UnwrittenChroniclesEconomy.syncZoneOwnership(store, zone, owner)
            message = ownerType == "server" and "Zone owner reset to the server account"
                or ("Zone owner set to " .. tostring(ownerName))
            syncAll = true
            UnwrittenChroniclesEconomy.record(pl, "zone owner set", "mixed", 0, user, zone.tradeAccountId, tostring(ownerName), {
                accountId = zone.tradeAccountId, zoneId = zone.id,
            })
        end
    elseif command == "zoneSweep" then
        local trade = UnwrittenChroniclesEconomy.getTradeAccount(args.zoneId, false)
        local finance = trade and UnwrittenChroniclesEconomy.getZoneFinanceAccount(trade.zoneId, true) or nil
        if not trade then
            message = "Trade zone not found"
        elseif not finance then
            message = "Finance account not found"
        elseif not UnwrittenChroniclesEconomy.isZoneOwner(pl, trade) then
            message = "Only the zone owner can sweep the treasury"
        else
            local allowed, frozenMessage = UnwrittenChroniclesEconomy.canMoveFunds(trade, finance, isAdm)
            if not allowed then
                message = frozenMessage
            else
                local moved = 0
                for _, cur in ipairs({ "unbux", "survivorvoucher" }) do
                    local balance = UnwrittenChroniclesEconomy.getBalance(trade.digital, cur)
                    if balance > 0 and UnwrittenChroniclesEconomy.takeAccountBalance(trade, cur, balance, "digital") then
                        if UnwrittenChroniclesEconomy.addAccountBalance(finance, cur, balance, "digital") then
                            moved = moved + 1
                            UnwrittenChroniclesEconomy.record(pl, "treasury sweep", cur, balance, trade.id, finance.id,
                                "treasury to finance", {
                                    accountId = trade.id,
                                    counterpartyId = finance.id,
                                    zoneId = trade.zoneId,
                                    bucket = "digital",
                                })
                        else
                            UnwrittenChroniclesEconomy.addAccountBalance(trade, cur, balance, "digital")
                        end
                    end
                end
                message = moved > 0 and "Treasury swept to finance" or "Treasury is empty"
                syncAll = true
            end
        end
    else
        return false
    end
    ctx.message, ctx.syncAll = message, syncAll
    return true
end

function UnwrittenChroniclesEconomy.handleFinanceCommand(ctx)
    local pl, args, user, isAdm = ctx.pl, ctx.args, ctx.user, ctx.isAdm
    local currency, amount = ctx.currency, ctx.amount
    local message, syncAll = ctx.message, ctx.syncAll
    local command = ctx.command
    if command == "financeWithdraw" then
        local finance = UnwrittenChroniclesEconomy.getZoneFinanceAccount(args.zoneId, false)
        if not finance then
            message = "Finance account not found"
        elseif not UnwrittenChroniclesEconomy.canManageFinanceAccount(pl, finance) then
            message = "Not allowed to withdraw from this finance account"
        elseif not currency or not amount then
            message = "Invalid amount or currency"
        else
            local personal = UnwrittenChroniclesEconomy.getPersonalAccount(user, true)
            local moved, _, _, transferMessage =
                UnwrittenChroniclesEconomy.transferBetweenAccounts(finance, personal, currency, amount, "digital", "digital", isAdm)
            if moved then
                UnwrittenChroniclesEconomy.record(pl, "finance withdrawal", currency, amount, finance.id, personal.id,
                    "finance to personal", {
                        accountId = finance.id, counterpartyId = personal.id, zoneId = finance.zoneId, bucket = "digital",
                    })
                message = "Withdrew " .. amount .. " " .. currency .. " from the finance account"
                syncAll = true
            else
                message = transferMessage or "Finance account has insufficient funds"
            end
        end
    elseif command == "financeTransfer" then
        local finance = UnwrittenChroniclesEconomy.getZoneFinanceAccount(args.zoneId, false)
        local target = args.targetAccountId and UnwrittenChroniclesEconomy.getAccountById(args.targetAccountId) or nil
        if not target and args.targetUser then
            target = UnwrittenChroniclesEconomy.getPersonalAccount(args.targetUser, false)
        end
        if not finance then
            message = "Finance account not found"
        elseif not UnwrittenChroniclesEconomy.canManageFinanceAccount(pl, finance) then
            message = "Not allowed to transfer from this finance account"
        elseif not target or target == finance or not currency or not amount then
            message = "Invalid transfer target or amount"
        else
            local moved, _, _, transferMessage =
                UnwrittenChroniclesEconomy.transferBetweenAccounts(finance, target, currency, amount, "digital", nil, isAdm)
            if moved then
                UnwrittenChroniclesEconomy.record(pl, "finance transfer", currency, amount, finance.id, target.id,
                    "finance account transfer", {
                        accountId = finance.id, counterpartyId = target.id, zoneId = finance.zoneId, bucket = "digital",
                    })
                message = "Transferred " .. amount .. " " .. currency .. " from the finance account"
                syncAll = true
            else
                message = transferMessage or "Finance account has insufficient funds"
            end
        end
    else
        return false
    end
    ctx.message, ctx.syncAll = message, syncAll
    return true
end

function UnwrittenChroniclesEconomy.handleMerchantCommand(ctx)
    local pl, args, user, isAdm = ctx.pl, ctx.args, ctx.user, ctx.isAdm
    local currency, amount = ctx.currency, ctx.amount
    local message, syncAll = ctx.message, ctx.syncAll
    local command = ctx.command
    if command == "merchantSuspend" then
        local account = UnwrittenChroniclesEconomy.getAccountById(args.accountId)
        if not account or account.type ~= "merchant" then
            message = "Merchant account not found"
        else
            local trade = UnwrittenChroniclesEconomy.getMerchantZoneTrade(account)
            if not isAdm and not (trade and UnwrittenChroniclesEconomy.isZoneOwner(pl, trade)) then
                message = "Only the zone owner can suspend merchant stores"
            else
                local suspended = args.suspended == true
                local changed, suspendMessage =
                    UnwrittenChroniclesEconomy.setMerchantSuspended(account, suspended, pl, args.reason)
                message = suspendMessage
                syncAll = changed
                if changed then
                    UnwrittenChroniclesEconomy.record(pl, "merchant " .. (suspended and "suspended" or "resumed"), "mixed", 0,
                        user, account.id, tostring(account.title or account.owner or ""), {
                            accountId = account.id, zoneId = account.zoneId,
                            note = tostring(args.reason or ""),
                        })
                end
            end
        end
    elseif command == "adminSetAccountFrozen" then
        local account = UnwrittenChroniclesEconomy.resolveAccountArg(args.accountId, args.username)
        if not isAdm then
            message = "Only admins can freeze accounts"
        elseif not account then
            message = "Account not found"
        elseif account.type ~= "personal" then
            message = "Only personal accounts can be frozen"
        else
            local frozen = args.frozen == true
            account.frozen = frozen or nil
            if frozen then
                account.frozenAt = os.time()
                account.frozenBy = user
            else
                account.frozenAt = nil
                account.frozenBy = nil
            end
            message = frozen and ("Froze " .. tostring(account.owner or account.id))
                or ("Unfroze " .. tostring(account.owner or account.id))
            syncAll = true
            UnwrittenChroniclesEconomy.record(pl, frozen and "admin froze account" or "admin unfroze account", "mixed", 0,
                user, account.id, tostring(account.owner or ""), { accountId = account.id })
        end
    elseif command == "adminSetMartOwner" then
        local mart = UnwrittenChroniclesEconomy.resolveMartArg(args)
        local account = UnwrittenChroniclesEconomy.resolveAccountArg(args.ownerAccountId, args.ownerUsername)
        if not isAdm then
            message = "Only admins can reassign market ownership"
        elseif not mart then
            message = "Market not found"
        elseif not account then
            message = "Owner account not found"
        elseif account.type == "merchant" then
            message = "A merchant account cannot own a market"
        else
            mart.ownerAccountId = account.id
            mart.owner = account.owner or account.title or account.name or account.id
            message = "Market owner set to " .. tostring(mart.owner)
            syncAll = true
            UnwrittenChroniclesEconomy.record(pl, "admin set market owner", "mixed", 0, user, account.id,
                tostring(mart.title or mart.id), {
                    accountId = account.id, counterpartyId = mart.id, zoneId = mart.zoneId,
                })
        end
    elseif command == "merchantRenew" then
        local account = UnwrittenChroniclesEconomy.getAccountById(args.accountId)
        if not account or account.type ~= "merchant" then
            message = "Merchant account not found"
        elseif not UnwrittenChroniclesEconomy.canManageMerchantLease(pl, account) then
            message = "Not allowed to renew this merchant lease"
        else
            local renewed, leaseMessage, paidAmount, paidCurrency, paidTo =
                UnwrittenChroniclesEconomy.renewMerchantLease(account, args.days)
            message = leaseMessage
            syncAll = renewed
            if renewed then
                UnwrittenChroniclesEconomy.record(pl, "merchant lease renewed", "mixed", 0, user, account.id,
                    tostring(account.leaseDays) .. " days", { accountId = account.id, zoneId = account.zoneId })
                if paidAmount and paidAmount > 0 then
                    UnwrittenChroniclesEconomy.record(pl, "merchant lease paid", paidCurrency or "unbux", paidAmount,
                        account.owner or user, paidTo and paidTo.id or account.id,
                        tostring(account.leaseDays) .. " days", {
                            accountId = account.id,
                            counterpartyId = paidTo and paidTo.id or nil,
                            zoneId = account.zoneId,
                            note = tostring(account.leaseDays) .. " days",
                        })
                end
            end
        end
    elseif command == "merchantLeaseAction" then
        local account = UnwrittenChroniclesEconomy.getAccountById(args.accountId)
        local action = tostring(args.action or "")
        if not account or account.type ~= "merchant" then
            message = "Merchant account not found"
        elseif not UnwrittenChroniclesEconomy.canManageMerchantLease(pl, account) then
            message = "Not allowed to change this merchant lease"
        else
            local trade = UnwrittenChroniclesEconomy.getMerchantZoneTrade(account)
            if action ~= "expire" and action ~= "clear" then
                message = "Unknown lease action"
            elseif not isAdm and not (trade and UnwrittenChroniclesEconomy.canManageTradeAccount(pl, trade)) then
                message = "Only the trade zone manager can change this lease"
            else
                local changed, leaseMessage = UnwrittenChroniclesEconomy.setMerchantLeaseState(account, action)
                message = leaseMessage
                syncAll = changed
                if changed then
                    local actionLabel = action == "expire" and "expired" or action
                    UnwrittenChroniclesEconomy.record(pl, "merchant lease " .. actionLabel, "mixed", 0, user, account.id,
                        action, { accountId = account.id, zoneId = account.zoneId })
                end
            end
        end
    elseif command == "tradeWithdraw" then
        local trade = UnwrittenChroniclesEconomy.getTradeAccount(args.zoneId, false)
        if not trade then
            message = "Trade account not found"
        elseif not UnwrittenChroniclesEconomy.canManageTradeAccount(pl, trade) then
            message = "Not allowed to withdraw from this trade account"
        elseif not currency or not amount then
            message = "Invalid amount or currency"
        else
            local personal = UnwrittenChroniclesEconomy.getPersonalAccount(user, true)
            local allowed, frozenMessage = UnwrittenChroniclesEconomy.canMoveFunds(trade, personal)
            if not allowed then
                message = frozenMessage
            elseif not UnwrittenChroniclesEconomy.takeAccountBalance(trade, currency, amount, "digital") then
                message = "Trade account has insufficient funds"
            else
                UnwrittenChroniclesEconomy.addAccountBalance(personal, currency, amount, "digital")
                UnwrittenChroniclesEconomy.record(pl, "trade withdrawal", currency, amount, trade.id, personal.id, "trade to personal", {
                    accountId = trade.id, counterpartyId = personal.id, zoneId = trade.zoneId, bucket = "digital",
                })
                message = "Withdrew " .. amount .. " " .. currency .. " from the trade account"
                syncAll = true
            end
        end
    elseif command == "tradeTransfer" then
        local trade = UnwrittenChroniclesEconomy.getTradeAccount(args.zoneId, false)
        local target = args.targetAccountId and UnwrittenChroniclesEconomy.getAccountById(args.targetAccountId) or nil
        if not target and args.targetUser then
            target = UnwrittenChroniclesEconomy.getPersonalAccount(args.targetUser, false)
        end
        if not trade then
            message = "Trade account not found"
        elseif not UnwrittenChroniclesEconomy.canManageTradeAccount(pl, trade) then
            message = "Not allowed to transfer from this trade account"
        elseif not target or target == trade or not currency or not amount then
            message = "Invalid transfer target or amount"
        else
            local moved, _, _, transferMessage =
                UnwrittenChroniclesEconomy.transferBetweenAccounts(trade, target, currency, amount, "digital", nil)
            if moved then
                UnwrittenChroniclesEconomy.record(pl, "trade transfer", currency, amount, trade.id, target.id, "trade account transfer", {
                    accountId = trade.id, counterpartyId = target.id, zoneId = trade.zoneId, bucket = "digital",
                })
                message = "Transferred " .. amount .. " " .. currency .. " from the trade account"
                syncAll = true
            else
                message = transferMessage or "Trade account has insufficient funds"
            end
        end
    elseif command == "tradeItemSave" then
        local mart = UnwrittenChroniclesEconomy.resolveMartArg(args)
        if not mart then
            message = "Market not found"
        elseif not UnwrittenChroniclesEconomy.canManageMart(pl, mart) then
            message = "Not allowed to manage this market"
        else
            local listing
            listing, message = UnwrittenChroniclesEconomy.saveMartItem(mart.id, args.listingId, args.fullType,
                args.direction, currency, UnwrittenChroniclesEconomy.normalizeAmount(args.price or args.amount), args.category)
            syncAll = listing ~= nil
            if listing then
                local trade = UnwrittenChroniclesEconomy.getTradeAccount(mart.zoneId, false)
                UnwrittenChroniclesEconomy.record(pl, "market listing saved", listing.currency, listing.price, user,
                    trade and trade.id or mart.id,
                    tostring(listing.category) .. ":" .. listing.direction .. ":" .. listing.fullType, {
                        accountId = trade and trade.id or nil, zoneId = mart.zoneId,
                        itemType = listing.fullType, quantity = listing.quantity or 1,
                        note = tostring(listing.category) .. ":" .. tostring(listing.direction),
                    })
            end
        end
    elseif command == "tradeItemDelete" then
        local mart = UnwrittenChroniclesEconomy.resolveMartArg(args)
        if not mart then
            message = "Market not found"
        elseif not UnwrittenChroniclesEconomy.canManageMart(pl, mart) then
            message = "Not allowed to manage this market"
        else
            local removed
            removed, message = UnwrittenChroniclesEconomy.deleteMartItem(mart.id, args.listingId)
            syncAll = removed
        end
    elseif command == "merchantSetTitle" then
        local account = UnwrittenChroniclesEconomy.getAccountById(args.accountId)
        if not account then
            message = "Merchant account not found"
        elseif account.type ~= "merchant" then
            message = "Only merchant accounts can be renamed here"
        elseif not UnwrittenChroniclesEconomy.canManageAccount(pl, account) then
            message = "Not allowed to rename this merchant account"
        else
            local saved, titleMessage = UnwrittenChroniclesEconomy.setMerchantTitle(account.id, args.title)
            message = titleMessage
            syncAll = saved
            if saved then
                UnwrittenChroniclesEconomy.record(pl, "merchant renamed", "mixed", 0, user, account.id, tostring(account.title), {
                    accountId = account.id, zoneId = account.zoneId,
                })
            end
        end
    else
        return false
    end
    ctx.message, ctx.syncAll = message, syncAll
    return true
end

-- Admin edits move real funds. Credits leave the server account and debits
-- return to it, so the ledger always balances against a real holder.
-- Returns: accepted, rejectMessage, movedAmount, fromAccountId, toAccountId
function UnwrittenChroniclesEconomy.adminAdjust(account, currency, bucket, operation, requested, amount)
    local server = UnwrittenChroniclesEconomy.getServerAccount()
    local delta
    if operation == "set" then
        local target = UnwrittenChroniclesEconomy.normalizeBalance(requested)
        if not target then return false, "Account adjustment rejected" end
        delta = target - UnwrittenChroniclesEconomy.getAccountBalance(account, currency, bucket)
    elseif not amount then
        return false, "Account adjustment rejected"
    elseif operation == "remove" then
        delta = -amount
    else
        delta = amount
    end
    if delta == 0 then return true, nil, 0, account.id, account.id end
    if account.id == server.id then
        local moved = delta > 0 and UnwrittenChroniclesEconomy.addAccountBalance(account, currency, delta, bucket)
            or UnwrittenChroniclesEconomy.takeAccountBalance(account, currency, -delta, bucket)
        if not moved then return false, "The server account is short of that amount" end
        return true, nil, math.abs(delta), server.id, nil
    end
    local from, to, moved
    if delta > 0 then
        from, to, moved = server, account, delta
    else
        from, to, moved = account, server, -delta
    end
    local accepted, _, _, reason = UnwrittenChroniclesEconomy.transferBetweenAccounts(from, to, currency, moved,
        from.id == server.id and nil or bucket, to.id == server.id and nil or bucket, true)
    if not accepted then
        if from.id == server.id then
            local available = UnwrittenChroniclesEconomy.getAccountBalance(server, currency, "balances")
            return false, "Server account holds only " .. tostring(available) .. " " .. tostring(currency)
                .. ". Fund the server account or lower the amount."
        end
        return false, reason or "Account adjustment rejected"
    end
    return true, nil, moved, from.id, to.id
end

function UnwrittenChroniclesEconomy.handleAdminCommand(ctx)
    local pl, args, user, isAdm = ctx.pl, ctx.args, ctx.user, ctx.isAdm
    local currency, amount = ctx.currency, ctx.amount
    local message, syncAll = ctx.message, ctx.syncAll
    local command = ctx.command
    if command == "adminSetTradeOwner" and isAdm then
        local trade = UnwrittenChroniclesEconomy.getTradeAccount(args.zoneId, false)
        local owner = UnwrittenChroniclesEconomy.normalizeUsername(args.owner)
        if not trade then
            message = "Trade account not found"
        elseif not owner then
            message = "Invalid owner"
        else
            local store = UnwrittenChroniclesEconomy.getStore()
            local zone = store.zones and store.zones[tostring(trade.zoneId or "")] or nil
            local ownerName, ownerType
            if zone then
                ownerName, ownerType = UnwrittenChroniclesEconomy.syncZoneOwnership(store, zone, owner)
            else
                ownerName, ownerType = UnwrittenChroniclesEconomy.normalizeZoneOwner(owner)
                trade.owner, trade.ownerType = ownerName, ownerType
            end
            message = ownerType == "server" and "Trade account owner reset to the server account"
                or ("Trade account owner set to " .. tostring(ownerName))
            syncAll = true
            UnwrittenChroniclesEconomy.record(pl, "admin set trade owner", "mixed", 0, user, trade.id, tostring(ownerName), {
                accountId = trade.id, zoneId = trade.zoneId,
            })
        end
    elseif command == "adminSetTaxRoute" and isAdm then
        local merchant = UnwrittenChroniclesEconomy.getAccountById(args.accountId)
        local route = UnwrittenChroniclesEconomy.getAccountById(args.taxRoute)
        if not merchant or merchant.type ~= "merchant" then
            message = "Merchant account not found"
        elseif not route then
            message = "Tax route account not found"
        elseif route.type == "merchant" then
            message = "Tax route must be a non-merchant account"
        else
            merchant.taxRoute = route.id
            message = "Merchant tax route set to " .. route.id
            syncAll = true
            UnwrittenChroniclesEconomy.record(pl, "admin set merchant tax route", "mixed", 0, user, merchant.id, route.id, {
                accountId = merchant.id, counterpartyId = route.id,
            })
        end
    elseif command == "adminAdjust" and isAdm then
        local account = UnwrittenChroniclesEconomy.resolveAccountArg(args.accountId, args.username)
        if account then
            local bucket = UnwrittenChroniclesEconomy.resolveBucket(account, args.bucket)
            local operation = tostring(args.operation or "add")
            local adjusted, rejectMessage, moved, fromId, toId =
                UnwrittenChroniclesEconomy.adminAdjust(account, currency, bucket, operation, args.amount, amount)
            if adjusted and moved <= 0 then
                message = "No balance change"
            elseif adjusted then
                UnwrittenChroniclesEconomy.record(pl, "admin " .. operation, currency, moved, fromId, toId,
                    operation == "add" and "funded by the server account"
                    or operation == "remove" and "returned to the server account"
                    or "rebalanced against the server account", {
                    accountId = fromId, counterpartyId = toId ~= fromId and toId or nil,
                    bucket = bucket, note = tostring(bucket),
                })
                message = operation == "add" and "Moved " .. tostring(moved) .. " from the server account"
                    or operation == "remove" and "Returned " .. tostring(moved) .. " to the server account"
                    or "Account updated"
                syncAll = true
            else
                message = rejectMessage
            end
        else
            message = "Account not found"
        end
    elseif command == "adminTransfer" and isAdm then
        local from = UnwrittenChroniclesEconomy.resolveAccountArg(args.fromAccountId)
        local to = UnwrittenChroniclesEconomy.resolveAccountArg(args.toAccountId)
        local moved, _, _, transferMessage = from and to and
            UnwrittenChroniclesEconomy.transferBetweenAccounts(from, to, currency, amount, args.fromBucket, args.toBucket, true)
        if moved then
            local fromBucket = UnwrittenChroniclesEconomy.resolveBucket(from, args.fromBucket)
            UnwrittenChroniclesEconomy.record(pl, "admin transfer", currency, amount, from.id, to.id, "account reroute", {
                accountId = from.id,
                counterpartyId = to.id,
                bucket = fromBucket,
            })
            message = "Account rerouted"
            syncAll = true
        else
            message = transferMessage or "Reroute rejected"
        end
    elseif command == "adminDelete" and isAdm then
        local account = UnwrittenChroniclesEconomy.resolveAccountArg(args.accountId, args.username)
        if account then
            local removed, deleteMessage = UnwrittenChroniclesEconomy.deleteAccount(account.id)
            if removed then
                UnwrittenChroniclesEconomy.record(pl, "admin deleted account", "mixed", 0, user, account.id, "account removed", {
                    accountId = account.id,
                })
            end
            message = deleteMessage
            syncAll = removed
        else
            message = "Account not found"
        end
    elseif command == "adminCreateAccount" and isAdm then
        local account, createMessage = UnwrittenChroniclesEconomy.createAccountOfType(
            tostring(args.accountType or "custom"), args.owner, args.zoneId, args.name)
        message = createMessage
        if account then
            UnwrittenChroniclesEconomy.record(pl, "admin created account", "mixed", 0, user, account.id,
                tostring(account.type) .. ":" .. tostring(account.owner or account.name or account.id), {
                    accountId = account.id,
                })
            syncAll = true
        else
            UnwrittenChroniclesEconomy.sendState(pl, message)
            ctx.stop = true
            return true
        end
    elseif command == "adminPurgeLedger" and isAdm then
        local ledger = UnwrittenChroniclesEconomy.getLedger()
        if args.day then
            ledger.days[tostring(args.day)] = nil
        else
            ledger.days = {}
        end
        UnwrittenChroniclesEconomy.record(pl, "admin purged ledger", "mixed", 0, user, "ledger", "transaction history cleared", {
            accountId = UnwrittenChroniclesEconomy.getPersonalAccount(user, true).id,
        })
        message = "Transaction history cleared"
        syncAll = true
    elseif command == "adminRebuildIndex" and isAdm then
        local indexed, duplicates = UnwrittenChroniclesEconomy.rebuildAccountIndexes()
        message = "Rebuilt account indexes: " .. tostring(indexed) .. " linked"
        if duplicates > 0 then message = message .. ", " .. tostring(duplicates) .. " duplicates skipped" end
        syncAll = true
        UnwrittenChroniclesEconomy.record(pl, "admin rebuilt account indexes", "mixed", 0, user, "index", message, {
            accountId = UnwrittenChroniclesEconomy.getPersonalAccount(user, true).id,
        })
    elseif command == "adminSyncZones" and isAdm then
        local count = UnwrittenChroniclesEconomy.ensureAllTradeZoneAccounts()
        message = "Synced " .. tostring(count) .. " trade zone accounts"
        syncAll = true
    else
        return false
    end
    ctx.message, ctx.syncAll = message, syncAll
    return true
end

function UnwrittenChroniclesEconomy.handleMarketCommand(ctx)
    local pl, args, user = ctx.pl, ctx.args, ctx.user
    local message, syncAll = ctx.message, ctx.syncAll
    local command = ctx.command
    if command == "marketBuy" then
        local mart = UnwrittenChroniclesEconomy.resolveMartArg(args)
        local ownerAccount = mart and UnwrittenChroniclesEconomy.getMartOwnerAccount(mart) or nil
        local listing = mart and UnwrittenChroniclesEconomy.getMartItem(mart, args.listingId) or nil
        local quantity = UnwrittenChroniclesEconomy.normalizeAmount(args.quantity) or 1
        local personal = UnwrittenChroniclesEconomy.getPersonalAccount(user, true)
        if not mart then
            message = "Market not found"
        elseif not UnwrittenChroniclesEconomy.isPlayerNearSquare(pl, mart.x, mart.y, mart.z) then
            message = "Stand at the market square to buy"
        elseif not ownerAccount then
            message = "Market account not found"
        elseif not listing or listing.direction ~= "buy" then
            message = "Market listing not found"
        elseif quantity > 100 then
            message = "Invalid quantity"
        elseif not UnwrittenChroniclesEconomy.canMoveFunds(personal, ownerAccount) then
            message = UnwrittenChroniclesEconomy.getFrozenMessage(personal, "sender")
                or UnwrittenChroniclesEconomy.getFrozenMessage(ownerAccount, "recipient")
        else
            local price = UnwrittenChroniclesEconomy.normalizeMoveAmount(listing.price)
            local total = price and price * quantity or nil
            if not UnwrittenChroniclesEconomy.normalizeMoveAmount(total) then
                message = "Invalid listing price"
            elseif not UnwrittenChroniclesEconomy.takeBalance(personal.digital, listing.currency, total) then
                message = "Insufficient digital funds"
            elseif not UnwrittenChroniclesEconomy.addAccountBalance(ownerAccount, listing.currency, total) then
                UnwrittenChroniclesEconomy.addBalance(personal.digital, listing.currency, total)
                message = "The market account could not receive the funds"
            else
                local inv = pl:getInventory()
                local added = 0
                for _ = 1, quantity do
                    local item = inv:AddItem(listing.fullType)
                    if item then
                        added = added + 1
                        if item.SynchSpawn then item:SynchSpawn() end
                        sendAddItemToContainer(inv, item)
                    end
                end
                local refund = price * (quantity - added)
                if refund > 0 then
                    UnwrittenChroniclesEconomy.takeAccountBalance(ownerAccount, listing.currency, refund)
                    UnwrittenChroniclesEconomy.addBalance(personal.digital, listing.currency, refund)
                end
                if added > 0 then
                    UnwrittenChroniclesEconomy.record(pl, "market purchase", listing.currency, price * added, user,
                        tostring(ownerAccount.title or ownerAccount.name), added .. "x " .. listing.fullType, {
                            accountId = personal.id, counterpartyId = ownerAccount.id, zoneId = mart.zoneId,
                            bucket = "digital", itemType = listing.fullType, quantity = added,
                        })
                end
                if added == quantity then
                    message = "Purchase complete"
                elseif added > 0 then
                    message = "Only " .. added .. " of " .. quantity .. " fit; " .. refund .. " refunded"
                else
                    message = "Your inventory could not hold the items"
                end
                syncAll = true
            end
        end
    elseif command == "marketSell" then
        local mart = UnwrittenChroniclesEconomy.resolveMartArg(args)
        local ownerAccount = mart and UnwrittenChroniclesEconomy.getMartOwnerAccount(mart) or nil
        local listing = mart and UnwrittenChroniclesEconomy.getMartItem(mart, args.listingId) or nil
        local quantity = UnwrittenChroniclesEconomy.normalizeAmount(args.quantity) or 1
        local personal = UnwrittenChroniclesEconomy.getPersonalAccount(user, true)
        if not mart then
            message = "Market not found"
        elseif not UnwrittenChroniclesEconomy.isPlayerNearSquare(pl, mart.x, mart.y, mart.z) then
            message = "Stand at the market square to sell"
        elseif not ownerAccount then
            message = "Market account not found"
        elseif not listing or listing.direction ~= "sell" then
            message = "Market listing not found"
        elseif quantity > 100 then
            message = "Invalid quantity"
        elseif not UnwrittenChroniclesEconomy.canMoveFunds(ownerAccount, personal) then
            message = UnwrittenChroniclesEconomy.getFrozenMessage(ownerAccount, "sender")
                or UnwrittenChroniclesEconomy.getFrozenMessage(personal, "recipient")
        else
            local price = UnwrittenChroniclesEconomy.normalizeMoveAmount(listing.price)
            local total = price and price * quantity or nil
            if not UnwrittenChroniclesEconomy.normalizeMoveAmount(total) then
                message = "Invalid listing price"
            elseif UnwrittenChroniclesEconomy.getAccountBalance(ownerAccount, listing.currency) < total then
                message = "The market account cannot pay for this sale"
            elseif not UnwrittenChroniclesEconomy.takeAccountBalance(ownerAccount, listing.currency, total) then
                message = "The market account cannot pay for this sale"
            elseif not UnwrittenChroniclesEconomy.addBalance(personal.digital, listing.currency, total) then
                UnwrittenChroniclesEconomy.addAccountBalance(ownerAccount, listing.currency, total)
                message = "Your account could not receive the funds"
            elseif not UnwrittenChroniclesEconomy.removeItems(pl:getInventory(), listing.fullType, quantity) then
                UnwrittenChroniclesEconomy.takeBalance(personal.digital, listing.currency, total)
                UnwrittenChroniclesEconomy.addAccountBalance(ownerAccount, listing.currency, total)
                message = "You do not have enough items"
            else
                UnwrittenChroniclesEconomy.record(pl, "market sale", listing.currency, total,
                    tostring(ownerAccount.title or ownerAccount.name), user, quantity .. "x " .. listing.fullType, {
                        accountId = personal.id, counterpartyId = ownerAccount.id, zoneId = mart.zoneId, bucket = "digital",
                        itemType = listing.fullType, quantity = quantity,
                    })
                message = "Sale complete"
                syncAll = true
            end
        end
    else
        return false
    end
    ctx.message, ctx.syncAll = message, syncAll
    return true
end

function UnwrittenChroniclesEconomy.handlePlayerShopCommand(ctx)
    local pl, args, user = ctx.pl, ctx.args, ctx.user
    local currency, amount = ctx.currency, ctx.amount
    local message, syncAll = ctx.message, ctx.syncAll
    local purchaseResult = ctx.purchaseResult
    local command = ctx.command
    if command == "playerShopPost" then
        local listing, merchantOrMessage = UnwrittenChroniclesEconomy.postPlayerListing(pl, args.merchantId,
            args.itemId, currency, ctx.listingPrice)
        if listing then
            UnwrittenChroniclesEconomy.record(pl, "player shop posted", listing.currency, listing.price, user, tostring(merchantOrMessage.title),
                listing.id .. ":" .. listing.itemData.fullType, {
                    accountId = merchantOrMessage.id,
                    zoneId = listing.zoneId,
                    itemType = listing.itemData.fullType, quantity = 1,
                })
            message = "Item posted in your merchant store"
            syncAll = true
        else
            message = merchantOrMessage
        end
    elseif command == "playerShopBuy" then
        local opts = nil
        if args.source == "drag" then
            opts = {
                payFromOnHand = true,
                destination = {
                    kind = args.destKind,
                    itemId = args.destItemId,
                    x = args.destX,
                    y = args.destY,
                    z = args.destZ,
                    index = args.destIndex,
                    containerIndex = args.destContainerIndex,
                },
            }
        end
        local listing, itemOrMessage, tax, payout, merchant, taxAccount, buyer, info =
            UnwrittenChroniclesEconomy.buyPlayerListing(pl, args.listingId, opts)
        if listing then
            UnwrittenChroniclesEconomy.record(pl, "player shop purchase", listing.currency, listing.price, user, listing.seller,
                listing.id .. ":" .. listing.itemData.fullType .. ":tax=" .. tostring(tax) .. ":payout=" .. tostring(payout)
                    .. ":paid=" .. tostring(info.paidBucket), {
                    accountId = buyer.id,
                    counterpartyId = merchant.id,
                    zoneId = merchant.zoneId,
                    bucket = info.paidBucket,
                    itemType = listing.itemData.fullType, quantity = 1,
                    tax = tax, taxAccountId = taxAccount and taxAccount.id or nil,
                })
            if tax and tax > 0 then
                UnwrittenChroniclesEconomy.record(pl, "trade tax collected", listing.currency, tax, listing.seller, taxAccount.id,
                    tostring(merchant.title or merchant.zoneName or merchant.zoneId), {
                        accountId = taxAccount.id,
                        counterpartyId = merchant.id,
                        zoneId = merchant.zoneId,
                    })
            end
            message = "Purchased " .. tostring(info.itemName) .. " for " .. tostring(listing.price) .. " "
                .. tostring(listing.currency) .. " (" .. tostring(info.paidBucket) .. ")"
            syncAll = true
            purchaseResult = {
                ok = true,
                listingId = listing.id,
                itemName = info.itemName,
                currency = info.currency,
                price = info.price,
                tax = info.tax,
                total = info.total,
                destination = info.destination,
            }
        else
            message = itemOrMessage
            purchaseResult = { ok = false, listingId = args.listingId, message = itemOrMessage }
        end
    elseif command == "playerShopPrice" then
        local listing, priceMessage = UnwrittenChroniclesEconomy.setPlayerListingPrice(pl, args.listingId,
            currency, ctx.listingPrice)
        if listing then
            message = priceMessage
            syncAll = true
        else
            message = priceMessage
        end
    elseif command == "playerShopCancel" then
        local listing, item, merchant = UnwrittenChroniclesEconomy.cancelPlayerListing(pl, args.listingId)
        if listing then
            UnwrittenChroniclesEconomy.record(pl, "player shop cancelled", listing.currency, listing.price, user, user,
                listing.id .. ":" .. listing.itemData.fullType, {
                    accountId = merchant.id,
                    zoneId = merchant.zoneId,
                    itemType = listing.itemData.fullType, quantity = 1,
                })
            message = "Listing returned to inventory"
            syncAll = true
        end
    else
        return false
    end
    ctx.message, ctx.syncAll = message, syncAll
    ctx.purchaseResult = purchaseResult
    return true
end

function UnwrittenChroniclesEconomy.addBookmark(store, user, key, via, name)
    if not UnwrittenChroniclesEconomy.usernameKey(user) then return nil, "Nothing to save" end
    local book = UnwrittenChroniclesEconomy.getAddressBook(store, user)
    local entry = book.entries[key]
    if entry then
        entry.via = entry.via or via
        entry.last = os.time()
        if name ~= nil then entry.name = name end
        entry.pinned = true
        return entry, "Already saved"
    end
    local pinned = 0
    for _, check in pairs(book.entries) do
        if check.pinned then pinned = pinned + 1 end
    end
    if pinned >= UnwrittenChroniclesEconomy.bookmarkLimit then
        return nil, "Bookmark list is full (" .. UnwrittenChroniclesEconomy.bookmarkLimit .. ")"
    end
    entry = { via = via, last = os.time(), name = name, pinned = true }
    book.entries[key] = entry
    return entry
end

function UnwrittenChroniclesEconomy.handleBookmarkAdd(ctx)
    local store = UnwrittenChroniclesEconomy.getStore()
    local target, err = UnwrittenChroniclesEconomy.resolveBookmarkTarget(store, ctx.pl, ctx.args.text)
    if not target then return err end
    local book = UnwrittenChroniclesEconomy.getAddressBook(store, ctx.user)
    local entry = book.entries[target.key]
    if ctx.args.action == "toggle" and entry and entry.pinned then
        book.entries[target.key] = nil
        return "Removed"
    end
    local wasPinned = entry ~= nil and entry.pinned == true
    local saved, note = UnwrittenChroniclesEconomy.addBookmark(store, ctx.user, target.key, target.via,
        entry and entry.name)
    if not saved then return note end
    if wasPinned and note then return note end
    return "Saved " .. (UnwrittenChroniclesEconomy.normalizeBookmarkName(saved.name) or target.label)
end

function UnwrittenChroniclesEconomy.handleBookmarkEdit(ctx)
    local store = UnwrittenChroniclesEconomy.getStore()
    local book = UnwrittenChroniclesEconomy.getAddressBook(store, ctx.user)
    local key = tostring(ctx.args.key or "")
    local entry = book.entries[key]
    if not entry then return "Bookmark not found" end
    if ctx.args.action == "remove" then
        book.entries[key] = nil
        return "Removed"
    end
    entry.name = UnwrittenChroniclesEconomy.normalizeBookmarkName(ctx.args.name)
    return "Renamed"
end

function UnwrittenChroniclesEconomy.handleBookmarkCommand(ctx)
    if ctx.command ~= "bookmark" then return false end
    local action = tostring(ctx.args.action or "")
    if action ~= "add" and action ~= "toggle" then
        if action ~= "rename" and action ~= "remove" then return false end
        ctx.message = UnwrittenChroniclesEconomy.handleBookmarkEdit(ctx)
        return true
    end
    ctx.args.text = tostring(ctx.args.text or ""):match("^%s*(.-)%s*$")
    if ctx.args.text == "" or #ctx.args.text > 64 then
        ctx.message = "Nothing to save"
        return true
    end
    ctx.message = UnwrittenChroniclesEconomy.handleBookmarkAdd(ctx)
    return true
end

function UnwrittenChroniclesEconomy.firstPlayerFor(user)
    local players = getOnlinePlayers()
    local fallback = nil
    for int = 0, players:size() - 1 do
        local pl = players:get(int)
        if pl then
            if not fallback then fallback = pl end
            if UnwrittenChroniclesEconomy.usernameKey(pl:getUsername()) == UnwrittenChroniclesEconomy.usernameKey(user) then
                return pl
            end
        end
    end
    return fallback
end

function UnwrittenChroniclesEconomy.debugBookmark(user, text)
    local pl = UnwrittenChroniclesEconomy.firstPlayerFor(user)
    local store = UnwrittenChroniclesEconomy.getStore()
    local target, err = UnwrittenChroniclesEconomy.resolveBookmarkTarget(store, pl, text)
    if not target then
        print("[UnwrittenChroniclesEconomy] cannot save " .. tostring(text) .. ": " .. tostring(err))
        return nil
    end
    local entry, note = UnwrittenChroniclesEconomy.addBookmark(store, user, target.key, target.via)
    print("[UnwrittenChroniclesEconomy] " .. tostring(note or ("Saved " .. target.label))
        .. " " .. target.key .. " (" .. target.via .. ") for " .. tostring(user))
    UnwrittenChroniclesEconomy.transmit()
    return entry
end

UnwrittenChroniclesEconomy.commandGroups = {
    UnwrittenChroniclesEconomy.handleStoreCommand,
    UnwrittenChroniclesEconomy.handleFundsCommand,
    UnwrittenChroniclesEconomy.handleZoneCommand,
    UnwrittenChroniclesEconomy.handleFinanceCommand,
    UnwrittenChroniclesEconomy.handleMerchantCommand,
    UnwrittenChroniclesEconomy.handleAdminCommand,
    UnwrittenChroniclesEconomy.handleMarketCommand,
    UnwrittenChroniclesEconomy.handlePlayerShopCommand,
    UnwrittenChroniclesEconomy.handleBookmarkCommand,
}

function UnwrittenChroniclesEconomy.onCharacterDeath(pl)
    if not UnwrittenChroniclesEconomy.isEnabled() then return end
    if not pl or not instanceof(pl, "IsoPlayer") then return end
    local personal = UnwrittenChroniclesEconomy.getPersonalAccount(pl:getUsername(), true)
    if not personal or not UnwrittenChroniclesEconomy.hasMoney(personal.onhand) then return end
    local item, wallet = UnwrittenChroniclesEconomy.makeCoin(pl)
    if not item or not wallet then return end
    local unbux = UnwrittenChroniclesEconomy.getBalance(personal.onhand, "unbux")
    local survivorvoucher = UnwrittenChroniclesEconomy.getBalance(personal.onhand, "survivorvoucher")
    UnwrittenChroniclesEconomy.setBalances(wallet, unbux, survivorvoucher)
    UnwrittenChroniclesEconomy.setBalances(personal.onhand, 0, 0)
    UnwrittenChroniclesEconomy.updateWalletIcon(item)
    syncItemModData(pl, item)
    UnwrittenChroniclesEconomy.record(pl, "death wallet", "mixed", unbux + survivorvoucher, pl:getUsername(), "wallet",
        tostring(item:getID()), { accountId = personal.id, bucket = "onhand" })
    UnwrittenChroniclesEconomy.transmit()
    UnwrittenChroniclesEconomy.sendState(pl)
end
Events.OnCharacterDeath.Remove(UnwrittenChroniclesEconomy.onCharacterDeath)
Events.OnCharacterDeath.Add(UnwrittenChroniclesEconomy.onCharacterDeath)

function UnwrittenChroniclesEconomy.onCreatePlayer(plNum, pl)
    if not UnwrittenChroniclesEconomy.isEnabled() then return end
    UnwrittenChroniclesEconomy.migrateLegacyPlayerData(pl)
end
Events.OnCreatePlayer.Remove(UnwrittenChroniclesEconomy.onCreatePlayer)
Events.OnCreatePlayer.Add(UnwrittenChroniclesEconomy.onCreatePlayer)

function UnwrittenChroniclesEconomy.onInitGlobalModData()
    if not UnwrittenChroniclesEconomy.isEnabled() then return end
    UnwrittenChroniclesEconomy.getStore()
    UnwrittenChroniclesEconomy.ensureAllTradeZoneAccounts()
end
Events.OnInitGlobalModData.Remove(UnwrittenChroniclesEconomy.onInitGlobalModData)
Events.OnInitGlobalModData.Add(UnwrittenChroniclesEconomy.onInitGlobalModData)

function UnwrittenChroniclesEconomy.onServerStarted()
    if not UnwrittenChroniclesEconomy.isEnabled() then return end
    UnwrittenChroniclesEconomy.getStore()
    UnwrittenChroniclesEconomy.ensureAllTradeZoneAccounts()
end
Events.OnServerStarted.Remove(UnwrittenChroniclesEconomy.onServerStarted)
Events.OnServerStarted.Add(UnwrittenChroniclesEconomy.onServerStarted)
