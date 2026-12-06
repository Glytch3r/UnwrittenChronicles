require "ISUI/ISCollapsableWindow"

UnwrittenChroniclesPromo_Player_Panel = ISCollapsableWindow:derive("UnwrittenChroniclesPromo_Player_Panel")
UnwrittenChroniclesPromo = UnwrittenChroniclesPromo or {}



function UnwrittenChroniclesPromo_Player_Panel:new(x, y, width, height)
    local o = ISCollapsableWindow.new(self, x, y, width, height)
    o.title = "Redeem Promo Code"
    o.backgroundColor = {r=0, g=0, b=0, a=0.8}
    o.borderColor = {r=0.35, g=0.35, b=0.35, a=1}
    o.moveWithMouse = true
    o.redeemReady = false
    o.checkedCode = nil
    o.pendingCode = nil
    o.checkAt = 0
    return o
end

function UnwrittenChroniclesPromo_Player_Panel:close()
    UnwrittenChroniclesPromo.PlayerPanel.ClosePanel()
end

function UnwrittenChroniclesPromo_Player_Panel:initialise()
    ISCollapsableWindow.initialise(self)
    self.anchorLeft = true
    self.anchorRight = false
    self.anchorTop = true
    self.anchorBottom = false
    self.drawBackground = true
    self.drawBorder = true
    self.resizable = false
end

function UnwrittenChroniclesPromo_Player_Panel:createChildren()
    ISCollapsableWindow.createChildren(self)

    local th = self:titleBarHeight()

    self.code = ISTextEntryBox:new("", 16, th + 22, self.width - 32, 25)
    self.code:initialise()
    self.code:instantiate()
    self.code.onTextChangeFunction = function(target) target:onCodeChanged() end
    self.code.target = self
    self.code.onCommandEntered = function() self:onButtonClick(self.btnRedeem) end
    self:addChild(self.code)

    self.statusLabel = ISLabel:new(16, th + 52, 20, "", 1, 1, 1, 1, UIFont.Small, true)
    self.statusLabel:initialise()
    self:addChild(self.statusLabel)

    self.btnRedeem = ISButton:new(16, self.height - 40, (self.width - 48) / 2, 25, "Redeem", self, self.onButtonClick)
    self.btnRedeem.internal = "REDEEM"
    self.btnRedeem:initialise()
    self.btnRedeem:instantiate()
    self.btnRedeem:setEnable(false)
    self:addChild(self.btnRedeem)

    self.btnExit = ISButton:new(16 + (self.width - 48) / 2 + 16, self.height - 40, (self.width - 48) / 2, 25, "Exit", self, self.onButtonClick)
    self.btnExit.internal = "EXIT"
    self.btnExit:initialise()
    self.btnExit:instantiate()
    self:addChild(self.btnExit)
end

function UnwrittenChroniclesPromo_Player_Panel:onCodeChanged()
    local code = UnwrittenChroniclesPromo.normalizeCode(self.code:getText())
    self.checkedCode = nil
    self.pendingCode = nil
    self.redeemReady = false
    self.checkAt = code and getTimestampMs() + 250 or 0
    if self.btnRedeem then self.btnRedeem:setEnable(false) end
    if self.statusLabel then self.statusLabel:setName("") end
end

function UnwrittenChroniclesPromo_Player_Panel:requestCheck()
    local code = UnwrittenChroniclesPromo.normalizeCode(self.code:getText())
    if not code then return end
    local player = getSpecificPlayer(0)
    if not player then
        self.checkAt = getTimestampMs() + 250
        return
    end
    self.pendingCode = code
    self.checkAt = 0
    sendClientCommand(player, "UnwrittenChroniclesPromo", "check", { code = code })
end

function UnwrittenChroniclesPromo_Player_Panel:onCheckResult(eligible, code, message)
    code = UnwrittenChroniclesPromo.normalizeCode(code)
    if not code or code ~= UnwrittenChroniclesPromo.normalizeCode(self.code:getText()) or self.pendingCode ~= code then return end
    self.pendingCode = nil
    self.checkedCode = code
    self.redeemReady = eligible == true
    self.btnRedeem:setEnable(self.redeemReady)
    self.statusLabel:setName(tostring(message or ""))
end

function UnwrittenChroniclesPromo_Player_Panel:onButtonClick(button)
    local player = getSpecificPlayer(0)
    if not player then return end

    if button.internal == "REDEEM" then
        local code = UnwrittenChroniclesPromo.normalizeCode(self.code:getText())
        if not code or not self.redeemReady or self.pendingCode or self.checkedCode ~= code then return end
        self.redeemReady = false
        self.checkedCode = nil
        self.pendingCode = nil
        self.checkAt = 0
        self.btnRedeem:setEnable(false)
        self.statusLabel:setName("")
        sendClientCommand(player, "UnwrittenChroniclesPromo", "redeem", { code = code })

    elseif button.internal == "EXIT" then
        self:close()
    end
end

function UnwrittenChroniclesPromo_Player_Panel:onRedeemResult(success, message)
    if not self.statusLabel then return end
    if success then
        self.statusLabel:setColor(0.2, 1, 0.2, 1)
        self.code:setText("")
    else
        self.statusLabel:setColor(1, 0.2, 0.2, 1)
    end
    self:onCodeChanged()
    self.statusLabel:setName(tostring(message or ""))
end

function UnwrittenChroniclesPromo_Player_Panel:render()
    local code = UnwrittenChroniclesPromo.normalizeCode(self.code:getText())
    if code and not self.checkedCode and not self.pendingCode and self.checkAt > 0 and getTimestampMs() >= self.checkAt then
        self:requestCheck()
    end
    ISCollapsableWindow.render(self)
end
