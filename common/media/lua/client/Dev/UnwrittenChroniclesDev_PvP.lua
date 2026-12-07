require "Dev/UnwrittenChroniclesDev_PvEPolicy"

UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.PvP = UnwrittenChroniclesDev.PvP or {}

function UnwrittenChroniclesDev.PvP.isEnabled()
    local pvp = SandboxVars and SandboxVars.UnwrittenChroniclesZpvp
    return not pvp or pvp.CustomPvP ~= false
end

UnwrittenChroniclesDev.PvP.defaultShotguns = {
    ["Base.Shotgun"] = true, ["Base.Spas12"] = true, ["Base.Spas12Folded"] = true,
    ["Base.ShotgunSemi"] = true, ["Base.Shotgun2"] = true, ["Base.ShotgunSawnoff"] = true,
    ["Base.ShotgunSawnoffNoStock"] = true, ["Base.DoubleBarrelShotgun"] = true,
    ["Base.DoubleBarrelShotgunSawnoff"] = true, ["Base.DoubleBarrelShotgunSawnoffNoStock"] = true,
    ["SpoonEngineerStuff.ScrappyBlunderbuss"] = true, ["Base.AssaultRifleMasterkeyShotgun"] = true,
    ["Base.M2400_Shotgun"] = true,
}

function UnwrittenChroniclesDev.PvP.isProtected(pl)
    local policy = UnwrittenChroniclesDev.PvEPolicy
    return policy and policy.isProtected and policy.isProtected(pl) or false
end

function UnwrittenChroniclesDev.PvP.isHitProtected(char, targ)
    local policy = UnwrittenChroniclesDev.PvEPolicy
    return policy and policy.isHitProtected and policy.isHitProtected(char, targ) or false
end

function UnwrittenChroniclesDev.PvP.isUnarmed(pl)
    if not pl or not WeaponType or not WeaponType.getWeaponType then return true end
    return tostring(WeaponType.getWeaponType(pl)) == "barehand"
end

function UnwrittenChroniclesDev.PvP.isFirearm(wpn)
    local item = wpn and wpn:getScriptItem() or nil
    return item and item:isRanged() or false
end

function UnwrittenChroniclesDev.PvP.getShotguns()
    local pvp = SandboxVars and SandboxVars.UnwrittenChroniclesZpvp
    local list = pvp and pvp.ShotgunList
    if type(list) ~= "string" or list == "" then return UnwrittenChroniclesDev.PvP.defaultShotguns end
    local shotguns = {}
    for fullType in list:gmatch("[^;]+") do shotguns[fullType] = true end
    return shotguns
end

function UnwrittenChroniclesDev.PvP.getWeaponDamage(wpn, pl)
    local pvp = SandboxVars and SandboxVars.UnwrittenChroniclesZpvp or {}
    if UnwrittenChroniclesDev.PvP.isUnarmed(pl) then return 0 end
    wpn = wpn or (pl and pl.getPrimaryHandItem and pl:getPrimaryHandItem() or nil)
    if not wpn then return tonumber(pvp.MeleePvpDmg) or 10 end
    if pl.IsInMeleeAttack and pl:IsInMeleeAttack() then
        return tonumber(pvp.MeleePvpDmg) or 10
    end
    if not UnwrittenChroniclesDev.PvP.isFirearm(wpn) then return tonumber(pvp.MeleePvpDmg) or 10 end
    local item = wpn:getScriptItem()
    if item and item.getSwingAnim and item:getSwingAnim() == "Rifle" then
        return UnwrittenChroniclesDev.PvP.getShotguns()[wpn:getFullType()] and (tonumber(pvp.ShotgunPvpDmg) or 25) or (tonumber(pvp.RiflePvpDmg) or 20)
    end
    return tonumber(pvp.PistolPvpDmg) or 15
end

