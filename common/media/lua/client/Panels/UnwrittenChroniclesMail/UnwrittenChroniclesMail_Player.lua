require "ISUI/ISPanel"
require "ISUI/ISCollapsableWindow"
require "ISUI/ISButton"
require "ISUI/ISLabel"
require "ISUI/ISScrollingListBox"

UnwrittenChroniclesMail = UnwrittenChroniclesMail or {}
UnwrittenChroniclesMail_Player_Panel = ISCollapsableWindow:derive("UnwrittenChroniclesMail_Player_Panel")

local function fmtTime(t)
    t = tonumber(t)
    if not t then return "" end
    local ok, str = pcall(os.date, "%m/%d %H:%M", t)
    return ok and str or ""
end

local function wrapMessage(text, maxWidth, font)
    local words = {}
    for word in tostring(text or ""):gmatch("%S+") do words[#words + 1] = word end
    local lines, current = {}, ""
    for _, word in ipairs(words) do
        local candidate = current == "" and word or (current .. " " .. word)
        if current ~= "" and getTextManager():MeasureStringX(font, candidate) > maxWidth then
            lines[#lines + 1] = current
            current = word
        else
            current = candidate
        end
    end
    if current ~= "" then lines[#lines + 1] = current end
    return lines
end

function UnwrittenChroniclesMail_Player_Panel:new(x, y, width, height)
    local o = ISCollapsableWindow.new(self, x, y, width, height)
    o.title = "Your Mail"
    o.backgroundColor = { r = 0, g = 0, b = 0, a = 0.85 }
    o.borderColor = { r = 0.35, g = 0.35, b = 0.35, a = 1 }
    o.moveWithMouse = true
    return o
end

function UnwrittenChroniclesMail_Player_Panel:initialise()
    ISCollapsableWindow.initialise(self)
    self.anchorLeft = true
    self.anchorRight = false
    self.anchorTop = true
    self.anchorBottom = false
    self.drawBackground = true
    self.drawBorder = true
    self.resizable = false
end

function UnwrittenChroniclesMail_Player_Panel:createChildren()
    ISCollapsableWindow.createChildren(self)

    local th = self:titleBarHeight()

    self.mailList = ISScrollingListBox:new(12, th + 12, self.width - 24, self.height - 208 - th)
    self.mailList:initialise()
    self.mailList:instantiate()
    self.mailList.itemheight = 34
    self.mailList.font = UIFont.Small
    self.mailList.selected = 0
    self.mailList.drawBorder = true
    self.mailList.doDrawItem = function(self, rowY, item, alt)
        if rowY + self:getYScroll() + self.itemheight < 0 or rowY + self:getYScroll() >= self.height then
            return rowY + self.itemheight
        end
        local msg = UnwrittenChroniclesMail.normalizeMessage(item.item) or {}
        local pending = UnwrittenChroniclesMail.isPending(msg)
        if self.selected == item.index then
            self:drawRect(0, rowY, self:getWidth(), self.itemheight, 0.25, 0.75, 0.35, 0.45)
        elseif pending then
            self:drawRect(0, rowY, self:getWidth(), self.itemheight, 0.42, 0.32, 0.08, 0.42)
        elseif alt then
            self:drawRect(0, rowY, self:getWidth(), self.itemheight, 0.13, 0.30, 0.32, 0.32)
        end
        local titleColor = pending and 1 or 0.45
        self:drawText(UnwrittenChroniclesZ.fitText(tostring(msg.title or ""), self.width - 20, self.font), 6, rowY + 3,
            pending and 1 or 0.45, pending and 0.85 or 0.45, pending and 0.25 or 0.45, 1, self.font)
        local copies = 0
        for _, entry in ipairs(msg.items or {}) do
            if type(entry) == "table" then copies = copies + (tonumber(entry.qty) or 0) end
        end
        local money = msg.money or {}
        local second = "from " .. tostring(msg.from or "?") .. "  " .. fmtTime(msg.sentAt)
            .. "  " .. tostring(#(msg.items or {})) .. " lines (" .. tostring(copies) .. " items)"
        local unbux = tonumber(money.unbux) or 0
        local survivorvoucher = tonumber(money.survivorvoucher) or 0
        if unbux > 0 then second = second .. ", " .. tostring(unbux) .. " Unbux" end
        if survivorvoucher > 0 then second = second .. ", " .. tostring(survivorvoucher) .. " para" end
        if type(msg.vehicle) == "table" then second = second .. ", " .. tostring(msg.vehicle.name or msg.vehicle.script or "vehicle") end
        self:drawText(UnwrittenChroniclesZ.fitText(second, self.width - 20, self.font), 6, rowY + 18,
            titleColor, titleColor, titleColor, 1, self.font)
        return rowY + self.itemheight
    end
    self.mailList.onmousedown = function()
        self:refreshButtons()
    end
    self:addChild(self.mailList)

    self.msgY = self.height - 198
    self.msgH = 50

    local componentGap = 8
    local componentWidth = (self.width - 24 - componentGap * 2) / 3
    local stateY = self.height - 142
    self.itemStateLabel = self:addStateLabel("Item", 12, stateY, componentWidth)
    self.moneyStateLabel = self:addStateLabel("Money", 12 + componentWidth + componentGap, stateY, componentWidth)
    self.vehicleStateLabel = self:addStateLabel("Vehicle", 12 + (componentWidth + componentGap) * 2, stateY, componentWidth)

    local buttonY = self.height - 128
    self.claimItemButton = self:addButton("Claim item", 12, buttonY, componentWidth, 24, "CLAIM_ITEMS")
    self.claimMoneyButton = self:addButton("Claim money", 12 + componentWidth + componentGap, buttonY, componentWidth, 24, "CLAIM_MONEY")
    self.claimVehicleButton = self:addButton("Claim vehicle", 12 + (componentWidth + componentGap) * 2, buttonY, componentWidth, 24, "CLAIM_VEHICLE")

    local rowY = self.height - 102
    local actionWidth = (self.width - 40) / 3
    self.claimAllButton = self:addButton("Claim all", 12, rowY, actionWidth, 24, "CLAIM_ALL")
    self.refreshButton = self:addButton("Refresh", 20 + actionWidth, rowY, actionWidth, 24, "REFRESH")
    self.exitButton = self:addButton("Exit", 28 + actionWidth * 2, rowY, actionWidth, 24, "EXIT")

    self.statusLabel = ISLabel:new(12, self.height - 34, 18, "", 0.6, 0.9, 0.6, 1, UIFont.Small, true)
    self.statusLabel:initialise()
    self:addChild(self.statusLabel)

    self:refreshFromData()
end

function UnwrittenChroniclesMail_Player_Panel:addButton(label, x, y, w, h, internal)
    local button = ISButton:new(x, y, w, h, label, self, UnwrittenChroniclesMail_Player_Panel.onButtonClick)
    button.internal = internal
    button:initialise()
    button:instantiate()
    self:addChild(button)
    return button
end

function UnwrittenChroniclesMail_Player_Panel:addStateLabel(name, x, y, width)
    local label = ISLabel:new(x, y, 14, name .. ": absent", 0.65, 0.65, 0.65, 1, UIFont.Small, true)
    label.width = width
    label.component = name
    label:initialise()
    self:addChild(label)
    return label
end

function UnwrittenChroniclesMail_Player_Panel:selectedMessage()
    local item = self.mailList and self.mailList.selected > 0 and self.mailList.items[self.mailList.selected] or nil
    return item and UnwrittenChroniclesMail.normalizeMessage(item.item) or nil
end

function UnwrittenChroniclesMail_Player_Panel:refreshButtons()
    if not self.claimItemButton then return end
    local msg = self:selectedMessage()
    local components = {
        { key = "items", label = "Item", button = self.claimItemButton, state = self.itemStateLabel },
        { key = "money", label = "Money", button = self.claimMoneyButton, state = self.moneyStateLabel },
        { key = "vehicle", label = "Vehicle", button = self.claimVehicleButton, state = self.vehicleStateLabel },
    }
    for _, entry in ipairs(components) do
        local present = msg and UnwrittenChroniclesMail.componentPresent(msg, entry.key) or false
        local available = msg and UnwrittenChroniclesMail.hasComponent(msg, entry.key) or false
        entry.button:setEnable(available == true)
        entry.state:setName(entry.label .. ": " .. (not present and "absent" or available and "available" or "claimed"))
    end
    self.claimAllButton:setEnable(UnwrittenChroniclesMail.countPending(UnwrittenChroniclesMail.mailData or {}) > 0)
end

function UnwrittenChroniclesMail_Player_Panel:prerender()
    ISCollapsableWindow.prerender(self)
    if not self.mailList then return end
    self:drawRect(12, self.msgY, self.width - 24, self.msgH, 0.35, 0.1, 0.1, 0.1)
    self:drawRectBorder(12, self.msgY, self.width - 24, self.msgH, 0.5, 0.35, 0.35, 0.35)
    local msgItem = self.mailList.selected > 0 and self.mailList.items[self.mailList.selected] or nil
    local text = msgItem and type(msgItem.item) == "table" and tostring(msgItem.item.message or "") or ""
    if text == "" then
        self:drawText("No message", 18, self.msgY + 4, 0.6, 0.6, 0.6, 1, UIFont.Small)
        return
    end
    local lines = wrapMessage(text, self.width - 44, UIFont.Small)
    for i = 1, math.min(#lines, 3) do
        self:drawText(lines[i], 18, self.msgY + 4 + (i - 1) * 14, 1, 1, 1, 1, UIFont.Small)
    end
end

function UnwrittenChroniclesMail_Player_Panel:refreshFromData()
    if not self.mailList then return end
    self.mailList:clear()
    for _, msg in ipairs(UnwrittenChroniclesMail.mailData or {}) do self.mailList:addItem("", UnwrittenChroniclesMail.normalizeMessage(msg)) end
    if self.mailList.selected > #self.mailList.items then self.mailList.selected = 0 end
    self:refreshButtons()
end

function UnwrittenChroniclesMail_Player_Panel:setStatus(message, ok)
    if not self.statusLabel then return end
    self.statusLabel:setName(tostring(message or ""))
    if ok == nil then ok = true end
    if ok then self.statusLabel:setColor(0.6, 0.9, 0.6, 1) else self.statusLabel:setColor(1, 0.4, 0.4, 1) end
end

function UnwrittenChroniclesMail_Player_Panel:onButtonClick(button)
    local pl = getSpecificPlayer(0)
    if not pl then return end

    if button.internal == "CLAIM_ITEMS" or button.internal == "CLAIM_MONEY" or button.internal == "CLAIM_VEHICLE" then
        local msg = self:selectedMessage()
        if not msg then self:setStatus("Select a package first", false) return end
        local component = button.internal == "CLAIM_ITEMS" and "items" or button.internal == "CLAIM_MONEY" and "money" or "vehicle"
        if not UnwrittenChroniclesMail.hasComponent(msg, component) then self:setStatus("That attachment is unavailable", false) return end
        sendClientCommand(pl, UnwrittenChroniclesMail.module, "claim", { id = msg.id, component = component })

    elseif button.internal == "CLAIM_ALL" then
        sendClientCommand(pl, UnwrittenChroniclesMail.module, "claimAll", {})

    elseif button.internal == "REFRESH" then
        UnwrittenChroniclesMail.send("requestMailbox")

    elseif button.internal == "EXIT" then
        self:close()
    end
end

function UnwrittenChroniclesMail_Player_Panel:close()
    UnwrittenChroniclesMail.PlayerPanel.ClosePanel()
end

function UnwrittenChroniclesMail_Player_Panel:onDestroy()
    ISPanel.onDestroy(self)
    if UnwrittenChroniclesMail.playerInstance then UnwrittenChroniclesMail.PlayerPanel.ClosePanel() end
end
