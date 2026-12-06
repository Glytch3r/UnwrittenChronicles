require "Chat/ISChat"
require "ISUI/ISPanel"

UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesBan = UnwrittenChroniclesBan or {}
UnwrittenChroniclesBan.MODULE = "UnwrittenChroniclesBan"
UnwrittenChroniclesRestore.disablerState = UnwrittenChroniclesRestore.disablerState or {}

UnwrittenChroniclesRestore.CageInputBlocker = UnwrittenChroniclesRestore.CageInputBlocker or ISPanel:derive("UnwrittenChroniclesRestore_CageInputBlocker")

function UnwrittenChroniclesRestore.CageInputBlocker:onMouseDown()
    return true
end

function UnwrittenChroniclesRestore.CageInputBlocker:onMouseUp()
    return true
end

function UnwrittenChroniclesRestore.CageInputBlocker:onRightMouseDown()
    return true
end

function UnwrittenChroniclesRestore.CageInputBlocker:onRightMouseUp()
    return true
end

function UnwrittenChroniclesRestore.CageInputBlocker:onMouseWheel()
    return true
end

function UnwrittenChroniclesRestore.CageInputBlocker:onKeyPress(key)
    if ISChat.instance and getCore():isKey(KeybindId.TOGGLE_CHAT, key) then
        ISChat.instance.currentTabID = 1
        if ISChat.instance.tabs and ISChat.instance.tabs[1] then
            ISChat.instance.panel:activateView(ISChat.instance.tabs[1].tabTitle)
            ISChat.instance:onActivateView()
        end
        ISChat.instance:focus()
    end
    return true
end

function UnwrittenChroniclesRestore.CageInputBlocker:onKeyRepeat()
    return true
end

function UnwrittenChroniclesRestore.CageInputBlocker:onKeyRelease()
    return true
end

function UnwrittenChroniclesRestore.CageInputBlocker:new()
    local blocker = ISPanel.new(self, 0, 0, getCore():getScreenWidth(), getCore():getScreenHeight())
    blocker.backgroundColor = { r = 0, g = 0, b = 0, a = 0 }
    blocker.borderColor = { r = 0, g = 0, b = 0, a = 0 }
    blocker:setWantKeyEvents(true)
    return blocker
end

function UnwrittenChroniclesRestore.isCageRestricted()
    local pl = getPlayer and getPlayer() or nil
    local state = pl and UnwrittenChroniclesRestore.disablerState[pl] or nil
    return state and state.isCageRestricted == true or false
end

function UnwrittenChroniclesRestore.setCageInputBlocker(enabled)
    -- Cage movement rules still apply to admins, but their release controls must stay usable.
    local pl = getPlayer and getPlayer() or nil
    if enabled and pl and UnwrittenChroniclesRestore.isAdm(pl) then enabled = false end
    if enabled then
        if not UnwrittenChroniclesRestore.cageInputBlocker then
            UnwrittenChroniclesRestore.cageInputBlocker = UnwrittenChroniclesRestore.CageInputBlocker:new()
            UnwrittenChroniclesRestore.cageInputBlocker:initialise()
            UnwrittenChroniclesRestore.cageInputBlocker:addToUIManager()
        end
        UnwrittenChroniclesRestore.cageInputBlocker:setWidth(getCore():getScreenWidth())
        UnwrittenChroniclesRestore.cageInputBlocker:setHeight(getCore():getScreenHeight())
        UnwrittenChroniclesRestore.cageInputBlocker:setVisible(true)
        UnwrittenChroniclesRestore.cageInputBlocker:bringToTop()
        if ISChat.instance then ISChat.instance:bringToTop() end
        return
    end
    if UnwrittenChroniclesRestore.cageInputBlocker then
        UnwrittenChroniclesRestore.cageInputBlocker:setVisible(false)
        UnwrittenChroniclesRestore.cageInputBlocker:removeFromUIManager()
        UnwrittenChroniclesRestore.cageInputBlocker = nil
    end
end

function UnwrittenChroniclesRestore.onCageChatEntered(self)
    local chat = ISChat.instance
    local str = chat and chat.textEntry and chat.textEntry:getText() or ""
    str = string.gsub(str, "^/%a+%s*", "")
    str = string.gsub(str, "[\n\r]", " ")
    if chat then
        chat:unfocus()
        chat.timerTextEntry = 20
    end
    if str ~= "" and str ~= " " then processSayMessage(str) end
    doKeyPress(false)
end

function UnwrittenChroniclesRestore.refreshCageRestriction(pl)
    if not pl or pl ~= getPlayer() then return end
    local isCaged = UnwrittenChroniclesDev.Cage and UnwrittenChroniclesDev.Cage.isTargetCaged and UnwrittenChroniclesDev.Cage.isTargetCaged(pl) or false
    local state = UnwrittenChroniclesRestore.disablerState[pl]
    if state and state.isCageRestricted == isCaged then
        if isCaged then UnwrittenChroniclesRestore.setCageInputBlocker(true) end
        return
    end
    UnwrittenChroniclesRestore.Disabler(pl, isCaged, true)
end