function UnwrittenChroniclesDev.PvP.injure(pl)
    if UnwrittenChroniclesDev.setTrait("UnwrittenChroniclesDev:InjuredPvP", true, pl) then
        pl:addLineChatElement("PvP Injured")
    end
end

function UnwrittenChroniclesDev.PvP.applyDamage(targ, char, wpn, bonus)
    if UnwrittenChroniclesSpecialEvents and UnwrittenChroniclesSpecialEvents.isParticipant and UnwrittenChroniclesSpecialEvents.isParticipant(targ) then return end
    if UnwrittenChroniclesDev.PvP.isHitProtected(char, targ) then return end
    if not UnwrittenChroniclesDev.PvP.isEnabled() then return end
    local pvp = SandboxVars and SandboxVars.UnwrittenChroniclesZpvp or {}
    local md = targ:getModData()
    local lowest = targ:isGodMod() and 1 or 0
    local dmg = UnwrittenChroniclesDev.PvP.getWeaponDamage(wpn, char) + (bonus or 0)
    md.LifePoints = math.max(lowest, (md.LifePoints or 100) - dmg)
    if UnwrittenChroniclesDev.Flash and UnwrittenChroniclesDev.Flash.run then UnwrittenChroniclesDev.Flash.run({ 1, 0, 0 }, tonumber(pvp.HitFlashDecay) or 1.8, 0.4, targ) end
    if UnwrittenChroniclesDev.PvP.isFirearm(wpn) and ZombRand(1, 101) <= (tonumber(pvp.PvPInjuryChance) or 0) then UnwrittenChroniclesDev.PvP.injure(targ) end
    if md.LifePoints <= 0 and not pvp.teleportPvpDeath then targ:Kill(char) end
end

function UnwrittenChroniclesDev.PvP.cancelHitReaction(targ)
    if not targ then return end
    targ:setHitReaction("")
    targ:setHitForce(0)
    targ:setVariable("hitpvp", false)
    targ:setVariable("HitReaction", "")
    targ:setVariable("PlayerHitReaction", "")
    targ:setVariable("BumpFall", false)
    targ:setVariable("BumpFallType", "")
end

function UnwrittenChroniclesDev.PvP.onWeaponHit(char, targ, wpn)
    if not char or not targ then return end
    if UnwrittenChroniclesSpecialEvents and UnwrittenChroniclesSpecialEvents.isParticipant and UnwrittenChroniclesSpecialEvents.isParticipant(targ) then
        targ:setAvoidDamage(true)
        UnwrittenChroniclesDev.PvP.cancelHitReaction(targ)
        return
    end
    if instanceof(char, "IsoZombie") or instanceof(targ, "IsoZombie") then
        targ:setAvoidDamage(false)
        return
    end
    if not instanceof(char, "IsoPlayer") or not instanceof(targ, "IsoPlayer") then return end
    local protected = UnwrittenChroniclesDev.PvP.isHitProtected(char, targ)
    if protected then
        targ:setAvoidDamage(true)
        UnwrittenChroniclesDev.PvP.cancelHitReaction(targ)
        return
    end
    if not UnwrittenChroniclesDev.PvP.isEnabled() then
        targ:setAvoidDamage(false)
        return
    end
    targ:setAvoidDamage(true)
    UnwrittenChroniclesDev.PvP.cancelHitReaction(targ)
    if targ ~= getPlayer() then return end
    local pvp = SandboxVars and SandboxVars.UnwrittenChroniclesZpvp or {}
    local bonus = targ:isCriticalHit() and ZombRand(0, (tonumber(pvp.pvpDmgMult) or 0) + 1) or 0
    UnwrittenChroniclesDev.PvP.applyDamage(targ, char, wpn, bonus)
end

Events.OnWeaponHitCharacter.Remove(UnwrittenChroniclesDev.PvP.onWeaponHit)
Events.OnWeaponHitCharacter.Add(UnwrittenChroniclesDev.PvP.onWeaponHit)

