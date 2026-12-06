if not isClient() then return end

UnwrittenChroniclesLimbo = UnwrittenChroniclesLimbo or {}
UnwrittenChroniclesLimbo.module = "UnwrittenChroniclesLimbo"

function UnwrittenChroniclesLimbo.getFPS()
    local fps = getAverageFPS and tonumber(getAverageFPS()) or 0
    return math.max(0, math.floor(fps or 0))
end

function UnwrittenChroniclesLimbo.getPing()
    local status = getMPStatus and getMPStatus() or nil
    local ping = status and tonumber(status["lastPing"]) or 0
    return math.max(0, math.floor(ping or 0))
end

function UnwrittenChroniclesLimbo.report(exitMode)
    exitMode = tonumber(exitMode)
    if not exitMode or exitMode ~= math.floor(exitMode) or exitMode < 0 or exitMode > 5 then return false end
    sendClientCommand(UnwrittenChroniclesLimbo.module, "state", {
        fps = UnwrittenChroniclesLimbo.getFPS(),
        ping = UnwrittenChroniclesLimbo.getPing(),
        exitMode = exitMode,
    })
    return true
end
