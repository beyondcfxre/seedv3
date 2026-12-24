--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('pets-shop-gta5')
local CFG = m:CFG()

local ERR <const> = {
    GENERIC = 0x1,
    NOT_ENOUGH_MONEY = 0x2,
    TOO_MANY = 0x3,
    INVALID_NAME = 0x4
}

local function pets()
    return Modules.Get('pets-gta5')
end

local function price(petType)
    local eco = Modules.Get('economy')
    local base = tonumber(petType.price) or 0

    return math.floor(eco and eco.SA and eco.SA(base, eco.AT.LIFE_COSTS) or base)
end

local function validName(name)
    return type(name) == 'string' and m.ValidatePetName(name)
end

m:OnNetCb('buyPet', function(playerId, reply, paymentMethod, petUid, name)
    local player = SEED.GetPlayer(playerId)
    local petsMod = pets()
    local petType = petsMod and petsMod.GetPetType(petUid)

    if not player or not player:GetCharacterId() or not petType then
        return reply(ERR.GENERIC)
    end

    if not validName(name) then
        return reply(ERR.INVALID_NAME)
    end

    if petsMod.CountPets(player:GetCharacterId()) >= (CFG.MaxPetsPerCharacter or 5) then
        return reply(ERR.TOO_MANY)
    end

    local cost = price(petType)
    local payment = Modules.Get('payment-gateway-gta5')

    if cost > 0 and not (payment and payment.Charge(player, cost, tonumber(paymentMethod) or 1, { reason = 'pet_purchase' })) then
        return reply(ERR.NOT_ENOUGH_MONEY)
    end

    petsMod.CreatePet(player:GetCharacterId(), petUid, name)
    reply(nil)
end)

m:OnNetCb('namePet', function(playerId, reply, petId, name)
    local player = SEED.GetPlayer(playerId)
    local petsMod = pets()
    local record = player and petsMod and petsMod.GetPet(petId)

    if not record or record.characterId ~= tostring(player:GetCharacterId()) then
        return reply(ERR.GENERIC)
    end

    if not validName(name) then
        return reply(ERR.INVALID_NAME)
    end

    petsMod.SetPetName(petId, name)
    reply(nil)
end)

m:OnNetCb('giveBackPet', function(playerId, reply, petId)
    local player = SEED.GetPlayer(playerId)
    local petsMod = pets()
    local record = player and petsMod and petsMod.GetPet(petId)

    if not record or record.characterId ~= tostring(player:GetCharacterId()) then
        return reply(ERR.GENERIC)
    end

    if record.isDead or record.veterinaryUntil or petsMod.IsPetOut(petId) then
        return reply(ERR.GENERIC)
    end

    local petType = petsMod.GetPetType(record.petType)
    local reward = petType and math.floor(price(petType) * (CFG.PetGiveBackPercentage or 0.15)) or 0

    petsMod.DeletePet(petId)

    if reward > 0 then
        player:AddCurrency('cash', reward, 'pet_give_back')
    end

    reply(nil, reward)
end)

m:OnNetCb('adminGivePet', function(playerId, reply, targetId, petUid, name)
    local player = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(tonumber(targetId) or -1)
    local petsMod = pets()

    if not player or not (player:IsOwner() or player:HasPermission('give_items')) then
        return reply(ERR.GENERIC)
    end

    if not target or not target:GetCharacterId() or not petsMod or not petsMod.GetPetType(petUid) then
        return reply(ERR.GENERIC)
    end

    if not validName(name) then
        return reply(ERR.INVALID_NAME)
    end

    petsMod.CreatePet(target:GetCharacterId(), petUid, name)
    reply(nil)
end)
