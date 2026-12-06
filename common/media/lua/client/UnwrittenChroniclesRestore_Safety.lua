require "Dev/UnwrittenChroniclesDev_PvEPolicy"
UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.PvE = UnwrittenChroniclesDev.PvE or {}
UnwrittenChroniclesDev.PvE.Safety = UnwrittenChroniclesDev.PvE.Safety or {}

function UnwrittenChroniclesDev.PvE.Safety.isLocked(pl)
    return UnwrittenChroniclesDev.PvEPolicy.safetyState(pl or getPlayer())
end

-- Compatibility entry point. The server bridge owns entry/exit transitions and
-- replication; clients never spam toggle packets while waiting for a countdown.
function UnwrittenChroniclesDev.PvE.updateSafety(pl)
    return UnwrittenChroniclesDev.PvEPolicy.safetyState(pl)
end

function UnwrittenChroniclesDev.PvE.Safety.updateButton(panel)
    local button=panel and panel.safetyBtn
    if not button then return end
    local locked,enabled,reason,zone=UnwrittenChroniclesDev.PvE.Safety.isLocked(panel.chr or getPlayer())
    if locked then
        if not button.unwrittenchroniclesPvELocked then
            button.unwrittenchroniclesPvEPreviousEnabled=button:isEnabled()
            button.unwrittenchroniclesPvELocked=true
            button:setEnable(false)
        end
        local name=zone and type(zone.name)=="string" and zone.name:gsub("[%c]"," "):sub(1,120) or nil
        if not name or name:match("^%s*$") then name=reason=="KoS zone" and "this KoS zone" or "this PvE zone" end
        local tooltip
        if reason=="PvE character" then tooltip="Your PvE character cannot deal or receive PvP damage. Safety is locked on."
        elseif reason=="Safe zone" then tooltip="PvP is disabled in this native safe zone. Safety is locked on."
        elseif enabled then tooltip="PvP is disabled in "..name..". Safety is locked on."
        else tooltip="PvP is enabled in "..name..". Safety is locked off." end
        button:setTooltip(tooltip)
    elseif button.unwrittenchroniclesPvELocked then
        button:setEnable(button.unwrittenchroniclesPvEPreviousEnabled ~= false)
        button.unwrittenchroniclesPvELocked,button.unwrittenchroniclesPvEPreviousEnabled=nil,nil
        -- Vanilla prerender already restored its own tooltip for this location.
    end
end

function UnwrittenChroniclesDev.PvE.Safety.installHooks()
    local safety=UnwrittenChroniclesDev.PvE.Safety
    if safety.hooked or not ISEquippedItem then return end
    safety.originalToggleSafety=ISEquippedItem.toggleSafety
    function ISEquippedItem:toggleSafety()
        if UnwrittenChroniclesDev.PvE.Safety.isLocked(self.chr or getPlayer()) then return end
        return UnwrittenChroniclesDev.PvE.Safety.originalToggleSafety(self)
    end
    safety.originalOnKeyPressed=ISEquippedItem.onKeyPressed
    ISEquippedItem.onKeyPressed=function(key)
        local toggleKey=KeybindId and KeybindId.TOGGLE_SAFETY or "Toggle Safety"
        if getCore():isKey(toggleKey,key) and UnwrittenChroniclesDev.PvE.Safety.isLocked(getPlayer()) then return end
        return UnwrittenChroniclesDev.PvE.Safety.originalOnKeyPressed(key)
    end
    safety.originalPrerender=ISEquippedItem.prerender
    function ISEquippedItem:prerender()
        local result=UnwrittenChroniclesDev.PvE.Safety.originalPrerender(self)
        UnwrittenChroniclesDev.PvE.Safety.updateButton(self)
        return result
    end
    safety.hooked=true
end

function UnwrittenChroniclesDev.PvE.isThrowable(item)
    if not item then return false end
    local script = item.getScriptItem and item:getScriptItem() or nil
    local swingAnim = item.getSwingAnim and item:getSwingAnim() or nil
    if not swingAnim and script and script.getSwingAnim then swingAnim = script:getSwingAnim() end
    return swingAnim == "Throw"
end

function UnwrittenChroniclesDev.PvE.updateThrowableRestriction(pl)
    if not pl or pl ~= getPlayer() or not pl.setAuthorizeMeleeAction then return end
    local inPvE = UnwrittenChroniclesDev.LifeBar and UnwrittenChroniclesDev.LifeBar.isPvEZone and UnwrittenChroniclesDev.LifeBar.isPvEZone(pl)
    local holdingThrowable = UnwrittenChroniclesDev.PvE.isThrowable(pl:getPrimaryHandItem())
    local shouldBlock = inPvE and holdingThrowable
    if shouldBlock and not UnwrittenChroniclesDev.PvE.throwableBlocked then
        UnwrittenChroniclesDev.PvE.throwableBlocked = true
        pl:setAuthorizeMeleeAction(false)
        if ISTimedActionQueue then ISTimedActionQueue.clear(pl) end
    elseif not shouldBlock and UnwrittenChroniclesDev.PvE.throwableBlocked then
        UnwrittenChroniclesDev.PvE.throwableBlocked = false
        pl:setAuthorizeMeleeAction(true)
    end
end

Events.OnPlayerUpdate.Remove(UnwrittenChroniclesDev.PvE.updateSafety)
Events.OnPlayerUpdate.Remove(UnwrittenChroniclesDev.PvE.updateThrowableRestriction)
Events.OnPlayerUpdate.Add(UnwrittenChroniclesDev.PvE.updateThrowableRestriction)
Events.OnGameStart.Remove(UnwrittenChroniclesDev.PvE.Safety.installHooks)
Events.OnGameStart.Add(UnwrittenChroniclesDev.PvE.Safety.installHooks)
UnwrittenChroniclesDev.PvE.Safety.installHooks()
