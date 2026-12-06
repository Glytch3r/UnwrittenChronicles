UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.TradePrivacy = UnwrittenChroniclesDev.TradePrivacy or {}


function UnwrittenChroniclesDev.TradePrivacy.isProtectedTarget(targ)
    if not targ or not targ.isInvisible or not targ:isInvisible() then return false end
    return UnwrittenChroniclesRestore.isAdm(targ)
end

function UnwrittenChroniclesDev.TradePrivacy.getPlayerActionTarget(option)
    if not option then return nil end
    if option.param1 ~= ISWorldObjectContextMenu.onTrade
        and option.param1 ~= ISWorldObjectContextMenu.onMedicalCheck
        and option.param1 ~= ISWorldObjectContextMenu.onWakeOther then return nil end
    return option.param4
end

function UnwrittenChroniclesDev.TradePrivacy.removeProtectedTradeOption(plNum, context)
    if not context or not context.options then return end

    local names = {}
    for _, option in ipairs(context.options) do
        if UnwrittenChroniclesDev.TradePrivacy.isProtectedTarget(UnwrittenChroniclesDev.TradePrivacy.getPlayerActionTarget(option)) then
            names[#names + 1] = option.name
        end
    end
    for _, name in ipairs(names) do context:removeOptionByName(name) end
end

Events.OnFillWorldObjectContextMenu.Remove(UnwrittenChroniclesDev.TradePrivacy.removeProtectedTradeOption)
Events.OnFillWorldObjectContextMenu.Add(UnwrittenChroniclesDev.TradePrivacy.removeProtectedTradeOption)

local function UnwrittenChroniclesDev_disableDebugContextOptions(functionName, disabledTextKeys)
    local hook = DebugContextMenu and DebugContextMenu[functionName]
    if not hook or UnwrittenChroniclesDev._DisabledDebugContextOptions and UnwrittenChroniclesDev._DisabledDebugContextOptions[functionName] then return end

    local disabledNames = {}
    for _, textKey in ipairs(disabledTextKeys) do
        disabledNames[getText(textKey)] = true
    end

    local wrapped = function(...)
        local hookAddOption = ISContextMenu.addOption
        ISContextMenu.addOption = function(self, name, ...)
            if disabledNames[name] then return nil end
            return hookAddOption(self, name, ...)
        end

        hook(...)
        ISContextMenu.addOption = hookAddOption
    end
    UnwrittenChroniclesDev._DisabledDebugContextOptions = UnwrittenChroniclesDev._DisabledDebugContextOptions or {}
    UnwrittenChroniclesDev._DisabledDebugContextOptions[functionName] = true
    DebugContextMenu[functionName] = wrapped
end

UnwrittenChroniclesDev_disableDebugContextOptions("doDebugVehicleMenu", {
    "IGUI_DebugContext_RemoveAll",
})
UnwrittenChroniclesDev_disableDebugContextOptions("addRVSDebugMenu", {
    "IGUI_DebugContext_RemoveVehicles",
})
UnwrittenChroniclesDev_disableDebugContextOptions("doDebugPlayerMenu", {
    "IGUI_DebugContext_TeleportPlayers",
})

UnwrittenChroniclesDev.CtxProbe = UnwrittenChroniclesDev.CtxProbe or {}

function UnwrittenChroniclesDev.CtxProbe.count(key)
    local probe = UnwrittenChroniclesDev.CtxProbe
    probe.hits = probe.hits or {}
    probe.hits[key] = (probe.hits[key] or 0) + 1
end

function UnwrittenChroniclesDev.CtxProbe.hiddenCount()
    local mgr = UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.ContextMenuManager
    if not mgr or not mgr.profile or not mgr.profile.hidden then return -1 end
    local n = 0
    for _ in pairs(mgr.profile.hidden) do n = n + 1 end
    return n
end

function UnwrittenChroniclesDev.CtxProbe.buildGates(plNum)
    local pl = getSpecificPlayer(plNum)
    local speedControls = UIManager.getSpeedControls()
    local fetch = ISWorldObjectContextMenu and ISWorldObjectContextMenu.fetchVars
    local mgr = UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.ContextMenuManager
    return {
        speed = speedControls and speedControls:getCurrentGameSpeed(),
        dead = pl and pl:isDead(),
        asleep = pl and pl:isAsleep(),
        state = pl and pl:getCurrentState() and tostring(pl:getCurrentState()),
        fishing = FishingState and FishingState.instance() and tostring(FishingState.instance()),
        noInvMenu = tostring(ISInventoryPaneContextMenu.dontCreateMenu),
        radial = tostring(getCore():getOptionRadialMenuKeyToggle()),
        hidden = UnwrittenChroniclesDev.CtxProbe.hiddenCount(),
        wrapped = mgr and tostring(mgr.hooks ~= nil) or "no manager",
        safehouseAllowInteract = fetch and fetch.safehouseAllowInteract,
        fetchC = fetch and fetch.c,
    }
end

function UnwrittenChroniclesDev.CtxProbe.preFill(plNum, context, worldobjects, test)
    UnwrittenChroniclesDev.CtxProbe.count(test and "worldTest" or "worldReal")
    if test or UnwrittenChroniclesDev.CtxProbe.gates then return end
    local ok, gates = pcall(UnwrittenChroniclesDev.CtxProbe.buildGates, plNum)
    UnwrittenChroniclesDev.CtxProbe.gates = ok and gates or {error = tostring(gates)}
end
Events.OnPreFillWorldObjectContextMenu.Remove(UnwrittenChroniclesDev.CtxProbe.preFill)
Events.OnPreFillWorldObjectContextMenu.Add(UnwrittenChroniclesDev.CtxProbe.preFill)

function UnwrittenChroniclesDev.CtxProbe.worldFill(plNum, context, worldobjects, test)
    UnwrittenChroniclesDev.CtxProbe.count(test and "worldFillTest" or "worldFill")
end
Events.OnFillWorldObjectContextMenu.Remove(UnwrittenChroniclesDev.CtxProbe.worldFill)
Events.OnFillWorldObjectContextMenu.Add(UnwrittenChroniclesDev.CtxProbe.worldFill)

function UnwrittenChroniclesDev.CtxProbe.invFill(plNum, context)
    UnwrittenChroniclesDev.CtxProbe.count("invFill")
end
Events.OnFillInventoryObjectContextMenu.Remove(UnwrittenChroniclesDev.CtxProbe.invFill)
Events.OnFillInventoryObjectContextMenu.Add(UnwrittenChroniclesDev.CtxProbe.invFill)

function UnwrittenChroniclesDev.CtxProbe.invEmpty(plNum, context)
    UnwrittenChroniclesDev.CtxProbe.count("invNoItems")
end
LuaEventManager.AddEvent("OnFillInventoryContextMenuNoItems")
Events.OnFillInventoryContextMenuNoItems.Remove(UnwrittenChroniclesDev.CtxProbe.invEmpty)
Events.OnFillInventoryContextMenuNoItems.Add(UnwrittenChroniclesDev.CtxProbe.invEmpty)

function UnwrittenChroniclesDev.CtxProbe.blockers()
    local lines = {}
    if not UnwrittenChroniclesDev.UI or not UnwrittenChroniclesDev.UI.getOpen then return lines end
    local sw = getCore():getScreenWidth()
    local sh = getCore():getScreenHeight()
    for _, entry in ipairs(UnwrittenChroniclesDev.UI.getOpen()) do
        if entry.depth == 0 and tonumber(entry.width) and tonumber(entry.height)
        and entry.width >= sw * 0.6 and entry.height >= sh * 0.6 then
            lines[#lines + 1] = string.format("%s x=%s y=%s %sx%s", tostring(entry.name),
                tostring(entry.x), tostring(entry.y), tostring(entry.width), tostring(entry.height))
        end
    end
    return lines
end

function UnwrittenChroniclesDev.CtxProbe.options(context)
    if not context or not context.options then return "none" end
    local names = {}
    for _, option in ipairs(context.options) do
        names[#names + 1] = tostring(option.name)
    end
    return table.concat(names, " | ")
end

function UnwrittenChroniclesDev.CtxProbe.report()
    local probe = UnwrittenChroniclesDev.CtxProbe
    local hits = probe.hits or {}
    local line = "hits worldReal=" .. tostring(hits.worldReal)
        .. " worldTest=" .. tostring(hits.worldTest)
        .. " worldFill=" .. tostring(hits.worldFill)
        .. " worldFillTest=" .. tostring(hits.worldFillTest)
        .. " invFill=" .. tostring(hits.invFill)
        .. " invNoItems=" .. tostring(hits.invNoItems)
    print(line)
    local g = probe.gates
    if g then
        print("gates speed=" .. tostring(g.speed) .. " dead=" .. tostring(g.dead)
            .. " asleep=" .. tostring(g.asleep) .. " state=" .. tostring(g.state)
            .. " fishing=" .. tostring(g.fishing) .. " noInvMenu=" .. tostring(g.noInvMenu)
            .. " radial=" .. tostring(g.radial) .. " hidden=" .. tostring(g.hidden)
            .. " wrapped=" .. tostring(g.wrapped)
            .. " allowInteract=" .. tostring(g.safehouseAllowInteract)
            .. " fetchC=" .. tostring(g.fetchC))
        if g.error then print("gates error: " .. tostring(g.error)) end
    else
        print("gates: no real world right-click captured since reset")
    end
    local cm = getPlayerContextMenu(0)
    if not cm then
        print("menu: none")
    else
        print("menu visible=" .. tostring(cm:isVisible())
            .. " anyVisible=" .. tostring(cm:isAnyVisible())
            .. " isEmpty=" .. tostring(cm.isEmpty and cm:isEmpty())
            .. " numOptions=" .. tostring(cm.numOptions)
            .. " optionCount=" .. tostring(#(cm.options or {}))
            .. " x=" .. tostring(cm:getX()) .. " y=" .. tostring(cm:getY())
            .. " w=" .. tostring(cm:getWidth()) .. " h=" .. tostring(cm:getHeight()))
        print("menu options: " .. UnwrittenChroniclesDev.CtxProbe.options(cm))
    end
    for _, blocker in ipairs(UnwrittenChroniclesDev.CtxProbe.blockers()) do
        print("blocker: " .. blocker)
    end
end

function UnwrittenChroniclesDev.CtxProbe.reset()
    UnwrittenChroniclesDev.CtxProbe.hits = {}
    UnwrittenChroniclesDev.CtxProbe.gates = nil
end
