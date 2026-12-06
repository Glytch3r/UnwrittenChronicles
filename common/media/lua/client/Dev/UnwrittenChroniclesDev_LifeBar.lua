require "Dev/UnwrittenChroniclesDev_PvEPolicy"
UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.LifeBar = UnwrittenChroniclesDev.LifeBar or {}


UnwrittenChroniclesDev.LifeBar.panel = nil
UnwrittenChroniclesDev.LifeBar.visible = true
UnwrittenChroniclesDev.LifeBar.maxValue = 100

UnwrittenChroniclesDev.LifeBar.UI = ISPanel:derive("UnwrittenChroniclesDev.LifeBar.UI")

function UnwrittenChroniclesDev.LifeBar.isPvE(pl)
    return UnwrittenChroniclesDev.hasTrait and UnwrittenChroniclesDev.hasTrait(pl, "UnwrittenChroniclesDev:PvE") or false
end

function UnwrittenChroniclesDev.LifeBar.isPvEZone(pl)
    return UnwrittenChroniclesDev.PvEPolicy.isPvEZone(pl or getPlayer())
end

function UnwrittenChroniclesDev.LifeBar.isEventActive()
    local healthBar = UnwrittenChroniclesSpecialEvents and UnwrittenChroniclesSpecialEvents.HealthBar
    return healthBar and healthBar.isParticipating and healthBar.isParticipating() or false
end

function UnwrittenChroniclesDev.LifeBar.getConditionRGB(condition)
    local value = condition / UnwrittenChroniclesDev.LifeBar.maxValue
    return 1 - value, 0, value
end

function UnwrittenChroniclesDev.LifeBar.UI:initialise()
    ISPanel.initialise(self)
end

function UnwrittenChroniclesDev.LifeBar.UI:render()
    if UnwrittenChroniclesDev.LifeBar.isEventActive() then return end
    if UnwrittenChroniclesDev.PvP and UnwrittenChroniclesDev.PvP.isEnabled and not UnwrittenChroniclesDev.PvP.isEnabled() then return end
    local pl = getPlayer()
    if not pl then return end

    if UnwrittenChroniclesDev.LifeBar.isPvE(pl) then
        if UnwrittenChroniclesDev.hasTrait(pl, "UnwrittenChroniclesDev:InjuredPvP") then
            UnwrittenChroniclesDev.setTrait("UnwrittenChroniclesDev:InjuredPvP", false, pl)
        end
        return
    end

    local md = pl:getModData()
    if not md or not md.LifePoints then return end

    local life = math.max(0, math.min(UnwrittenChroniclesDev.LifeBar.maxValue, md.LifePoints))
    local barW = (life / UnwrittenChroniclesDev.LifeBar.maxValue) * self.width
    local r, g, b = UnwrittenChroniclesDev.LifeBar.getConditionRGB(life)

    self:drawRect(0, 0, self.width, self.height, 1, 0, 0, 0)
    self:drawRect(0, 0, barW, self.height, 1, r, g, b)
    self:drawRectBorder(0, 0, self.width, self.height, 1, 1, 1, 1)
end

function UnwrittenChroniclesDev.LifeBar.UI:new(x, y, width, height)
    local ui = ISPanel:new(x, y, width, height)
    setmetatable(ui, self)
    self.__index = self
    return ui
end

function UnwrittenChroniclesDev.LifeBar.create()
    local ui = UnwrittenChroniclesDev.LifeBar.UI:new(68, 50, 150, 20)
    ui:initialise()
    ui:addToUIManager()
    UnwrittenChroniclesDev.LifeBar.panel = ui
end

function UnwrittenChroniclesDev.LifeBar.show()
    if not UnwrittenChroniclesDev.LifeBar.panel then UnwrittenChroniclesDev.LifeBar.create() end
    if UnwrittenChroniclesDev.LifeBar.isEventActive() then
        UnwrittenChroniclesDev.LifeBar.panel:setVisible(false)
        return
    end
    UnwrittenChroniclesDev.LifeBar.visible = true
    UnwrittenChroniclesDev.LifeBar.panel:setVisible(true)
end

function UnwrittenChroniclesDev.LifeBar.hide()
    if not UnwrittenChroniclesDev.LifeBar.panel then return end
    UnwrittenChroniclesDev.LifeBar.visible = false
    UnwrittenChroniclesDev.LifeBar.panel:setVisible(false)
