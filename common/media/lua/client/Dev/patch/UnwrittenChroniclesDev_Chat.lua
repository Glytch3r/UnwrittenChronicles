require "Chat/ISChat"

UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.hook = UnwrittenChroniclesDev.hook or {}
UnwrittenChroniclesDev.hook.ISChat_addLineInChat = UnwrittenChroniclesDev.hook.ISChat_addLineInChat or ISChat.addLineInChat
UnwrittenChroniclesZ = UnwrittenChroniclesZ or {}
UnwrittenChroniclesDev.hook.ISChat_logChatCommand = UnwrittenChroniclesDev.hook.ISChat_logChatCommand or ISChat.logChatCommand
UnwrittenChroniclesDev.hook.ISChat_onCommandEntered = UnwrittenChroniclesDev.hook.ISChat_onCommandEntered or ISChat.onCommandEntered
UnwrittenChroniclesDev.Chat = UnwrittenChroniclesDev.Chat or {}
UnwrittenChroniclesDev.Chat.originalOnCommandEntered = UnwrittenChroniclesDev.Chat.originalOnCommandEntered or UnwrittenChroniclesDev.hook.ISChat_onCommandEntered

ISChat.BlinkEnabled = true

function ISChat.setAllTabBlinking(enabled)
    ISChat.BlinkEnabled = enabled ~= false

    local chat = ISChat.instance
    if chat and chat.panel and not ISChat.BlinkEnabled then
        chat.panel.blinkTabs = {}
    end
end

function ISChat.addLineInChat(message, tabID)
    local panel

    if not ISChat.BlinkEnabled and ISChat.instance then
        panel = ISChat.instance.panel
        if panel then
            panel._savedBlinkTabs = panel.blinkTabs
            panel.blinkTabs = {}
        end
    end

    UnwrittenChroniclesDev.hook.ISChat_addLineInChat(message, tabID)

    if panel and panel._savedBlinkTabs then
        panel.blinkTabs = panel._savedBlinkTabs
        panel._savedBlinkTabs = nil
    end
end

-----------------------            ---------------------------

function UnwrittenChroniclesDev.autoRemoveBlink()
    if not UnwrittenChroniclesRestore.isAdm() then return end
    ISChat.setAllTabBlinking(false)
end

Events.EveryTenMinutes.Remove(UnwrittenChroniclesDev.autoRemoveBlink)
Events.EveryTenMinutes.Add(UnwrittenChroniclesDev.autoRemoveBlink)

function UnwrittenChroniclesDev.isInKosZone(pl)
    local border = UnwrittenChroniclesDev.Zones and UnwrittenChroniclesDev.Zones.Border
    local zone = border and border.getAuthorityAt and border.getAuthorityAt(pl:getX(), pl:getY(), pl:getZ())
    return zone and zone.features and zone.features.isKos == true
end

function UnwrittenChroniclesDev.serverMsgCmd(cmd)
    local pl = getPlayer()
    if not pl or type(cmd) ~= "string" then return false end

    local keyword, args = cmd:match("^%s*(/%S+)%s*(.-)%s*$")
    if not keyword or string.lower(keyword) ~= "/servermsg" then return false end

    local functionName, functionArgs = args:match("^(%S+)%s*(.-)%s*$")
    if not functionName or functionName:sub(1, 5) ~= "rcon_" then return false end
    if not UnwrittenChroniclesRestore.isAdm(pl) then return true end

    local handler = _G[functionName:sub(6)]
    if type(handler) == "function" then
        handler(functionArgs)
    end
    return true
end

