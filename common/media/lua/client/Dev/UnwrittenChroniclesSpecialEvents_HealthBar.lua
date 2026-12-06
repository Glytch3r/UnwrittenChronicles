if isServer and isServer() then return end
require "UnwrittenChroniclesSpecialEvents_Client"

UnwrittenChroniclesSpecialEvents = UnwrittenChroniclesSpecialEvents or {}
UnwrittenChroniclesSpecialEvents.HealthBar = UnwrittenChroniclesSpecialEvents.HealthBar or {}
local H = UnwrittenChroniclesSpecialEvents.HealthBar
local S = UnwrittenChroniclesSpecialEvents

H.panel = nil
H.UI = ISPanel:derive("UnwrittenChroniclesSpecialEvents.HealthBar.UI")

function H.context()
    local C = UnwrittenChroniclesSpecialEvents.Client
    if not C or not C.state or not C.participant then return nil end
    if C.state.phase ~= S.PHASES.LOBBY and C.state.phase ~= S.PHASES.LAUNCH then return nil end
    return C.participant()
end

function H.isParticipating()
    return H.context() ~= nil
end

function H.shouldShow()
    local entry = H.context()
    return entry ~= nil and entry.alive == true
end

function H.UI:initialise()
    ISPanel.initialise(self)
end

function H.UI:render()
    if not H.shouldShow() then return end
    local entry = H.context()
    local fill = math.max(0, math.min(1, (tonumber(entry.health) or 0) / 100))
    self:drawRect(0, 0, self.width, self.height, 1, 0.15, 0.15, 0.15)
    self:drawRect(2, 2, (self.width - 4) * fill, self.height - 4, 1, 0.8, 0.1, 0.1)
    self:drawRectBorder(0, 0, self.width, self.height, 1, 1, 1, 1)
end

function H.UI:new(x, y, width, height)
    local ui = ISPanel:new(x, y, width, height)
    setmetatable(ui, self)
    self.__index = self
    return ui
end

function H.create()
    if H.panel then return end
    local width, height = 220, 18
    local ui = H.UI:new((getCore():getScreenWidth() - width) / 2, getCore():getScreenHeight() - 140, width, height)
    ui:initialise()
    ui:setVisible(false)
    ui:addToUIManager()
    H.panel = ui
end

function H.update()
    if not H.panel then return end
    H.panel:setVisible(H.shouldShow())
end
Events.OnPlayerUpdate.Remove(H.update)
Events.OnPlayerUpdate.Add(H.update)

function H.onGameStart()
    H.create()
end
Events.OnGameStart.Remove(H.onGameStart)
Events.OnGameStart.Add(H.onGameStart)
