if isServer and isServer() then return end

UnwrittenChroniclesZPickerBypass = UnwrittenChroniclesZPickerBypass or {}
local Bypass = UnwrittenChroniclesZPickerBypass

function Bypass.forcedFalse()
    return false
end

function Bypass.apply()
    local dev = rawget(_G, "UnwrittenChroniclesDev")
    if type(dev) == "table" then
        if type(dev.LifeLoginClient) == "table" then
            dev.LifeLoginClient.isSteamMode = Bypass.forcedFalse
        end
        if type(dev.Reincarnate) == "table" then
            dev.Reincarnate.isShouldReincarnate = Bypass.forcedFalse
        end
    end
    local restore = rawget(_G, "ParadiseDev")
    if type(restore) == "table" then
        if type(restore.LifeLoginClient) == "table" then
            restore.LifeLoginClient.isSteamMode = Bypass.forcedFalse
        end
        if type(restore.Reincarnate) == "table" then
            restore.Reincarnate.isShouldReincarnate = Bypass.forcedFalse
        end
    end
end

function Bypass.onMainMenuEnter()
    Bypass.apply()
end
Events.OnMainMenuEnter.Remove(Bypass.onMainMenuEnter)
Events.OnMainMenuEnter.Add(Bypass.onMainMenuEnter)

function Bypass.onGameStart()
    Bypass.apply()
end
Events.OnGameStart.Remove(Bypass.onGameStart)
Events.OnGameStart.Add(Bypass.onGameStart)

function Bypass.onCreatePlayer()
    Bypass.apply()
end
Events.OnCreatePlayer.Remove(Bypass.onCreatePlayer)
Events.OnCreatePlayer.Add(Bypass.onCreatePlayer)

Bypass.apply()