function UnwrittenChroniclesRestore.Disabler(targ, disabled, isCageRestricted)
    if not targ then return end
    isCageRestricted = isCageRestricted == true
    local state = UnwrittenChroniclesRestore.disablerState[targ] or { disabled = false, isCageRestricted = false }
    if isCageRestricted then
        state.isCageRestricted = disabled == true
    else
        state.disabled = disabled == true
    end
    UnwrittenChroniclesRestore.disablerState[targ] = state
    local effectiveDisabled = state.disabled or state.isCageRestricted
    if effectiveDisabled then
        ISTimedActionQueue.clear(targ)
        targ:setAutoWalk(false)
    end
    targ:setIgnoreInputsForDirection(effectiveDisabled)
    targ:setAuthorizeMeleeAction(not effectiveDisabled)
    targ:setIgnoreMovement(effectiveDisabled)
    targ:setCanShout(not effectiveDisabled)
    targ:setBlockMovement(effectiveDisabled)
    JoypadState.disableClimbOver = effectiveDisabled
    JoypadState.disableSmashWindow = effectiveDisabled
    JoypadState.disableReload = effectiveDisabled
    JoypadState.disableGrab = effectiveDisabled
    JoypadState.disableInvInteraction = effectiveDisabled
    JoypadState.disableYInventory = effectiveDisabled
    JoypadState.disableControllerPrompt = effectiveDisabled
    JoypadState.disableMovement = effectiveDisabled
    ISBackButtonWheel.disablePlayerInfo = effectiveDisabled
    ISBackButtonWheel.disableCrafting = effectiveDisabled
    ISBackButtonWheel.disableTime = effectiveDisabled
    ISBackButtonWheel.disableMoveable = effectiveDisabled
    ISBackButtonWheel.disableZoomOut = effectiveDisabled
    ISBackButtonWheel.disableZoomIn = effectiveDisabled
    if targ == getPlayer() then UnwrittenChroniclesRestore.setCageInputBlocker(state.isCageRestricted) end
end

Events.OnPlayerUpdate.Remove(UnwrittenChroniclesRestore.refreshCageRestriction)
Events.OnPlayerUpdate.Add(UnwrittenChroniclesRestore.refreshCageRestriction)

UnwrittenChroniclesBanTimedAction = ISBaseTimedAction:derive("UnwrittenChroniclesBanTimedAction")

function UnwrittenChroniclesBanTimedAction:isValid()
    return self.character and self.target and self.target:getUsername() ~= self.character:getUsername() and UnwrittenChroniclesRestore.isAdm(self.character)
end

function UnwrittenChroniclesBanTimedAction:start()
    local targSteamID = UnwrittenChroniclesRestore.getSteamIdOrUser(targ)
    self:setActionAnim(self.choice.animSet)
    self:setOverrideHandModels(nil, nil)
    sendClientCommand(UnwrittenChroniclesBan.MODULE, "start", {
        targUser = self.target:getUsername(),
        targSteamID = tostring(targSteamID),
        animStr = self.animStr,
        banDelay = self.choice.banDelay,
    })
end

function UnwrittenChroniclesBanTimedAction:perform()
    ISBaseTimedAction.perform(self)
end

function UnwrittenChroniclesBanTimedAction:new(character, target, animStr)
    local action = ISBaseTimedAction.new(self, character)
    setmetatable(action, self)
    self.__index = self
    action.character = character
    action.target = target
    action.animStr = animStr
    action.choice = UnwrittenChroniclesBan.getAnimChoice(animStr)
    action.stopOnWalk = true
    action.stopOnRun = true
    action.maxTime = math.max(1, math.floor((action.choice.banDelay or 1000) / 10))
    return action
end

function UnwrittenChroniclesBan.doBan(target, animStr)
    local pl = getPlayer()
    local choice = UnwrittenChroniclesBan.getAnimChoice(animStr)
    if not pl or not target or not choice or not UnwrittenChroniclesRestore.isAdm(pl) then return end
    ISTimedActionQueue.add(UnwrittenChroniclesBanTimedAction:new(pl, target, animStr))
end

function UnwrittenChroniclesBan.addTargetMenu(menu, target, localPlayer)
    if not menu or not target then return end
    local root = menu:addOption("UnwrittenChroniclesBan")
    local sub = ISContextMenu:getNew(menu)
    menu:addSubMenu(root, sub)
    local keys = {}
    for key in pairs(UnwrittenChroniclesBan.animChoices) do keys[#keys + 1] = key end
    table.sort(keys)
    for _, key in ipairs(keys) do
        local choice = UnwrittenChroniclesBan.animChoices[key]
        local option = sub:addOption(choice.label, nil, UnwrittenChroniclesBan.doBan, target, key)
        if localPlayer and target == localPlayer then
            option.notAvailable = true
        end
    end
end

function UnwrittenChroniclesBan.onServerCommand(module, command, args)
    if module ~= UnwrittenChroniclesBan.MODULE or type(args) ~= "table" then return end
    if command == "disable" then
        UnwrittenChroniclesRestore.Disabler(getPlayer(), true)
    elseif command == "release" then
        UnwrittenChroniclesRestore.Disabler(getPlayer(), false)
    end
end

Events.OnServerCommand.Remove(UnwrittenChroniclesBan.onServerCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesBan.onServerCommand)
