if not isClient() then return end

SquadManager = SquadManager or {}
if not SquadManager.isB41 then require "SquadManager/SquadManager_Shared" end
if SquadManager.isB41() then return end

require "Chat/ISChat"
require "UnwrittenChroniclesChatEvents"

SquadManager.Chat = SquadManager.Chat or {}
local C = SquadManager.Chat

C.tab = nil
C.stream = nil
C.pending = {}

function C.isSquadTab(chatText)
    return chatText ~= nil and chatText.tabID == SquadManager.tabID
end

function C.exists()
    local chat = ISChat.instance
    if not chat or type(chat.tabs) ~= "table" then return false end
    for _, tab in ipairs(chat.tabs) do
        if tab and tab.tabID == SquadManager.tabID then
            C.tab = tab
            return true
        end
    end
    C.tab = nil
    return false
end

function C.installStream()
    if C.stream then return C.stream end
    for _, stream in ipairs(ISChat.allChatStreams) do
        if stream.name == "squad" then
            C.stream = stream
            return stream
        end
    end
    C.stream = {
        name = "squad",
        command = "/squad ",
        shortCommand = "/sq ",
        tabID = SquadManager.tabID + 1,
    }
    table.insert(ISChat.allChatStreams, C.stream)
    return C.stream
end

function C.uninstallStream()
    if not C.stream then return end
    for i, stream in ipairs(ISChat.allChatStreams) do
        if stream == C.stream then
            table.remove(ISChat.allChatStreams, i)
            break
        end
    end
    C.stream = nil
end

function C.escape(str)
    return tostring(str or ""):gsub("<", "&lt;"):gsub(">", "&gt;")
end

function C.fontSize()
    local chat = ISChat.instance
    local font = chat and chat.chatFont or nil
    if font == nil or font == "" then font = "medium" end
    return font
end

function C.prefix(author)
    local chat = ISChat.instance
    local col = SquadManager.colors.squad
    local line = "<RGB:" .. col.r .. "," .. col.g .. "," .. col.b .. "> <SIZE:" .. C.fontSize() .. "> "
    if not chat or chat.showTimestamp then
        local ok, stamp = pcall(getHourMinute)
        if ok and stamp then line = line .. "[" .. stamp .. "]" end
    end
    if not chat or chat.showTitle then
        line = line .. "[" .. SquadManager.tabTitle .. "]"
    end
    if author and (not chat or chat.showAuthor ~= false) then
        line = line .. "[" .. C.escape(author) .. "]"
    end
    if author then line = line .. ": " end
    return line
end

function C.message(author, text)
    local msg = { author = author, text = tostring(text or "") }
    function msg:getAuthor() return self.author end
    function msg:getText() return self.text end
    function msg:setText(value) self.text = tostring(value or "") end
    function msg:getTextWithPrefix()
        return C.prefix(self.author) .. C.escape(self.text)
    end
    return msg
end

function C.addTab()
    local chat = ISChat.instance
    if not chat or type(chat.createTab) ~= "function" then return end
    if C.exists() then return end
    C.installStream()
    ISChat.onTabAdded(SquadManager.tabTitle, SquadManager.tabID)
    if not C.exists() then
        C.uninstallStream()
        return
    end
    C.registerHook()
    C.flushPending()
end

function C.removeTab()
    local chat = ISChat.instance
    if not chat then C.refreshChatChain(); C.tab = nil; C.pending = {}; return end
    if not C.exists() then C.refreshChatChain(); return end
    if C.isSquadTab(chat.chatText) then
        local fallback = chat.defaultTab or chat.tabs[1]
        if fallback and chat.panel and fallback ~= C.tab and chat.panel.viewList then
            chat.panel:activateView(fallback.tabTitle)
        end
    end
    ISChat.onTabRemoved(SquadManager.tabTitle, SquadManager.tabID)
    C.refreshChatChain()
    C.tab = nil
    C.uninstallStream()
    C.pending = {}
end

function C.flushPending()
    for _, entry in ipairs(C.pending) do
        C.addLine(entry.author, entry.text)
    end
    C.pending = {}
end

function C.addLine(author, text)
    local chat = ISChat.instance
    if not chat then return end
    if not C.exists() then
        if #C.pending < 20 then
            table.insert(C.pending, { author = author, text = text })
        end
        return
    end
    local message = C.message(author, text)
    local ok = pcall(ISChat.addLineInChat, message, SquadManager.tabID)
    if not ok then C.tab = nil end
end

function C.addMessage(user, text)
    C.addLine(user, text)
end

function C.addSystemLine(text)
    C.addLine(nil, text)
end

function C.slowBlocked(chat, pl)
    if pl:getRole():hasCapability(Capability.IgnoreChatSlowMode) then return false end
    return (chat.timerMessageSlowMode or 0) > getTimestampMs()
end

function C.armSlowMode(chat, pl)
    if pl:getRole():hasCapability(Capability.IgnoreChatSlowMode) then return end
    local seconds = getServerOptions():getInteger("ChatMessageSlowModeTime") or 0
    chat.timerMessageSlowMode = getTimestampMs() + (seconds * 1000)
end

