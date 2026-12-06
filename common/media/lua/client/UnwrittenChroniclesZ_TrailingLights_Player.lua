-- Player-only bootstrap for public UnwrittenChroniclesZ trailing lights.
-- This intentionally installs only the renderer: it adds no menu or controls.
local function installSharedLightRenderer()
    local trailingLights = rawget(_G, "UnwrittenChroniclesZTrailingLights")
    if trailingLights and trailingLights.installRenderer then
        trailingLights.installRenderer()
    end
end

Events.OnGameStart.Remove(installSharedLightRenderer)
Events.OnGameStart.Add(installSharedLightRenderer)