function UnwrittenChroniclesDev.chatCmd(cmd)
    local pl = getPlayer()
    if not pl or type(cmd) ~= "string" then return end
    local user = pl:getUsername()
    local keyword, args = cmd:match("^%s*(/%S+)%s*(.-)%s*$")
    local command = keyword and string.lower(keyword) or ""
    local isAdm = UnwrittenChroniclesRestore.isAdm(pl)  
    if command == "/stuck" or command == "/unstuck" then
        if UnwrittenChroniclesDev.isInKosZone(pl) then
            pl:setHaloNote("Cannot use unstuck command inside a KoS zone.", 250, 0, 0, 180)
            return
        end
        if UnwrittenChroniclesDev.TP and UnwrittenChroniclesDev.TP.reboundCountdown then
            UnwrittenChroniclesDev.TP.reboundCountdown(true)
        end

    elseif command == "/promo" then
        UnwrittenChroniclesPromo.PlayerPanel.OpenPanel()
    elseif command == "/glytch" or command == "/glytch3r" then
        local player = getSpecificPlayer(0)
        if player then
            sendClientCommand(player, "UnwrittenChroniclesPromo", "redeemBuiltin", { code = command:sub(2) })
        end
    elseif command == "/mail" then
        UnwrittenChroniclesMail.PlayerPanel.OpenPanel()
    elseif command == "/mailadmin" then
        if isAdm then UnwrittenChroniclesMail.AdminPanel.OpenPanel() end
    elseif command == "/rebound" then
        if isAdm then
            if isClient() then
                sendClientCommand("UnwrittenChroniclesDevTP", "adminRebound", { username = args ~= "" and args:gsub('^"(.*)"$', '%1') or nil })
            elseif (args == "" or args == user) then
                UnwrittenChroniclesDev.TP.rebound(pl)
            end
        end
    elseif command == "/cage" then
        if not isAdm then return end
        local username, value = args:match('^"(.-)"%s+(%S+)$')
        if not username then username, value = args:match('^(.-)%s+(%S+)$') end
        if value and string.lower(value) ~= "true" and string.lower(value) ~= "false" then username, value = args, nil end
        username = (username or args):gsub('^"(.*)"$', '%1')
        local isCaged = nil
        if value ~= nil then isCaged = string.lower(value) == "true" end
        if isClient() then
            sendClientCommand("UnwrittenChroniclesDevCage", "chatSet", { username = username ~= "" and username or nil, isCaged = isCaged })
        elseif UnwrittenChroniclesRestore.isAdm(pl) and UnwrittenChroniclesDev.Cage and UnwrittenChroniclesDev.Cage.requestSet then
            username = username ~= "" and username or user
            if isCaged == nil then isCaged = not UnwrittenChroniclesDev.Cage.isTargetCaged(pl) end
            UnwrittenChroniclesDev.Cage.requestSet(username, isCaged)
        end
    elseif command == "/die" then
        local target = (args ~= "") and args:gsub('^"(.*)"$', '%1') or nil
        if target and isAdm then
            sendClientCommand("UnwrittenChroniclesRcon", "run", { cmd = "die", user = target })
        elseif pl:isAlive() then
            UnwrittenChroniclesZ.die()
        end
    elseif command == "/uncage" then
        if isAdm then
            local target = (args ~= "") and args:gsub('^"(.*)"$', '%1') or user
            sendClientCommand("UnwrittenChroniclesRcon", "run", { cmd = "uncage", user = target })
        end
    elseif command == "/scare" and isAdm then
        local target = (args ~= "") and args:gsub('^"(.*)"$', '%1') or nil
        if target then
            sendClientCommand("UnwrittenChroniclesRcon", "run", { cmd = "scare", user = target })
        else
            getSoundManager():PlayWorldSound("ZombieSurprisedPlayer", pl:getSquare(), 0, 5, 5, false)
        end
    elseif command == "/help" then
        UnwrittenChroniclesDev.printHelp()
    end
end

