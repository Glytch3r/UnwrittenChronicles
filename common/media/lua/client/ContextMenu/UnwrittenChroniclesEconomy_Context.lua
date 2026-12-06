UnwrittenChroniclesEconomy = UnwrittenChroniclesEconomy or {}

function UnwrittenChroniclesEconomy.ensureContextPanels()
    if UnwrittenChroniclesEconomy.OpenPanel and UnwrittenChroniclesEconomy.MartPanel and UnwrittenChroniclesEconomy.MartPanel.OpenPanel and
        UnwrittenChroniclesEconomy.AdminPanel and UnwrittenChroniclesEconomy.AdminPanel.OpenPanel and
        UnwrittenChroniclesEconomy.TradeManagementPanel and UnwrittenChroniclesEconomy.TradeManagementPanel.OpenPanel and
        UnwrittenChroniclesEconomy.AccountBrowser and UnwrittenChroniclesEconomy.AccountBrowser.OpenPanel then return true end
    if UnwrittenChroniclesPanels and UnwrittenChroniclesPanels.Install then UnwrittenChroniclesPanels.Install() end
    return UnwrittenChroniclesEconomy.OpenPanel and UnwrittenChroniclesEconomy.MartPanel and UnwrittenChroniclesEconomy.MartPanel.OpenPanel and
        UnwrittenChroniclesEconomy.AdminPanel and UnwrittenChroniclesEconomy.AdminPanel.OpenPanel and
        UnwrittenChroniclesEconomy.TradeManagementPanel and UnwrittenChroniclesEconomy.TradeManagementPanel.OpenPanel and
        UnwrittenChroniclesEconomy.AccountBrowser and UnwrittenChroniclesEconomy.AccountBrowser.OpenPanel
end

function UnwrittenChroniclesEconomy.addAdminPanelMenu(panelsMenu, context)
    if not UnwrittenChroniclesEconomy.isEnabled() then return end
    if not panelsMenu or not context or not UnwrittenChroniclesEconomy.ensureContextPanels() then return end
    local root = panelsMenu:addOption("Finance")
    local menu = ISContextMenu:getNew(context)
    panelsMenu:addSubMenu(root, menu)
    menu:addOption("Account and Transactions", nil, UnwrittenChroniclesEconomy.OpenPanel)
    menu:addOption("Economy Accounts Browser", nil, UnwrittenChroniclesEconomy.AccountBrowser.OpenPanel)
    menu:addOption("Admin Accounts", nil, UnwrittenChroniclesEconomy.AdminPanel.OpenPanel)
    if UnwrittenChroniclesEconomy.TablesPanel and UnwrittenChroniclesEconomy.TablesPanel.OpenPanel then
        menu:addOption("Data Tables", nil, UnwrittenChroniclesEconomy.TablesPanel.OpenPanel)
    end
    menu:addOption("Tradeshop", nil, UnwrittenChroniclesEconomy.MartPanel.OpenPanel)
    if UnwrittenChroniclesEconomy.canManageTradeZones and UnwrittenChroniclesEconomy.canManageTradeZones() then
        menu:addOption("Trade Management", nil, UnwrittenChroniclesEconomy.TradeManagementPanel.OpenPanel)
    end
end

function UnwrittenChroniclesEconomy.getContextSquare(worldObjs)
    for _, obj in ipairs(worldObjs or {}) do
        if obj and obj.getSquare then
            local sq = obj:getSquare()
            if sq then return sq end
        end
    end
    return nil
end

function UnwrittenChroniclesEconomy.addShopListMenu(menu, context, title, shops)
    local root = menu:addOption(title)
    local sub = ISContextMenu:getNew(context)
    menu:addSubMenu(root, sub)
    if #shops == 0 then
        local none = sub:addOption("Nothing here")
        none.notAvailable = true
        return sub
    end
    for _, shop in ipairs(shops) do
        local label = tostring(shop.title or shop.id)
        if shop.closed then
            label = label .. " (" .. tostring(shop.statusLabel or "Closed") .. ")"
        end
        local option = sub:addOption(label, shop, function(targ)
            if targ and not targ.closed then UnwrittenChroniclesEconomy.openShop(targ.kind, targ.id) end
        end)
        if shop.closed then option.notAvailable = true end
    end
    return sub
