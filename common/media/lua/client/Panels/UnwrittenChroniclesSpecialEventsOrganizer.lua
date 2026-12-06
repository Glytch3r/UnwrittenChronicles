if isServer and isServer() then return end
require "UnwrittenChroniclesSpecialEvents_Client"

UnwrittenChroniclesSpecialEventsOrganizer = UnwrittenChroniclesSpecialEventsOrganizer or {}
local O = UnwrittenChroniclesSpecialEventsOrganizer
local S = UnwrittenChroniclesSpecialEvents or {}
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

function O.rewardActionFunded(state, internal)
    if internal == "ABORT" or internal == "PREVIEW" then return true end
    local summary = state and state.rewardSummary
    local amounts
    if internal == "OPEN_ENLIST" or internal == "OPEN_LOBBY" or internal == "LAUNCH" then
        amounts = summary and summary.maximum
    elseif internal == "END" then
        amounts = summary and summary.currentRemaining
    else
        return true
    end
    if not amounts then return false end
    local account = UnwrittenChroniclesEconomy.getClientAccount(state.config and state.config.sourceAccountId)
    return UnwrittenChroniclesEconomy.canAccountFund(account, amounts) == true
end

function O.phaseActionAllowed(state, internal)
    if not state or state.isAdmin ~= true then return false end
    if internal == "OPEN_ENLIST" then
        local playable = state.playableMode
        if playable == nil and S.isPlayableMode then playable = S.isPlayableMode(state.config and state.config.mode) end
        return state.phase == S.PHASES.SETUP and playable == true and O.rewardActionFunded(state, internal)
    elseif internal == "OPEN_LOBBY" then return state.phase == S.PHASES.ENLIST and O.rewardActionFunded(state, internal)
    elseif internal == "LAUNCH" then return state.phase == S.PHASES.LOBBY and O.rewardActionFunded(state, internal)
    elseif internal == "END" then
        return (state.phase == S.PHASES.LAUNCH or state.phase == S.PHASES.END) and O.rewardActionFunded(state, internal)
    elseif internal == "ABORT" then return state.phase == S.PHASES.LAUNCH
    elseif internal == "PREVIEW" then return true end
    return false
end

function O.create(plNum, character)
    if C and C.state then
        if C.state.isAdmin ~= true then return nil end
    elseif not UnwrittenChroniclesRestore or not UnwrittenChroniclesRestore.isAdm or UnwrittenChroniclesRestore.isAdm() ~= true then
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

O.Panel = ISCollapsableWindow:derive("UnwrittenChroniclesSpecialEventsOrganizer")

function O.Panel:new(x, y, width, height, plNum, character)
    local obj = ISCollapsableWindow:new(x, y, width, height)
    setmetatable(obj, self)
    self.__index = self
    obj.title = O.text("IGUI_UnwrittenChroniclesSE_OrganizerTitle", "Special Events Organizer")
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
    obj.modeWidgets = {}
    obj.objectiveWidgets = {}
    obj.objectiveDraft = S.defaultObjectives()
    obj.objectiveDirty = false
    obj.savedObjectiveKey = nil
    obj.modeSignature = nil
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
        local button = O.makeButton(self, "TAB_" .. tab[1], O.text("IGUI_UnwrittenChroniclesSE_Tab" .. tab[1], tab[2]), 12 + (index - 1) * 135, 34, 125, 24)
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

