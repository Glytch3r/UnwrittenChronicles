UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Panels = UnwrittenChroniclesDev.Panels or {}


UnwrittenChroniclesDev.Panels.ModActiveCheck = ISCollapsableWindow:derive("UnwrittenChroniclesDev.Panels.ModActiveCheck")

function UnwrittenChroniclesDev.Panels.ModActiveCheck:checkActive()
    local id = self.entry:getText() or ""
    local active = UnwrittenChroniclesZ.isModActive(id)
    self.result:setName(active and "Active" or "Not active")
    self.result:setColor(active and 0.3 or 1, active and 1 or 0.3, 0.3, 1)
end

function UnwrittenChroniclesDev.Panels.ModActiveCheck:onClick(button)
    if button.internal == "CHECK" then self:checkActive() end
end

function UnwrittenChroniclesDev.Panels.ModActiveCheck:createChildren()
    ISCollapsableWindow.createChildren(self)
    local top = self:titleBarHeight() + 12
    self.label = ISLabel:new(12, top, 18, "Mod ID or Workshop ID", 0.85, 0.9, 1, 1, UIFont.Small, true)
    self.label:initialise()
    self:addChild(self.label)
    self.entry = ISTextEntryBox:new("", 12, top + 24, self.width - 24, 24)
    self.entry:initialise()
    self.entry:instantiate()
    self:addChild(self.entry)
    self.checkButton = ISButton:new(12, top + 58, 110, 26, "Check", self, UnwrittenChroniclesDev.Panels.ModActiveCheck.onClick)
    self.checkButton.internal = "CHECK"
    self.checkButton:initialise()
    self.checkButton:instantiate()
    self:addChild(self.checkButton)
    self.result = ISLabel:new(132, top + 63, 18, "", 0.85, 0.9, 1, 1, UIFont.Small, true)
    self.result:initialise()
    self:addChild(self.result)
end

function UnwrittenChroniclesDev.Panels.ModActiveCheck:close()
    UnwrittenChroniclesDev.Panels.ModActiveCheck.ClosePanel()
end

function UnwrittenChroniclesDev.Panels.ModActiveCheck:new(x, y, width, height)
    local panel = ISCollapsableWindow:new(x, y, width, height)
    setmetatable(panel, self)
    self.__index = self
    panel.title = "UnwrittenChroniclesZ Mod Active Check"
    panel.resizable = false
    return panel
end
