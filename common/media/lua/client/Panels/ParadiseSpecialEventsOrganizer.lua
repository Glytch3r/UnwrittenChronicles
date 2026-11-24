if isServer and isServer() then return end
require "ParadiseSpecialEvents_Client"

ParadiseSpecialEventsOrganizer = ParadiseSpecialEventsOrganizer or {}
local O = ParadiseSpecialEventsOrganizer
local S = ParadiseSpecialEvents or {}
local C = S.Client

require "ISUI/ISCollapsableWindow"
require "ISUI/ISLabel"
require "ISUI/ISButton"
require "ISUI/ISTextEntryBox"
require "ISUI/ISComboBox"
require "ISUI/ISScrollingListBox"
require "ISUI/ISTickBox"

function O.text(key, fallback)
    local value = getText and getText(key) or key
    if not value or value == key then return fallback end
    return value
end

function O.syncList(list, rows)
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

function O.assignmentAllowed(state, entry)
    if not state or state.isAdmin ~= true or not entry then return false end
    if state.phase == S.PHASES.ENLIST then return true end
    return state.phase == S.PHASES.LAUNCH and state.config and state.config.allowLateJoin == true
        and entry.late == true
end

function O.configEditAllowed(state)
    return state ~= nil and state.isAdmin == true and state.phase == S.PHASES.SETUP
end

function O.create(plNum, character)
    if C and C.state then
        if C.state.isAdmin ~= true then return nil end
    elseif not ParadiseRestore or not ParadiseRestore.isAdm or ParadiseRestore.isAdm() ~= true then
        return nil
    end
    local width = math.min(900, getCore():getScreenWidth() - 40)
    local height = math.min(700, getCore():getScreenHeight() - 40)
    local panel = O.Panel:new(math.max(20, (getCore():getScreenWidth() - width) / 2),
        math.max(20, (getCore():getScreenHeight() - height) / 2), width, height, plNum, character)
    panel:createChildren()
    panel:initialise()
    O.instance = panel
    return panel
end

function O.makeLabel(panel, text, x, y, width, height, font)
    local label = ISLabel:new(text, x, y, width, height, 1, 1, 1, 1, font or UIFont.Small)
    panel:addChild(label)
    return label
end

function O.makeEntry(panel, value, x, y, width, height, numbers)
    local entry = ISTextEntryBox:new(tostring(value or ""), x, y, width, height)
    entry:initialise()
    entry:instantiate()
    entry:setOnlyNumbers(numbers == true)
    entry.onTextChangeFunction = function() panel:sendConfig() end
    panel:addChild(entry)
    return entry
end

function O.makeCombo(panel, x, y, width, height)
    local combo = ISComboBox:new(x, y, width, height, panel, "onComboChange")
    combo:initialise()
    combo:instantiate()
    panel:addChild(combo)
    return combo
end

function O.makeButton(panel, internal, caption, x, y, width, height)
    local button = ISButton:new(x, y, width, height, caption, panel, "onButtonClick", internal)
    button:initialise()
    panel:addChild(button)
    return button
end

