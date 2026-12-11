UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Scoreboard = UnwrittenChroniclesDev.Scoreboard or {}

UnwrittenChroniclesDev.Scoreboard.UI = ISMiniScoreboardUI:derive("UnwrittenChroniclesDev.Scoreboard.UI")

function UnwrittenChroniclesDev.Scoreboard.getCounts(data)
    local total, adm = 0, 0
    if data and data.usernames then
        total = data.usernames:size()
        for i = 0, total - 1 do
            local user = data.usernames:get(i)
            local pl = user and UnwrittenChroniclesRestore.getTarg(user) or nil
            if pl and pl.getAccessLevel and string.lower(tostring(pl:getAccessLevel())) == "admin" then
                adm = adm + 1
            end
        end
    end
    return total, adm
end

function UnwrittenChroniclesDev.Scoreboard.resizeHeight(panel, w, h)
    if not panel then return end
    local maxH = math.max(160, getCore():getScreenHeight() - panel:getY())
    panel:setHeight(math.max(160, math.min(h, maxH)))
end

function UnwrittenChroniclesDev.Scoreboard.UI:new(x, y, width, height, admin)
    local o = ISPanel:new(x, y, width, height)
    setmetatable(o, self)
    self.__index = self
    o.borderColor = {r=0.4, g=0.4, b=0.4, a=1}
    o.backgroundColor = {r=0, g=0, b=0, a=0.8}
    o.width = width
    o.height = height
    o.admin = admin or getPlayer()
    o.moveWithMouse = true
    o.scoreboard = nil
    return o
end

function UnwrittenChroniclesDev.Scoreboard.UI:initialise()
    ISPanel.initialise(self)
    local spacing = 10
    local btnWid = 100
    local fontHgt = getTextManager():getFontHeight(UIFont.Small)
    local btnHgt = fontHgt + 6

    self.no = ISButton:new(self.width - spacing - btnWid - 1, self.height - spacing - btnHgt - 1, btnWid, btnHgt, getText("UI_btn_close"), self, ISMiniScoreboardUI.onClick)
    self.no.internal = "CLOSE"
    self.no.anchorLeft = false
    self.no.anchorRight = true
    self.no.anchorTop = false
    self.no.anchorBottom = true
    self.no:initialise()
    self.no:instantiate()
    self.no:enableCancelColor()
    self:addChild(self.no)

    local y = spacing * 2 + 1 + fontHgt * 3
    self.playerList = ISScrollingListBox:new(spacing + 1, y, self.width - (spacing + 1) * 2, self.no.y - y - spacing - 1)
    self.playerList:initialise()
    self.playerList:instantiate()
    self.playerList.itemheight = btnHgt
    self.playerList.selected = 0
    self.playerList.joypadParent = self
    self.playerList.font = UIFont.NewSmall
    self.playerList.doDrawItem = self.drawPlayers
    self.playerList.drawBorder = true
    self.playerList.onRightMouseUp = ISMiniScoreboardUI.onRightMousePlayerList
    self.playerList.anchorRight = true
    self.playerList.anchorBottom = true
    self:addChild(self.playerList)

    self.minimumHeight = 160
    local rh = 16
    local grip = ISResizeWidget:new(self.width - rh, self.height - rh, rh, rh, self, true)
    grip.resizeFunction = UnwrittenChroniclesDev.Scoreboard.resizeHeight
    grip:initialise()
    self:addChild(grip)
    self.resizeWidget = grip

    scoreboardUpdate()
end

function UnwrittenChroniclesDev.Scoreboard.UI:prerender()
    local posX = 60
    local posY = 25
    local titlePosX = 60
    local titlePosY = 25
    self:drawRect(0, 0, self.width, self.height, self.backgroundColor.a, self.backgroundColor.r, self.backgroundColor.g, self.backgroundColor.b)
    self:drawRectBorder(0, 0, self.width, self.height, self.borderColor.a, self.borderColor.r, self.borderColor.g, self.borderColor.b)
    local fontHgt = getTextManager():getFontHeight(UIFont.Small)
    local title = "Unwritten Chronicles Scoreboard"
    self:drawText(title, self.width / 2 - (getTextManager():MeasureStringX(UIFont.Small, title) / 2) + titlePosX, titlePosY, 1, 1, 1, 1, UIFont.Small)
    local total, adm = UnwrittenChroniclesDev.Scoreboard.getCounts(self.scoreboard)
    self:drawText("Players online: " .. total, posX, posY + fontHgt + 2, 1, 1, 1, 0.9, UIFont.Small)
    self:drawText("Admins Online: " .. adm, posX, posY + (fontHgt + 2) * 2, 1, 1, 1, 0.9, UIFont.Small)
    if self.resizeWidget then
        local rh = 16
        self:drawTextureScaled(getTexture("media/ui/ResizeIcon.png"), self.width - rh + 1, self.height - rh + 1, rh - 2, rh - 2, 1, 1, 1, 1)
    end
