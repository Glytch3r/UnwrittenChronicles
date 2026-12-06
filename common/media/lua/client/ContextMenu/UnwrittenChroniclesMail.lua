UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}
UnwrittenChroniclesMail = UnwrittenChroniclesMail or {}

function UnwrittenChroniclesMail.mailContext(playerNum, context, items)
    local player = getSpecificPlayer(playerNum)
    if not player or not UnwrittenChroniclesRestore.isAdm or not UnwrittenChroniclesRestore.isAdm(player) then return end
    local selected = {}
    for _, entry in ipairs(items or {}) do
        local item = entry.items and entry.items[1] or entry
        if instanceof(item, "InventoryItem") then selected[#selected + 1] = item end
    end
    if #selected == 0 then return end
    local root = context:addOption("Add to Mail Set", nil, function()
        local added = 0
        for _, item in ipairs(selected) do
            local data = UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.ItemData and UnwrittenChroniclesEconomy.ItemData.toData(item)
            if data and UnwrittenChroniclesMail.addCapturedData(data) then added = added + 1 end
        end
        UnwrittenChroniclesMail.halo("Added " .. tostring(added) .. " to mail set")
        if UnwrittenChroniclesMail.adminInstance and UnwrittenChroniclesMail.adminInstance.refreshWorking then
            UnwrittenChroniclesMail.adminInstance:refreshWorking()
        end
    end)
    if UnwrittenChroniclesRestore.ContextMenuManager then
        UnwrittenChroniclesRestore.ContextMenuManager.registerParent("inventory", "Mail", context, root)
    end
end

Events.OnFillInventoryObjectContextMenu.Remove(UnwrittenChroniclesMail.mailContext)
Events.OnFillInventoryObjectContextMenu.Add(UnwrittenChroniclesMail.mailContext)
