
UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}
UnwrittenChroniclesRestore.Highlight = UnwrittenChroniclesRestore.Highlight or {}
UnwrittenChroniclesRestore.Highlight.objs = UnwrittenChroniclesRestore.Highlight.objs or setmetatable({}, { __mode = "k" })

function UnwrittenChroniclesRestore.Highlight.apply(obj)
    local pl = getPlayer()
    if not obj or not pl then return false end
    if not instanceof(obj, "IsoObject") then return false end

    local plNum = pl:getPlayerNum()

    obj:setHighlightColor(plNum, 0, 0.3, 1, 1)
    obj:setHighlighted(plNum, true, false)
    obj:setOutlineHighlightCol(plNum, 0, 0.3, 1, 1)
    obj:setOutlineHighlight(plNum, true)

    return true
end

function UnwrittenChroniclesRestore.Highlight.set(obj)
    if not UnwrittenChroniclesRestore.Highlight.apply(obj) then return false end
    UnwrittenChroniclesRestore.Highlight.objs[obj] = true
    return true
end

function UnwrittenChroniclesRestore.Highlight.clear(obj)
    local pl = getPlayer()
    if not obj or not pl then return false end
    if not instanceof(obj, "IsoObject") then return false end

    local plNum = pl:getPlayerNum()

    obj:setHighlighted(plNum, false, false)
    obj:setOutlineHighlight(plNum, false)
    UnwrittenChroniclesRestore.Highlight.objs[obj] = nil

    return true
end

function UnwrittenChroniclesRestore.Highlight.clearAll()
    for obj in pairs(UnwrittenChroniclesRestore.Highlight.objs) do
        UnwrittenChroniclesRestore.Highlight.clear(obj)
    end
end

function UnwrittenChroniclesRestore.Highlight.update()
    for obj in pairs(UnwrittenChroniclesRestore.Highlight.objs) do
        if obj:getSquare() then
            UnwrittenChroniclesRestore.Highlight.apply(obj)
        else
            UnwrittenChroniclesRestore.Highlight.objs[obj] = nil
        end
    end
end
--Events.OnTick.Remove(UnwrittenChroniclesRestore.Highlight.update)
--Events.OnTick.Add(UnwrittenChroniclesRestore.Highlight.update)
