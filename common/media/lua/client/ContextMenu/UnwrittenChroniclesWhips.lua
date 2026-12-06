require "ISUI/ISContextMenu"
require "ISUI/ISModalDialog"
require "ISUI/ISTextBox"

UnwrittenChroniclesWhips = UnwrittenChroniclesWhips or {}
if UnwrittenChroniclesWhips.isB41 and UnwrittenChroniclesWhips.isB41() then return end
UnwrittenChroniclesWhips.Context = UnwrittenChroniclesWhips.Context or {}

local Whips = UnwrittenChroniclesWhips
local Context = Whips.Context
Context.pendingCapture = Context.pendingCapture or nil
Whips.adminData = Whips.adminData or { whips = {}, scripts = {} }

function Context.getVehicle(player, worldObjs)
    for _, obj in ipairs(worldObjs or {}) do
        if instanceof(obj, "BaseVehicle") then return obj end
    end
    local current = player.getVehicle and player:getVehicle() or nil
    if current then return current end
    if IsoObjectPicker and IsoObjectPicker.Instance and IsoObjectPicker.Instance.PickVehicle then
        return IsoObjectPicker.Instance:PickVehicle(getMouseXScaled(), getMouseYScaled())
    end
    return nil
end

function Context.getVehicleName(vehicle)
    local script = vehicle:getScript()
    return script:getCarModelName() or script:getName()
end

function Context.sendCapture(target, name, overwrite)
    sendClientCommand(getSpecificPlayer(0), Whips.module, "captureSave", {
        vehicleId = target.vehicleId,
        name = name,
        overwrite = overwrite == true,
    })
end

function Context.invalidName(name, target)
    local modal = ISTextBox:new(160, 160, 380, 150, "Invalid Whip name", name, Context, function(receiver, button)
        if button.internal == "OK" then Context.promptCapture(target) end
    end)
    modal:initialise()
    modal:addToUIManager()
    modal:bringToTop()
end

function Context.submitName(target, name)
    local normalized = Whips.normalizeName(name)
    if not normalized then Context.invalidName(name, target) return end
    for _, whip in ipairs(Whips.adminData.whips or {}) do
        if Whips.normalizeName(whip.name) == normalized then
            Context.confirmOverwrite(target, name)
            return
        end
    end
    Context.sendCapture(target, name, false)
end

function Context.promptCapture(target)
    if not target or target.vehicleId == nil then return end
    local modal = ISTextBox:new(160, 160, 420, 170, "Add " .. tostring(target.name) .. " to UnwrittenChronicles Whips", target.name, Context, function(receiver, button)
        if button.internal == "OK" then Context.submitName(target, button.parent.entry:getText()) end
    end)
    modal:initialise()
    modal:addToUIManager()
    modal:bringToTop()
end

function Context.confirmOverwrite(target, name)
    local modal = ISModalDialog:new(160, 160, 420, 150, "A Whip named " .. tostring(name) .. " already exists. Overwrite it?", true, Context, function(receiver, button)
        if button.internal == "YES" then Context.sendCapture(target, name, true) end
    end)
    modal:initialise()
    modal:addToUIManager()
    modal:bringToTop()
end

function Context.select(target)
    if Whips.adminData.loaded == true then
        Context.promptCapture(target)
        return
    end
    Context.pendingCapture = target
    sendClientCommand(getSpecificPlayer(0), Whips.module, "requestState", {})
end

function Context.fillWorldContext(playerNum, context, worldObjs, test)
    if test then return end
    if not UnwrittenChroniclesRestore or not UnwrittenChroniclesRestore.isAdm then return end
    local player = getSpecificPlayer(playerNum)
    if not player or not UnwrittenChroniclesRestore.isAdm(player) then return end
    local vehicle = Context.getVehicle(player, worldObjs)
    if not vehicle or not vehicle.getId or not vehicle.getScript then return end
    local name = Context.getVehicleName(vehicle)
    local target = { vehicleId = vehicle:getId(), name = name }
    local root = context:addOption("UnwrittenChronicles Whips")
    local menu = ISContextMenu:getNew(context)
    context:addSubMenu(root, menu)
    menu:addOption("Add " .. tostring(name) .. " to UnwrittenChronicles Whips", target, Context.select)
    if UnwrittenChroniclesRestore.ContextMenuManager then
        UnwrittenChroniclesRestore.ContextMenuManager.registerParent("world", "UnwrittenChronicles Whips", context, root, menu)
    end
end

function Context.onServerCommand(module, command, args)
    if module ~= Whips.module or command ~= "state" or type(args) ~= "table" or not Context.pendingCapture then return end
    Whips.adminData = args
    Whips.adminData.loaded = true
    local target = Context.pendingCapture
    Context.pendingCapture = nil
    Context.promptCapture(target)
end

Events.OnFillWorldObjectContextMenu.Remove(Context.fillWorldContext)
Events.OnFillWorldObjectContextMenu.Add(Context.fillWorldContext)
Events.OnServerCommand.Remove(Context.onServerCommand)
Events.OnServerCommand.Add(Context.onServerCommand)
