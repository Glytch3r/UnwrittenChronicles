-- Server-authoritative access check for UnwrittenChroniclesZ admin tools.
local MODULE = "UnwrittenChroniclesZ_access"
local COMMAND = "accessResult"
local LOST_COMMAND = "accessLost"
local CHECK_INTERVAL = 1000

UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}
UnwrittenChroniclesRestore.Access = UnwrittenChroniclesRestore.Access or {}
UnwrittenChroniclesRestore.Access.prevAdm = UnwrittenChroniclesRestore.Access.prevAdm or {}
UnwrittenChroniclesRestore.Access.lastCheck = UnwrittenChroniclesRestore.Access.lastCheck or 0

local function isUnwrittenChroniclesZAdmin(player)
    return player and player:getAccessLevel() == "admin"
end

function UnwrittenChroniclesRestore.Access.onClientCommand(module, command, player, args)
    if module ~= MODULE or command ~= "requestAccess" then
        return
    end

    sendServerCommand(player, MODULE, COMMAND, {
        authorized = isUnwrittenChroniclesZAdmin(player),
    })
end
Events.OnClientCommand.Remove(UnwrittenChroniclesRestore.Access.onClientCommand)
Events.OnClientCommand.Add(UnwrittenChroniclesRestore.Access.onClientCommand)

function UnwrittenChroniclesRestore.Access.watchAdminLoss()
    if not isServer or not isServer() then return end

    local now = getTimestampMs and getTimestampMs() or os.time() * 1000
    if (now - UnwrittenChroniclesRestore.Access.lastCheck) < CHECK_INTERVAL then return end
    UnwrittenChroniclesRestore.Access.lastCheck = now

    local pls = getOnlinePlayers and getOnlinePlayers() or nil
    if not pls then return end

    local seen = {}
    local lost = {}

    for index = 0, pls:size() - 1 do
        local pl = pls:get(index)
        local user = pl and pl:getUsername() or nil
        if user and user ~= "" then
            local adm = UnwrittenChroniclesRestore.isAdm(pl)
            seen[user] = adm
            if UnwrittenChroniclesRestore.Access.prevAdm[user] and not adm then
                lost[#lost + 1] = pl
            end
            UnwrittenChroniclesRestore.Access.prevAdm[user] = adm
        end
    end

    for user in pairs(UnwrittenChroniclesRestore.Access.prevAdm) do
        if not seen[user] then
            UnwrittenChroniclesRestore.Access.prevAdm[user] = nil
        end
    end

    for i = 1, #lost do
        sendServerCommand(lost[i], MODULE, LOST_COMMAND, {})
    end
end
Events.OnTick.Remove(UnwrittenChroniclesRestore.Access.watchAdminLoss)
Events.OnTick.Add(UnwrittenChroniclesRestore.Access.watchAdminLoss)
