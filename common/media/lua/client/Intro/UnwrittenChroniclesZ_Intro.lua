-- B42 exposes OnPreMapLoad reliably, but it occurs before the Enter UnwrittenChronicles
-- prompt. Delay the standalone UnwrittenChroniclesZ sound so it lands after that screen.
UnwrittenChroniclesZIntro = UnwrittenChroniclesZIntro or {}
local Intro = UnwrittenChroniclesZIntro
Intro.played = Intro.played == true
Intro.startedAt = Intro.startedAt or nil
Intro.tickInstalled = Intro.tickInstalled == true
Intro.delayMilliseconds = 15000

function Intro.onTick()
    if Intro.played or not Intro.startedAt then
        return
    end

    if getTimestampMs() - Intro.startedAt < Intro.delayMilliseconds then
        return
    end

    Intro.played = true
    Intro.startedAt = nil
    if Intro.tickInstalled then
        Events.OnTick.Remove(Intro.onTick)
        Intro.tickInstalled = false
    end

    print("[UnwrittenChroniclesZ] Delayed intro sound: UnwrittenChroniclesZ_Intro_2 at 25% volume.")
    local soundHandle = getSoundManager():playUISound("UnwrittenChroniclesZ_Intro_2")
    if soundHandle ~= 0 then
        getSoundManager():getUIEmitter():setVolume(soundHandle, 0.25)
    end
end

function Intro.onPreMapLoad()
    if Intro.played or Intro.startedAt then
        return
    end

    Intro.startedAt = getTimestampMs()
    if not Intro.tickInstalled then
        Intro.tickInstalled = true
        Events.OnTick.Remove(Intro.onTick)
        Events.OnTick.Add(Intro.onTick)
    end
    print("[UnwrittenChroniclesZ] World loading started; intro sound queued for 15 seconds.")
end

Events.OnPreMapLoad.Remove(Intro.onPreMapLoad)
Events.OnPreMapLoad.Add(Intro.onPreMapLoad)
print("[UnwrittenChroniclesZ] Intro hook registered: delayed OnPreMapLoad")