UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}

UnwrittenChroniclesRestore.DiscTunnel = UnwrittenChroniclesRestore.DiscTunnel or {}

local DT = UnwrittenChroniclesRestore.DiscTunnel

DT.module = "UnwrittenChroniclesDiscTunnel"
DT.storeName = "UnwrittenChroniclesDiscTunnel_Data"
DT.adminConfigStoreName = "UnwrittenChroniclesDiscTunnel_Config"
DT.commands = {
    run = "run",
    status = "status",
}
DT.adminCommands = {
    clear = "clear",
    save = "save",
    players = "players",
    factions = "factions",
    fps = "fps",
    moddata = "moddata",
    setadmins = "setadmins",
    status = "status",
}

local function isAdminPlayer(pl)
    if not pl then return false end
    if not pl.getAccessLevel then return false end
    return string.lower(tostring(pl:getAccessLevel() or "")) == "admin"
end

local function trim(value)
    if value == nil then return "" end
    return tostring(value):match("^%s*(.-)%s*$")
end

local function now()
    if type(getTimestampMs) == "function" then
        local ok, ms = pcall(getTimestampMs)
        if ok and tonumber(ms) then return ms end
    end
    if type(getTimestamp) == "function" then
        local ok, sec = pcall(getTimestamp)
        if ok and tonumber(sec) then return sec * 1000 end
    end
    return os.time() * 1000
end

