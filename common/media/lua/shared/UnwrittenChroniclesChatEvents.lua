UnwrittenChronicles = UnwrittenChronicles or {}

function UnwrittenChronicles.isB41()
    local core = getCore and getCore() or nil
    if not core or not core.getGameVersion then return false end
    return core:getGameVersion():getMajor() == 41
end

UnwrittenChronicles.Chat = UnwrittenChronicles.Chat or {}
local Chat = UnwrittenChronicles.Chat

function Chat.newEvent(name)
    local handlers = {}
    local ev = { name = name or "event" }
    function ev.Add(func)
        if type(func) ~= "function" then return false end
        for i = 1, #handlers do
            if handlers[i] == func then return false end
        end
        table.insert(handlers, func)
        return true
    end
    function ev.Remove(func)
        local removed = false
        for i = #handlers, 1, -1 do
            if handlers[i] == func then
                table.remove(handlers, i)
                removed = true
            end
        end
        return removed
    end
    function ev.Count()
        return #handlers
    end
    function ev.Trigger(...)
        local snapshot = {}
        for i = 1, #handlers do snapshot[i] = handlers[i] end
        local handled = false
        for i = 1, #snapshot do
            local ok, res = pcall(snapshot[i], ...)
            if not ok then
                print("[OnModChatCommand] handler error: " .. tostring(res))
            elseif res == true then
                handled = true
            end
        end
        return handled
    end
    return ev
end

OnModChatCommand = OnModChatCommand or Chat.newEvent("OnModChatCommand")
if Events then Events.OnModChatCommand = OnModChatCommand end

function Chat.parse(msgStr)
    local str = tostring(msgStr or "")
    local tokens = {}
    for tok in str:gmatch("%S+") do
        table.insert(tokens, tok)
    end
    local cmd = tostring(tokens[1] or "")
    cmd = cmd:gsub("^/+/", "")
    return cmd, tokens[2], tokens[3], tokens
end

function Chat.fire(author, msgStr)
    local cmd, param1, param2, tokens = Chat.parse(msgStr)
    author = tostring(author or (getPlayer and getPlayer() and getPlayer():getUsername()) or "server")
    Chat.last = {
        author = author,
        msgStr = tostring(msgStr or ""),
        cmd = cmd,
        param1 = param1,
        param2 = param2,
        tokens = tokens,
    }
    return OnModChatCommand.Trigger(author, tostring(msgStr or ""), cmd, param1, param2, tokens)
end

Chat.chain = Chat.chain or { layers = {}, base = nil }
Chat.dispatchers = Chat.dispatchers or {}

function Chat.registerChatHook(id, fn, priority)
    if not isClient or not isClient() then return end
    if type(fn) ~= "function" or type(id) ~= "string" then return end
    priority = tonumber(priority) or 100
    local layers = Chat.chain.layers
    for _, layer in ipairs(layers) do
        if layer.id == id then
            layer.fn = fn
            layer.priority = priority
            table.sort(layers, function(a, b)
                if a.priority == b.priority then return a.id < b.id end
                return a.priority < b.priority
            end)
            return
        end
    end
    layers[#layers + 1] = { id = id, fn = fn, priority = priority }
    table.sort(layers, function(a, b)
        if a.priority == b.priority then return a.id < b.id end
        return a.priority < b.priority
    end)
end

function Chat.unregisterChatHook(id)
    if not isClient or not isClient() then return end
    local layers = Chat.chain.layers
    for i = #layers, 1, -1 do
        if layers[i].id == id then table.remove(layers, i) end
    end
end

function Chat.runChatHooks(self)
    local layers = Chat.chain.layers
    for i = 1, #layers do
        local layer = layers[i]
        local ok, handled = pcall(layer.fn, self)
        if not ok then
            print("[ChatHook] layer '" .. tostring(layer.id) .. "' error: " .. tostring(handled))
        elseif handled == true then
            return true
        end
    end
    local base = Chat.chain.base
    if base and base ~= Chat.runChatHooks then
        return base(self)
    end
    return false
end

function Chat.installChatChain()
    if not isClient or not isClient() then return end
    if not ISChat then return end
    local current = ISChat.onCommandEntered
    if current == nil then return end
    local known = false
    for _, fn in ipairs(Chat.dispatchers) do
        if fn == current then known = true break end
    end
    if not known then Chat.chain.base = current end
    local found = false
    for _, fn in ipairs(Chat.dispatchers) do
        if fn == Chat.runChatHooks then found = true break end
    end
    if not found then Chat.dispatchers[#Chat.dispatchers + 1] = Chat.runChatHooks end
    ISChat.onCommandEntered = Chat.runChatHooks
    local chat = ISChat.instance
    if chat and chat.textEntry then
        chat.textEntry.onCommandEntered = Chat.runChatHooks
    end
end
