if isServer and isServer() then return end
require "UnwrittenChroniclesSpecialEvents_Client"

UnwrittenChroniclesSpecialEventsPanel = UnwrittenChroniclesSpecialEventsPanel or {}
local P = UnwrittenChroniclesSpecialEventsPanel
local S = UnwrittenChroniclesSpecialEvents or {}
local C = S.Client

require "ISUI/ISCollapsableWindow"
require "ISUI/ISLabel"
require "ISUI/ISButton"
require "ISUI/ISScrollingListBox"
require "ISUI/ISModalDialog"

function P.text(key, fallback)
    local value = getText and getText(key) or key
    if not value or value == key then return fallback end
    return value
end

function P.syncList(list, rows)
    local previous = list.specialEventsRows
    local unchanged = previous ~= nil and #previous == #rows
    if unchanged then
        for index, row in ipairs(rows) do
            if previous[index][1] ~= row[1] or previous[index][2] ~= row[2] then
                unchanged = false
                break
            end
        end
    end
    if unchanged then return end
    local selected = list.items[list.selected or 0]
    local selectedValue = selected and selected.item
    local scroll = list:getYScroll()
    list:clear()
    for _, row in ipairs(rows) do list:addItem(row[1], row[2]) end
    if selectedValue ~= nil then
        for index, item in ipairs(list.items) do
            if item.item == selectedValue then list.selected = index; break end
        end
    end
    list:setYScroll(scroll)
    list.specialEventsRows = rows
end

function P.canOpen(preview)
    if C and C.visible and C.visible() then return true end
    if preview == true then
        return C and C.state and C.state.isAdmin == true or false
    end
    return true
end

function P.isPreviewOpen()
    return P.instance ~= nil and P.instance.preview == true and C and C.state and C.state.isAdmin == true
        and C.state.phase == S.PHASES.SETUP
end

function P.create(plNum, character, preview)
    if not P.canOpen(preview) then return nil end
    local width = math.min(760, getCore():getScreenWidth() - 40)
    local height = math.min(560, getCore():getScreenHeight() - 40)
    local panel = P.Panel:new(math.max(20, (getCore():getScreenWidth() - width) / 2),
        math.max(20, (getCore():getScreenHeight() - height) / 2), width, height, plNum, character)
    panel.preview = preview == true
    panel:createChildren()
    panel:initialise()
    P.instance = panel
    return panel
end

function P.phaseLabel(state)
    local labels = {
        setup = P.text("IGUI_UnwrittenChroniclesSE_PhaseSetup", "Setup"),
        enlist = P.text("IGUI_UnwrittenChroniclesSE_PhaseEnlist", "Enlist"),
        lobby = P.text("IGUI_UnwrittenChroniclesSE_PhaseLobby", "Lobby"),
        launch = P.text("IGUI_UnwrittenChroniclesSE_PhaseLaunch", "Launch"),
        ["end"] = P.text("IGUI_UnwrittenChroniclesSE_PhaseEnd", "End"),
    }
    return labels[state.phase] or tostring(state.phase or "")
end

