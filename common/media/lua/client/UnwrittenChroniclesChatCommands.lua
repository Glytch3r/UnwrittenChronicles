if not isClient() then return end
require "UnwrittenChroniclesChatEvents"

UnwrittenChronicles = UnwrittenChronicles or {}
UnwrittenChronicles.Chat = UnwrittenChronicles.Chat or {}
local Chat = UnwrittenChronicles.Chat

if Chat.isB41 == nil then Chat.isB41 = UnwrittenChronicles.isB41 end
if Chat.isB41() then return end

Chat.prefixes = Chat.prefixes or { "/" }

function Chat.looksLikeCommand(str)
    if type(str) ~= "string" then return false end
    for i = 1, #Chat.prefixes do
        if luautils.stringStarts(str, Chat.prefixes[i]) then return true end
    end
    return false
end

function Chat.handleCommand(self)
    local chat = ISChat.instance
    local text = chat and chat.textEntry and chat.textEntry:getText() or nil

    if not Chat.looksLikeCommand(text) then return false end

    local author = getPlayer and getPlayer() and getPlayer():getUsername() or "unknown"
    if not Chat.fire(author, text) then return false end

    if chat then
        if chat.unfocus then chat:unfocus() end
        if chat.textEntry and chat.textEntry.setText then chat.textEntry:setText("") end
    end
    return true
end

function Chat.refreshHooks()
    if not Chat.registerChatHook or not Chat.installChatChain then return end
    Chat.registerChatHook("commands", Chat.handleCommand, 10)
    Chat.installChatChain()
end

Chat.refreshHooks()

function Chat.onGameStart()
    Chat.refreshHooks()
end
Events.OnGameStart.Remove(Chat.onGameStart)
Events.OnGameStart.Add(Chat.onGameStart)

function Chat.onCreatePlayer(plNum, pl)
    Chat.refreshHooks()
end
Events.OnCreatePlayer.Remove(Chat.onCreatePlayer)
Events.OnCreatePlayer.Add(Chat.onCreatePlayer)

Chat.Debug = Chat.Debug or {}

function Chat.Debug.fire(msgStr)
    local author = getPlayer and getPlayer() and getPlayer():getUsername() or "console"
    return Chat.fire(author, msgStr)
end

function Chat.Debug.status()
    return "handlers=" .. tostring(OnModChatCommand.Count())
        .. " hooked=" .. tostring(ISChat and ISChat.onCommandEntered == Chat.runChatHooks)
end
