UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.GunArm = UnwrittenChroniclesDev.GunArm or {}

local GunArm = UnwrittenChroniclesDev.GunArm
GunArm.module = "UnwrittenChroniclesDevGunArm"

local function isFirearm(item)
	if not item or not item.getScriptItem then return false end
	local scr = item:getScriptItem()
	return scr and scr:isRanged() or false
end

local function addSpawned(inv, fullType)
	local item = instanceItem(fullType)
	if not item then return nil end
	inv:AddItem(item)
	if item.SynchSpawn then item:SynchSpawn() end
	sendAddItemToContainer(inv, item)
	return item
end

local function ejectOldMagazine(pl, gun, inv)
	if not gun:isContainsClip() then return end
	local magType = gun:getMagazineType()
	if magType and ScriptManager.instance:getItem(magType) then
		local mag = instanceItem(magType)
		if mag then
			mag:setCurrentAmmoCount(gun:getCurrentAmmoCount())
			inv:AddItem(mag)
			if mag.SynchSpawn then mag:SynchSpawn() end
			sendAddItemToContainer(inv, mag)
		end
	end
	gun:setContainsClip(false)
	gun:setCurrentAmmoCount(0)
end

function GunArm.armGun(pl, gun)
	if not pl or not gun or not isFirearm(gun) then return false end
	local inv = pl:getInventory()
	if not inv then return false end
	local maxAmmo = gun:getMaxAmmo()
	if not maxAmmo or maxAmmo <= 0 then return false end

	local magType = gun.getMagazineType and gun:getMagazineType() or nil
	if magType and ScriptManager.instance:getItem(magType) then
		ejectOldMagazine(pl, gun, inv)
		local mag = addSpawned(inv, magType)
		if not mag then return false end
		inv:Remove(mag)
		pl:removeFromHands(mag)
		sendRemoveItemFromContainer(inv, mag)
		gun:setCurrentAmmoCount(mag:getCurrentAmmoCount())
		gun:setContainsClip(true)
	else
		local ammoType = gun.getAmmoType and gun:getAmmoType() or nil
		if not ammoType or not ammoType.getItemKey then return false end
		local itemKey = ammoType:getItemKey()
		if not ScriptManager.instance:getItem(itemKey) then return false end
		local need = maxAmmo - gun:getCurrentAmmoCount()
		for _ = 1, need do
			addSpawned(inv, itemKey)
		end
		for _ = 1, need do
			local bullet = inv:getSomeType(itemKey, 1)
			if bullet and not bullet:isEmpty() then
				local b = bullet:get(0)
				bullet:remove(b)
				inv:Remove(b)
				sendRemoveItemFromContainer(inv, b)
				gun:setCurrentAmmoCount(gun:getCurrentAmmoCount() + 1)
			else
				break
			end
		end
	end

	if gun.getSpentRoundCount and gun:getSpentRoundCount() > 0 then gun:setSpentRoundCount(0) end
	if gun.isSpentRoundChambered and gun:isSpentRoundChambered() then gun:setSpentRoundChambered(false) end
	if gun.setJammed then gun:setJammed(false) end
	if gun.haveChamber and gun:haveChamber() and gun.getCurrentAmmoCount and gun:getCurrentAmmoCount() >= (gun.getAmmoPerShoot and gun:getAmmoPerShoot() or 1) then
		gun:setRoundChambered(true)
		gun:setCurrentAmmoCount(gun:getCurrentAmmoCount() - (gun.getAmmoPerShoot and gun:getAmmoPerShoot() or 1))
	end
	if syncHandWeaponFields then syncHandWeaponFields(pl, gun) end
	return gun:getCurrentAmmoCount() >= maxAmmo or (gun:haveChamber() and gun:isRoundChambered() and gun:getCurrentAmmoCount() + (gun.getAmmoPerShoot and gun:getAmmoPerShoot() or 1) >= maxAmmo)
end

function GunArm.armAll(pl, items)
	if not pl then return 0 end
	local inv = pl:getInventory()
	local count = 0
	local targets = {}
	if items and #items > 0 then
		for _, id in ipairs(items) do
			local it = inv:getItemWithID(id)
			if it and isFirearm(it) then targets[#targets + 1] = it end
		end
	else
		local all = inv:getItems()
		if all then
			for i = 0, all:size() - 1 do
				local it = all:get(i)
				if it and isFirearm(it) then targets[#targets + 1] = it end
			end
		end
		local worn = pl.getWornItems and pl:getWornItems() or nil
		if worn then
			for i = 0, worn:size() - 1 do
				local it = worn:getItemAt(i)
				if it and isFirearm(it) then targets[#targets + 1] = it end
			end
		end
	end
	for _, gun in ipairs(targets) do
		if GunArm.armGun(pl, gun) then count = count + 1 end
	end
	return count
end

local function sanitizeIds(list)
	local out = {}
	if type(list) ~= "table" then return out end
	for _, id in ipairs(list) do
		local n = tonumber(id)
		if n then out[#out + 1] = math.floor(n) end
		if #out >= 200 then break end
	end
	return out
end

function GunArm.onClientCommand(module, command, player, args)
	if module ~= GunArm.module or not player or not UnwrittenChroniclesRestore.isAdm(player) then return end
	if command == "reload" then
		local id = args and tonumber(args.itemID)
		if not id then return end
		local gun = player:getInventory():getItemWithID(math.floor(id))
		if gun then GunArm.armGun(player, gun) end
	elseif command == "armAll" then
		GunArm.armAll(player, sanitizeIds(args and args.itemIDs))
	end
end

Events.OnClientCommand.Remove(GunArm.onClientCommand)
Events.OnClientCommand.Add(GunArm.onClientCommand)