function UnwrittenChroniclesDev.printHelp()
    local pl = getPlayer()
    if not pl then return end
    local lines = {
        "UnwrittenChronicles commands:",
        "/stuck  /unstuck   teleport out of where you are stuck",
        "/promo             open the promo code panel",
        "/glytch           redeem the built-in glytch scarecrow reward",
        "/glytch3r         redeem the built-in glytch3r scarecrow reward",
        "/mail              open the mail panel",
        "/die [name]        end a life (self, or a named target if admin)",
        "/help              show this list",
    }
    if UnwrittenChroniclesRestore.isAdm(pl) then
        lines[#lines + 1] = "/mailadmin         open the admin mail panel"
        lines[#lines + 1] = "/rebound [name]    send a player back to their rebound point"
        lines[#lines + 1] = "/cage [name] [true|false]  cage a player"
        lines[#lines + 1] = "/uncage [name]     release a player from the cage"
        lines[#lines + 1] = "/scare [name]      play a scare sound at a player"
    end
    for i = 1, #lines do
        pl:addLineChatElement(lines[i])
    end
end

function UnwrittenChroniclesDev.Chat.isHandledCommand(command)
    if type(command) ~= "string" then return false end
    local keyword = command:match("^%s*(/%S+)")
    if not keyword then return false end
    keyword = string.lower(keyword)
    return keyword == "/stuck" or keyword == "/unstuck" or keyword == "/promo"
        or keyword == "/glytch" or keyword == "/glytch3r"
        or keyword == "/mail" or keyword == "/mailadmin"
        or keyword == "/rebound" or keyword == "/cage" or keyword == "/uncage" or keyword == "/die"
        or keyword == "/scare" or keyword == "/help"
end

function UnwrittenChroniclesDev.Chat.onCommandEntered(self)
    local chat = ISChat.instance
    local command = chat and chat.textEntry and chat.textEntry:getText() or nil
    if UnwrittenChroniclesRestore.isCageRestricted and UnwrittenChroniclesRestore.isCageRestricted() then
        local keyword = type(command) == "string" and command:match("^%s*(/%S+)") or nil
        local canManageCage = keyword and string.lower(keyword) == "/cage"
            and UnwrittenChroniclesRestore.isAdm(getPlayer())
        if not canManageCage then return UnwrittenChroniclesRestore.onCageChatEntered(self) end
    end
    if UnwrittenChroniclesDev.Chat.isHandledCommand(command) then
        UnwrittenChroniclesDev.chatCmd(command)
        chat:logChatCommand(command)
        chat:unfocus()
        doKeyPress(false)
        chat.timerTextEntry = 20
        return
    end
    if UnwrittenChroniclesDev.serverMsgCmd(command) then
        self:unfocus()
        self:logChatCommand(command)
        doKeyPress(false)
        self.timerTextEntry = 20
        return
    end
    return UnwrittenChroniclesDev.Chat.originalOnCommandEntered(self)
end

function UnwrittenChroniclesDev.Chat.install()
    ISChat.onCommandEntered = UnwrittenChroniclesDev.Chat.onCommandEntered
    if ISChat.instance and ISChat.instance.textEntry then
        ISChat.instance.textEntry.onCommandEntered = ISChat.onCommandEntered
    end
    --[[
    local sentinel = UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.Sentinel
    if sentinel and sentinel.installHooks then
        sentinel.installHooks()
    end
]]
end

function UnwrittenChroniclesDev.Chat.chainEntry(chat)
    local entry = chat and chat.textEntry
    if not entry then return end
    local current = entry.onCommandEntered
    if current == UnwrittenChroniclesDev.Chat.onCommandEntered
        or current == UnwrittenChroniclesDev.Chat.entryHook then
        return
    end
    local base = current
    local function chained(...)
        local command = entry.getText and entry:getText() or nil
        if UnwrittenChroniclesDev.Chat.isHandledCommand(command) then
            return UnwrittenChroniclesDev.Chat.onCommandEntered(chat)
        end
        if base then return base(...) end
        return UnwrittenChroniclesDev.Chat.onCommandEntered(chat)
    end
    UnwrittenChroniclesDev.Chat.entryHook = chained
    entry.onCommandEntered = chained
end

function UnwrittenChroniclesDev.Chat.chainInstance()
    UnwrittenChroniclesDev.Chat.chainEntry(ISChat.instance)
end
Events.OnCreatePlayer.Remove(UnwrittenChroniclesDev.Chat.chainInstance)
Events.OnCreatePlayer.Add(UnwrittenChroniclesDev.Chat.chainInstance)
Events.OnGameStart.Remove(UnwrittenChroniclesDev.Chat.chainInstance)
Events.OnGameStart.Add(UnwrittenChroniclesDev.Chat.chainInstance)

UnwrittenChroniclesDev.Chat.install()
