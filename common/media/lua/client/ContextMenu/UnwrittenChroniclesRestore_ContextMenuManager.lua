require "ISUI/ISCollapsableWindow"
require "ISUI/ISButton"
require "ISUI/ISTickBox"
require "ISUI/ISScrollingListBox"
require "ISUI/ISContextMenu"
require "ISUI/ISWorldObjectContextMenu"
require "ISUI/ISInventoryPaneContextMenu"

UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}
UnwrittenChroniclesRestore.ContextMenuManager = UnwrittenChroniclesRestore.ContextMenuManager or {}

function UnwrittenChroniclesRestore.ContextMenuManager.slug(str)
    str = string.lower(tostring(str or ""))
    str = string.gsub(str, ":.*$", "")
    str = string.gsub(str, "[^%w]+", "_")
    str = string.gsub(str, "^_+", "")
    str = string.gsub(str, "_+$", "")
    return str ~= "" and str or "option"
end

function UnwrittenChroniclesRestore.ContextMenuManager.makeKey(kind, parts)
    local result = {UnwrittenChroniclesRestore.ContextMenuManager.slug(kind)}
    for _, part in ipairs(parts or {}) do
        result[#result + 1] = UnwrittenChroniclesRestore.ContextMenuManager.slug(part)
    end
    return table.concat(result, "/")
end

function UnwrittenChroniclesRestore.ContextMenuManager.newProfile()
    return {favoritesEnabled = false, hidden = {}, favorites = {}}
end

UnwrittenChroniclesRestore.ContextMenuManager.profile = UnwrittenChroniclesRestore.ContextMenuManager.profile or UnwrittenChroniclesRestore.ContextMenuManager.newProfile()
UnwrittenChroniclesRestore.ContextMenuManager.registry = UnwrittenChroniclesRestore.ContextMenuManager.registry or {world = {}, inventory = {}}
UnwrittenChroniclesRestore.ContextMenuManager.instance = UnwrittenChroniclesRestore.ContextMenuManager.instance or nil
-- Catalogue entries and preferences survive menu openings. Actions do not:
-- native context menus, submenus and option tables are pooled and reused.
UnwrittenChroniclesRestore.ContextMenuManager.openingSerial = UnwrittenChroniclesRestore.ContextMenuManager.openingSerial or 0

function UnwrittenChroniclesRestore.ContextMenuManager.beginOpening(context)
    local manager = UnwrittenChroniclesRestore.ContextMenuManager
    manager.openingSerial = manager.openingSerial + 1
    context.unwrittenchroniclesManagerOpening = {serial = manager.openingSerial, context = context,
        bindings = {world = {}, inventory = {}}, finished = {}}
    return context.unwrittenchroniclesManagerOpening
end

function UnwrittenChroniclesRestore.ContextMenuManager.getOpening(context)
    return context.unwrittenchroniclesManagerOpening or UnwrittenChroniclesRestore.ContextMenuManager.beginOpening(context)
end

function UnwrittenChroniclesRestore.ContextMenuManager.snapshotOption(menu, option)
    local snapshot = {name = option.name, target = option.target, onSelect = option.onSelect,
        iconTexture = option.iconTexture, checkMark = option.checkMark,
        notAvailable = option.notAvailable, toolTip = option.toolTip,
        unwrittenchroniclesPvETarget = option.unwrittenchroniclesPvERow and option.unwrittenchroniclesPvERow.player}
    for index = 1, 10 do snapshot['param' .. index] = option['param' .. index] end
    local subMenu = UnwrittenChroniclesRestore.ContextMenuManager.getSubMenu(menu, option)
    if subMenu then
        snapshot.children = {}
        for _, child in ipairs(subMenu.options or {}) do
            snapshot.children[#snapshot.children + 1] = UnwrittenChroniclesRestore.ContextMenuManager.snapshotOption(subMenu, child)
        end
    end
    return snapshot
end

function UnwrittenChroniclesRestore.ContextMenuManager.registerEntry(entry, menu, option, context, targetLabel)
    local manager = UnwrittenChroniclesRestore.ContextMenuManager
    -- Never put mutable native option/menu objects into the persistent catalogue.
    manager.registry[entry.kind][entry.key] = entry
    -- An opening only needs action snapshots for selected favorites. Discovering
    -- the catalogue while Favorites are disabled should not copy entire menus.
    if not manager.profile.favoritesEnabled or not manager.profile.favorites[entry.key] then return end
    local opening = manager.getOpening(context)
    local variants = opening.bindings[entry.kind][entry.key] or {}
    opening.bindings[entry.kind][entry.key] = variants
    variants[#variants + 1] = {entry = entry, opening = opening, context = context,
        targetLabel = targetLabel, snapshot = manager.snapshotOption(menu, option)}
end

function UnwrittenChroniclesRestore.ContextMenuManager.getProfileFilename()
    local pl = getPlayer and getPlayer() or nil
    local user = pl and pl.getUsername and pl:getUsername() or "local"
    user = string.gsub(tostring(user), "[^%w_%-]", "_")
    return "UnwrittenChroniclesRestore_ContextMenu_" .. user .. ".ini"
end

function UnwrittenChroniclesRestore.ContextMenuManager.getBackupFilename()
    return string.gsub(UnwrittenChroniclesRestore.ContextMenuManager.getProfileFilename(), "%.ini$", "_backup.ini")
end

function UnwrittenChroniclesRestore.ContextMenuManager.serializeProfile(profile)
    profile = profile or UnwrittenChroniclesRestore.ContextMenuManager.newProfile()
    local lines = {"favoritesEnabled=" .. tostring(profile.favoritesEnabled == true)}
    local function append(group, values)
        local keys = {}
        for key, enabled in pairs(values or {}) do
            if enabled then keys[#keys + 1] = key end
        end
        table.sort(keys)
        for _, key in ipairs(keys) do lines[#lines + 1] = group .. "=" .. key end
    end
    append("hidden", profile.hidden)
    append("favorite", profile.favorites)
    return table.concat(lines, "\n") .. "\n"
end

function UnwrittenChroniclesRestore.ContextMenuManager.deserializeProfile(str)
    local profile = UnwrittenChroniclesRestore.ContextMenuManager.newProfile()
    for line in string.gmatch(tostring(str or ""), "[^\r\n]+") do
        local name, value = string.match(line, "^([^=]+)=(.*)$")
        if name == "favoritesEnabled" then
            profile.favoritesEnabled = value == "true"
        elseif name == "hidden" and value ~= "" then
            profile.hidden[value] = true
        elseif name == "favorite" and value ~= "" then
            profile.favorites[value] = true
        end
    end
    return profile
end

function UnwrittenChroniclesRestore.ContextMenuManager.load()
    if not getFileReader then return end
    local reader = getFileReader(UnwrittenChroniclesRestore.ContextMenuManager.getProfileFilename(), true)
    if not reader then return end
    local lines = {}
    local line = reader:readLine()
    while line do
        lines[#lines + 1] = line
        line = reader:readLine()
    end
    reader:close()
    UnwrittenChroniclesRestore.ContextMenuManager.profile = UnwrittenChroniclesRestore.ContextMenuManager.deserializeProfile(table.concat(lines, "\n"))
end

function UnwrittenChroniclesRestore.ContextMenuManager.save()
    if not getFileWriter then return end
    local writer = getFileWriter(UnwrittenChroniclesRestore.ContextMenuManager.getProfileFilename(), true, false)
    if not writer then return end
    writer:write(UnwrittenChroniclesRestore.ContextMenuManager.serializeProfile(UnwrittenChroniclesRestore.ContextMenuManager.profile))
    writer:close()
end

function UnwrittenChroniclesRestore.ContextMenuManager.exportBackup()
    if not getFileWriter then return end
    local writer = getFileWriter(UnwrittenChroniclesRestore.ContextMenuManager.getBackupFilename(), true, false)
    if not writer then return end
    writer:write(UnwrittenChroniclesRestore.ContextMenuManager.serializeProfile(UnwrittenChroniclesRestore.ContextMenuManager.profile))
    writer:close()
end

function UnwrittenChroniclesRestore.ContextMenuManager.importBackup()
    if not getFileReader then return false end
    local reader = getFileReader(UnwrittenChroniclesRestore.ContextMenuManager.getBackupFilename(), true)
    if not reader then return false end
    local lines = {}
    local line = reader:readLine()
    while line do
        lines[#lines + 1] = line
        line = reader:readLine()
    end
    reader:close()
    UnwrittenChroniclesRestore.ContextMenuManager.profile = UnwrittenChroniclesRestore.ContextMenuManager.deserializeProfile(table.concat(lines, "\n"))
    UnwrittenChroniclesRestore.ContextMenuManager.save()
    return true
end

function UnwrittenChroniclesRestore.ContextMenuManager.isShiftHeld()
    return isKeyDown and Keyboard and
        (isKeyDown(Keyboard.KEY_LSHIFT) or isKeyDown(Keyboard.KEY_RSHIFT)) or false
end

function UnwrittenChroniclesRestore.ContextMenuManager.isVisible(key, revealHidden)
    return revealHidden == true or UnwrittenChroniclesRestore.ContextMenuManager.profile.hidden[key] ~= true
end

function UnwrittenChroniclesRestore.ContextMenuManager.setVisible(key, visible)
    if visible then
        UnwrittenChroniclesRestore.ContextMenuManager.profile.hidden[key] = nil
    else
        UnwrittenChroniclesRestore.ContextMenuManager.profile.hidden[key] = true
    end
    UnwrittenChroniclesRestore.ContextMenuManager.save()
end

function UnwrittenChroniclesRestore.ContextMenuManager.setFavorite(key, favorite)
    UnwrittenChroniclesRestore.ContextMenuManager.profile.favorites[key] = favorite and true or nil
    UnwrittenChroniclesRestore.ContextMenuManager.save()
end

function UnwrittenChroniclesRestore.ContextMenuManager.removeOption(menu, option)
    if not menu or not option then return end
    for index, current in ipairs(menu.options or {}) do
        if current == option then
            table.remove(menu.options, index)
            menu.numOptions = math.max(1, (menu.numOptions or 1) - 1)
            for newIndex, remaining in ipairs(menu.options) do remaining.id = newIndex end
            if menu.calcHeight then menu:calcHeight() end
            if menu.calcWidth and menu.setWidth then menu:setWidth(menu:calcWidth()) end
            return
        end
    end
end

function UnwrittenChroniclesRestore.ContextMenuManager.getSubMenu(menu, option)
    if not menu or not option or not option.subOption or not menu.getSubMenu then return nil end
    return menu:getSubMenu(option.subOption)
end

function UnwrittenChroniclesRestore.ContextMenuManager.scan(kind, menu, parts, depth, properties, visibleDepth, rootContext, targetLabel)
    if not menu then return end
    depth = depth or 0
    visibleDepth = visibleDepth or depth
    local revealHidden = UnwrittenChroniclesRestore.ContextMenuManager.isShiftHeld()
    local options = {}
    for _, option in ipairs(menu.options or {}) do options[#options + 1] = option end
    for _, option in ipairs(options) do
        local isDynamic = properties and properties.dynamicLevels and properties.dynamicLevels[depth] == true
        local optionParts = {}
        for _, part in ipairs(parts or {}) do optionParts[#optionParts + 1] = part end
        if not isDynamic then optionParts[#optionParts + 1] = option.unwrittenchroniclesManagerKey or option.name end
        local key = UnwrittenChroniclesRestore.ContextMenuManager.makeKey(kind, optionParts)
        local subMenu = UnwrittenChroniclesRestore.ContextMenuManager.getSubMenu(menu, option)
        local childTarget = targetLabel
        if isDynamic then
            childTarget = targetLabel and (targetLabel .. " / " .. tostring(option.name)) or tostring(option.name)
        end
        if subMenu then
            UnwrittenChroniclesRestore.ContextMenuManager.scan(
                kind,
                subMenu,
                optionParts,
                depth + 1,
                properties,
                isDynamic and visibleDepth or visibleDepth + 1,
                rootContext,
                childTarget
            )
        end
        if not isDynamic then
            UnwrittenChroniclesRestore.ContextMenuManager.registerEntry({
                key = key, kind = kind,
                label = tostring(option.unwrittenchroniclesManagerLabel or option.name),
                depth = visibleDepth,
                parentKey = UnwrittenChroniclesRestore.ContextMenuManager.makeKey(kind, parts),
                hasChildren = subMenu ~= nil,
            }, menu, option, rootContext, targetLabel)
        end
        if not isDynamic and not UnwrittenChroniclesRestore.ContextMenuManager.isVisible(key, revealHidden) then
            UnwrittenChroniclesRestore.ContextMenuManager.removeOption(menu, option)
        end
    end
end

function UnwrittenChroniclesRestore.ContextMenuManager.registerParent(kind, key, parentMenu, rootOption, subMenu, properties)
    if kind ~= "world" and kind ~= "inventory" then return nil end
    if not parentMenu or not rootOption then return nil end
    local label = tostring(rootOption.name or key)
    local rootKey = UnwrittenChroniclesRestore.ContextMenuManager.makeKey(kind, {key or label})
    local bindings = UnwrittenChroniclesRestore.ContextMenuManager.getOpening(parentMenu).bindings[kind]
    local previous = {}
    for registeredKey in pairs(bindings) do
        if registeredKey == rootKey or string.sub(registeredKey, 1, #rootKey + 1) == rootKey .. "/" then
            previous[#previous + 1] = registeredKey
        end
    end
    for _, registeredKey in ipairs(previous) do bindings[registeredKey] = nil end
    if subMenu then
        UnwrittenChroniclesRestore.ContextMenuManager.scan(
            kind,
            subMenu,
            {key or label},
            1,
            properties,
            nil,
            parentMenu
        )
    end
    UnwrittenChroniclesRestore.ContextMenuManager.registerEntry({
        key = rootKey, kind = kind, label = label, depth = 0,
        parentKey = kind, hasChildren = subMenu ~= nil,
    }, parentMenu, rootOption, parentMenu)
    if not UnwrittenChroniclesRestore.ContextMenuManager.isVisible(rootKey, UnwrittenChroniclesRestore.ContextMenuManager.isShiftHeld()) then
        UnwrittenChroniclesRestore.ContextMenuManager.removeOption(parentMenu, rootOption)
    end
    return rootKey
end

function UnwrittenChroniclesRestore.ContextMenuManager.cloneSnapshot(sourceOption, targetMenu, binding)
    -- A live profile action cannot be frozen into a loading/old-state favorite.
    local syncer=UnwrittenChroniclesDev and UnwrittenChroniclesDev.PlayerDataSyncer
    if sourceOption.unwrittenchroniclesPvETarget and syncer and syncer.bindPvEMenu then
        local option=syncer.bindPvEMenu(targetMenu,sourceOption.unwrittenchroniclesPvETarget)
        option.unwrittenchroniclesPvERow.valid=function()
            return UnwrittenChroniclesRestore.ContextMenuManager.isCurrentEntry(binding,binding.context)
        end
        return option
    end
    local callback = sourceOption.onSelect
    local guarded
    if callback then
        guarded = function(...)
            if not UnwrittenChroniclesRestore.ContextMenuManager.isCurrentEntry(binding, binding.context) then return end
            return callback(...)
        end
    end
    local option = targetMenu:addOption(
        sourceOption.name,
        sourceOption.target,
        guarded,
        sourceOption.param1,
        sourceOption.param2,
        sourceOption.param3,
        sourceOption.param4,
        sourceOption.param5,
        sourceOption.param6,
        sourceOption.param7,
        sourceOption.param8,
        sourceOption.param9,
        sourceOption.param10
    )
    option.iconTexture = sourceOption.iconTexture
    option.checkMark = sourceOption.checkMark
    option.notAvailable = sourceOption.notAvailable
    -- Never clone a pooled tooltip object into a new option: its methods may
    -- already be dead after a reload/reopen. Recreate a live one instead.
    local srcTip = sourceOption.toolTip
    if type(srcTip) == "table" and type(srcTip.setVisible) == "function" and ISToolTip then
        local tip = ISToolTip:new()
        tip:initialise()
        tip.description = srcTip.description
        option.toolTip = tip
    else
        option.toolTip = nil
    end
    if sourceOption.children then
        local targetSubMenu = ISContextMenu:getNew(targetMenu)
        targetMenu:addSubMenu(option, targetSubMenu)
        for _, child in ipairs(sourceOption.children) do
            UnwrittenChroniclesRestore.ContextMenuManager.cloneSnapshot(child, targetSubMenu, binding)
        end
    end
    return option
end

function UnwrittenChroniclesRestore.ContextMenuManager.hasFavoriteAncestor(entry)
    local parentKey = entry.parentKey
    while parentKey and parentKey ~= entry.kind do
        if UnwrittenChroniclesRestore.ContextMenuManager.profile.favorites[parentKey] then return true end
        parentKey = string.match(parentKey, "^(.*)/[^/]+$")
    end
    return false
end

function UnwrittenChroniclesRestore.ContextMenuManager.isCurrentEntry(entry, context)
    return entry ~= nil and context ~= nil and entry.context == context and
        entry.opening == context.unwrittenchroniclesManagerOpening
end

function UnwrittenChroniclesRestore.ContextMenuManager.addFavorites(kind, context)
    local profile = UnwrittenChroniclesRestore.ContextMenuManager.profile
    if not profile.favoritesEnabled then return end
    local opening = context.unwrittenchroniclesManagerOpening
    if not opening then return end
    local entries = UnwrittenChroniclesRestore.ContextMenuManager.getEntries(kind, true)
    local selected = {}
    for _, entry in ipairs(entries) do
        if not UnwrittenChroniclesRestore.ContextMenuManager.hasFavoriteAncestor(entry) then
            local variants = opening.bindings[kind][entry.key] or {}
            for _, binding in ipairs(variants) do
                if UnwrittenChroniclesRestore.ContextMenuManager.isCurrentEntry(binding, context) then
                    selected[#selected + 1] = {binding = binding, multiple = #variants > 1}
                end
            end
        end
    end
    if #selected == 0 then return end
    local root = context:addOption("Favorites")
    root.iconTexture = getTexture("media/ui/ContextManager/favorite_on.png")
    local menu = ISContextMenu:getNew(context)
    context:addSubMenu(root, menu)
    for _, selectedEntry in ipairs(selected) do
        local binding = selectedEntry.binding
        local option = UnwrittenChroniclesRestore.ContextMenuManager.cloneSnapshot(binding.snapshot, menu, binding)
        if selectedEntry.multiple and binding.targetLabel then
            option.name = binding.targetLabel .. ": " .. tostring(option.name)
        end
    end
    if menu.calcWidth and menu.setWidth then menu:setWidth(menu:calcWidth()) end
end

function UnwrittenChroniclesRestore.ContextMenuManager.getEntries(kind, favoritesOnly)
    local entries = {}
    for _, entry in pairs(UnwrittenChroniclesRestore.ContextMenuManager.registry[kind] or {}) do
        if not favoritesOnly or UnwrittenChroniclesRestore.ContextMenuManager.profile.favorites[entry.key] then
            entries[#entries + 1] = entry
        end
    end
    table.sort(entries, function(left, right)
        if left.key == right.key then return left.label < right.label end
        return left.key < right.key
    end)
    return entries
end

UnwrittenChroniclesRestore.ContextMenuManager.Panel = ISCollapsableWindow:derive("UnwrittenChroniclesRestore.ContextMenuManager.Panel")

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:new(x, y, width, height)
    local panel = ISCollapsableWindow:new(x, y, width, height)
    setmetatable(panel, self)
    self.__index = self
    panel.kind = "world"
    panel.favoritesOnly = false
    panel.moveWithMouse = true
    panel:setTitle("UnwrittenChronicles Context Menu Organizer")
    panel.backgroundColor = {r = 0.06, g = 0.07, b = 0.065, a = 0.98}
    panel.borderColor = {r = 0.65, g = 0.62, b = 0.52, a = 0.9}
    return panel
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:addButton(x, y, width, title, callback)
    local button = ISButton:new(x, y, width, 28, title, self, callback)
    button:initialise()
    button:instantiate()
    button.backgroundColor = {r = 0.08, g = 0.09, b = 0.085, a = 1}
    button.backgroundColorMouseOver = {r = 0.18, g = 0.28, b = 0.16, a = 1}
    button.borderColor = {r = 0.68, g = 0.65, b = 0.56, a = 0.85}
    button.textureBackground = getTexture("media/ui/ContextManager/button.png")
    self:addChild(button)
    return button
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:createChildren()
    ISCollapsableWindow.createChildren(self)
    self.worldButton = self:addButton(12, 34, 122, "World Context", UnwrittenChroniclesRestore.ContextMenuManager.Panel.onWorld)
    self.inventoryButton = self:addButton(140, 34, 132, "Inventory Context", UnwrittenChroniclesRestore.ContextMenuManager.Panel.onInventory)
    self.favoritesButton = self:addButton(278, 34, 100, "Favorites", UnwrittenChroniclesRestore.ContextMenuManager.Panel.onFavorites)
    self.worldButton:setImage(getTexture("media/ui/ContextManager/world.png"))
    self.inventoryButton:setImage(getTexture("media/ui/ContextManager/inventory.png"))
    self.favoritesButton:setImage(getTexture("media/ui/ContextManager/favorite_on.png"))
    self.worldButton:forceImageSize(20, 20)
    self.inventoryButton:forceImageSize(20, 20)
    self.favoritesButton:forceImageSize(20, 20)
    self.favoritesToggle = ISTickBox:new(392, 37, 210, 24, "", self, UnwrittenChroniclesRestore.ContextMenuManager.Panel.onFavoritesEnabled)
    self.favoritesToggle:initialise()
    self.favoritesToggle:instantiate()
    self.favoritesToggle:addOption("Enable Favorites")
    self.favoritesToggle.selected[1] = UnwrittenChroniclesRestore.ContextMenuManager.profile.favoritesEnabled == true
    self:addChild(self.favoritesToggle)

    self.list = ISScrollingListBox:new(12, 72, self.width - 308, self.height - 128)
    self.list:initialise()
    self.list:instantiate()
    self.list.itemheight = 26
    self.list.backgroundColor = {r = 0.035, g = 0.04, b = 0.038, a = 0.98}
    self.list.borderColor = {r = 0.5, g = 0.5, b = 0.45, a = 0.8}
    self.list.doDrawItem = UnwrittenChroniclesRestore.ContextMenuManager.Panel.drawEntry
    self.list.onMouseDown = UnwrittenChroniclesRestore.ContextMenuManager.Panel.onListMouseDown
    self:addChild(self.list)

    self.visibleToggle = ISTickBox:new(self.width - 280, 92, 250, 24, "", self, UnwrittenChroniclesRestore.ContextMenuManager.Panel.onVisible)
    self.visibleToggle:initialise()
    self.visibleToggle:instantiate()
    self.visibleToggle:addOption("Visible")
    self:addChild(self.visibleToggle)

    self.favoriteToggle = ISTickBox:new(self.width - 280, 126, 250, 24, "", self, UnwrittenChroniclesRestore.ContextMenuManager.Panel.onFavorite)
    self.favoriteToggle:initialise()
    self.favoriteToggle:instantiate()
    self.favoriteToggle:addOption("Favorite")
    self:addChild(self.favoriteToggle)

    self.exportButton = self:addButton(self.width - 280, 170, 120, "Export Backup", UnwrittenChroniclesRestore.ContextMenuManager.Panel.onExport)
    self.importButton = self:addButton(self.width - 150, 170, 120, "Import Backup", UnwrittenChroniclesRestore.ContextMenuManager.Panel.onImport)
    self.exportButton:setImage(getTexture("media/ui/ContextManager/export.png"))
    self.importButton:setImage(getTexture("media/ui/ContextManager/import.png"))
    self.exportButton:forceImageSize(18, 18)
    self.importButton:forceImageSize(18, 18)
    self.resetButton = self:addButton(self.width - 280, 208, 120, "Reset Item", UnwrittenChroniclesRestore.ContextMenuManager.Panel.onResetItem)
    self.resetAllButton = self:addButton(self.width - 150, 208, 120, "Reset All", UnwrittenChroniclesRestore.ContextMenuManager.Panel.onResetAll)
    self.applyButton = self:addButton(self.width - 150, self.height - 42, 120, "Apply", UnwrittenChroniclesRestore.ContextMenuManager.Panel.onApply)
    self.applyButton.textureBackground = getTexture("media/ui/ContextManager/button_apply.png")
    self.closeButton = self:addButton(self.width - 280, self.height - 42, 120, "Close", UnwrittenChroniclesRestore.ContextMenuManager.Panel.onClose)
    self:refresh()
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:prerender()
    ISCollapsableWindow.prerender(self)
    self:drawText("Admin Profile: Local Cache", self.width - 280, 42, 0.78, 0.84, 0.72, 1, UIFont.Small)
    self:drawText(UnwrittenChroniclesRestore.ContextMenuManager.getProfileFilename(), self.width - 280, 60, 0.65, 0.65, 0.62, 1, UIFont.Small)
    self:drawText("TIP: Hold SHIFT while right-clicking to force-show hidden options.", 12, self.height - 38, 0.95, 0.80, 0.35, 1, UIFont.Small)
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:refresh()
    if not self.list then return end
    self.list:clear()
    for _, entry in ipairs(UnwrittenChroniclesRestore.ContextMenuManager.getEntries(self.kind, self.favoritesOnly)) do
        self.list:addItem(entry.label, entry)
    end
    self.worldButton.textureBackground = getTexture(self.kind == "world" and not self.favoritesOnly and "media/ui/ContextManager/button_selected.png" or "media/ui/ContextManager/button.png")
    self.inventoryButton.textureBackground = getTexture(self.kind == "inventory" and not self.favoritesOnly and "media/ui/ContextManager/button_selected.png" or "media/ui/ContextManager/button.png")
    self.favoritesButton.textureBackground = getTexture(self.favoritesOnly and "media/ui/ContextManager/button_selected.png" or "media/ui/ContextManager/button.png")
    self:updateSelection()
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:drawEntry(y, item, alt)
    local entry = item.item
    if self.selected == item.index then self:drawRect(0, y, self.width, self.itemheight, 0.55, 0.12, 0.24, 0.14) end
    local x = 8 + (entry.depth or 0) * 18
    local eyeTexture = UnwrittenChroniclesRestore.ContextMenuManager.profile.hidden[entry.key] and
        getTexture("media/ui/ContextManager/hidden.png") or
        getTexture("media/ui/ContextManager/visible.png")
    local favoriteTexture = UnwrittenChroniclesRestore.ContextMenuManager.profile.favorites[entry.key] and
        getTexture("media/ui/ContextManager/favorite_on.png") or
        getTexture("media/ui/ContextManager/favorite_off.png")
    self:drawTextureScaled(eyeTexture, x, y + 4, 18, 18, 1, 1, 1, 1)
    self:drawTextureScaled(favoriteTexture, x + 22, y + 4, 18, 18, 1, 1, 1, 1)
    self:drawText(entry.label, x + 46, y + 5, 0.9, 0.88, 0.8, 1, self.font)
    return y + self.itemheight
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel.onListMouseDown(list, x, y)
    ISScrollingListBox.onMouseDown(list, x, y)
    if list.parent and list.parent.updateSelection then list.parent:updateSelection() end
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:getSelectedEntry()
    local row = self.list and self.list.items and self.list.items[self.list.selected]
    return row and row.item or nil
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:updateSelection()
    local entry = self:getSelectedEntry()
    if self.visibleToggle then self.visibleToggle.selected[1] = entry and UnwrittenChroniclesRestore.ContextMenuManager.profile.hidden[entry.key] ~= true or false end
    if self.favoriteToggle then self.favoriteToggle.selected[1] = entry and UnwrittenChroniclesRestore.ContextMenuManager.profile.favorites[entry.key] == true or false end
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:onWorld()
    self.kind = "world"
    self.favoritesOnly = false
    self:refresh()
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:onInventory()
    self.kind = "inventory"
    self.favoritesOnly = false
    self:refresh()
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:onFavorites()
    if not UnwrittenChroniclesRestore.ContextMenuManager.profile.favoritesEnabled then return end
    self.favoritesOnly = true
    self:refresh()
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:onFavoritesEnabled(_, selected)
    UnwrittenChroniclesRestore.ContextMenuManager.profile.favoritesEnabled = selected == true
    UnwrittenChroniclesRestore.ContextMenuManager.save()
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:onVisible(_, selected)
    local entry = self:getSelectedEntry()
    if not entry then return end
    UnwrittenChroniclesRestore.ContextMenuManager.setVisible(entry.key, selected == true)
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:onFavorite(_, selected)
    local entry = self:getSelectedEntry()
    if not entry then return end
    UnwrittenChroniclesRestore.ContextMenuManager.setFavorite(entry.key, selected == true)
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:onResetItem()
    local entry = self:getSelectedEntry()
    if not entry then return end
    UnwrittenChroniclesRestore.ContextMenuManager.profile.hidden[entry.key] = nil
    UnwrittenChroniclesRestore.ContextMenuManager.profile.favorites[entry.key] = nil
    UnwrittenChroniclesRestore.ContextMenuManager.save()
    self:updateSelection()
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:onResetAll()
    UnwrittenChroniclesRestore.ContextMenuManager.profile = UnwrittenChroniclesRestore.ContextMenuManager.newProfile()
    UnwrittenChroniclesRestore.ContextMenuManager.save()
    self.favoritesToggle.selected[1] = false
    self:refresh()
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:onExport()
    UnwrittenChroniclesRestore.ContextMenuManager.exportBackup()
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:onImport()
    if UnwrittenChroniclesRestore.ContextMenuManager.importBackup() then
        self.favoritesToggle.selected[1] = UnwrittenChroniclesRestore.ContextMenuManager.profile.favoritesEnabled == true
        self:refresh()
    end
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:onApply()
    UnwrittenChroniclesRestore.ContextMenuManager.save()
    self:close()
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:onClose()
    self:close()
end

function UnwrittenChroniclesRestore.ContextMenuManager.Panel:close()
    self:setVisible(false)
    self:removeFromUIManager()
    if UnwrittenChroniclesRestore.ContextMenuManager.instance == self then UnwrittenChroniclesRestore.ContextMenuManager.instance = nil end
end

function UnwrittenChroniclesRestore.ContextMenuManager.OpenPanel()
    if UnwrittenChroniclesRestore.ContextMenuManager.instance then
        UnwrittenChroniclesRestore.ContextMenuManager.instance:setVisible(true)
        UnwrittenChroniclesRestore.ContextMenuManager.instance:bringToTop()
        UnwrittenChroniclesRestore.ContextMenuManager.instance:refresh()
        return
    end
    local width = math.min(900, getCore():getScreenWidth() - 40)
    local height = math.min(620, getCore():getScreenHeight() - 40)
    local panel = UnwrittenChroniclesRestore.ContextMenuManager.Panel:new(
        math.floor((getCore():getScreenWidth() - width) / 2),
        math.floor((getCore():getScreenHeight() - height) / 2),
        width,
        height
    )
    panel:initialise()
    panel:addToUIManager()
    UnwrittenChroniclesRestore.ContextMenuManager.instance = panel
end

function UnwrittenChroniclesRestore.ContextMenuManager.addManagerOption(kind, plNum, context)
    if type(context) ~= "table" or not context.options then return end
    local opening = UnwrittenChroniclesRestore.ContextMenuManager.getOpening(context)
    if opening.finished[kind] then return end
    opening.finished[kind] = true
    local pl = getSpecificPlayer and getSpecificPlayer(plNum) or getPlayer()
    if not pl or not UnwrittenChroniclesRestore.isAdm or not UnwrittenChroniclesRestore.isAdm(pl) then return end
    local count = #context.options
    UnwrittenChroniclesRestore.ContextMenuManager.addFavorites(kind, context)
    if UnwrittenChroniclesRestore.ContextMenuManager.isShiftHeld() then
        local option = context:addOption("Context Menu Manager", nil, UnwrittenChroniclesRestore.ContextMenuManager.OpenPanel)
        option.iconTexture = getTexture("media/ui/ContextManager/manager.png")
    end
    -- Vanilla hides an empty world menu before returning it. A favorite from a
    -- hidden parent can make it useful again after our finalization.
    if #context.options > count and context.setVisible then context:setVisible(true) end
end

function UnwrittenChroniclesRestore.ContextMenuManager.addWorldManager(plNum, context, worldobjects, test)
    if test then return end
    UnwrittenChroniclesRestore.ContextMenuManager.addManagerOption("world", plNum, context)
end

function UnwrittenChroniclesRestore.ContextMenuManager.addInventoryManager(plNum, context)
    UnwrittenChroniclesRestore.ContextMenuManager.addManagerOption("inventory", plNum, context)
end

function UnwrittenChroniclesRestore.ContextMenuManager.init()
    UnwrittenChroniclesRestore.ContextMenuManager.load()
    UnwrittenChroniclesRestore.ContextMenuManager.installHooks()
end

-- Vanilla pools root/sub menus (ISContextMenu.get/getNew/clear) but never
-- clears the menu-level toolTip field. A pooled menu reused after its tooltip
-- object died (Lua reload, manager reopen) keeps calling nil methods in
-- hideToolTip/render every frame. Guard the two dereference sites once here:
-- a tooltip that cannot answer setVisible is treated as absent.
local function ucMenuToolTipLive(menu)
    local tip = menu and menu.toolTip
    return type(tip) == "table" and type(tip.setVisible) == "function"
end

function UnwrittenChroniclesRestore.ContextMenuManager.installToolTipGuard()
    local manager = UnwrittenChroniclesRestore.ContextMenuManager
    manager.toolTipGuard = manager.toolTipGuard or {}
    local guard = manager.toolTipGuard
    if guard.installed or not ISContextMenu then return end
    guard.installed = true

    local origHide = ISContextMenu.hideToolTip
    if type(origHide) == "function" then
        guard.hideToolTip = origHide
        ISContextMenu.hideToolTip = function(self)
            if not ucMenuToolTipLive(self) then
                self.toolTip = nil
                return
            end
            return origHide(self)
        end
    end

    local origShow = ISContextMenu.showTooltip
    if type(origShow) == "function" then
        guard.showTooltip = origShow
        ISContextMenu.showTooltip = function(self, option)
            if not ucMenuToolTipLive(self) then self.toolTip = nil end
            return origShow(self, option)
        end
    end

    local origRender = ISContextMenu.render
    if type(origRender) == "function" then
        guard.render = origRender
        ISContextMenu.render = function(self)
            if self.toolTip and not ucMenuToolTipLive(self) then self.toolTip = nil end
            return origRender(self)
        end
    end
end

function UnwrittenChroniclesRestore.ContextMenuManager.installHooks()
    local manager = UnwrittenChroniclesRestore.ContextMenuManager
    manager.hooks = manager.hooks or {}
    local function pack(...) return {n = select('#', ...), ...} end
    local function wrap(owner, name, id, kind)
        if not owner or type(owner[name]) ~= "function" then return end
        local oldHook = manager.hooks[id]
        if oldHook and owner[name] == oldHook.wrapper then return end
        local original = owner[name]
        local wrapper
        if kind then
            wrapper = function(...)
                local arguments = pack(...)
                local results = pack(original(...))
                local isTest = kind == "world" and arguments[5]
                if not isTest then manager.addManagerOption(kind, arguments[1], results[1]) end
                return unpack(results, 1, results.n)
            end
        else
            wrapper = function(...)
                local results = pack(original(...))
                if type(results[1]) == "table" then manager.beginOpening(results[1]) end
                return unpack(results, 1, results.n)
            end
        end
        manager.hooks[id] = {wrapper = wrapper}
        owner[name] = wrapper
    end
    -- Invalidate every root opening, including another UI reusing that root.
    -- Finalize only world/inventory builders, after every OnFill handler returns.
    wrap(ISContextMenu, "get", "root")
    wrap(ISWorldObjectContextMenu, "createMenu", "world", "world")
    wrap(ISInventoryPaneContextMenu, "createMenu", "inventory", "inventory")
    manager.installToolTipGuard()
end

-- Release bindings retained by a previous version during Lua hot reload.
for _, entries in pairs(UnwrittenChroniclesRestore.ContextMenuManager.registry) do
    for _, entry in pairs(entries) do
        entry.menu, entry.option, entry.subMenu = nil, nil, nil
        entry.rootContext, entry.rootOption, entry.rootLabel = nil, nil, nil
    end
end

if Events and Events.OnGameStart then
    Events.OnGameStart.Remove(UnwrittenChroniclesRestore.ContextMenuManager.init)
    Events.OnGameStart.Add(UnwrittenChroniclesRestore.ContextMenuManager.init)
end
if Events and Events.OnFillWorldObjectContextMenu then
    Events.OnFillWorldObjectContextMenu.Remove(UnwrittenChroniclesRestore.ContextMenuManager.addWorldManager)
end
if Events and Events.OnFillInventoryObjectContextMenu then
    Events.OnFillInventoryObjectContextMenu.Remove(UnwrittenChroniclesRestore.ContextMenuManager.addInventoryManager)
end
UnwrittenChroniclesRestore.ContextMenuManager.installHooks()
UnwrittenChroniclesRestore.ContextMenuManager.installToolTipGuard()
