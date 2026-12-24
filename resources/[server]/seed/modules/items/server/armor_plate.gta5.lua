--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('items')

if not m then
    return
end

local S = m.Server

local CFG = m:CFG()

local SLOP <const> = 2000

local function pending(player)
    return player:GetSession('armorPlate')
end

S.Register(CFG.ArmorPlate.ItemName or 'armor_plate', i18n('armor_plate'), {
    category = 'tool',
    icon = 'armor_plate',
    weight = 1.0
})

m:OnNet('armorPlate:begin', function(playerId, plateInventoryId, kevlarUid)
    local player = SEED.GetPlayer(playerId)

    if not player or not S.CanAct(player) or pending(player) then
        return
    end

    local plate = S.FindItem(player, nil, CFG.ArmorPlate.ItemName or 'armor_plate')
    local kevlar = S.FindItem(player, kevlarUid, 'kevlar')

    if not plate or not kevlar then
        player:Notify(i18n('items_armor_plate_no_kevlar'))
        return
    end

    local current = tonumber(S.GetExtra(kevlar, 'dur')) or 0.0

    if current >= (CFG.ArmorPlate.MaxArmour or 100) then
        player:Notify(i18n('items_armor_plate_full'))
        return
    end

    local recharges = tonumber(S.GetExtra(kevlar, 'rc')) or 0

    if recharges >= (CFG.ArmorPlate.MaxRecharges or 6) then
        player:Notify(i18n('items_armor_plate_spent'))
        return
    end

    player:SetSession('armorPlate', {
        plateUid = plate.uid or plate.uniqueId or plate.id,
        kevlarUid = kevlarUid,
        startedAt = GetGameTimer(),
    })

    m:EmitClient('armorPlate:start', playerId, CFG.ArmorPlate.UseDuration or 5000)
end)

m:OnNet('armorPlate:cancel', function(playerId)
    local player = SEED.GetPlayer(playerId)

    if player then
        player:ClearSession('armorPlate')
    end
end)

m:OnNet('armorPlate:finish', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local work = player and pending(player)

    if not player or not work then
        return
    end

    player:ClearSession('armorPlate')

    if GetGameTimer() - work.startedAt < (CFG.ArmorPlate.UseDuration or 5000) - SLOP then
        return
    end

    local plate = S.FindItem(player, work.plateUid)
    local kevlar = S.FindItem(player, work.kevlarUid, 'kevlar')

    if not plate or not kevlar then
        return
    end

    local plateCount = (CFG.ArmorPlate.PlatesToFull or 3)
    local perPlate = math.ceil((CFG.ArmorPlate.MaxArmour or 100) / math.max(1, plateCount))
    local current = tonumber(S.GetExtra(kevlar, 'dur')) or 0.0
    local recharges = tonumber(S.GetExtra(kevlar, 'rc')) or 0

    local newDur = math.min(CFG.ArmorPlate.MaxArmour or 100, current + perPlate)

    S.Consume(player, plate, 1)
    S.SetExtra(kevlar, 'dur', newDur)
    S.SetExtra(kevlar, 'rc', recharges + 1)
    player:SaveCharacter()

    local left = math.max(0, plateCount - (recharges + 1))

    player:Notify(i18n('items_armor_plate_recharged', left))

    SEED.Emit('armorPlate:installed', player, work.kevlarUid, newDur)
    S.Log(player, 'items.armorPlate.used', '${actor} a rechargé un kevlar', {})
end)
