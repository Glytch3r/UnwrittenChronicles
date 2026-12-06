UnwrittenChroniclesPlStats = UnwrittenChroniclesPlStats or {}

UnwrittenChroniclesPlStats.VANILLA_DRUNK_REDUCTION = 0.0042
UnwrittenChroniclesPlStats.VANILLA_DRUNK_MAX_SECONDS = 100 / UnwrittenChroniclesPlStats.VANILLA_DRUNK_REDUCTION

function UnwrittenChroniclesPlStats.drunkHandler(_, pl)
    pl = pl or getPlayer()
    if not pl then return end

    local options = SandboxVars and SandboxVars.UnwrittenChroniclesZ or nil
    local maxSeconds = options and tonumber(options.DrunkMaxSeconds) or UnwrittenChroniclesPlStats.VANILLA_DRUNK_MAX_SECONDS
    if not maxSeconds or maxSeconds <= 0 then
        maxSeconds = UnwrittenChroniclesPlStats.VANILLA_DRUNK_MAX_SECONDS
    end

    local bodyDamage = pl:getBodyDamage()
    if bodyDamage then
        bodyDamage:setDrunkReductionValue(100 / maxSeconds)
    end
end
Events.OnCreatePlayer.Remove(UnwrittenChroniclesPlStats.drunkHandler)
Events.OnCreatePlayer.Add(UnwrittenChroniclesPlStats.drunkHandler)

LuaEventManager.AddEvent("OnSandboxModified")
Events.OnSandboxModified.Remove(UnwrittenChroniclesPlStats.drunkHandler)
Events.OnSandboxModified.Add(UnwrittenChroniclesPlStats.drunkHandler)



function UnwrittenChroniclesPlStats.formatSecondsToTime(seconds)
    if not seconds or seconds <= 0 then
        return "00:00"
    end

    local hrs = math.floor(seconds / 3600)
    local mins = math.floor((seconds % 3600) / 60)
    local secs = math.floor(seconds % 60)

    if hrs > 0 then
        return string.format("%02d:%02d:%02d", hrs, mins, secs)
    else
        return string.format("%02d:%02d", mins, secs)
    end
end

function UnwrittenChroniclesPlStats.getRemainingTime(plStat, pl)
    if plStat and plStat == 'unwrittenchronicles_drunk' then
        if not pl then return 0 end

        local stats = pl:getStats()
        local bodyDamage = pl:getBodyDamage()

        if stats and bodyDamage then
            local currentDrunkenness = stats:get(CharacterStat.INTOXICATION)
            local reductionPerTick = bodyDamage:getDrunkReductionValue()

            if currentDrunkenness > 0 and reductionPerTick > 0 then
                local remainingSeconds = currentDrunkenness / reductionPerTick
                return remainingSeconds
            end
        end
        return 0
    end
    return nil
end

function UnwrittenChroniclesPlStats.getRemainingTimeStr(plStat, pl)
    local remainingSeconds = UnwrittenChroniclesPlStats.getRemainingTime(plStat, pl)
    
    if remainingSeconds then
        return UnwrittenChroniclesPlStats.formatSecondsToTime(remainingSeconds)
    end

    return "00:00"
end

function UnwrittenChroniclesPlStats.getDrunkStr(plStat, pl)
    if not pl then return "" end

    local timeStr = UnwrittenChroniclesPlStats.getRemainingTimeStr(plStat or 'unwrittenchronicles_drunk', pl)

    return string.format("Time till sober: [%s]", timeStr)
end
