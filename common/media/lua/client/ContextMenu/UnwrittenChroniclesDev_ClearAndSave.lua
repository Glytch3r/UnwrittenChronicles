
UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.ClearAndSave = UnwrittenChroniclesDev.ClearAndSave or {}

UnwrittenChroniclesDev.ClearAndSave.module = "ClearAndSave"
UnwrittenChroniclesDev.ClearAndSave.saveIcon = UnwrittenChroniclesDev.ClearAndSave.saveIcon or nil
UnwrittenChroniclesDev.ClearAndSave.delayModal = UnwrittenChroniclesDev.ClearAndSave.delayModal or nil
UnwrittenChroniclesDev.ClearAndSave.pendingLogout = false

function UnwrittenChroniclesDev.ClearAndSave.openDelayPrompt()
    if UnwrittenChroniclesDev.ClearAndSave.delayModal then return end
    local modal = ISModalDialog:new(0, 0, 300, 150, "Seconds before players force leave", false, UnwrittenChroniclesDev.ClearAndSave, UnwrittenChroniclesDev.ClearAndSave.onDelayEntered, nil)
    modal:initialise()
    local btnWid = modal.ok:getWidth()
    modal.ok:setX(modal:getWidth() / 2 - btnWid - 5)
    local cancel = ISButton:new(modal:getWidth() / 2 + 5, modal.ok:getY(), btnWid, modal.ok:getHeight(), getText("UI_Cancel"), modal, ISModalDialog.onClick)
    cancel.internal = "CANCEL"
    cancel:initialise()
    cancel:instantiate()
    modal:addChild(cancel)
    modal.delayEntry = ISTextEntryBox:new("60", 75, 58, 180, 24)
    modal.delayEntry:initialise()
    modal.delayEntry:instantiate()
    modal.delayEntry:setOnlyNumbers(true)
    modal:addChild(modal.delayEntry)
    modal.prerender = function(self)
        ISModalDialog.prerender(self)
        self:drawText("Seconds", 25, 62, 1, 1, 1, 1, UIFont.Small)
    end
    UnwrittenChroniclesDev.ClearAndSave.delayModal = modal
    modal:addToUIManager()
end

function UnwrittenChroniclesDev.ClearAndSave.onDelayEntered(target, button)
    if not button or not button.parent then return end
    local modal = button.parent
    if UnwrittenChroniclesDev.ClearAndSave.delayModal == modal then
        UnwrittenChroniclesDev.ClearAndSave.delayModal = nil
    end
    if button.internal ~= "OK" then return end
    local delay = tonumber(modal.delayEntry and modal.delayEntry:getText())
    if not delay or delay < 1 then return end
    local pl = getPlayer()
    if not pl then return end
    sendClientCommand(UnwrittenChroniclesDev.ClearAndSave.module, UnwrittenChroniclesDev.ClearAndSave.module, {
        senderName = pl:getUsername(),
        delay = math.floor(delay),
    })
end

function UnwrittenChroniclesDev.ClearAndSave.showIcon()
    if UnwrittenChroniclesDev.ClearAndSave.saveIcon then return end
    local width = 200
    local height = 300
    UnwrittenChroniclesDev.ClearAndSave.saveIcon = ISImage:new(
        getCore():getScreenWidth() / 2 - width / 2,
        getCore():getScreenHeight() / 2 - 250,
        width,
        height,
        getTexture("media/ui/saveSpiffo.png")
    )
    UnwrittenChroniclesDev.ClearAndSave.saveIcon.autoScale = true
    UnwrittenChroniclesDev.ClearAndSave.saveIcon:initialise()
    UnwrittenChroniclesDev.ClearAndSave.saveIcon:addToUIManager()
end

function UnwrittenChroniclesDev.ClearAndSave.closeIcon()
    if not UnwrittenChroniclesDev.ClearAndSave.saveIcon then return end
    UnwrittenChroniclesDev.ClearAndSave.saveIcon:setVisible(false)
    UnwrittenChroniclesDev.ClearAndSave.saveIcon:removeFromUIManager()
    UnwrittenChroniclesDev.ClearAndSave.saveIcon = nil
end


function UnwrittenChroniclesDev.ClearAndSave.waitUntilAlone()
    if not UnwrittenChroniclesDev.ClearAndSave.pendingLogout then return end
    local pl = getPlayer()
    if not pl then return end
    local players = getOnlinePlayers and getOnlinePlayers() or nil
    if players and players:size() <= 1 then
        Events.OnTick.Remove(UnwrittenChroniclesDev.ClearAndSave.waitUntilAlone)
        UnwrittenChroniclesDev.ClearAndSave.pendingLogout = false
        UnwrittenChroniclesDev.ClearAndSave.closeIcon()
        ISAlert.instance.servermsgTimer = 1000
        ISAlert.instance.servermsg = tostring("Server is now empty")
    end
end

function UnwrittenChroniclesDev.ClearAndSave.countdown(delay, senderName)
    local pl = getPlayer()
    if not pl then return end
    timer:Remove(UnwrittenChroniclesDev.ClearAndSave.module)
    Events.OnTick.Remove(UnwrittenChroniclesDev.ClearAndSave.waitUntilAlone)
    UnwrittenChroniclesDev.ClearAndSave.pendingLogout = false
    UnwrittenChroniclesDev.ClearAndSave.showIcon()
    timer:Create(UnwrittenChroniclesDev.ClearAndSave.module, 1, math.max(1, tonumber(delay) or 60), function()
        local remaining = timer:RepsLeft(UnwrittenChroniclesDev.ClearAndSave.module)
        if remaining and remaining > 0 then
        local msg = "Auto Disconnecting From The Server: " .. tostring(remaining)
        ISAlert.instance.servermsgTimer = 1000
        ISAlert.instance.servermsg = tostring(msg)
        elseif pl:getUsername() == senderName then
            SendCommandToServer("/save")
            UnwrittenChroniclesDev.ClearAndSave.pendingLogout = true
            Events.OnTick.Remove(UnwrittenChroniclesDev.ClearAndSave.waitUntilAlone)
            Events.OnTick.Add(UnwrittenChroniclesDev.ClearAndSave.waitUntilAlone)
        else
            UnwrittenChroniclesDev.ClearAndSave.closeIcon()
            getCore():exitToMenu()
        end
    end)
end

function UnwrittenChroniclesDev.ClearAndSave.reciever(module, command, args)
    if module ~= UnwrittenChroniclesDev.ClearAndSave.module or command ~= UnwrittenChroniclesDev.ClearAndSave.module then return end
    args = args or {}
    UnwrittenChroniclesDev.ClearAndSave.countdown(args.delay, args.senderName)
end

Events.OnServerCommand.Remove(UnwrittenChroniclesDev.ClearAndSave.reciever)
Events.OnServerCommand.Add(UnwrittenChroniclesDev.ClearAndSave.reciever)
