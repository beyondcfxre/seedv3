--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local gameBuild = GetGameBuildNumber()

AddEventHandler("gameEventTriggered", function(name, args)
    if name == "CEventNetworkEntityDamage" then
        local stackData = SEED.StackData.New(args)

        local victimId, damagerId = stackData:Read(2)
        local damage = stackData:ReadFloat()

        if gameBuild >= 2060 then stackData:Skip() end
        if gameBuild >= 2189 then stackData:Skip() end

        local victimDestroyed = stackData:ReadBool()
        local weaponUsed = stackData:Read()
        local victimSpeed = stackData:ReadFloat()
        local damagerSpeed = stackData:ReadFloat()
        local isResponsibleForCollision = stackData:ReadBool()
        local isHeadshot = stackData:ReadBool()
        local isWithMeleeWeapon = stackData:ReadBool()
        local hitMaterial = stackData:Read()

        if damagerId == PlayerPedId() and victimId ~= damagerId then
            SEED.Emit("playerDealtDamage", {
                victimId = victimId,
                victimDestroyed = victimDestroyed,
                weaponUsed = weaponUsed,
                isHeadshot = isHeadshot
            })
        end

        local isVehicle = IsEntityAVehicle(victimId)
        if isVehicle then
            if CPlayer().Vehicle ~= victimId then return end

            SEED.Emit('vehicleTookDamage', {
                vehicle = victimId,
                damagerId = damagerId,
                damage = damage,
                victimDestroyed = victimDestroyed,
                weaponUsed = weaponUsed,
                victimSpeed = victimSpeed,
                damagerSpeed = damagerSpeed,
                isResponsibleForCollision = isResponsibleForCollision,
                isHeadshot = isHeadshot,
                isWithMeleeWeapon = isWithMeleeWeapon,
                hitMaterial = hitMaterial
            })
        end

        if PlayerPedId() ~= victimId then return end
        if damagerId == victimId then damagerId = -1 end

        SEED.Emit('playerTookDamage', {
            damagerId = damagerId,
            damage = damage,
            victimDestroyed = victimDestroyed,
            weaponUsed = weaponUsed,
            victimSpeed = victimSpeed,
            damagerSpeed = damagerSpeed,
            isResponsibleForCollision = isResponsibleForCollision,
            isHeadshot = isHeadshot,
            isWithMeleeWeapon = isWithMeleeWeapon,
            hitMaterial = hitMaterial
        })
    end
end)
