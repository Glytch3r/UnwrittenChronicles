-- Player-only, per-hit protection on both client and server.
require "Dev/UnwrittenChroniclesDev_PvEPolicy"
UnwrittenChroniclesDev = UnwrittenChroniclesDev or {}
UnwrittenChroniclesDev.PvE = UnwrittenChroniclesDev.PvE or {}
function UnwrittenChroniclesDev.PvE.onWeaponHit(atkr, targ, wpn, dmg)
    if not atkr or not targ then return end
    if UnwrittenChroniclesSpecialEvents and UnwrittenChroniclesSpecialEvents.isParticipant and UnwrittenChroniclesSpecialEvents.isParticipant(targ) then
        targ:setAvoidDamage(true)
        return
    end
    if not instanceof(atkr, "IsoPlayer") or not instanceof(targ, "IsoPlayer") then return end
    local policy = UnwrittenChroniclesDev.PvEPolicy
    if policy and policy.isHitProtected and policy.isHitProtected(atkr, targ) then
        targ:setAvoidDamage(true)
    end
end
Events.OnWeaponHitCharacter.Remove(UnwrittenChroniclesDev.PvE.onWeaponHit)
Events.OnWeaponHitCharacter.Add(UnwrittenChroniclesDev.PvE.onWeaponHit)
