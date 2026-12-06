
UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.miniscoreboard = UnwrittenChroniclesDev.miniscoreboard or {}


UnwrittenChroniclesDev.miniscoreboard.doPlayerListContextMenuHook = UnwrittenChroniclesDev.miniscoreboard.doPlayerListContextMenuHook or ISMiniScoreboardUI.doPlayerListContextMenu
function ISMiniScoreboardUI:doPlayerListContextMenu(player, x,y)
    local playerNum = self.admin:getPlayerNum()
    local context = ISContextMenu.get(playerNum, x + self:getAbsoluteX(), y + self:getAbsoluteY());
    UnwrittenChroniclesDev.miniscoreboard.doPlayerListContextMenuHook(self, player, x,y)
    local username = player and player.username or nil
    if username and UnwrittenChroniclesRestore.isAdm(self.admin) then
        if UnwrittenChroniclesDev.TargContext and UnwrittenChroniclesDev.TargContext.addPlayerActions then
            UnwrittenChroniclesDev.TargContext.addPlayerActions(context, player, self.admin, false)
        end
    end
end 

UnwrittenChroniclesDev.miniscoreboard.closeHook = UnwrittenChroniclesDev.miniscoreboard.closeHook or ISMiniScoreboardUI.close
function ISMiniScoreboardUI:close()
    local options = SandboxVars and SandboxVars.UnwrittenChroniclesZ or {}
    if options.StopSpectateOnScoreboardClose ~= false and
        UnwrittenChroniclesZ and UnwrittenChroniclesZ.isSpectating and UnwrittenChroniclesZ.isSpectating(self.admin) and UnwrittenChroniclesZ.stopSpectate then
        UnwrittenChroniclesZ.stopSpectate()
    end
    UnwrittenChroniclesDev.miniscoreboard.closeHook(self)
end

UnwrittenChroniclesDev.miniscoreboard.drawPlayersHook = UnwrittenChroniclesDev.miniscoreboard.drawPlayersHook or ISMiniScoreboardUI.drawPlayers
function ISMiniScoreboardUI:drawPlayers(y, item, alt)
    local username = item and item.item and item.item.username or nil
    local pl = username and UnwrittenChroniclesRestore.getTarg(username) or nil
    if pl and pl:getAccessLevel() and string.lower(tostring(pl:getAccessLevel())) == "admin" then
        local a = 0.9
        self:drawRectBorder(0, y, self:getWidth(), self.itemheight - 1, a, self.borderColor.r, self.borderColor.g, self.borderColor.b)
        if self.selected == item.index then
            self:drawRect(0, y, self:getWidth(), self.itemheight - 1, 0.3, 0.7, 0.35, 0.15)
        end
        self:drawText(item.text, 10, y + 2, 1, 0, 0, a, self.font)
        return y + self.itemheight
    end
    return UnwrittenChroniclesDev.miniscoreboard.drawPlayersHook(self, y, item, alt)
end