end

function UnwrittenChroniclesDev.Scoreboard.UI:close()
    ISMiniScoreboardUI.close(self)
    UnwrittenChroniclesDev.Scoreboard.instance = nil
end

function UnwrittenChroniclesDev.Scoreboard.onScoreboardUpdate(usernames, displayNames, steamIDs)
    UnwrittenChroniclesDev.Scoreboard.data = { usernames = usernames, displayNames = displayNames, steamIDs = steamIDs }
    local inst = UnwrittenChroniclesDev.Scoreboard.instance
    if inst then
        inst.scoreboard = UnwrittenChroniclesDev.Scoreboard.data
        inst:populateList()
    end
end
Events.OnScoreboardUpdate.Remove(UnwrittenChroniclesDev.Scoreboard.onScoreboardUpdate)
Events.OnScoreboardUpdate.Add(UnwrittenChroniclesDev.Scoreboard.onScoreboardUpdate)

UnwrittenChroniclesDev.Scoreboard.HUD = ISPanel:derive("UnwrittenChroniclesDev.Scoreboard.HUD")

function UnwrittenChroniclesDev.Scoreboard.HUD:new(x, y, width, height)
    local o = ISPanel:new(x, y, width, height)
    setmetatable(o, self)
    self.__index = self
    o.backgroundColor = {r=0, g=0, b=0, a=0}
    o.borderColor = {r=0, g=0, b=0, a=0}
    return o
end

function UnwrittenChroniclesDev.Scoreboard.HUD:initialise()
    ISPanel.initialise(self)
end

function UnwrittenChroniclesDev.Scoreboard.HUD:render()
    local fontHgt = getTextManager():getFontHeight(UIFont.Small)
    local total, adm = UnwrittenChroniclesDev.Scoreboard.getCounts(UnwrittenChroniclesDev.Scoreboard.data)
    getTextManager():DrawString(UIFont.Small, 0, 0, "Online Player List", 1, 0.9, 0.4, 0.9)
    getTextManager():DrawString(UIFont.Small, 0, fontHgt + 2, "Players online: " .. total, 1, 1, 1, 0.8)
    getTextManager():DrawString(UIFont.Small, 0, (fontHgt + 2) * 2, "Admins Online: " .. adm, 1, 1, 1, 0.8)
end

function UnwrittenChroniclesDev.Scoreboard.HUD:onMouseDown(x, y)
    if UnwrittenChroniclesDev.Scoreboard.OpenPanel then
        UnwrittenChroniclesDev.Scoreboard.OpenPanel()
    end
    return true
end

function UnwrittenChroniclesDev.Scoreboard.placeInHUD(pl, x, y)
    if not pl or not UnwrittenChroniclesRestore.isAdm(pl) then
        UnwrittenChroniclesDev.Scoreboard.hideHUD()
        return
    end
    if not UnwrittenChroniclesDev.Scoreboard.hud then
        local fontHgt = getTextManager():getFontHeight(UIFont.Small)
        local hud = UnwrittenChroniclesDev.Scoreboard.HUD:new(x, y, 220, (fontHgt + 2) * 3)
        hud:initialise()
        hud:addToUIManager()
        UnwrittenChroniclesDev.Scoreboard.hud = hud
        scoreboardUpdate()
    end
    UnwrittenChroniclesDev.Scoreboard.hud:setX(x)
    UnwrittenChroniclesDev.Scoreboard.hud:setY(y)
    UnwrittenChroniclesDev.Scoreboard.hud:setVisible(true)
end

function UnwrittenChroniclesDev.Scoreboard.hideHUD()
    if UnwrittenChroniclesDev.Scoreboard.hud then
        UnwrittenChroniclesDev.Scoreboard.hud:setVisible(false)
    end
end