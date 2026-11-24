require "Dev/ParadiseDev_PvEPolicy"

ParadiseDev = ParadiseDev or {}
ParadiseDev.PvP = ParadiseDev.PvP or {}

function ParadiseDev.PvP.isEnabled()
    local pvp = SandboxVars and SandboxVars.ParadiseZpvp
    return not pvp or pvp.CustomPvP ~= false
end

ParadiseDev.PvP.defaultShotguns = {
    ["Base.Shotgun"] = true, ["Base.Spas12"] = true, ["Base.Spas12Folded"] = true,
    ["Base.ShotgunSemi"] = true, ["Base.Shotgun2"] = true, ["Base.ShotgunSawnoff"] = true,
    ["Base.ShotgunSawnoffNoStock"] = true, ["Base.DoubleBarrelShotgun"] = true,
    ["Base.DoubleBarrelShotgunSawnoff"] = true, ["Base.DoubleBarrelShotgunSawnoffNoStock"] = true,
    ["SpoonEngineerStuff.ScrappyBlunderbuss"] = true, ["Base.AssaultRifleMasterkeyShotgun"] = true,
    ["Base.M2400_Shotgun"] = true,
}

function ParadiseDev.PvP.isProtected(pl)
    return ParadiseDev.PvEPolicy.isProtected(pl)
end

function ParadiseDev.PvP.isHitProtected(char, targ)
    return ParadiseDev.PvEPolicy.isHitProtected(char,targ)
end

function ParadiseDev.PvP.isUnarmed(pl)
    return tostring(WeaponType.getWeaponType(pl)) == "barehand"
end

function ParadiseDev.PvP.isFirearm(wpn)
    local item = wpn and wpn:getScriptItem() or nil
    return item and item:isRanged() or false
end

function ParadiseDev.PvP.getShotguns()
    local pvp = SandboxVars and SandboxVars.ParadiseZpvp
    local list = pvp and pvp.ShotgunList
    if type(list) ~= "string" or list == "" then return ParadiseDev.PvP.defaultShotguns end
    local shotguns = {}
    for fullType in list:gmatch("[^;]+") do shotguns[fullType] = true end
    return shotguns
end

function ParadiseDev.PvP.getWeaponDamage(wpn, pl)
    local pvp = SandboxVars and SandboxVars.ParadiseZpvp or {}
    if ParadiseDev.PvP.isUnarmed(pl) then return 0 end
    wpn = wpn or pl:getPrimaryHandItem()
    if pl.IsInMeleeAttack and pl:IsInMeleeAttack() then
        return tonumber(pvp.MeleePvpDmg) or 10
    end
    if not ParadiseDev.PvP.isFirearm(wpn) then return tonumber(pvp.MeleePvpDmg) or 10 end
    local item = wpn:getScriptItem()
    if item and item.getSwingAnim and item:getSwingAnim() == "Rifle" then
        return ParadiseDev.PvP.getShotguns()[wpn:getFullType()] and (tonumber(pvp.ShotgunPvpDmg) or 25) or (tonumber(pvp.RiflePvpDmg) or 20)
    end
    return tonumber(pvp.PistolPvpDmg) or 15
end

function ParadiseDev.PvP.injure(pl)
    if ParadiseDev.setTrait("ParadiseDev:InjuredPvP", true, pl) then
        pl:addLineChatElement("PvP Injured")
    end
end

function ParadiseDev.PvP.applyDamage(targ, char, wpn, bonus)
    if ParadiseSpecialEvents and ParadiseSpecialEvents.isParticipant and ParadiseSpecialEvents.isParticipant(targ) then return end
    if ParadiseDev.PvP.isHitProtected(char, targ) then return end
    if not ParadiseDev.PvP.isEnabled() then return end
    local pvp = SandboxVars and SandboxVars.ParadiseZpvp or {}
    local md = targ:getModData()
    local lowest = targ:isGodMod() and 1 or 0
    local dmg = ParadiseDev.PvP.getWeaponDamage(wpn, char) + (bonus or 0)
    md.LifePoints = math.max(lowest, (md.LifePoints or 100) - dmg)
    ParadiseDev.Flash.run({ 1, 0, 0 }, tonumber(pvp.HitFlashDecay) or 1.8, 0.4, targ)
    if ParadiseDev.PvP.isFirearm(wpn) and ZombRand(1, 101) <= (tonumber(pvp.PvPInjuryChance) or 0) then ParadiseDev.PvP.injure(targ) end
    if md.LifePoints <= 0 and not pvp.teleportPvpDeath then targ:Kill(char) end
end

function ParadiseDev.PvP.cancelHitReaction(targ)
    if not targ then return end
    targ:setHitReaction("")
    targ:setHitForce(0)
    targ:setVariable("hitpvp", false)
    targ:setVariable("HitReaction", "")
    targ:setVariable("PlayerHitReaction", "")
    targ:setVariable("BumpFall", false)
    targ:setVariable("BumpFallType", "")
end

function ParadiseDev.PvP.onWeaponHit(char, targ, wpn)
    if not char or not targ then return end
    if ParadiseSpecialEvents and ParadiseSpecialEvents.isParticipant and ParadiseSpecialEvents.isParticipant(targ) then
        targ:setAvoidDamage(true)
        ParadiseDev.PvP.cancelHitReaction(targ)
        return
    end
    if instanceof(char, "IsoZombie") or instanceof(targ, "IsoZombie") then
        targ:setAvoidDamage(false)
        return
    end
    if not instanceof(char, "IsoPlayer") or not instanceof(targ, "IsoPlayer") then return end
    local protected = ParadiseDev.PvP.isHitProtected(char, targ)
    if protected then
        targ:setAvoidDamage(true)
        ParadiseDev.PvP.cancelHitReaction(targ)
        return
    end
    if not ParadiseDev.PvP.isEnabled() then
        targ:setAvoidDamage(false)
        return
    end
    targ:setAvoidDamage(true)
    ParadiseDev.PvP.cancelHitReaction(targ)
    if targ ~= getPlayer() then return end
    local pvp = SandboxVars and SandboxVars.ParadiseZpvp or {}
    local bonus = targ:isCriticalHit() and ZombRand(0, (tonumber(pvp.pvpDmgMult) or 0) + 1) or 0
    ParadiseDev.PvP.applyDamage(targ, char, wpn, bonus)
end

Events.OnWeaponHitCharacter.Remove(ParadiseDev.PvP.onWeaponHit)
Events.OnWeaponHitCharacter.Add(ParadiseDev.PvP.onWeaponHit)