end

function UnwrittenChroniclesEconomy.getSquareZoneInfo(sq)
    if not sq then return nil end
    local x, y, z = sq:getX(), sq:getY(), sq:getZ()
    local border = UnwrittenChroniclesDev and UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Border
    if border and border.getAuthorityAt then
        local zone = border.getAuthorityAt(x + 0.5, y + 0.5, z, 0)
        local zoneId = zone and UnwrittenChroniclesEconomy.normalizeZoneId(zone.id) or nil
        if zoneId then
            local record = (UnwrittenChroniclesEconomy.clientState.zones or {})[zoneId]
            return { id = zoneId, name = tostring((record and record.name) or zone.name or zone.id) }
        end
    end
    for _, shop in ipairs(UnwrittenChroniclesEconomy.getShopsAtSquare(x, y, z)) do
        local zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(shop.zoneId)
        if zoneId then
            local record = (UnwrittenChroniclesEconomy.clientState.zones or {})[zoneId]
            return { id = zoneId, name = tostring((record and record.name) or zoneId) }
        end
    end
    return nil
end

function UnwrittenChroniclesEconomy.getZoneAccounts(zoneId)
    zoneId = UnwrittenChroniclesEconomy.normalizeZoneId(zoneId)
    if not zoneId then return {} end
    local accounts = UnwrittenChroniclesEconomy.clientState.accounts or {}
    local zone = (UnwrittenChroniclesEconomy.clientState.zones or {})[zoneId]
    local list, seen = {}, {}
    local function add(account)
        if type(account) ~= "table" or account.id == nil then return end
        local id = tostring(account.id)
        if seen[id] then return end
        seen[id] = true
        list[#list + 1] = account
    end
    if zone then
        add(accounts[zone.tradeAccountId])
        add(accounts[zone.financeAccountId])
    end
    for _, account in pairs(accounts) do
        if UnwrittenChroniclesEconomy.normalizeZoneId(account.zoneId) == zoneId then add(account) end
    end
    local tradeId = zone and zone.tradeAccountId or nil
    if tradeId then
        for _, account in pairs(accounts) do
            if tostring(account.taxRoute or "") == tostring(tradeId) then add(account) end
        end
    end
    for _, mart in pairs(UnwrittenChroniclesEconomy.clientState.marts or {}) do
        if UnwrittenChroniclesEconomy.normalizeZoneId(mart.zoneId) == zoneId then
            add(accounts[mart.ownerAccountId])
        end
    end
    local ownerKey = zone and UnwrittenChroniclesEconomy.usernameKey(zone.owner) or nil
    if ownerKey then
        for _, account in pairs(accounts) do
            if account.type == "personal" and UnwrittenChroniclesEconomy.usernameKey(account.owner) == ownerKey then add(account) end
        end
    end
    table.sort(list, function(a, b)
        local typeA, typeB = tostring(a.type or ""), tostring(b.type or "")
        if typeA ~= typeB then return typeA < typeB end
        return UnwrittenChroniclesEconomy.getAccountLabel(a) < UnwrittenChroniclesEconomy.getAccountLabel(b)
    end)
    return list
end

function UnwrittenChroniclesEconomy.addZoneAccountsMenu(menu, context, sq)
    local zone = UnwrittenChroniclesEconomy.getSquareZoneInfo(sq)
    local accounts = zone and UnwrittenChroniclesEconomy.getZoneAccounts(zone.id) or {}
    local title = zone and ("Zone Accounts (" .. tostring(#accounts) .. ")") or "Zone Accounts"
    local root = menu:addOption(title)
    local sub = ISContextMenu:getNew(context)
    menu:addSubMenu(root, sub)
    if not zone then
        local none = sub:addOption("No zone at this square")
        none.notAvailable = true
        return sub
    end
    local header = sub:addOption("Zone: " .. tostring(zone.name) .. " [" .. tostring(zone.id) .. "]")
    header.notAvailable = true
    local hasAccounts = false
    for _ in pairs(UnwrittenChroniclesEconomy.clientState.accounts or {}) do hasAccounts = true break end
    if not hasAccounts then
        local loading = sub:addOption("Economy data not loaded")
        loading.notAvailable = true
    elseif #accounts == 0 then
        local none = sub:addOption("No linked accounts")
        none.notAvailable = true
    else
        for _, account in ipairs(accounts) do
            local label = UnwrittenChroniclesEconomy.getAccountLabel(account) .. " [" .. tostring(account.id) .. "]"
            local status = UnwrittenChroniclesEconomy.getAccountStatus(account)
            if status ~= "active" then label = label .. " (" .. tostring(status) .. ")" end
            sub:addOption(label, account, function(targ)
                if targ and UnwrittenChroniclesEconomy.AccountPanel and UnwrittenChroniclesEconomy.AccountPanel.OpenPanel then
                    UnwrittenChroniclesEconomy.AccountPanel.OpenPanel(targ)
                end
            end)
        end
    end
    return sub
end

function UnwrittenChroniclesEconomy.registerStoreHere(sq)
    if not sq then return end
    UnwrittenChroniclesEconomy.send("registerStore", { x = sq:getX(), y = sq:getY(), z = sq:getZ() })
end

function UnwrittenChroniclesEconomy.createMartHere(sq)
    if not sq then return end
    UnwrittenChroniclesEconomy.send("createMart", { x = sq:getX(), y = sq:getY(), z = sq:getZ() })
end

function UnwrittenChroniclesEconomy.fillWorldContext(plNum, context, worldObjs, test)
    if test then return end
    if not UnwrittenChroniclesEconomy.isEnabled() then return end
    local pl = getSpecificPlayer(plNum)
    if not pl or not UnwrittenChroniclesEconomy.ensureContextPanels() then return end
    local root = context:addOptionOnTop("UnwrittenChronicles Economy")
    local menu = ISContextMenu:getNew(context)
    context:addSubMenu(root, menu)
    menu:addOption("Economy Account", nil, UnwrittenChroniclesEconomy.OpenPanel)
    local sq = UnwrittenChroniclesEconomy.getContextSquare(worldObjs)
    if sq then
        local stores, marts = {}, {}
        for _, shop in ipairs(UnwrittenChroniclesEconomy.getShopsAtSquare(sq:getX(), sq:getY(), sq:getZ())) do
            if shop.kind == "store" then
                stores[#stores + 1] = shop
            elseif shop.kind == "mart" then
                marts[#marts + 1] = shop
            end
        end
        UnwrittenChroniclesEconomy.addShopListMenu(menu, context, "Merchant Stores", stores)
        UnwrittenChroniclesEconomy.addShopListMenu(menu, context, "Market Listings", marts)
        if UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(pl) then
            UnwrittenChroniclesEconomy.addZoneAccountsMenu(menu, context, sq)
        end
        if UnwrittenChroniclesEconomy.canUsePlayerEconomy(pl) and UnwrittenChroniclesEconomy.getActiveTrade() then
            menu:addOption("Register Merchant Store Here", sq, UnwrittenChroniclesEconomy.registerStoreHere)
        end
        if UnwrittenChroniclesEconomy.canManageTradeZones() then
            menu:addOption("Create Market Here", sq, UnwrittenChroniclesEconomy.createMartHere)
        end
    end
    if UnwrittenChroniclesEconomy.canManageTradeZones() then
        menu:addOption("Trade Management", nil, UnwrittenChroniclesEconomy.TradeManagementPanel.OpenPanel)
    end
    if UnwrittenChroniclesRestore.ContextMenuManager then
        UnwrittenChroniclesRestore.ContextMenuManager.registerParent("world", "UnwrittenChronicles Economy", context, root, menu)
    end
end
Events.OnFillWorldObjectContextMenu.Remove(UnwrittenChroniclesEconomy.fillWorldContext)
Events.OnFillWorldObjectContextMenu.Add(UnwrittenChroniclesEconomy.fillWorldContext)
