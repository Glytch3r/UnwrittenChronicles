UnwrittenChroniclesZ = UnwrittenChroniclesZ or {}
UnwrittenChroniclesZ.WeaponMounts = UnwrittenChroniclesZ.WeaponMounts or {}

UnwrittenChroniclesZ.WeaponMounts.silencerMounts = {
    { silencer = "Base.ShotgunSilencer", gun = "Base.SPAS12"      },
    { silencer = "Base.45Silencer",      gun = "Base.Pistol3_gold" },
}

function UnwrittenChroniclesZ.WeaponMounts.getItemScript(fullType)
    if not fullType then return nil end
    return ScriptManager.instance:getItem(fullType)
end

function UnwrittenChroniclesZ.WeaponMounts.readMountList(silencerType)
    local list = {}
    local part = instanceItem(silencerType)
    if not part or not part.getMountOn then return list end
    local items = part:getMountOn()
    if items then
        for entry in tostring(items):sub(2, -2):gmatch("([^,]+)") do
            local acc = entry:match("^%s*(.-)%s*$")
            if acc and acc ~= "" then
                table.insert(list, acc)
            end
        end
    end
    return list
end

function UnwrittenChroniclesZ.WeaponMounts.addGunToSilencer(silencerType, gunType)
    local silencerScr = UnwrittenChroniclesZ.WeaponMounts.getItemScript(silencerType)
    local gunScr = UnwrittenChroniclesZ.WeaponMounts.getItemScript(gunType)
    if not silencerScr or not gunScr then return false end

    local gunFull = gunScr:getFullType()
    local current = UnwrittenChroniclesZ.WeaponMounts.readMountList(silencerType)
    for _, mounted in ipairs(current) do
        if mounted == gunFull then return false end
    end

    table.insert(current, gunFull)
    silencerScr:DoParam("MountOn = " .. table.concat(current, ";"))
    if getCore():getDebug() and isAdmin() then
        print("UC WeaponMounts: " .. tostring(silencerType) .. " -> " .. tostring(gunFull))
    end
    return true
end

function UnwrittenChroniclesZ.WeaponMounts.applySilencerMounts()
    for _, pair in ipairs(UnwrittenChroniclesZ.WeaponMounts.silencerMounts) do
        UnwrittenChroniclesZ.WeaponMounts.addGunToSilencer(pair.silencer, pair.gun)
    end
end
Events.OnInitGlobalModData.Remove(UnwrittenChroniclesZ.WeaponMounts.applySilencerMounts)
Events.OnInitGlobalModData.Add(UnwrittenChroniclesZ.WeaponMounts.applySilencerMounts)

function UnwrittenChroniclesZ.WeaponMounts.safeAttach(pl, weapon, part)
    if not pl or not weapon or not part then return false end
    if not weapon.attachWeaponPart or not part.canAttach or not part.getPartType then return false end
    if not part:canAttach(pl, weapon) then return false end
    local slotType = part:getPartType()
    if weapon.getWeaponPart and weapon:getWeaponPart(slotType) then return false end
    weapon:attachWeaponPart(pl, part)
    return true
end

function UnwrittenChroniclesZ.WeaponMounts.safeDetach(pl, weapon, part)
    if not pl or not weapon or not part then return false end
    if not weapon.detachWeaponPart then return false end
    weapon:detachWeaponPart(pl, part)
    return true
end
