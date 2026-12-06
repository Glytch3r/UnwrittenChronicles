require "ISUI/AdminPanel/ISServerSandboxOptionsUI"

UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}

if not Events.OnSandboxModified then LuaEventManager.AddEvent("OnSandboxModified") end
function UnwrittenChroniclesRestore.onSandboxModified()
    local pl = getPlayer()
    if not pl then return end
    if string.lower(pl:getAccessLevel()) == "admin" then
        UnwrittenChroniclesZ.echo("SandboxOptions Updated")
    end
end
Events.OnSandboxModified.Remove(UnwrittenChroniclesRestore.onSandboxModified)
Events.OnSandboxModified.Add(UnwrittenChroniclesRestore.onSandboxModified)

function UnwrittenChroniclesRestore.onSandboxSyncCommand(module, command, args)
    if module ~= "UnwrittenChroniclesRestore" or command ~= "reParams" then return end
    triggerEvent("OnSandboxModified")
    local pl = getPlayer() 
    if pl and UnwrittenChroniclesRestore.isAdm(pl) and args.targUser then
        pl:setHaloNote('Admin '..tostring(args.targUser)..' SYNCED SANDBOX',150,250,150,900) 
    end
end
Events.OnServerCommand.Remove(UnwrittenChroniclesRestore.onSandboxSyncCommand)
Events.OnServerCommand.Add(UnwrittenChroniclesRestore.onSandboxSyncCommand)

function UnwrittenChroniclesRestore.onSandboxOptionsApply(self)
    UnwrittenChroniclesRestore.ISServerSandboxOptionsUIonButtonApply(self)
    if isClient() then
        sendClientCommand("UnwrittenChroniclesRestore", "reParams", {})
    end
end

function UnwrittenChroniclesRestore.installSandboxOptionsHook()
    if not UnwrittenChroniclesRestore.ISServerSandboxOptionsUIonButtonApply then
        UnwrittenChroniclesRestore.ISServerSandboxOptionsUIonButtonApply = ISServerSandboxOptionsUI.onButtonApply
    end
    ISServerSandboxOptionsUI.onButtonApply = UnwrittenChroniclesRestore.onSandboxOptionsApply
end
UnwrittenChroniclesRestore.installSandboxOptionsHook()
Events.OnGameStart.Remove(UnwrittenChroniclesRestore.installSandboxOptionsHook)
Events.OnGameStart.Add(UnwrittenChroniclesRestore.installSandboxOptionsHook)
