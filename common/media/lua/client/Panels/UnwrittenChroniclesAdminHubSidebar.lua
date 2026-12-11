UnwrittenChroniclesAdminHub = UnwrittenChroniclesAdminHub or {}
UnwrittenChroniclesAdminHub.hook = UnwrittenChroniclesAdminHub.hook or {}

local SIDEBAR_SPACING = 15
local TOOLTIP_TEXT = "UnwrittenChronicles Admin Hub"
local ICON_PATH = "media/ui/UnwrittenChronicles/StaffSidebarIcon.png"
local ICON_PATH_ON = "media/ui/UnwrittenChronicles/StaffSidebarIconOn.png"

local function overlapsSidebarColumn(child, buttonWidth)
    local childX = child:getX()
    return childX < buttonWidth and childX + child:getWidth() > 0
end

local function getLastButtonBottom(sidebar, buttonWidth, button)
    local bottom = 0
    for _, child in pairs(sidebar:getChildren()) do
        if child ~= button
            and child ~= sidebar.unwrittenchroniclesAdminHubButton
            and child.Type == "ISButton"
            and child:isVisible()
            and child:getHeight() > 0
            and overlapsSidebarColumn(child, buttonWidth) then
            bottom = math.max(bottom, child:getBottom())
        end
    end
    return bottom
end

local function isHubVisible()
    if UnwrittenChroniclesAdminHub.hasStaffAccess then
        return UnwrittenChroniclesAdminHub.hasStaffAccess(getPlayer())
    end
    return UnwrittenChroniclesRestore and UnwrittenChroniclesRestore.isAdm and UnwrittenChroniclesRestore.isAdm(getPlayer()) or false
end

local function updateHubButtonPosition(sidebar)
    local button = sidebar.unwrittenchroniclesAdminHubButton
    if not button then return end

    local visible = isHubVisible()
    if button:isVisible() ~= visible then
        button:setVisible(visible)
        sidebar:shrinkWrap()
    end
    if not visible then
        if UnwrittenChroniclesAdminHub.instance and UnwrittenChroniclesAdminHub.ClosePanel then
            UnwrittenChroniclesAdminHub.ClosePanel()
        end
        return
    end

    local on = UnwrittenChroniclesAdminHub.instance ~= nil
    if button.unwrittenchroniclesHubOn ~= on then
        button.unwrittenchroniclesHubOn = on
        button:setImage(on and button.unwrittenchroniclesHubIconOn or button.unwrittenchroniclesHubIcon)
    end

    local buttonY = getLastButtonBottom(sidebar, button:getWidth(), button) + SIDEBAR_SPACING
    if button:getY() ~= buttonY then
        button:setY(buttonY)
        sidebar:shrinkWrap()
    end
end

local function onHubButtonClick(sidebar, button)
    if UnwrittenChroniclesAdminHub.ensureInstalled then
        UnwrittenChroniclesAdminHub.ensureInstalled()
    end
    if UnwrittenChroniclesAdminHub.TogglePanel then
        UnwrittenChroniclesAdminHub.TogglePanel()
    end
end

local function addHubButton(sidebar)
    if sidebar.unwrittenchroniclesAdminHubButton or not sidebar.chr or sidebar.chr:getPlayerNum() ~= 0 then
        return
    end

    local clientButton = sidebar.clientBtn
    if not clientButton then
        for _, child in pairs(sidebar:getChildren()) do
            if child.Type == "ISButton" and child:getHeight() > 0 then clientButton = child end
        end
    end

    local buttonWidth = clientButton and clientButton:getWidth() or 32
    local buttonHeight = clientButton and clientButton:getHeight() or 34
    local button = ISButton:new(0, clientButton and clientButton:getY() or buttonHeight, buttonWidth, buttonHeight, "", sidebar, onHubButtonClick)
    button.unwrittenchroniclesHubIcon = getTexture(ICON_PATH)
    button.unwrittenchroniclesHubIconOn = getTexture(ICON_PATH_ON)
    button:setImage(button.unwrittenchroniclesHubIcon)
    button:forceImageSize(buttonHeight, buttonHeight)
    button.internal = "UNWRITTENCHRONICLES_ADMIN_HUB"
    button.sidebarAnchored = true
    button:initialise()
    button:instantiate()
    button:setDisplayBackground(false)
    button.borderColor = { r = 1, g = 1, b = 0.55, a = 0.35 }
    button:ignoreWidthChange()
    button:ignoreHeightChange()

    sidebar.unwrittenchroniclesAdminHubButton = button
    sidebar:addChild(button)
    sidebar:addMouseOverToolTipItem(button, TOOLTIP_TEXT)
    updateHubButtonPosition(sidebar)
end

if not UnwrittenChroniclesAdminHub.hook.ISEquippedItemInitialise then
    UnwrittenChroniclesAdminHub.hook.ISEquippedItemInitialise = ISEquippedItem.initialise

    function ISEquippedItem:initialise()
        UnwrittenChroniclesAdminHub.hook.ISEquippedItemInitialise(self)
        addHubButton(self)
    end
end

if not UnwrittenChroniclesAdminHub.hook.ISEquippedItemPrerender then
    UnwrittenChroniclesAdminHub.hook.ISEquippedItemPrerender = ISEquippedItem.prerender

    function ISEquippedItem:prerender()
        UnwrittenChroniclesAdminHub.hook.ISEquippedItemPrerender(self)
        addHubButton(self)
        updateHubButtonPosition(self)
    end
end

function UnwrittenChroniclesAdminHub.refreshSidebarButton()
    local sidebar = ISEquippedItem and ISEquippedItem.instance
    if not sidebar then return end
    addHubButton(sidebar)
    updateHubButtonPosition(sidebar)
end

if Events and Events.OnRolesReceived then
    Events.OnRolesReceived.Remove(UnwrittenChroniclesAdminHub.refreshSidebarButton)
    Events.OnRolesReceived.Add(UnwrittenChroniclesAdminHub.refreshSidebarButton)
end
