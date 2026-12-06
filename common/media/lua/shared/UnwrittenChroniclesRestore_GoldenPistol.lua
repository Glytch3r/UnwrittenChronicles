UnwrittenChroniclesRestore = UnwrittenChroniclesRestore or {}

UnwrittenChroniclesRestore.goldenPistolType = "Base.Pistol3_gold"
UnwrittenChroniclesRestore.goldenPistolBaseType = "Base.Pistol3"

function UnwrittenChroniclesRestore.isB41()
    return getCore():getGameVersion():getMajor() == 41
end
if UnwrittenChroniclesRestore.isB41() then return end

function UnwrittenChroniclesRestore.addGoldenPistolMounts()
    local itemScrs = ScriptManager.instance:getAllItems()
    for i = 0, itemScrs:size() - 1 do
        local itemScr = itemScrs:get(i)
        local item = instanceItem(itemScr:getFullName())
        if item and instanceof(item, "WeaponPart") then
            local mountOn = item:getMountOn()
            if mountOn:contains(UnwrittenChroniclesRestore.goldenPistolBaseType) and not mountOn:contains(UnwrittenChroniclesRestore.goldenPistolType) then
                local mountTypes = {}
                for j = 0, mountOn:size() - 1 do
                    mountTypes[#mountTypes + 1] = mountOn:get(j)
                end
                mountTypes[#mountTypes + 1] = UnwrittenChroniclesRestore.goldenPistolType
                itemScr:DoParam("MountOn = " .. table.concat(mountTypes, ";"))
            end
        end
    end
end
Events.OnGameBoot.Remove(UnwrittenChroniclesRestore.addGoldenPistolMounts)
Events.OnGameBoot.Add(UnwrittenChroniclesRestore.addGoldenPistolMounts)