end

function UnwrittenChroniclesDev.LifeBar.placeInZoneHUD(pl, x, y, visible)
    if not visible or not pl or UnwrittenChroniclesDev.LifeBar.isEventActive() or (UnwrittenChroniclesDev.PvP and UnwrittenChroniclesDev.PvP.isEnabled and not UnwrittenChroniclesDev.PvP.isEnabled()) or UnwrittenChroniclesDev.LifeBar.isPvE(pl) or UnwrittenChroniclesDev.LifeBar.isPvEZone(pl) or pl:isDead() then
        UnwrittenChroniclesDev.LifeBar.hide()
        return
    end
    if not UnwrittenChroniclesDev.LifeBar.panel then UnwrittenChroniclesDev.LifeBar.create() end
    UnwrittenChroniclesDev.LifeBar.panel:setX(x)
    UnwrittenChroniclesDev.LifeBar.panel:setY(y)
    UnwrittenChroniclesDev.LifeBar.show()
end

function UnwrittenChroniclesDev.LifeBar.updateVisibility(pl)
    if not isIngameState() then return end
    pl = pl or getPlayer()
    if not pl then return end
    if UnwrittenChroniclesDev.LifeBar.isEventActive() or (UnwrittenChroniclesDev.PvP and UnwrittenChroniclesDev.PvP.isEnabled and not UnwrittenChroniclesDev.PvP.isEnabled()) or UnwrittenChroniclesDev.LifeBar.isPvE(pl) or UnwrittenChroniclesDev.LifeBar.isPvEZone(pl) or pl:isDead() then
        UnwrittenChroniclesDev.LifeBar.hide()
    else
        UnwrittenChroniclesDev.LifeBar.show()
    end
end

function UnwrittenChroniclesDev.LifeBar.onSandboxModified()
    UnwrittenChroniclesDev.LifeBar.updateVisibility(getPlayer())
end
if not Events.OnSandboxModified then LuaEventManager.AddEvent("OnSandboxModified") end
Events.OnSandboxModified.Remove(UnwrittenChroniclesDev.LifeBar.onSandboxModified)
Events.OnSandboxModified.Add(UnwrittenChroniclesDev.LifeBar.onSandboxModified)

function UnwrittenChroniclesDev.LifeBar.init()
    local pl = getPlayer()
    if not pl then return end
    local md = pl:getModData()
    md.LifePoints = md.LifePoints or UnwrittenChroniclesDev.LifeBar.maxValue
end

function UnwrittenChroniclesDev.LifeBar.tick(pl)
    if not pl or (UnwrittenChroniclesDev.PvP and UnwrittenChroniclesDev.PvP.isEnabled and not UnwrittenChroniclesDev.PvP.isEnabled()) or UnwrittenChroniclesDev.LifeBar.isPvE(pl) then return end
    local md = pl:getModData()
    if not md or not md.LifePoints then return end

    local pvp = SandboxVars and SandboxVars.UnwrittenChroniclesZpvp
    local recovery = pvp and tonumber(pvp.LifeBarRecovery) or 0
    local injuryDrain = pvp and tonumber(pvp.InjuryDrain) or 0
    local life = md.LifePoints + recovery

    if UnwrittenChroniclesDev.hasTrait and UnwrittenChroniclesDev.hasTrait(pl, "UnwrittenChroniclesDev:InjuredPvP") then
        if ZombRand(1, 101) <= 1 then
            local sq = pl:getSquare()
            if sq then addBloodSplat(sq, 15) end
        end
        life = md.LifePoints - injuryDrain
    end

    md.LifePoints = math.max(0, math.min(UnwrittenChroniclesDev.LifeBar.maxValue, life))
end

function UnwrittenChroniclesDev.LifeBar.onMinute()
    UnwrittenChroniclesDev.LifeBar.tick(getPlayer())
end

Events.OnPlayerUpdate.Remove(UnwrittenChroniclesDev.LifeBar.updateVisibility)
Events.OnCreatePlayer.Remove(UnwrittenChroniclesDev.LifeBar.init)
Events.OnCreatePlayer.Add(UnwrittenChroniclesDev.LifeBar.init)
Events.EveryOneMinute.Remove(UnwrittenChroniclesDev.LifeBar.onMinute)
Events.EveryOneMinute.Add(UnwrittenChroniclesDev.LifeBar.onMinute)
