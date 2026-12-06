UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.Panels = UnwrittenChroniclesDev.Panels or {}

function UnwrittenChroniclesDev.Panels.onNetworkUsersReceived()
    local panel = UnwrittenChroniclesDev.Panels.usersList
    if panel and panel:isVisible() then panel:populateList() end
end
Events.OnNetworkUsersReceived.Remove(UnwrittenChroniclesDev.Panels.onNetworkUsersReceived)
Events.OnNetworkUsersReceived.Add(UnwrittenChroniclesDev.Panels.onNetworkUsersReceived)

--[[ 
function UnwrittenChroniclesDev.Panels.openUsersList()
    if UnwrittenChroniclesDev.Panels.usersList then
        UnwrittenChroniclesDev.Panels.usersList:setVisible(true)
        UnwrittenChroniclesDev.Panels.usersList:bringToTop()
        ISUsersList.refresh(UnwrittenChroniclesDev.Panels.usersList)
        return
    end
    requestUsers()
    local panel = ISUsersList:new(0, 0, 950, 600, getPlayer())
    panel.doContextMenu = function(self, item, x, y)
        ISUsersList.doContextMenu(self, item, x, y)
        local context = ISContextMenu.get(self.player:getPlayerNum(), x + self:getAbsoluteX(), y + self:getAbsoluteY())
        if UnwrittenChroniclesDev.Cage and UnwrittenChroniclesDev.Cage.addTargetOptions then
            UnwrittenChroniclesDev.Cage.addTargetOptions(context, { username = item:getUsername() })
        end
        local username = item:getUsername()
        if item:isOnline() and username ~= self.player:getUsername() and UnwrittenChroniclesZ and UnwrittenChroniclesZ.setSpectate then
            local role = self.player:getRole()
            if role and role:hasCapability(Capability.TeleportToPlayer) then
                context:addOption("Spectate: " .. username, nil, UnwrittenChroniclesZ.setSpectate, username)
                if UnwrittenChroniclesZ.isSpectating and UnwrittenChroniclesZ.isSpectating(self.player) then
                    context:addOption("Stop Spectating", nil, UnwrittenChroniclesZ.stopSpectate)
                end
            end
        end
    end
    panel.closeModal = function(self)
        self:setVisible(false)
        self:removeFromUIManager()
        ISUsersList.instance = nil
        UnwrittenChroniclesDev.Panels.usersList = nil
    end
    panel:initialise()
    panel:addToUIManager()
    panel:setVisible(true)
    UnwrittenChroniclesDev.Panels.usersList = panel
end
 ]]