function O.Panel:addModeWidget(widget)
    self.modeWidgets[#self.modeWidgets + 1] = widget
    self.objectiveWidgets[#self.objectiveWidgets + 1] = widget
    self.configWidgets[#self.configWidgets + 1] = widget
    widget:setVisible(self.tab == "setup")
    return widget
end

function O.Panel:modeLabel(text, x, y, width, height)
    return self:addModeWidget(O.makeLabel(self, text, x, y, width, height or 20))
end

function O.Panel:modeEntry(value, x, y, width, numbers)
    local entry = ISTextEntryBox:new(tostring(value or ""), x, y, width, 24)
    entry:initialise()
    entry:instantiate()
    entry:setOnlyNumbers(numbers == true)
    entry.onTextChangeFunction = function() self:onObjectiveChange() end
    self:addChild(entry)
    return self:addModeWidget(entry)
end

function O.Panel:makeModeCombo(x, y, width)
    local combo = O.makeCombo(self, x, y, width, 24)
    combo.onChange = "onObjectiveChange"
    return self:addModeWidget(combo)
end

function O.Panel:modeButton(internal, caption, x, y, width)
    local button = O.makeButton(self, internal, caption, x, y, width, 24)
    return self:addModeWidget(button)
end

function O.Panel:modeList(x, y, width, height)
    local list = ISScrollingListBox:new(x, y, width, height)
    list:initialise()
    list:instantiate()
    list:setFont(UIFont.Small)
    self:addChild(list)
    return self:addModeWidget(list)
end

function O.Panel:clearModeControls()
    for _, widget in ipairs(self.modeWidgets) do
        self:removeChild(widget)
        for index = #self.configWidgets, 1, -1 do
            if self.configWidgets[index] == widget then table.remove(self.configWidgets, index) end
        end
        for index = #self.objectiveWidgets, 1, -1 do
            if self.objectiveWidgets[index] == widget then table.remove(self.objectiveWidgets, index) end
        end
    end
    self.modeWidgets = {}
    self.objectiveWidgets = {}
    self.modeStatus = nil
    self.teamOneRallyCombo, self.teamTwoRallyCombo, self.captureLimitEntry = nil, nil, nil
    self.vipSlotEntry, self.extractionRallyCombo = nil, nil
    self.hillCornerOneButton, self.hillCornerTwoButton = nil, nil
    self.hillCornerOneLabel, self.hillCornerTwoLabel = nil, nil
    self.checkpointList, self.checkpointAddButton, self.checkpointRemoveButton = nil, nil, nil
    self.checkpointUpButton, self.checkpointDownButton, self.lapsEntry = nil, nil, nil
    self.objectiveItemEntry, self.objectiveQtyEntry, self.objectiveItemList = nil, nil, nil
    self.objectiveItemAddButton, self.objectiveItemRemoveButton = nil, nil
end

function O.Panel:fillRallyCombo(combo, current)
    combo:clear()
    combo:setSelected(1)
    combo:addOptionWithData(O.text("IGUI_UnwrittenChroniclesSE_RandomRally", "Random rally"), "random")
    for _, zone in ipairs(C and C.state and C.state.rallyZones or {}) do
        combo:addOptionWithData(tostring(zone.name or zone.id), zone.id)
    end
    combo:setSelectedData(current or "random")
end

function O.Panel:buildSetup()
    local y = 72
    self:pageLabel("setup", O.text("IGUI_UnwrittenChroniclesSE_Title", "Title"), 12, y, 390, 20)
    self.titleEntry = self:pageEntry("setup", "", 12, y + 22, 390, false)
    self:pageLabel("setup", O.text("IGUI_UnwrittenChroniclesSE_Mode", "Mode"), 12, y + 54, 390, 20)
    self.modeCombo = self:pageCombo("setup", 12, y + 76, 390)
    local modes = {
        { S.MODES.TEAM_BATTLE, "Team Battle" },
        { S.MODES.CAPTURE_THE_FLAG, "Capture the Flag (planned)" },
        { S.MODES.HIGHEST_PVP_KILLS, "Highest PvP Kills" },
        { S.MODES.MANHUNT, "Manhunt (planned)" },
        { S.MODES.BATTLE_ROYALE, "Battle Royale (planned)" },
        { S.MODES.LAST_MAN_STANDING, "Last Man Standing" },
        { S.MODES.HIGHEST_ZED_KILLS, "Highest Zombie Kills" },
        { S.MODES.ITEM_RETRIEVAL, "Item Retrieval (planned)" },
        { S.MODES.PROTECT_VIP, "Protect VIP (planned)" },
        { S.MODES.KING_OF_THE_HILL, "King of the Hill (planned)" },
        { S.MODES.REACH_DESTINATION, "Reach Destination / Racing (planned)" },
        { S.MODES.EXTRACTION, "Extraction (planned)" },
        { S.MODES.ITEM_COLLECTION, "Item Collection (planned)" },
    }
    for _, mode in ipairs(modes) do self.modeCombo:addOptionWithData(mode[2], mode[1]) end
    self.teamSizeLabel = self:pageLabel("setup", O.text("IGUI_UnwrittenChroniclesSE_TeamSize", "Team size"), 12, y + 108, 120, 20)
    self.teamSizeCombo = self:pageCombo("setup", 12, y + 130, 120)
    for _, size in ipairs({ 2, 3, 5 }) do self.teamSizeCombo:addOptionWithData(tostring(size), size) end
    self.playerSlotsLabel = self:pageLabel("setup", O.text("IGUI_UnwrittenChroniclesSE_PlayerSlots", "Free-for-all slots"), 150, y + 108, 252, 20)
    self.playerSlotsEntry = self:pageEntry("setup", 8, 150, y + 130, 252, true)
    self:pageLabel("setup", O.text("IGUI_UnwrittenChroniclesSE_Reminder", "Reminder"), 12, y + 162, 390, 20)
    self.reminderEntry = self:pageEntry("setup", "", 12, y + 184, 390, false)
    self:pageLabel("setup", O.text("IGUI_UnwrittenChroniclesSE_Duration", "Duration (minutes)"), 12, y + 216, 185, 20)
    self.durationEntry = self:pageEntry("setup", 0, 12, y + 238, 185, true)
    self:pageLabel("setup", O.text("IGUI_UnwrittenChroniclesSE_SpecialDuration", "Special action (seconds)"), 217, y + 216, 185, 20)
    self.specialDurationEntry = self:pageEntry("setup", 0, 217, y + 238, 185, true)
    self:pageLabel("setup", O.text("IGUI_UnwrittenChroniclesSE_Schedule", "Schedule (epoch seconds)"), 430, y, 450, 20)
    self:pageLabel("setup", O.text("IGUI_UnwrittenChroniclesSE_EnlistAt", "Enlist at"), 430, y + 28, 150, 20)
    self.scheduleEnlistEntry = self:pageEntry("setup", 0, 590, y + 24, 290, true)
    self:pageLabel("setup", O.text("IGUI_UnwrittenChroniclesSE_LobbyAt", "Lobby at"), 430, y + 60, 150, 20)
    self.scheduleLobbyEntry = self:pageEntry("setup", 0, 590, y + 56, 290, true)
    self:pageLabel("setup", O.text("IGUI_UnwrittenChroniclesSE_LaunchAt", "Launch at"), 430, y + 92, 150, 20)
    self.scheduleLaunchEntry = self:pageEntry("setup", 0, 590, y + 88, 290, true)
    self:addPage("setup", O.makeTick(self, "permaDeath", O.text("IGUI_UnwrittenChroniclesSE_PermaDeath", "Perma-death"), 430, y + 128, 450))
    self:addPage("setup", O.makeTick(self, "pvpOnly", O.text("IGUI_UnwrittenChroniclesSE_PvpOnly", "PvP-only"), 430, y + 158, 450))
    self:addPage("setup", O.makeTick(self, "allowLateJoin", O.text("IGUI_UnwrittenChroniclesSE_AllowLateJoin", "Allow late joining"), 430, y + 188, 450))
    self:addPage("setup", O.makeTick(self, "respawn", O.text("IGUI_UnwrittenChroniclesSE_RallyRespawn", "Rally respawn"), 430, y + 218, 450))
    self.openEnlistButton = self:pageButton("setup", "OPEN_ENLIST", O.text("IGUI_UnwrittenChroniclesSE_OpenEnlist", "Open enlistment"), 430, y + 258, 210)
    self.openLobbyButton = self:pageButton("setup", "OPEN_LOBBY", O.text("IGUI_UnwrittenChroniclesSE_OpenLobby", "Open lobby"), 660, y + 258, 220)
    self.launchButton = self:pageButton("setup", "LAUNCH", O.text("IGUI_UnwrittenChroniclesSE_Launch", "Launch"), 430, y + 292, 210)
    self.endButton = self:pageButton("setup", "END", O.text("IGUI_UnwrittenChroniclesSE_ForceEnd", "End event"), 660, y + 292, 220)
    self.previewButton = self:pageButton("setup", "PREVIEW", O.text("IGUI_UnwrittenChroniclesSE_Preview", "Open player preview"), 430, y + 322, 220)
    self.abortButton = self:pageButton("setup", "ABORT", O.text("IGUI_UnwrittenChroniclesSE_Abort", "Abort event"), 660, y + 322, 220)
end

function O.Panel:buildModeControls(objectives)
    self:clearModeControls()
    local mode = self.modeCombo:getSelectedData()
    if objectives ~= nil then self.objectiveDraft = objectives end
    self.objectiveDraft = S.normalizeObjectives(mode, self.objectiveDraft) or S.defaultObjectives()
    local playable = S.isPlayableMode and S.isPlayableMode(mode) == true or false
    local hint = playable and O.text("IGUI_UnwrittenChroniclesSE_ModeReady", "Playable mode")
        or O.text("IGUI_UnwrittenChroniclesSE_Planned", "Planned mode: gameplay is not available yet")
    self.modeStatus = self:modeLabel(O.text("IGUI_UnwrittenChroniclesSE_ModeSetup", "Mode setup") .. ": " .. hint, 12, 420, 876, 22)
    local teamMode = mode == S.MODES.TEAM_BATTLE or mode == S.MODES.CAPTURE_THE_FLAG
    self.teamSizeLabel:setVisible(teamMode)
    self.teamSizeCombo:setVisible(teamMode)
    self.playerSlotsLabel:setVisible(not teamMode)
    self.playerSlotsEntry:setVisible(not teamMode)
    local draft = self.objectiveDraft
    if mode == S.MODES.CAPTURE_THE_FLAG then
        self:modeLabel(O.text("IGUI_UnwrittenChroniclesSE_TeamOneRally", "Team 1 rally base"), 12, 448, 200, 20)
        self:modeLabel(O.text("IGUI_UnwrittenChroniclesSE_TeamTwoRally", "Team 2 rally base"), 224, 448, 200, 20)
        self:modeLabel(O.text("IGUI_UnwrittenChroniclesSE_CaptureLimit", "Capture limit"), 436, 448, 200, 20)
        self.teamOneRallyCombo = self:makeModeCombo(12, 470, 200)
        self.teamTwoRallyCombo = self:makeModeCombo(224, 470, 200)
        self.captureLimitEntry = self:modeEntry(draft.captureLimit, 436, 470, 200, true)
        self:fillRallyCombo(self.teamOneRallyCombo, draft.teamOneRally)
        self:fillRallyCombo(self.teamTwoRallyCombo, draft.teamTwoRally)
        self:modeButton("OBJECTIVES_SAVE", O.text("IGUI_UnwrittenChroniclesSE_ObjectivesSave", "Save event locations"), 12, 510, 876)
    elseif mode == S.MODES.MANHUNT then
        self:modeLabel(O.text("IGUI_UnwrittenChroniclesSE_VipSlot", "VIP slot"), 12, 448, 200, 20)
        self.vipSlotEntry = self:modeEntry(draft.vipSlot, 12, 470, 200, true)
        self:modeButton("OBJECTIVES_SAVE", O.text("IGUI_UnwrittenChroniclesSE_ObjectivesSave", "Save event locations"), 12, 510, 876)
    elseif mode == S.MODES.PROTECT_VIP then
        self:modeLabel(O.text("IGUI_UnwrittenChroniclesSE_VipSlot", "VIP slot"), 12, 448, 200, 20)
        self:modeLabel(O.text("IGUI_UnwrittenChroniclesSE_ExtractionRally", "Extraction rally"), 224, 448, 300, 20)
        self.vipSlotEntry = self:modeEntry(draft.vipSlot, 12, 470, 200, true)
        self.extractionRallyCombo = self:makeModeCombo(224, 470, 300)
        self:fillRallyCombo(self.extractionRallyCombo, draft.extractionRally)
        self:modeButton("OBJECTIVES_SAVE", O.text("IGUI_UnwrittenChroniclesSE_ObjectivesSave", "Save event locations"), 12, 510, 876)
    elseif mode == S.MODES.KING_OF_THE_HILL then
        self:modeLabel(O.text("IGUI_UnwrittenChroniclesSE_HillArea", "King of the Hill area"), 12, 448, 876, 20)
        self.hillCornerOneButton = self:modeButton("HILL_CORNER_ONE", O.text("IGUI_UnwrittenChroniclesSE_HillCornerOne", "Set corner 1 at player position"), 12, 474, 280)
        self.hillCornerTwoButton = self:modeButton("HILL_CORNER_TWO", O.text("IGUI_UnwrittenChroniclesSE_HillCornerTwo", "Set corner 2 at player position"), 304, 474, 280)
        self:modeButton("HILL_CLEAR", O.text("IGUI_UnwrittenChroniclesSE_HillClear", "Clear hill area"), 596, 474, 292)
        self.hillCornerOneLabel = self:modeLabel("", 12, 504, 430, 20)
        self.hillCornerTwoLabel = self:modeLabel("", 452, 504, 436, 20)
        self:modeButton("OBJECTIVES_SAVE", O.text("IGUI_UnwrittenChroniclesSE_ObjectivesSave", "Save event locations"), 12, 540, 876)
    elseif mode == S.MODES.REACH_DESTINATION then
        self:modeLabel(O.text("IGUI_UnwrittenChroniclesSE_Checkpoints", "Racing checkpoints"), 12, 448, 560, 20)
        self.checkpointList = self:modeList(12, 474, 560, 112)
        self.checkpointAddButton = self:modeButton("CHECKPOINT_ADD", O.text("IGUI_UnwrittenChroniclesSE_CheckpointAdd", "Add current position"), 584, 474, 304)
        self.checkpointRemoveButton = self:modeButton("CHECKPOINT_REMOVE", O.text("IGUI_UnwrittenChroniclesSE_CheckpointRemove", "Remove checkpoint"), 584, 504, 304)
        self.checkpointUpButton = self:modeButton("CHECKPOINT_UP", O.text("IGUI_UnwrittenChroniclesSE_CheckpointUp", "Move up"), 584, 534, 148)
        self.checkpointDownButton = self:modeButton("CHECKPOINT_DOWN", O.text("IGUI_UnwrittenChroniclesSE_CheckpointDown", "Move down"), 740, 534, 148)
        self:modeLabel(O.text("IGUI_UnwrittenChroniclesSE_Laps", "Laps"), 584, 568, 100, 20)
        self.lapsEntry = self:modeEntry(draft.laps, 584, 590, 100, true)
        self:modeButton("OBJECTIVES_SAVE", O.text("IGUI_UnwrittenChroniclesSE_ObjectivesSave", "Save event locations"), 12, 600, 560)
    elseif mode == S.MODES.EXTRACTION then
        self:modeLabel(O.text("IGUI_UnwrittenChroniclesSE_ExtractionRally", "Extraction rally"), 12, 448, 300, 20)
        self.extractionRallyCombo = self:makeModeCombo(12, 470, 300)
        self:fillRallyCombo(self.extractionRallyCombo, draft.extractionRally)
        self:modeButton("OBJECTIVES_SAVE", O.text("IGUI_UnwrittenChroniclesSE_ObjectivesSave", "Save event locations"), 12, 510, 876)
    elseif mode == S.MODES.ITEM_RETRIEVAL or mode == S.MODES.ITEM_COLLECTION then
        self:modeLabel(O.text("IGUI_UnwrittenChroniclesSE_ObjectiveItemType", "Item type (Module.Item)"), 12, 448, 360, 20)
        self:modeLabel(O.text("IGUI_UnwrittenChroniclesSE_ObjectiveItemQty", "Quantity"), 384, 448, 100, 20)
        self.objectiveItemEntry = self:modeEntry("", 12, 470, 360, false)
        self.objectiveQtyEntry = self:modeEntry(1, 384, 470, 100, true)
        self.objectiveItemAddButton = self:modeButton("OBJECTIVE_ITEM_ADD", O.text("IGUI_UnwrittenChroniclesSE_ObjectiveItemAdd", "Add objective item"), 496, 470, 392)
        self:modeLabel(O.text("IGUI_UnwrittenChroniclesSE_ObjectiveItems", "Objective items"), 12, 500, 560, 20)
        self.objectiveItemList = self:modeList(12, 524, 560, 76)
        self.objectiveItemRemoveButton = self:modeButton("OBJECTIVE_ITEM_REMOVE", O.text("IGUI_UnwrittenChroniclesSE_ObjectiveItemRemove", "Remove objective item"), 584, 524, 304)
        self:modeButton("OBJECTIVES_SAVE", O.text("IGUI_UnwrittenChroniclesSE_ObjectivesSave", "Save event locations"), 584, 576, 304)
    end
    self.modeSignature = tostring(C and C.state and C.state.eventId or "") .. "\0" .. tostring(mode)
    self:refreshObjectiveControls()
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
    self:pageLabel("roster", O.text("IGUI_UnwrittenChroniclesSE_LobbyDrag", "Lobby: drag a player onto a slot, or select and assign."), 12, 58, 860, 20)
    self:pageLabel("roster", O.text("IGUI_UnwrittenChroniclesSE_RespawnRally", "Selected slot respawn rally"), 12, 480, 300, 20)
    self.rallyCombo = self:pageCombo("roster", 312, 476, 260)
    self:pageButton("roster", "SET_RALLY", O.text("IGUI_UnwrittenChroniclesSE_SetRally", "Set rally"), 584, 476, 120)
    self:pageButton("roster", "ASSIGN", O.text("IGUI_UnwrittenChroniclesSE_Assign", "Assign selected"), 12, 510, 180)
    self:pageButton("roster", "PREVIEW", O.text("IGUI_UnwrittenChroniclesSE_Preview", "Open player preview"), 204, 510, 220)
    self:pageButton("roster", "REFRESH", O.text("IGUI_UnwrittenChroniclesSE_Refresh", "Refresh"), 436, 510, 140)
    self.slotsOpenTick = O.makeTick(self, "slotsOpen", O.text("IGUI_UnwrittenChroniclesSE_SlotsOpen", "Ordinary players may choose open slots"), 12, 544, 500)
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
    self:pageLabel("rewards", O.text("IGUI_UnwrittenChroniclesSE_ParticipationItems", "Participation items"), 12, 58, 270, 20)
    self:pageLabel("rewards", O.text("IGUI_UnwrittenChroniclesSE_WinnerItems", "Winner items"), 300, 58, 270, 20)
    local function rewardButton(internal, caption, x, y, width)
        local button = self:pageButton("rewards", internal, caption, x, y, width)
        self.configWidgets[#self.configWidgets + 1] = button
        return button
    end
    local function itemButtons(prefix, x)
        rewardButton(prefix .. "_UP", "Qty +", x, 418, 82)
        rewardButton(prefix .. "_DOWN", "Qty -", x + 90, 418, 82)
        rewardButton(prefix .. "_REMOVE", O.text("IGUI_UnwrittenChroniclesSE_Remove", "Remove"), x + 180, 418, 90)
        rewardButton(prefix .. "_CLEAR", O.text("IGUI_UnwrittenChroniclesSE_Clear", "Clear"), x, 450, 126)
        rewardButton(prefix .. "_CAPTURE", O.text("IGUI_UnwrittenChroniclesSE_Capture", "Capture inventory"), x + 134, 450, 136)
    end
    itemButtons("PART", 12)
    itemButtons("WIN", 300)
    self:pageLabel("rewards", O.text("IGUI_UnwrittenChroniclesSE_ParticipationCoins", "Participation coins"), 590, 58, 290, 20)
    self:pageLabel("rewards", "unbux", 590, 84, 110, 20)
    self.participationCoinsEntry = self:pageEntry("rewards", 0, 704, 80, 176, true)
    self:pageLabel("rewards", "survivorvoucher", 590, 116, 110, 20)
    self.participationSurvivorVoucherEntry = self:pageEntry("rewards", 0, 704, 112, 176, true)
    self:pageLabel("rewards", O.text("IGUI_UnwrittenChroniclesSE_WinnerCoins", "Winner coins"), 590, 150, 290, 20)
    self:pageLabel("rewards", "unbux", 590, 176, 110, 20)
    self.winnerCoinsEntry = self:pageEntry("rewards", 0, 704, 172, 176, true)
    self:pageLabel("rewards", "survivorvoucher", 590, 208, 110, 20)
    self.winnerSurvivorVoucherEntry = self:pageEntry("rewards", 0, 704, 204, 176, true)
    self:pageLabel("rewards", O.text("IGUI_UnwrittenChroniclesSE_FundingAccount", "Funding account"), 590, 242, 290, 20)
    self.fundingCombo = self:pageCombo("rewards", 590, 266, 290)
    self.fundingBalanceLabel = self:pageLabel("rewards", "", 590, 292, 290, 36)
    self.fundingLiabilityLabel = self:pageLabel("rewards", "", 590, 330, 290, 44)
    self:pageLabel("rewards", O.text("IGUI_UnwrittenChroniclesSE_PendingRewardLedgers", "Pending reward ledgers"), 590, 382, 290, 20)
    self.pendingRewardList = ISScrollingListBox:new(590, 406, 290, 90)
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
        self:pageLabel("announcements", O.text("IGUI_UnwrittenChroniclesSE_Announcement" .. key[1], key[2]), 12, y, 870, 20)
        local entry = self:pageEntry("announcements", "", 12, y + 22, 870, false)
        self.announcementEntries[key[1]] = entry
    end
    self:pageLabel("announcements", O.text("IGUI_UnwrittenChroniclesSE_AnnouncementHint", "$title is replaced with the configured event title."), 12, 410, 870, 30)
end

function O.Panel:setTab(tab)
    if not self.pages[tab] then return false end
    self.tab = tab
    for key, widgets in pairs(self.pages) do
        for _, widget in ipairs(widgets) do widget:setVisible(key == tab) end
    end
    for _, widget in ipairs(self.modeWidgets) do widget:setVisible(tab == "setup") end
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
        unbux = tonumber(self.participationCoinsEntry:getText()) or 0,
        survivorvoucher = tonumber(self.participationSurvivorVoucherEntry:getText()) or 0,
    }
    cfg.winnerCoins = {
        unbux = tonumber(self.winnerCoinsEntry:getText()) or 0,
        survivorvoucher = tonumber(self.winnerSurvivorVoucherEntry:getText()) or 0,
    }
    cfg.sourceAccountId = self.fundingCombo:getSelectedData() or "server"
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
        self.status.name = C.localize(err or "IGUI_UnwrittenChroniclesSE_InvalidConfig")
        return false
    end
    C.request("setConfig", cfg)
    self.status.name = O.text("IGUI_UnwrittenChroniclesSE_ConfigSent", "Configuration sent to the server")
    return true
end

function O.Panel:sendPhase(internal)
    local state = C and C.state
    if not O.phaseActionAllowed(state, internal) or not C.request then return false end
    if internal == "ABORT" then
        C.request("abort")
        return true
    end
    local phases = {
        OPEN_ENLIST = S.PHASES.ENLIST, OPEN_LOBBY = S.PHASES.LOBBY,
        LAUNCH = S.PHASES.LAUNCH, END = S.PHASES.END,
    }
    C.request("setPhase", { phase = phases[internal], force = true })
    return true
end

function O.Panel:readObjectives()
    local mode = self.modeCombo:getSelectedData()
    local input = S.copyDeep(self.objectiveDraft or {})
    if mode == S.MODES.CAPTURE_THE_FLAG then
        input.teamOneRally = self.teamOneRallyCombo:getSelectedData()
        input.teamTwoRally = self.teamTwoRallyCombo:getSelectedData()
        input.captureLimit = tonumber(self.captureLimitEntry:getText()) or 3
    elseif mode == S.MODES.MANHUNT then
        input.vipSlot = tonumber(self.vipSlotEntry:getText()) or 0
    elseif mode == S.MODES.PROTECT_VIP then
        input.vipSlot = tonumber(self.vipSlotEntry:getText()) or 0
        input.extractionRally = self.extractionRallyCombo:getSelectedData()
    elseif mode == S.MODES.REACH_DESTINATION then
        input.laps = tonumber(self.lapsEntry:getText()) or 1
    elseif mode == S.MODES.EXTRACTION then
        input.extractionRally = self.extractionRallyCombo:getSelectedData()
    end
    return S.normalizeObjectives(mode, input)
end

function O.objectivesKey(mode, objectives)
    local obj = objectives or {}
    local parts = { tostring(mode), tostring(obj.teamOneRally or ""), tostring(obj.teamTwoRally or ""),
        tostring(obj.extractionRally or ""), tostring(obj.vipSlot or 0), tostring(obj.captureLimit or 0), tostring(obj.laps or 0) }
    local area = obj.hillArea
    if area then
        parts[#parts + 1] = table.concat({ area.x1, area.y1, area.z1, area.x2, area.y2, area.z2 }, ",")
    end
    for _, point in ipairs(obj.checkpoints or {}) do
        parts[#parts + 1] = table.concat({ point.x, point.y, point.z }, ",")
    end
    for _, item in ipairs(obj.objectiveItems or {}) do
        parts[#parts + 1] = tostring(item.data and item.data.fullType or "") .. ":" .. tostring(item.qty)
    end
    return table.concat(parts, "|")
end

function O.Panel:sendObjectives()
    local state = C and C.state
    if not O.configEditAllowed(state) or not C.request then return false end
    local mode = self.modeCombo:getSelectedData()
    local objectives, err = self:readObjectives()
    if not objectives then
        self.status.name = C.localize(err or "IGUI_UnwrittenChroniclesSE_InvalidObjectives")
        return false
    end
    self.objectiveDraft = objectives
    self.savedObjectiveKey = O.objectivesKey(mode, objectives)
    C.request("setObjectives", { eventId = state.eventId, mode = mode, objectives = objectives })
    self.status.name = O.text("IGUI_UnwrittenChroniclesSE_ObjectivesSent", "Event locations sent to the server")
    return true
end

function O.Panel:onObjectiveChange()
    if not O.configEditAllowed(C and C.state) then return end
    local objectives = self:readObjectives()
    if objectives then self.objectiveDraft = objectives end
    self.objectiveDirty = true
    self:refreshObjectiveControls()
end

function O.Panel:captureObjectivePoint()
    if not O.configEditAllowed(C and C.state) then return nil end
    local pl = getPlayer and getPlayer()
    if not pl or not pl.getX or not pl.getY or not pl.getZ then return nil end
    local x, y, z = pl:getX(), pl:getY(), pl:getZ()
    if type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number"
        or x ~= x or y ~= y or z ~= z or math.abs(x) >= 10000000 or math.abs(y) >= 10000000
        or z ~= math.floor(z) or z < -32 or z >= 32 then return nil end
    return { x = math.floor(x), y = math.floor(y), z = z }
end

function O.Panel:refreshObjectiveControls()
    local mode = self.modeCombo:getSelectedData()
    local draft, err = self:readObjectives()
    if draft then self.objectiveDraft = draft end
    if err then return end
    local obj = self.objectiveDraft
    local rallyZoneKey = self:rallyZoneKey()
    if rallyZoneKey ~= self.objectiveRallyZoneKey then
        self.objectiveRallyZoneKey = rallyZoneKey
        if self.teamOneRallyCombo then self:fillRallyCombo(self.teamOneRallyCombo, obj.teamOneRally) end
        if self.teamTwoRallyCombo then self:fillRallyCombo(self.teamTwoRallyCombo, obj.teamTwoRally) end
        if self.extractionRallyCombo then self:fillRallyCombo(self.extractionRallyCombo, obj.extractionRally) end
    end
    if self.captureLimitEntry then O.setEntry(self.captureLimitEntry, obj.captureLimit) end
    if self.vipSlotEntry then O.setEntry(self.vipSlotEntry, obj.vipSlot) end
    if self.lapsEntry then O.setEntry(self.lapsEntry, obj.laps) end
    if self.hillCornerOneLabel then
        local area = obj.hillArea
        self.hillCornerOneLabel:setName(area and ("Corner 1: " .. tostring(area.x1) .. ", " .. tostring(area.y1) .. ", " .. tostring(area.z1)) or "Corner 1: not set")
        self.hillCornerTwoLabel:setName(area and ("Corner 2: " .. tostring(area.x2) .. ", " .. tostring(area.y2) .. ", " .. tostring(area.z2)) or "Corner 2: not set")
    end
    if self.checkpointList then
        local rows = {}
        for index, point in ipairs(obj.checkpoints or {}) do
            rows[index] = { "#" .. tostring(index) .. "  " .. tostring(point.x) .. ", " .. tostring(point.y) .. ", " .. tostring(point.z), index }
        end
        O.syncList(self.checkpointList, rows)
        local selected = self.checkpointList.selected or 0
        self.checkpointRemoveButton:setEnable(O.configEditAllowed(C and C.state) and selected >= 1 and selected <= #rows)
        self.checkpointUpButton:setEnable(O.configEditAllowed(C and C.state) and selected > 1)
        self.checkpointDownButton:setEnable(O.configEditAllowed(C and C.state) and selected >= 1 and selected < #rows)
    end
    if self.objectiveItemList then
        local rows = {}
        for index, item in ipairs(obj.objectiveItems or {}) do
            rows[index] = { tostring(item.data.fullType) .. " x" .. tostring(item.qty), index }
        end
        O.syncList(self.objectiveItemList, rows)
        local selected = self.objectiveItemList.selected or 0
        self.objectiveItemRemoveButton:setEnable(O.configEditAllowed(C and C.state) and selected >= 1 and selected <= #rows)
    end
end

function O.Panel:addCheckpoint()
    if not O.configEditAllowed(C and C.state) or #(self.objectiveDraft.checkpoints or {}) >= 64 then return false end
    local point = self:captureObjectivePoint()
    if not point then return false end
    self.objectiveDraft.checkpoints[#self.objectiveDraft.checkpoints + 1] = point
    self.objectiveDirty = true
    self.checkpointList.selected = #self.objectiveDraft.checkpoints
    self:refreshObjectiveControls()
    return true
end

function O.Panel:removeCheckpoint()
    if not O.configEditAllowed(C and C.state) then return false end
    local selected = self.checkpointList.selected or 0
    if not self.objectiveDraft.checkpoints[selected] then return false end
    table.remove(self.objectiveDraft.checkpoints, selected)
    self.objectiveDirty = true
    self:refreshObjectiveControls()
    return true
end

function O.Panel:moveCheckpoint(delta)
    if not O.configEditAllowed(C and C.state) or (delta ~= -1 and delta ~= 1) then return false end
    local selected = self.checkpointList.selected or 0
    local target = selected + delta
    local points = self.objectiveDraft.checkpoints or {}
    if not points[selected] or not points[target] then return false end
    points[selected], points[target] = points[target], points[selected]
    self.checkpointList.selected = target
    self.objectiveDirty = true
    self:refreshObjectiveControls()
    return true
end

function O.Panel:addObjectiveItem()
    if not O.configEditAllowed(C and C.state) then return false end
    local fullType = self.objectiveItemEntry:getText():gsub("^%s+", ""):gsub("%s+$", "")
    local qty = math.floor(tonumber(self.objectiveQtyEntry:getText()) or 0)
    if not fullType:match("^[%a_][%w_]*%.[%a_][%w_]*$") or qty < 1 or qty > 10000 then
        self.status.name = C.localize("IGUI_UnwrittenChroniclesSE_InvalidObjectives")
        return false
    end
    self.objectiveDraft.objectiveItems[#self.objectiveDraft.objectiveItems + 1] = { data = { fullType = fullType }, qty = qty }
    self.objectiveItemList.selected = #self.objectiveDraft.objectiveItems
    self.objectiveItemEntry:setText("")
    self.objectiveQtyEntry:setText("1")
    self.objectiveDirty = true
    self:refreshObjectiveControls()
    return true
end

function O.Panel:removeObjectiveItem()
    if not O.configEditAllowed(C and C.state) then return false end
    local selected = self.objectiveItemList.selected or 0
    if not self.objectiveDraft.objectiveItems[selected] then return false end
    table.remove(self.objectiveDraft.objectiveItems, selected)
    self.objectiveDirty = true
    self:refreshObjectiveControls()
    return true
end

function O.Panel:onConfigChange()
    self:sendConfig()
    self:refreshFunding()
end

function O.Panel:onComboChange(combo)
    if not O.configEditAllowed(C and C.state) then return end
    if combo and combo ~= self.modeCombo then
        self:sendConfig()
        self:refreshFunding()
        return
    end
    self.objectiveDraft = S.defaultObjectives()
    self.objectiveDirty = false
    self.savedObjectiveKey = nil
    self:buildModeControls()
    self:sendConfig()
    self:refreshFunding()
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
    local state = C and C.state
    local current = state and state.config and state.config.sourceAccountId or "server"
    UnwrittenChroniclesEconomy.populateSourceAccounts(self.fundingCombo, current, O.text("IGUI_UnwrittenChroniclesSE_ServerAccount", "Server"))
    self:refreshFunding()
end

function O.Panel:refreshFunding()
    local account = UnwrittenChroniclesEconomy.getSelectedSourceAccount(self.fundingCombo)
    local balance = account and UnwrittenChroniclesEconomy.formatAccountBalances(account) or "Account unavailable"
    self.fundingBalanceLabel:setName("Balance: " .. balance)
    local summary = C and C.state and C.state.rewardSummary or {}
    local maximum = summary.maximum or {}
    local remaining = summary.currentRemaining or {}
    self.fundingLiabilityLabel:setName("Max: " .. tostring(maximum.unbux or 0) .. " Unbuxes / "
        .. tostring(maximum.survivorvoucher or 0) .. " SurvivorVoucher | Current remaining: "
        .. tostring(remaining.unbux or 0) .. " / " .. tostring(remaining.survivorvoucher or 0))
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
    self.rallyCombo:addOptionWithData(O.text("IGUI_UnwrittenChroniclesSE_RandomRally", "Random rally"), "random")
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
        local label = UnwrittenChroniclesMail and UnwrittenChroniclesMail.itemLabel and UnwrittenChroniclesMail.itemLabel(item.data) or tostring(item.data.fullType)
        participationRows[index] = { label .. " x" .. tostring(item.qty), index }
    end
    O.syncList(self.participationList, participationRows)
    local winnerRows = {}
    for index, item in ipairs(self.winnerItems or {}) do
        local label = UnwrittenChroniclesMail and UnwrittenChroniclesMail.itemLabel and UnwrittenChroniclesMail.itemLabel(item.data) or tostring(item.data.fullType)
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
    local revisionChanged = self.revision ~= state.revision
    local previousMode = self.modeCombo:getSelectedData()
    self.modeCombo:setSelectedData(cfg.mode)
    local modeSignature = tostring(state.eventId or "") .. "\0" .. tostring(cfg.mode)
    if self.modeSignature ~= modeSignature or previousMode ~= cfg.mode then
        self.objectiveDraft = S.normalizeObjectives(cfg.mode, state.objectives) or S.defaultObjectives()
        self.objectiveDirty = false
        self.savedObjectiveKey = nil
        self:buildModeControls(self.objectiveDraft)
    elseif revisionChanged then
        local authoritative = S.normalizeObjectives(cfg.mode, state.objectives) or S.defaultObjectives()
        local authoritativeKey = O.objectivesKey(cfg.mode, authoritative)
        if not self.objectiveDirty or self.savedObjectiveKey == authoritativeKey then
            self.objectiveDraft = authoritative
            self.objectiveDirty = false
        end
    end
    if revisionChanged and not O.hasFocusedEntry(self) then
        self.revision = state.revision
        O.setEntry(self.titleEntry, cfg.title)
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
        O.setEntry(self.participationCoinsEntry, cfg.participationCoins and cfg.participationCoins.unbux)
        O.setEntry(self.participationSurvivorVoucherEntry, cfg.participationCoins and cfg.participationCoins.survivorvoucher)
        O.setEntry(self.winnerCoinsEntry, cfg.winnerCoins and cfg.winnerCoins.unbux)
        O.setEntry(self.winnerSurvivorVoucherEntry, cfg.winnerCoins and cfg.winnerCoins.survivorvoucher)
        for key, entry in pairs(self.announcementEntries) do
            O.setEntry(entry, cfg.announcements and cfg.announcements[key])
        end
        self:refreshAccounts()
    end
    self:refreshFunding()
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
    self:refreshObjectiveControls()
    self.slotsOpenTick.enable = state.isAdmin == true and (state.phase == S.PHASES.SETUP or state.phase == S.PHASES.ENLIST
        or state.phase == S.PHASES.LOBBY or (state.phase == S.PHASES.LAUNCH and state.config.allowLateJoin))
    local phaseButtons = {
        OPEN_ENLIST = self.openEnlistButton, OPEN_LOBBY = self.openLobbyButton,
        LAUNCH = self.launchButton, END = self.endButton, ABORT = self.abortButton, PREVIEW = self.previewButton,
    }
    for internal, button in pairs(phaseButtons) do
        if button then button:setEnable(O.phaseActionAllowed(state, internal)) end
    end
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
    if not setup then self.status.name = O.text("IGUI_UnwrittenChroniclesSE_ConfigLocked", "Configuration is locked outside Setup") end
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
        local data = UnwrittenChroniclesEconomy and UnwrittenChroniclesEconomy.ItemData and UnwrittenChroniclesEconomy.ItemData.toData(item)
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
    if internal == "OPEN_ENLIST" or internal == "OPEN_LOBBY" or internal == "LAUNCH"
        or internal == "END" or internal == "ABORT" then
        self:sendPhase(internal)
    elseif internal == "SET_RALLY" then
        local slot = self:selectedSlot()
        local rallyId = self.rallyCombo:getSelectedData()
        if slot and rallyId and state.phase == S.PHASES.SETUP then C.request("setSlotRally", { slotId = slot.id, rallyId = rallyId }) end
    elseif internal == "HILL_CORNER_ONE" or internal == "HILL_CORNER_TWO" then
        if not O.configEditAllowed(state) then return end
        local point = self:captureObjectivePoint()
        if not point then return end
        local area = self.objectiveDraft.hillArea
        if not area then area = { x1 = point.x, y1 = point.y, z1 = point.z, x2 = point.x, y2 = point.y, z2 = point.z } end
        if internal == "HILL_CORNER_ONE" then
            area.x1, area.y1, area.z1 = point.x, point.y, point.z
        else
            area.x2, area.y2, area.z2 = point.x, point.y, point.z
        end
        self.objectiveDraft.hillArea = area
        self.objectiveDirty = true
        self:refreshObjectiveControls()
    elseif internal == "HILL_CLEAR" then
        if O.configEditAllowed(state) then
            self.objectiveDraft.hillArea = nil
            self.objectiveDirty = true
            self:refreshObjectiveControls()
        end
    elseif internal == "CHECKPOINT_ADD" then self:addCheckpoint()
    elseif internal == "CHECKPOINT_REMOVE" then self:removeCheckpoint()
    elseif internal == "CHECKPOINT_UP" then self:moveCheckpoint(-1)
    elseif internal == "CHECKPOINT_DOWN" then self:moveCheckpoint(1)
    elseif internal == "OBJECTIVE_ITEM_ADD" then self:addObjectiveItem()
    elseif internal == "OBJECTIVE_ITEM_REMOVE" then self:removeObjectiveItem()
    elseif internal == "OBJECTIVES_SAVE" then self:sendObjectives()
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
        local panel = UnwrittenChroniclesSpecialEventsPanel
        if panel and panel.TogglePanel then panel.TogglePanel(self.plNum, self.character, true) end
    elseif internal == "REFRESH" then
        C.request("request", {})
    end
end

function O.Panel:close()
    O.ClosePanel()
end