function O.makeTick(panel, key, caption, x, y, width)
    local tick = ISTickBox:new(x, y, width, 22, "", panel, "onTickChange", key)
    tick:initialise()
    tick:addOption(caption, key)
    panel:addChild(tick)
    panel.ticks[key] = tick
    panel.configWidgets[#panel.configWidgets + 1] = tick
    return tick
end

function O.setEntry(entry, value)
    if not entry or (entry.isFocused and entry:isFocused()) then return end
    entry:setText(tostring(value or ""))
end

function O.hasFocusedEntry(panel)
    for _, entry in ipairs(panel.configWidgets) do
        if entry.isFocused and entry:isFocused() then return true end
    end
    return false
end

O.Panel = ISCollapsableWindow:derive("ParadiseSpecialEventsOrganizer")

function O.Panel:new(x, y, width, height, plNum, character)
    local obj = ISCollapsableWindow:new(x, y, width, height)
    setmetatable(obj, self)
    self.__index = self
    obj.title = O.text("IGUI_ParadiseSE_OrganizerTitle", "Special Events Organizer")
    obj.minimumWidth = math.min(640, width)
    obj.minimumHeight = math.min(520, height)
    obj.plNum = plNum
    obj.character = character
    obj.tab = "setup"
    obj.pages = { setup = {}, roster = {}, rewards = {}, announcements = {} }
    obj.configWidgets = {}
    obj.ticks = {}
    obj.participationItems = {}
    obj.winnerItems = {}
    obj.rallyChoices = { "random" }
    obj.revision = nil
    obj.resizable = true
    return obj
end

function O.Panel:createChildren()
    if ISCollapsableWindow.createChildren then ISCollapsableWindow.createChildren(self) end
    self:setResizable(true)
    self.tabButtons = {}
    local tabs = { { "setup", "Setup" }, { "roster", "Roster" }, { "rewards", "Rewards" }, { "announcements", "Announcements" } }
    for index, tab in ipairs(tabs) do
        local button = O.makeButton(self, "TAB_" .. tab[1], O.text("IGUI_ParadiseSE_Tab" .. tab[1], tab[2]), 12 + (index - 1) * 135, 34, 125, 24)
        self.tabButtons[tab[1]] = button
    end
    self.status = O.makeLabel(self, "", 12, 0, 870, 22)
    self:buildSetup()
    self:buildRoster()
    self:buildRewards()
    self:buildAnnouncements()
    self:setTab("setup")
    self:layout()
end

function O.Panel:addPage(tab, widget)
    self.pages[tab][#self.pages[tab] + 1] = widget
    return widget
end

function O.Panel:pageLabel(tab, text, x, y, width, height, font)
    return self:addPage(tab, O.makeLabel(self, text, x, y, width, height, font))
end

function O.Panel:pageEntry(tab, value, x, y, width, numbers)
    local entry = O.makeEntry(self, value, x, y, width, 24, numbers)
    self:addPage(tab, entry)
    self.configWidgets[#self.configWidgets + 1] = entry
    return entry
end

function O.Panel:pageCombo(tab, x, y, width)
    local combo = O.makeCombo(self, x, y, width, 24)
    self:addPage(tab, combo)
    self.configWidgets[#self.configWidgets + 1] = combo
    return combo
end

function O.Panel:pageButton(tab, internal, caption, x, y, width)
    local button = O.makeButton(self, internal, caption, x, y, width, 24)
    self:addPage(tab, button)
    return button
end

function O.Panel:buildSetup()
    local y = 72
    self:pageLabel("setup", O.text("IGUI_ParadiseSE_Title", "Title"), 12, y, 390, 20)
    self.titleEntry = self:pageEntry("setup", "", 12, y + 22, 390, false)
    self:pageLabel("setup", O.text("IGUI_ParadiseSE_Mode", "Mode"), 12, y + 54, 390, 20)
    self.modeCombo = self:pageCombo("setup", 12, y + 76, 390)
    local modes = {
        { S.MODES.TEAM_BATTLE, "Team Battle" },
        { S.MODES.HIGHEST_PVP_KILLS, "Highest PvP Kills" },
        { S.MODES.LAST_MAN_STANDING, "Last Man Standing" },
        { S.MODES.HIGHEST_ZED_KILLS, "Highest Zombie Kills" },
    }
    for _, mode in ipairs(modes) do self.modeCombo:addOptionWithData(mode[2], mode[1]) end
    self:pageLabel("setup", O.text("IGUI_ParadiseSE_TeamSize", "Team size"), 12, y + 108, 120, 20)
    self.teamSizeCombo = self:pageCombo("setup", 12, y + 130, 120)
    for _, size in ipairs({ 2, 3, 5 }) do self.teamSizeCombo:addOptionWithData(tostring(size), size) end
    self:pageLabel("setup", O.text("IGUI_ParadiseSE_PlayerSlots", "Free-for-all slots"), 150, y + 108, 252, 20)
    self.playerSlotsEntry = self:pageEntry("setup", 8, 150, y + 130, 252, true)
    self:pageLabel("setup", O.text("IGUI_ParadiseSE_Reminder", "Reminder"), 12, y + 162, 390, 20)
    self.reminderEntry = self:pageEntry("setup", "", 12, y + 184, 390, false)
    self:pageLabel("setup", O.text("IGUI_ParadiseSE_Duration", "Duration (minutes)"), 12, y + 216, 185, 20)
    self.durationEntry = self:pageEntry("setup", 0, 12, y + 238, 185, true)
    self:pageLabel("setup", O.text("IGUI_ParadiseSE_SpecialDuration", "Special action (seconds)"), 217, y + 216, 185, 20)
    self.specialDurationEntry = self:pageEntry("setup", 0, 217, y + 238, 185, true)
    self:pageLabel("setup", O.text("IGUI_ParadiseSE_Schedule", "Schedule (epoch seconds)"), 430, y, 450, 20)
    self:pageLabel("setup", O.text("IGUI_ParadiseSE_EnlistAt", "Enlist at"), 430, y + 28, 150, 20)
    self.scheduleEnlistEntry = self:pageEntry("setup", 0, 590, y + 24, 290, true)
    self:pageLabel("setup", O.text("IGUI_ParadiseSE_LobbyAt", "Lobby at"), 430, y + 60, 150, 20)
    self.scheduleLobbyEntry = self:pageEntry("setup", 0, 590, y + 56, 290, true)
    self:pageLabel("setup", O.text("IGUI_ParadiseSE_LaunchAt", "Launch at"), 430, y + 92, 150, 20)
    self.scheduleLaunchEntry = self:pageEntry("setup", 0, 590, y + 88, 290, true)
    self:addPage("setup", O.makeTick(self, "permaDeath", O.text("IGUI_ParadiseSE_PermaDeath", "Perma-death"), 430, y + 128, 450))
    self:addPage("setup", O.makeTick(self, "pvpOnly", O.text("IGUI_ParadiseSE_PvpOnly", "PvP-only"), 430, y + 158, 450))
    self:addPage("setup", O.makeTick(self, "allowLateJoin", O.text("IGUI_ParadiseSE_AllowLateJoin", "Allow late joining"), 430, y + 188, 450))
    self:addPage("setup", O.makeTick(self, "respawn", O.text("IGUI_ParadiseSE_RallyRespawn", "Rally respawn"), 430, y + 218, 450))
    self.startButton = self:pageButton("setup", "START", O.text("IGUI_ParadiseSE_ForceStart", "Force start lobby"), 430, y + 258, 210)
    self.endButton = self:pageButton("setup", "END", O.text("IGUI_ParadiseSE_ForceEnd", "Force end"), 660, y + 258, 220)
    self.previewButton = self:pageButton("setup", "PREVIEW", O.text("IGUI_ParadiseSE_Preview", "Open player preview"), 430, y + 292, 450)
end

function O.Panel:buildRoster()
    self.lobbyList = ISScrollingListBox:new(12, 78, 340, 390)
    self.lobbyList:initialise()
    self.lobbyList:instantiate()
    self.lobbyList:setFont(UIFont.Small)
    self:addChild(self.lobbyList)
    function self.lobbyList:onMouseDown(x, y)
        self.selected = self:rowAt(x, y)
        local row = self.selected > 0 and self.items[self.selected]
        if row then O.beginDrag(self.parent, self.parent.lobbyRows[self.selected], getMouseX(), getMouseY()) end
        return true
    end
    self:addPage("roster", self.lobbyList)
    self.slotList = ISScrollingListBox:new(372, 78, 508, 390)
    self.slotList:initialise()
    self.slotList:instantiate()
    self.slotList:setFont(UIFont.Small)
    self:addChild(self.slotList)
    self:addPage("roster", self.slotList)
    self:pageLabel("roster", O.text("IGUI_ParadiseSE_LobbyDrag", "Lobby: drag a player onto a slot, or select and assign."), 12, 58, 860, 20)
    self:pageLabel("roster", O.text("IGUI_ParadiseSE_RespawnRally", "Selected slot respawn rally"), 12, 480, 300, 20)
    self.rallyCombo = self:pageCombo("roster", 312, 476, 260)
    self:pageButton("roster", "SET_RALLY", O.text("IGUI_ParadiseSE_SetRally", "Set rally"), 584, 476, 120)
    self:pageButton("roster", "ASSIGN", O.text("IGUI_ParadiseSE_Assign", "Assign selected"), 12, 510, 180)
    self:pageButton("roster", "PREVIEW", O.text("IGUI_ParadiseSE_Preview", "Open player preview"), 204, 510, 220)
    self:pageButton("roster", "REFRESH", O.text("IGUI_ParadiseSE_Refresh", "Refresh"), 436, 510, 140)
    self.slotsOpenTick = O.makeTick(self, "slotsOpen", O.text("IGUI_ParadiseSE_SlotsOpen", "Ordinary players may choose open slots"), 12, 544, 500)
    self:addPage("roster", self.slotsOpenTick)
end

function O.Panel:buildRewards()
    self.participationList = ISScrollingListBox:new(12, 78, 270, 330)
    self.participationList:initialise()
    self.participationList:instantiate()
    self.winnerList = ISScrollingListBox:new(300, 78, 270, 330)
    self.winnerList:initialise()
    self.winnerList:instantiate()
    self:addChild(self.participationList)
    self:addChild(self.winnerList)
    self:addPage("rewards", self.participationList)
    self:addPage("rewards", self.winnerList)
    self:pageLabel("rewards", O.text("IGUI_ParadiseSE_ParticipationItems", "Participation items"), 12, 58, 270, 20)
    self:pageLabel("rewards", O.text("IGUI_ParadiseSE_WinnerItems", "Winner items"), 300, 58, 270, 20)
    local function rewardButton(internal, caption, x, y, width)
        local button = self:pageButton("rewards", internal, caption, x, y, width)
        self.configWidgets[#self.configWidgets + 1] = button
        return button
    end
    local function itemButtons(prefix, x)
        rewardButton(prefix .. "_UP", "Qty +", x, 418, 82)
        rewardButton(prefix .. "_DOWN", "Qty -", x + 90, 418, 82)
        rewardButton(prefix .. "_REMOVE", O.text("IGUI_ParadiseSE_Remove", "Remove"), x + 180, 418, 90)
        rewardButton(prefix .. "_CLEAR", O.text("IGUI_ParadiseSE_Clear", "Clear"), x, 450, 126)
        rewardButton(prefix .. "_CAPTURE", O.text("IGUI_ParadiseSE_Capture", "Capture inventory"), x + 134, 450, 136)
    end
    itemButtons("PART", 12)
    itemButtons("WIN", 300)
    self:pageLabel("rewards", O.text("IGUI_ParadiseSE_ParticipationCoins", "Participation coins"), 590, 58, 290, 20)
    self:pageLabel("rewards", "jimoleon", 590, 84, 110, 20)
    self.participationCoinsEntry = self:pageEntry("rewards", 0, 704, 80, 176, true)
    self:pageLabel("rewards", "paradisium", 590, 116, 110, 20)
    self.participationParadisiumEntry = self:pageEntry("rewards", 0, 704, 112, 176, true)
    self:pageLabel("rewards", O.text("IGUI_ParadiseSE_WinnerCoins", "Winner coins"), 590, 150, 290, 20)
    self:pageLabel("rewards", "jimoleon", 590, 176, 110, 20)
    self.winnerCoinsEntry = self:pageEntry("rewards", 0, 704, 172, 176, true)
    self:pageLabel("rewards", "paradisium", 590, 208, 110, 20)
    self.winnerParadisiumEntry = self:pageEntry("rewards", 0, 704, 204, 176, true)
    self:pageLabel("rewards", O.text("IGUI_ParadiseSE_FundingAccount", "Funding account"), 590, 242, 290, 20)
    self.fundingCombo = self:pageCombo("rewards", 590, 266, 290)
    self:pageLabel("rewards", O.text("IGUI_ParadiseSE_PendingRewardLedgers", "Pending reward ledgers"), 590, 310, 290, 20)
    self.pendingRewardList = ISScrollingListBox:new(590, 334, 290, 150)
    self.pendingRewardList:initialise()
    self.pendingRewardList:instantiate()
    self:addChild(self.pendingRewardList)
    self:addPage("rewards", self.pendingRewardList)
end

function O.Panel:buildAnnouncements()
    local keys = { { "enlist", "Enlist" }, { "lobby", "Lobby" }, { "launch", "Launch" }, { "finish", "Finish" } }
    self.announcementEntries = {}
    for index, key in ipairs(keys) do
        local y = 72 + (index - 1) * 82
        self:pageLabel("announcements", O.text("IGUI_ParadiseSE_Announcement" .. key[1], key[2]), 12, y, 870, 20)
        local entry = self:pageEntry("announcements", "", 12, y + 22, 870, false)
        self.announcementEntries[key[1]] = entry
    end
    self:pageLabel("announcements", O.text("IGUI_ParadiseSE_AnnouncementHint", "$title is replaced with the configured event title."), 12, 410, 870, 30)
end

function O.Panel:setTab(tab)
    if not self.pages[tab] then return false end
    self.tab = tab
    for key, widgets in pairs(self.pages) do
        for _, widget in ipairs(widgets) do widget:setVisible(key == tab) end
    end
    return true
end

function O.Panel:layout()
    self.status:setX(12)
    self.status:setY(self.height - 30)
    self.status:setWidth(self.width - 24)
end

function O.Panel:readConfig()
    local cfg = S.defaultConfig()
    cfg.title = self.titleEntry:getText()
    cfg.mode = self.modeCombo:getSelectedData()
    cfg.teamSize = self.teamSizeCombo:getSelectedData()
    cfg.playerSlots = tonumber(self.playerSlotsEntry:getText()) or 1
    cfg.reminder = self.reminderEntry:getText()
    cfg.duration = tonumber(self.durationEntry:getText()) or 0
    cfg.specialDuration = tonumber(self.specialDurationEntry:getText()) or 0
    cfg.schedule = {
        enlist = tonumber(self.scheduleEnlistEntry:getText()) or 0,
        lobby = tonumber(self.scheduleLobbyEntry:getText()) or 0,
        launch = tonumber(self.scheduleLaunchEntry:getText()) or 0,
    }
    cfg.permaDeath = self.ticks.permaDeath:isSelected(1)
    cfg.pvpOnly = self.ticks.pvpOnly:isSelected(1)
    cfg.allowLateJoin = self.ticks.allowLateJoin:isSelected(1)
    cfg.respawn = self.ticks.respawn:isSelected(1)
    cfg.slotsOpen = self.slotsOpenTick:isSelected(1)
    cfg.participationItems = S.copyDeep(self.participationItems)
    cfg.winnerItems = S.copyDeep(self.winnerItems)
    cfg.participationCoins = {
        jimoleon = tonumber(self.participationCoinsEntry:getText()) or 0,
        paradisium = tonumber(self.participationParadisiumEntry:getText()) or 0,
    }
    cfg.winnerCoins = {
        jimoleon = tonumber(self.winnerCoinsEntry:getText()) or 0,
        paradisium = tonumber(self.winnerParadisiumEntry:getText()) or 0,
    }
    cfg.coinAccountId = self.fundingCombo:getSelectedData() or "server"
    cfg.announcements = {
        enlist = self.announcementEntries.enlist:getText(),
        lobby = self.announcementEntries.lobby:getText(),
        launch = self.announcementEntries.launch:getText(),
        finish = self.announcementEntries.finish:getText(),
    }
    return S.normalizeConfig(cfg)
end

function O.Panel:sendConfig()
    local state = C and C.state
    if not O.configEditAllowed(state) or not C.request then return false end
    local cfg, err = self:readConfig()
    if not cfg then
        self.status.name = C.localize(err or "IGUI_ParadiseSE_InvalidConfig")
        return false
    end
    C.request("setConfig", cfg)
    self.status.name = O.text("IGUI_ParadiseSE_ConfigSent", "Configuration sent to the server")
    return true
end

function O.Panel:onConfigChange()
    self:sendConfig()
end

function O.Panel:onComboChange()
    self:sendConfig()
end

function O.Panel:onTickChange(index, selected, key)
    if key == "slotsOpen" then
        local state = C and C.state
        if not state or state.isAdmin ~= true or not C.request then return end
        if state.phase ~= S.PHASES.SETUP and state.phase ~= S.PHASES.ENLIST and state.phase ~= S.PHASES.LOBBY
            and not (state.phase == S.PHASES.LAUNCH and state.config.allowLateJoin) then return end
        C.request("setSlotsOpen", { open = selected == true })
    else
        self:sendConfig()
    end
end

function O.Panel:refreshAccounts()
    self.fundingCombo:clear()
    local seen, current = {}, nil
    local state = C and C.state
    current = state and state.config and state.config.coinAccountId or "server"
    self.fundingCombo:addOptionWithData(O.text("IGUI_ParadiseSE_ServerAccount", "Server"), "server")
    seen.server = true
    if ParadiseEconomy and ParadiseEconomy.getAccountsList then
        for _, account in ipairs(ParadiseEconomy.getAccountsList()) do
            local id = tostring(account.id or "")
            if id ~= "" and not seen[id] then
                seen[id] = true
                local label = ParadiseEconomy.getAccountLabel and ParadiseEconomy.getAccountLabel(account) or id
                self.fundingCombo:addOptionWithData(tostring(label), id)
            end
        end
    end
    if current and not seen[current] then self.fundingCombo:addOptionWithData(current, current) end
    self.fundingCombo:setSelectedData(current or "server")
end

function O.Panel:rallyZoneKey()
    local parts = {}
    for _, zone in ipairs(C and C.state and C.state.rallyZones or {}) do
        parts[#parts + 1] = tostring(zone.id) .. "\0" .. tostring(zone.name or zone.id)
    end
    return table.concat(parts, "\1")
end

function O.Panel:refreshRallies()
    self.rallyCombo:clear()
    self.rallyChoices = { "random" }
    self.rallyCombo:addOptionWithData(O.text("IGUI_ParadiseSE_RandomRally", "Random rally"), "random")
    local state = C and C.state
    for _, zone in ipairs(state and state.rallyZones or {}) do
        self.rallyChoices[#self.rallyChoices + 1] = zone.id
        self.rallyCombo:addOptionWithData(tostring(zone.name or zone.id), zone.id)
    end
    local slot = self:selectedSlot()
    self.rallySlotId = slot and slot.id or 0
    self.rallyValue = slot and slot.rallyId or "random"
    self.rallyZoneSignature = self:rallyZoneKey()
    self.rallyCombo:setSelectedData(self.rallyValue)
end

function O.Panel:refreshPendingRewards()
    local state = C and C.state
    local rows = {}
    for _, ledger in ipairs(state and state.pendingRewardLedgers or {}) do
        local label = tostring(ledger.eventId or "") .. " - " .. tostring(ledger.status or "")
        if ledger.title and ledger.title ~= "" then label = label .. " - " .. tostring(ledger.title) end
        if ledger.reason and ledger.reason ~= "" then label = label .. ": " .. tostring(ledger.reason) end
        rows[#rows + 1] = { label, ledger.eventId }
    end
    O.syncList(self.pendingRewardList, rows)
end

function O.Panel:refreshRewardLists()
    local participationRows = {}
    for index, item in ipairs(self.participationItems or {}) do
        local label = ParadiseMail and ParadiseMail.itemLabel and ParadiseMail.itemLabel(item.data) or tostring(item.data.fullType)
        participationRows[index] = { label .. " x" .. tostring(item.qty), index }
    end
    O.syncList(self.participationList, participationRows)
    local winnerRows = {}
    for index, item in ipairs(self.winnerItems or {}) do
        local label = ParadiseMail and ParadiseMail.itemLabel and ParadiseMail.itemLabel(item.data) or tostring(item.data.fullType)
        winnerRows[index] = { label .. " x" .. tostring(item.qty), index }
    end
    O.syncList(self.winnerList, winnerRows)
end

function O.Panel:selectedLobby()
    local row = self.lobbyList.selected
    local item = row and self.lobbyRows and self.lobbyRows[row]
    return item and item.entry or nil
end

function O.Panel:selectedSlot()
    local state = C and C.state
    local row = self.slotList.selected
    local slot = row and state and state.slots and state.slots[row]
    return slot
end

function O.Panel:refresh()
    local state = C and C.state
    if not state or not state.config then return end
    local cfg = state.config
    if self.revision ~= state.revision and not O.hasFocusedEntry(self) then
        self.revision = state.revision
        O.setEntry(self.titleEntry, cfg.title)
        self.modeCombo:setSelectedData(cfg.mode)
        self.teamSizeCombo:setSelectedData(cfg.teamSize)
        O.setEntry(self.playerSlotsEntry, cfg.playerSlots)
        O.setEntry(self.reminderEntry, cfg.reminder)
        O.setEntry(self.durationEntry, cfg.duration)
        O.setEntry(self.specialDurationEntry, cfg.specialDuration)
        O.setEntry(self.scheduleEnlistEntry, cfg.schedule and cfg.schedule.enlist)
        O.setEntry(self.scheduleLobbyEntry, cfg.schedule and cfg.schedule.lobby)
        O.setEntry(self.scheduleLaunchEntry, cfg.schedule and cfg.schedule.launch)
        self.ticks.permaDeath:setSelected(1, cfg.permaDeath == true)
        self.ticks.pvpOnly:setSelected(1, cfg.pvpOnly == true)
        self.ticks.allowLateJoin:setSelected(1, cfg.allowLateJoin == true)
        self.ticks.respawn:setSelected(1, cfg.respawn == true)
        self.slotsOpenTick:setSelected(1, cfg.slotsOpen == true)
        self.participationItems = S.copyDeep(cfg.participationItems or {})
        self.winnerItems = S.copyDeep(cfg.winnerItems or {})
        O.setEntry(self.participationCoinsEntry, cfg.participationCoins and cfg.participationCoins.jimoleon)
        O.setEntry(self.participationParadisiumEntry, cfg.participationCoins and cfg.participationCoins.paradisium)
        O.setEntry(self.winnerCoinsEntry, cfg.winnerCoins and cfg.winnerCoins.jimoleon)
        O.setEntry(self.winnerParadisiumEntry, cfg.winnerCoins and cfg.winnerCoins.paradisium)
        for key, entry in pairs(self.announcementEntries) do
            O.setEntry(entry, cfg.announcements and cfg.announcements[key])
        end
        self:refreshAccounts()
    end
    local setup = O.configEditAllowed(state)
    for _, widget in ipairs(self.configWidgets) do
        if widget ~= self.slotsOpenTick then
            if widget.setEnable then
                widget:setEnable(setup)
            elseif widget.setEditable then
                widget:setEditable(setup)
            elseif widget.setSelectedData then
                widget:setEnabled(setup)
            else
                widget.enable = setup
            end
        end
    end
    self.slotsOpenTick.enable = state.isAdmin == true and (state.phase == S.PHASES.SETUP or state.phase == S.PHASES.ENLIST
        or state.phase == S.PHASES.LOBBY or (state.phase == S.PHASES.LAUNCH and state.config.allowLateJoin))
    self.rallyCombo:setEnabled(setup)
    self.lobbyRows = {}
    local lobby = {}
    for _, entry in ipairs(state.lobby or {}) do lobby[#lobby + 1] = entry end
    table.sort(lobby, function(a, b) return tostring(a.username):lower() < tostring(b.username):lower() end)
    local lobbyRows = {}
    for _, entry in ipairs(lobby) do
        local suffix = entry.late and " (Late)" or ""
        local slot = entry.slotId and (" #" .. tostring(entry.slotId)) or ""
        self.lobbyRows[#self.lobbyRows + 1] = { key = entry.key, entry = entry }
        lobbyRows[#lobbyRows + 1] = { tostring(entry.username) .. slot .. suffix, entry.key }
    end
    O.syncList(self.lobbyList, lobbyRows)
    local slotRows = {}
    for _, slot in ipairs(state.slots or {}) do
        local team = slot.team and slot.team > 0 and (" T" .. tostring(slot.team)) or ""
        local occupant = slot.occupant and (" - " .. tostring(slot.occupant)) or " - Open"
        slotRows[#slotRows + 1] = { "#" .. tostring(slot.id) .. team .. occupant, slot.id }
    end
    O.syncList(self.slotList, slotRows)
    local slot = self:selectedSlot()
    local rallySlotId = slot and slot.id or 0
    local rallyValue = slot and slot.rallyId or "random"
    local rallyZoneKey = self:rallyZoneKey()
    if self.rallySlotId ~= rallySlotId or self.rallyValue ~= rallyValue or self.rallyZoneSignature ~= rallyZoneKey then
        self:refreshRallies()
    end
    self:refreshRewardLists()
    self:refreshPendingRewards()
    if not setup then self.status.name = O.text("IGUI_ParadiseSE_ConfigLocked", "Configuration is locked outside Setup") end
end

function O.Panel:render()
    self:refresh()
    self:updateDrag()
    if ISCollapsableWindow.render then ISCollapsableWindow.render(self) end
end

function O.Panel:prerender()
    self:layout()
    if ISCollapsableWindow.prerender then ISCollapsableWindow.prerender(self) end
end

function O.beginDrag(panel, entry, x, y)
    if not panel then return false end
    panel.lobbyDrag = nil
    if not C or not O.assignmentAllowed(C.state, entry) then return false end
    panel.lobbyDrag = { entry = entry, startX = x, startY = y, mouseX = x, mouseY = y, active = false }
    return true
end

function O.Panel:updateDrag()
    local drag = self.lobbyDrag
    if not drag then return end
    drag.mouseX, drag.mouseY = getMouseX(), getMouseY()
    if isMouseButtonDown(0) then
        if not drag.active and (math.abs(drag.mouseX - drag.startX) > 6 or math.abs(drag.mouseY - drag.startY) > 6) then
            drag.active = true
        end
        return
    end
    self:finishDrag(drag.mouseX, drag.mouseY)
end

function O.Panel:finishDrag(mx, my)
    local drag = self.lobbyDrag
    self.lobbyDrag = nil
    if not drag or not drag.active or not C or not C.request or not O.assignmentAllowed(C.state, drag.entry) then return false end
    local list = self.slotList
    local x, y = mx - list:getAbsoluteX(), my - list:getAbsoluteY()
    if x < 0 or x > list:getWidth() or y < 0 or y > list:getHeight() then return false end
    local row = list:rowAt(0, y - list:getYScroll())
    local slot = C.state.slots and C.state.slots[row]
    if not slot then return false end
    C.request("assignSlot", { key = drag.entry.key, slotId = slot.id })
    return true
end

function O.Panel:captureInventory(kind)
    if kind ~= "participation" and kind ~= "winner" then return 0 end
    local state = C and C.state
    local pl = getPlayer and getPlayer()
    local inv = pl and pl.getInventory and pl:getInventory()
    local list = inv and inv.getItems and inv:getItems()
    if not state or state.isAdmin ~= true or state.phase ~= S.PHASES.SETUP or not list then return 0 end
    local target = kind == "participation" and self.participationItems or self.winnerItems
    local added = 0
    for i = 0, list:size() - 1 do
        local item = list:get(i)
        local data = ParadiseEconomy and ParadiseEconomy.ItemData and ParadiseEconomy.ItemData.toData(item)
        if data and data.fullType then
            target[#target + 1] = { data = data, qty = 1 }
            added = added + 1
        end
    end
    self:refreshRewardLists()
    self:sendConfig()
    return added
end

function O.Panel:adjustItem(kind, delta)
    if not O.configEditAllowed(C and C.state) then return false end
    if kind ~= "participation" and kind ~= "winner" then return false end
    local list = kind == "participation" and self.participationList or self.winnerList
    local target = kind == "participation" and self.participationItems or self.winnerItems
    local item = target[list.selected or 0]
    if not item then return false end
    item.qty = math.max(1, math.min(10000, (tonumber(item.qty) or 1) + delta))
    self:refreshRewardLists()
    self:sendConfig()
    return true
end

function O.Panel:removeItem(kind)
    if not O.configEditAllowed(C and C.state) then return false end
    if kind ~= "participation" and kind ~= "winner" then return false end
    local list = kind == "participation" and self.participationList or self.winnerList
    local target = kind == "participation" and self.participationItems or self.winnerItems
    if not target[list.selected or 0] then return false end
    table.remove(target, list.selected)
    self:refreshRewardLists()
    self:sendConfig()
    return true
end

function O.Panel:clearItems(kind)
    if not O.configEditAllowed(C and C.state) then return false end
    if kind == "participation" then self.participationItems = {}
    elseif kind == "winner" then self.winnerItems = {}
    else return false end
    self:refreshRewardLists()
    self:sendConfig()
    return true
end

function O.Panel:onButtonClick(button)
    local internal = type(button) == "table" and button.internal or button
    if internal and internal:sub(1, 4) == "TAB_" then
        self:setTab(internal:sub(5))
        return
    end
    local state = C and C.state
    if not state or state.isAdmin ~= true then return end
    if internal == "START" then
        C.request("setPhase", { phase = S.PHASES.LOBBY, force = true })
    elseif internal == "END" then
        C.request("setPhase", { phase = S.PHASES.END, force = true })
    elseif internal == "SET_RALLY" then
        local slot = self:selectedSlot()
        local rallyId = self.rallyCombo:getSelectedData()
        if slot and rallyId and state.phase == S.PHASES.SETUP then C.request("setSlotRally", { slotId = slot.id, rallyId = rallyId }) end
    elseif internal == "ASSIGN" then
        local entry = self:selectedLobby()
        local slot = self:selectedSlot()
        if slot and O.assignmentAllowed(state, entry) and C.request then
            C.request("assignSlot", { key = entry.key, slotId = slot.id })
        end
    elseif internal == "PART_UP" then self:adjustItem("participation", 1)
    elseif internal == "PART_DOWN" then self:adjustItem("participation", -1)
    elseif internal == "PART_REMOVE" then self:removeItem("participation")
    elseif internal == "PART_CLEAR" then self:clearItems("participation")
    elseif internal == "PART_CAPTURE" then self:captureInventory("participation")
    elseif internal == "WIN_UP" then self:adjustItem("winner", 1)
    elseif internal == "WIN_DOWN" then self:adjustItem("winner", -1)
    elseif internal == "WIN_REMOVE" then self:removeItem("winner")
    elseif internal == "WIN_CLEAR" then self:clearItems("winner")
    elseif internal == "WIN_CAPTURE" then self:captureInventory("winner")
    elseif internal == "PREVIEW" then
        local panel = ParadiseSpecialEventsPanel
        if panel and panel.TogglePanel then panel.TogglePanel(self.plNum, self.character, true) end
    elseif internal == "REFRESH" then
        C.request("request", {})
    end
end

function O.Panel:close()
    O.ClosePanel()
end