function P.clock(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
end

function P.timing(state, now)
    now = tonumber(now) or tonumber(getTimestamp and getTimestamp()) or 0
    if state.phase == S.PHASES.LOBBY then
        local remaining = (tonumber(state.launchCountdown) or 30) - math.max(0, now - (tonumber(state.phaseAt) or now))
        return P.text("IGUI_UnwrittenChroniclesSE_LaunchIn", "Launch in") .. " " .. P.clock(remaining)
    end
    if state.phase == S.PHASES.LAUNCH then
        if (tonumber(state.endsAt) or 0) > 0 then
            return P.text("IGUI_UnwrittenChroniclesSE_TimeRemaining", "Time remaining") .. " " .. P.clock(state.endsAt - now)
        end
        return P.text("IGUI_UnwrittenChroniclesSE_NoTimeLimit", "No time limit")
    end
    if state.phase == S.PHASES.ENLIST then
        local target = tonumber(state.nextTransitionAt) or 0
        if target > now then
            return (state.pendingPhase and P.phaseLabel({ phase = state.pendingPhase }) or P.phaseLabel({ phase = S.PHASES.LOBBY }))
                .. " " .. P.text("IGUI_UnwrittenChroniclesSE_In", "in") .. " " .. P.clock(target - now)
        end
        local lines = {}
        for _, phase in ipairs({ "enlist", "lobby", "launch" }) do
            local at = tonumber(state.config.schedule and state.config.schedule[phase]) or 0
            if at > 0 then
                lines[#lines + 1] = P.phaseLabel({ phase = phase }) .. ": "
                    .. (os.date and os.date("%Y-%m-%d %H:%M", at) or tostring(at))
            end
        end
        if #lines > 0 then return table.concat(lines, "  ") end
    end
    if state.phase == S.PHASES.END then return P.text("IGUI_UnwrittenChroniclesSE_Returning", "Returning participants") end
    return P.text("IGUI_UnwrittenChroniclesSE_SetupPreview", "Setup preview")
end

function P.lobbyEntry(state)
    if not state or not state.viewerKey then return nil end
    for _, entry in ipairs(state.lobby or {}) do
        if entry.key == state.viewerKey then return entry end
    end
    return nil
end

function P.canEnlist(state)
    if not state or state.viewerEligible == false then return false end
    if state.participant and C and C.participant and C.participant() then return false end
    if P.lobbyEntry(state) then return false end
    return state.phase == S.PHASES.ENLIST
        or (state.phase == S.PHASES.LAUNCH and state.config and state.config.allowLateJoin == true)
end

function P.slotAvailable(state, slot, entry)
    return slot ~= nil and slot.open == true and (slot.occupant == nil or entry ~= nil and entry.slotId == slot.id)
end

function P.slotSelectionAllowed(state, entry)
    if not state or not entry then return false end
    if state.phase == S.PHASES.ENLIST then return true end
    return state.phase == S.PHASES.LAUNCH and state.config and state.config.allowLateJoin == true
        and entry.late == true
end

function P.acceptanceAllowed(state, entry)
    if not state or not entry or not entry.slotId then return false end
    if state.phase == S.PHASES.LOBBY then return true end
    return state.phase == S.PHASES.LAUNCH and state.config and state.config.allowLateJoin == true
        and entry.late == true
end

function P.chooseSlot(panel, slotId)
    local state = C and C.state
    local entry = P.lobbyEntry(state)
    local slot = state and state.slots and state.slots[tonumber(slotId)]
    if not P.slotSelectionAllowed(state, entry) or not P.slotAvailable(state, slot, entry) or not C or not C.request then return false end
    C.request("chooseSlot", { slotId = slot.id })
    return true
end

P.Panel = ISCollapsableWindow:derive("UnwrittenChroniclesSpecialEventsPanel")

function P.Panel:new(x, y, width, height, plNum, character)
    local obj = ISCollapsableWindow:new(x, y, width, height)
    setmetatable(obj, self)
    self.__index = self
    obj.title = P.text("IGUI_UnwrittenChroniclesSE_PlayerTitle", "Special Event")
    obj.minimumWidth = 760
    obj.minimumHeight = 520
    obj.plNum = plNum
    obj.character = character
    obj.revision = nil
    obj.resizable = true
    return obj
end

function P.Panel:createChildren()
    if ISCollapsableWindow.createChildren then ISCollapsableWindow.createChildren(self) end
    self:setResizable(true)
    self.titleLabel = ISLabel:new(12, 32, 22, "", 1, 1, 1, 1, UIFont.Large, true)
    self:addChild(self.titleLabel)
    self.phaseLabel = ISLabel:new(12, 56, 20, "", 1, 1, 1, 1, UIFont.Medium, true)
    self:addChild(self.phaseLabel)
    self.timingLabel = ISLabel:new(270, 56, 20, "", 1, 1, 1, 1, UIFont.Medium, true)
    self:addChild(self.timingLabel)
    self.status = ISLabel:new(12, 80, 42, "", 1, 1, 1, 1, UIFont.Small, true)
    self:addChild(self.status)
    self.lobbyLabel = ISLabel:new(12, 126, 20, P.text("IGUI_UnwrittenChroniclesSE_Lobby", "Lobby"), 1, 1, 1, 1, UIFont.Small, true)
    self:addChild(self.lobbyLabel)
    self.slotsLabel = ISLabel:new(260, 126, 20, P.text("IGUI_UnwrittenChroniclesSE_Slots", "Slots"), 1, 1, 1, 1, UIFont.Small, true)
    self:addChild(self.slotsLabel)
    self.lobbyList = ISScrollingListBox:new(12, 150, 230, 290)
    self.lobbyList:initialise()
    self.lobbyList:instantiate()
    self.lobbyList:setFont(UIFont.Small)
    self:addChild(self.lobbyList)
    self.slotList = ISScrollingListBox:new(260, 150, 480, 290)
    self.slotList:initialise()
    self.slotList:instantiate()
    self.slotList:setFont(UIFont.Small)
    function self.slotList:onMouseDown(x, y)
        self.selected = self:rowAt(x, y)
        if self.selected > 0 then
            local item = self.items[self.selected]
            if item then P.chooseSlot(self.parent, item.item) end
        end
        return true
    end
    self:addChild(self.slotList)
    self.participateButton = ISButton:new(12, 452, 160, 24, P.text("IGUI_UnwrittenChroniclesSE_Enlist", "Enlist"), self, "onButtonClick", "ENLIST")
    self.participateButton:initialise()
    self:addChild(self.participateButton)
    self.acceptButton = ISButton:new(182, 452, 160, 24, P.text("IGUI_UnwrittenChroniclesSE_Accept", "Accept"), self, "onButtonClick", "ACCEPT")
    self.acceptButton:initialise()
    self:addChild(self.acceptButton)
    self.leaveButton = ISButton:new(352, 452, 160, 24, P.text("IGUI_UnwrittenChroniclesSE_Leave", "Leave lobby"), self, "onButtonClick", "LEAVE")
    self.leaveButton:initialise()
    self:addChild(self.leaveButton)
    self.respawnButton = ISButton:new(522, 452, 218, 24, P.text("IGUI_UnwrittenChroniclesSE_Respawn", "Respawn at rally"), self, "onButtonClick", "RESPAWN")
    self.respawnButton:initialise()
    self:addChild(self.respawnButton)
    self.healthLabel = ISLabel:new(12, 484, 20, "", 1, 1, 1, 1, UIFont.Small, true)
    self:addChild(self.healthLabel)
    self:layout()
end

function P.Panel:layout()
    local top = 32
    local bottom = self.height - 76
    local listHeight = math.max(100, bottom - 150)
    self.titleLabel:setWidth(self.width - 24)
    self.phaseLabel:setWidth(math.max(150, self.width * 0.3))
    self.timingLabel:setX(20 + self.phaseLabel.width)
    self.timingLabel:setWidth(math.max(100, self.width - self.timingLabel.x - 12))
    self.status:setWidth(self.width - 24)
    local lobbyWidth = math.max(180, math.floor(self.width * 0.3))
    self.lobbyList:setWidth(lobbyWidth)
    self.slotList:setX(lobbyWidth + 24)
    self.slotList:setWidth(math.max(200, self.width - self.slotList.x - 12))
    self.slotsLabel:setX(self.slotList.x)
    self.slotsLabel:setWidth(self.slotList.width)
    self.lobbyList:setHeight(listHeight)
    self.slotList:setHeight(listHeight)
    local buttonY = self.height - 58
    self.participateButton:setY(buttonY)
    self.acceptButton:setY(buttonY)
    self.leaveButton:setY(buttonY)
    self.respawnButton:setY(buttonY)
    self.healthLabel:setY(buttonY + 28)
    self.healthLabel:setWidth(self.width - 24)
end

function P.Panel:refresh()
    local state = C and C.state
    if not state then return end
    self.titleLabel.name = tostring(state.config.title or P.text("IGUI_UnwrittenChroniclesSE_PlayerTitle", "Special Event"))
    self.phaseLabel.name = P.phaseLabel(state)
    self.timingLabel.name = P.timing(state)
    local entry = P.lobbyEntry(state)
    local participant = C and C.participant and C.participant() or nil
    local lines = {}
    if state.viewerEligible == false then lines[#lines + 1] = C.localize(state.viewerBlocked or S.MESSAGES.REQUIRES_PVP) end
    if entry and not entry.slotId then lines[#lines + 1] = P.text("IGUI_UnwrittenChroniclesSE_ChooseSlot", "Choose an open slot.") end
    if entry and entry.late then lines[#lines + 1] = P.text("IGUI_UnwrittenChroniclesSE_LateJoin", "Late join: accept to enter the running event.") end
    if self.preview then lines[#lines + 1] = P.text("IGUI_UnwrittenChroniclesSE_PreviewHint", "Administrator preview") end
    self.status.name = table.concat(lines, "\n")
    local lobby = {}
    for _, item in ipairs(state.lobby or {}) do lobby[#lobby + 1] = item end
    table.sort(lobby, function(a, b) return tostring(a.username):lower() < tostring(b.username):lower() end)
    local lobbyRows = {}
    for _, item in ipairs(lobby) do
        local suffix = item.late and " (" .. P.text("IGUI_UnwrittenChroniclesSE_Late", "Late") .. ")" or ""
        local slot = item.slotId and (" #" .. tostring(item.slotId)) or ""
        lobbyRows[#lobbyRows + 1] = { tostring(item.username) .. slot .. suffix, item.key }
    end
    P.syncList(self.lobbyList, lobbyRows)
    local slotRows = {}
    for _, slot in ipairs(state.slots or {}) do
        local team = slot.team and slot.team > 0 and (" T" .. tostring(slot.team)) or ""
        local occupancy = slot.occupant and (" - " .. tostring(slot.occupant)) or (" - " .. P.text("IGUI_UnwrittenChroniclesSE_Open", "Open"))
        slotRows[#slotRows + 1] = { "#" .. tostring(slot.id) .. team .. occupancy, slot.id }
    end
    P.syncList(self.slotList, slotRows)
    self.slotList:setVisible(entry ~= nil or state.phase == S.PHASES.ENLIST)
    self.participateButton:setVisible(not entry and not participant)
    self.participateButton.enable = P.canEnlist(state)
    if state.phase == S.PHASES.LAUNCH and state.config.allowLateJoin then
        self.participateButton.caption = P.text("IGUI_UnwrittenChroniclesSE_LateJoin", "Late join")
    else
        self.participateButton.caption = P.text("IGUI_UnwrittenChroniclesSE_Enlist", "Enlist")
    end
    local accept = P.acceptanceAllowed(state, entry)
    self.acceptButton:setVisible(accept)
    self.acceptButton.enable = accept
    self.leaveButton:setVisible(entry ~= nil)
    self.leaveButton.enable = entry ~= nil and entry.late ~= true
    self.respawnButton:setVisible(participant ~= nil and participant.eliminated == true and participant.alive ~= true)
    self.respawnButton.enable = self.respawnButton.visible and (tonumber(participant.respawnAt) or 0) <= (tonumber(getTimestamp and getTimestamp()) or 0)
    if participant then
        self.healthLabel.name = P.text("IGUI_UnwrittenChroniclesSE_EventHealth", "Event health") .. ": " .. tostring(participant.health or 100)
            .. "  " .. P.text("IGUI_UnwrittenChroniclesSE_Score", "Score") .. ": " .. tostring(participant.score or 0)
    else
        self.healthLabel.name = ""
    end
end

function P.Panel:onButtonClick(button)
    local internal = type(button) == "table" and button.internal or button
    if internal == "ENLIST" then
        if P.canEnlist(C.state) and C.request then C.request("enlist", {}) end
    elseif internal == "LEAVE" then
        if C.request then C.request("leaveLobby", {}) end
    elseif internal == "ACCEPT" then
        local entry = P.lobbyEntry(C.state)
        local slot = entry and entry.slotId and C.state.slots[entry.slotId]
        if not P.acceptanceAllowed(C.state, entry) or not slot then return end
        local modal = ISModalDialog:new(0, 0, 420, 180,
            P.text("IGUI_UnwrittenChroniclesSE_ItemWarning", "Accepting empties your inventory into the departure square and returns it only if the event returns it. Continue?"),
            true, self, P.onAcceptConfirmed)
        modal:initialise()
        modal:addToUIManager()
    elseif internal == "RESPAWN" then
        local participant = C and C.participant and C.participant()
        if participant and participant.eliminated and participant.respawnToken and C.request then
            C.request("respawnReady", { eventId = C.state.eventId, token = participant.respawnToken })
        end
    end
end

function P.onAcceptConfirmed(target, button)
    local confirmed = button == true or type(button) == "table" and button.internal == "YES"
    if confirmed and P.acceptanceAllowed(C and C.state, P.lobbyEntry(C and C.state)) and C.request then
        C.request("acceptLobby", {})
    end
end

function P.Panel:render()
    self:refresh()
    if ISCollapsableWindow.render then ISCollapsableWindow.render(self) end
end

function P.Panel:prerender()
    self:layout()
    if ISCollapsableWindow.prerender then ISCollapsableWindow.prerender(self) end
end

function P.Panel:close()
    P.ClosePanel()
end