function C.squadPrefix(command)
    if type(command) ~= "string" then return nil end
    if luautils.stringStarts(command, "/squad ") or luautils.stringStarts(command, "/sq ") then
        return command
    end
    if command == "/squad" or command == "/sq" then return command end
    return nil
end

function C.stripPrefix(command)
    local _, last = command:find("^(%/%S+)")
    if last then return command:sub(last + 1) end
    return ""
end

function C.handleSquadCommand(self)
    local chat = ISChat.instance
    local command = chat and chat.textEntry and chat.textEntry:getText() or nil
    local prefixed = C.squadPrefix(command)
    if not prefixed and not C.isSquadTab(chat and chat.chatText) then return false end
    if not chat then return false end
    chat:unfocus()
    if prefixed then
        command = C.stripPrefix(prefixed)
    end
    command = command and command:gsub("[\n\r]", " ") or ""
    command = command:match("^%s*(.-)%s*$") or ""
    if command == "" then return true end

    local pl = getPlayer()
    if not pl then return true end
    if not SquadManager.isActive() then
        pl:setHaloNote("No active squad. Commence the squad first.", 200, 60, 60, 255)
        return true
    end
    if C.slowBlocked(chat, pl) then
        chat.showSlowModeFeedback = true
        return true
    end
    if #command > 140 then
        command = command:sub(1, 140)
    end
    chat:logChatCommand(prefixed or command)
    SquadManager.send(SquadManager.commands.chat, { text = command })
    C.armSlowMode(chat, pl)
    return true
end

function C.activateSquadView(self)
    if self.tabCnt > 1 and self.panel and self.panel.activeView then
        self.chatText = self.panel.activeView.view
    end
    local title = self.chatText and self.chatText.tabTitle
    if title and self.panel and self.panel.blinkTabs then
        for int = #self.panel.blinkTabs, 1, -1 do
            if self.panel.blinkTabs[int] == title then
                table.remove(self.panel.blinkTabs, int)
            end
        end
    end
    for int, tab in ipairs(self.tabs or {}) do
        if tab.tabTitle == title then
            self.currentTabID = int
            break
        end
    end
end

function C.onActivateView(self)
    if C.inActivate then return end
    local base = C.activateViewHook
    if not base or base == C.onActivateView then return end
    local target = self.chatText
    if self.tabCnt > 1 and self.panel and self.panel.activeView and self.panel.activeView.view then
        target = self.panel.activeView.view
    end
    if C.isSquadTab(target) then
        C.activateSquadView(self)
        return
    end
    C.inActivate = true
    local ok, err = pcall(base, self)
    C.inActivate = nil
    if ok then return end
    if C.isSquadTab(self.chatText) then return end
    error(err)
end

function C.registerHook()
    C.refreshChatChain()
end

function C.unregisterHook()
    C.hookActive = false
    local ucChat = UnwrittenChronicles and UnwrittenChronicles.Chat
    if not ucChat or not ucChat.unregisterChatHook then return end
    ucChat.unregisterChatHook("squad")
end

function C.refreshChatChain()
    local ucChat = UnwrittenChronicles and UnwrittenChronicles.Chat
    if not ucChat then return end
    local enabled = type(SquadManager.isEnabled) == "function" and SquadManager.isEnabled() or false
    if enabled and ISChat.instance then
        C.hookActive = true
        if ucChat.registerChatHook then
            ucChat.registerChatHook("squad", C.handleSquadCommand, 20)
        end
    else
        C.hookActive = false
        if ucChat.unregisterChatHook then ucChat.unregisterChatHook("squad") end
    end
    if ucChat.installChatChain then ucChat.installChatChain() end
end

function C.refreshHooks()
    local view = ISChat.onActivateView
    if view ~= C.onActivateView then
        if C.activateViewHook == nil or (view ~= C.installedActivate and view ~= C.activateViewHook) then
            C.activateViewHook = view
        end
        C.installedActivate = C.onActivateView
        ISChat.onActivateView = C.onActivateView
    end

    C.refreshChatChain()
end

C.refreshHooks()

function C.onGameStart()
    C.refreshHooks()
    if SquadManager.isActive() then
        C.addTab()
    else
        C.removeTab()
    end
end
Events.OnGameStart.Remove(C.onGameStart)
Events.OnGameStart.Add(C.onGameStart)

function C.onCreatePlayer(plNum, pl)
    C.refreshHooks()
    if not pl or not pl:isLocalPlayer() then return end
    C.pending = {}
    if SquadManager.isActive() then C.addTab() end
end
Events.OnCreatePlayer.Remove(C.onCreatePlayer)
Events.OnCreatePlayer.Add(C.onCreatePlayer)

function C.onMainMenuEnter()
    C.removeTab()
    C.unregisterHook()
end
Events.OnMainMenuEnter.Remove(C.onMainMenuEnter)
Events.OnMainMenuEnter.Add(C.onMainMenuEnter)

function C.onDisconnect()
    C.removeTab()
    C.unregisterHook()
end
Events.OnDisconnect.Remove(C.onDisconnect)
Events.OnDisconnect.Add(C.onDisconnect)

function C.test(text)
    C.addMessage(SquadManager.username() or "Tester", text or "Squad chat test.")
    return "ok"
end