local function onlinePlayers()
    local players = getOnlinePlayers and getOnlinePlayers() or nil
    if not players then return {} end
    local list = {}
    for index = 0, players:size() - 1 do
        local pl = players:get(index)
        if pl and pl.getUsername then list[#list + 1] = pl end
    end
    return list
end

local function factionNameOf(pl)
    if not pl then return "No Faction" end
    local faction = nil
    if pl.getFaction then
        local ok, result = pcall(function() return pl:getFaction() end)
        if ok then faction = result end
    end
    if not faction then return "No Faction" end
    local ok, name = pcall(function() return faction:getName() end)
    if ok and name then return name end
    return "No Faction"
end

local function broadcastAll(module, command, payload)
    local players = getOnlinePlayers and getOnlinePlayers() or nil
    if not players then return end
    for index = 0, players:size() - 1 do
        local pl = players:get(index)
        if pl and pl.getUsername then
            sendServerCommand(pl, module, command, payload)
        end
    end
end

local function formatList(entries)
    local lines = {}
    for index = 1, #entries do
        lines[index] = tostring(entries[index])
    end
    return table.concat(lines, "\n")
end

local function buildPlayerReport()
    local entries = {}
    local players = onlinePlayers()
    for index = 1, #players do
        local pl = players[index]
        local username = tostring(pl:getUsername())
        local ping = "n/a"
        local fps = "n/a"
        if pl.getPing then
            local ok, value = pcall(function() return pl:getPing() end)
            if ok and value then ping = tostring(math.floor(tonumber(value) or 0)) end
        end
        entries[index] = username .. " | ping: " .. ping .. " | fps: " .. fps
    end
    if #entries == 0 then return "No players online." end
    return formatList(entries)
end

local function buildFactionReport()
    local groups = {}
    local order = {}
    local players = onlinePlayers()
    for index = 1, #players do
        local pl = players[index]
        local name = factionNameOf(pl)
        if not groups[name] then
            groups[name] = {}
            order[#order + 1] = name
        end
        groups[name][#groups[name] + 1] = tostring(pl:getUsername())
    end
    table.sort(order, function(left, right) return string.lower(left) < string.lower(right) end)
    local lines = {}
    for index = 1, #order do
        local name = order[index]
        local members = groups[name]
        table.sort(members, function(left, right) return string.lower(left) < string.lower(right) end)
        lines[index] = name .. " (" .. #members .. "): " .. table.concat(members, ", ")
    end
    if #lines == 0 then return "No players online." end
    return formatList(lines)
end

local function buildModDataReport()
    if not (ModData and ModData.getTableNames) then return "ModData API unavailable on this build." end
    local names = ModData.getTableNames()
    if not names then return "No ModData tables found." end
    local lines = {}
    for index = 0, names:size() - 1 do
        local name = names:get(index)
        lines[#lines + 1] = tostring(name)
    end
    if #lines == 0 then return "No ModData tables found." end
    return formatList(lines)
end

local function doClear(pl, args)
    if not isAdminPlayer(pl) then return false, "admin access required" end
    if type(args) ~= "table" then return false, "bad args" end
    local delay = tonumber(args.delay) or 5
    delay = math.max(1, math.min(600, math.floor(delay)))
    if type(SendCommandToServer) == "function" then
        SendCommandToServer("/clear")
    end
    return true, "clear requested with " .. delay .. "s delay"
end

local function doSave(pl, args)
    if not isAdminPlayer(pl) then return false, "admin access required" end
    if type(SendCommandToServer) == "function" then
        SendCommandToServer("/save")
    end
    return true, "save requested"
end

local handlers = {
    clear = doClear,
    save = doSave,
}

local function execute(pl, args)
    if not pl then return false, "no player context" end
    if not isAdminPlayer(pl) then return false, "admin access required" end
    if type(args) ~= "table" then return false, "bad args" end
    local action = trim(args.action)
    if action == "" then return false, "missing action" end
    local handler = handlers[action]
    if not handler then return false, "unknown action: " .. action end
    return handler(pl, args)
end

local function dispatch(pl, args)
    if not isAdminPlayer(pl) then return false, "admin access required" end
    if type(args) ~= "table" then return false, "bad args" end
    local action = trim(args.action)
    if action == "" then return false, "missing action" end
    if action == "players" or action == "factions" or action == "moddata" or action == "fps" then
        local body
        if action == "players" then body = buildPlayerReport()
        elseif action == "factions" then body = buildFactionReport()
        elseif action == "moddata" then body = buildModDataReport()
        else body = buildPlayerReport() end
        sendServerCommand(pl, DT.module, "result", { action = action, text = tostring(body) })
        return true, tostring(body)
    end
    local handler = handlers[action]
    if not handler then return false, "unknown action: " .. action end
    return handler(pl, args)
end

local function onClientCommand(module, command, pl, args)
    if module ~= DT.module then return end
    if command ~= DT.commands.run then return end
    local ok, message = execute(pl, args)
    if ok then
        print("[DiscTunnel] " .. tostring(pl and pl:getUsername()) .. " ran " .. tostring(args and args.action))
    else
        print("[DiscTunnel] refused: " .. tostring(message))
    end
end

function DT.run(pl, args)
    return execute(pl, args)
end

function DT.report(pl, args)
    return dispatch(pl, args)
end

function DT.status(pl)
    if not isAdminPlayer(pl) then return false, "admin access required" end
    local players = onlinePlayers()
    sendServerCommand(pl, DT.module, "result", {
        action = "status",
        text = "online: " .. #players .. " | config store: " .. DT.adminConfigStoreName,
    })
    return true
end

function DT.setAdmins(pl, userIds)
    if not isAdminPlayer(pl) then return false, "admin access required" end
    if type(userIds) ~= "table" then return false, "user ids must be a table" end
    local store = ModData.getOrCreate(DT.adminConfigStoreName)
    store.admins = userIds
    store.updatedAt = now()
    if ModData.transmit then ModData.transmit(DT.adminConfigStoreName) end
    return true, "admin ids saved: " .. #userIds
end

function DT.onServerStarted()
    local store = ModData.getOrCreate(DT.adminConfigStoreName)
    store.admins = store.admins or {}
    store.updatedAt = now()
    print("[DiscTunnel] ready, admin config loaded from " .. DT.adminConfigStoreName)
end

Events.OnClientCommand.Remove(onClientCommand)
Events.OnClientCommand.Add(onClientCommand)
Events.OnServerStarted.Remove(DT.onServerStarted)
Events.OnServerStarted.Add(DT.onServerStarted)