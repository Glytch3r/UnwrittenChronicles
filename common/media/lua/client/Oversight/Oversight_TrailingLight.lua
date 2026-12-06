-- Restore controls delegate to the owner's UnwrittenChroniclesZ_42 renderer.
UnwrittenChroniclesZ = UnwrittenChroniclesZ or {}
function UnwrittenChroniclesZ.isTrailingLightMode(pl)
    pl = pl or getPlayer()
    local tl = UnwrittenChroniclesZTrailingLights
    return pl and tl and tl.getState(pl:getPlayerNum()).enabled == true or false
end
function UnwrittenChroniclesZ.setTrailingLightMode(activate, pl)
    pl = pl or getPlayer()
    if not pl or not pl:isAlive() or not UnwrittenChroniclesRestore.isAdm(pl) then return end
    local tl = UnwrittenChroniclesZTrailingLights
    if not tl or activate == nil then return end
    tl.getState(pl:getPlayerNum()).enabled = activate == true
    tl.onLocalStateChanged(pl:getPlayerNum())
end
function UnwrittenChroniclesZ.toggleTrailingLightMode(pl)
    pl = pl or getPlayer()
    UnwrittenChroniclesZ.setTrailingLightMode(not UnwrittenChroniclesZ.isTrailingLightMode(pl), pl)
end
