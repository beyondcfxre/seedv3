--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("drugs-selling-gta5")

local CFG <const> = m:CFG()

function m.ShuffleInPlace(_table)
    for i = #_table, 2, -1 do
        local j = math.random(i)
        _table[i], _table[j] = _table[j], _table[i]
    end
end

function m.GetRandomElement(_table)
    return _table[math.random(1, #_table)]
end

function m.GetObjectKeysInRandomOrder(_table)
    local keys = {}
	for key in pairs(_table) do
		keys[#keys + 1] = key
	end

	m.ShuffleInPlace(keys)
    return keys
end

function m.GenerateName(isMale)
    local firstName = isMale and m.GetRandomElement(CFG.customerNames.maleNames) or m.GetRandomElement(CFG.customerNames.femaleNames)
    local lastName = m.GetRandomElement(CFG.customerNames.lastNames)
    return ("%s %s"):format(firstName, lastName);
end

function m.GetRelativeCoords(pos, heading, offset)
    heading = heading * (math.pi / 180);
    local relativeX = offset.x * math.cos(heading) - offset.y * math.sin(heading);
    local relativeY = offset.x * math.sin(heading) + offset.y * math.cos(heading);
    return vector4(pos.x + relativeX, pos.y + relativeY, pos.z + offset.z, heading);
end

function m.CreateRandomSelector(array)
    local indices = {}
    for i = 1, #array do
        indices[i] = i
    end

    for i = #indices, 2, -1 do
        local j = math.random(i)
        indices[i], indices[j] = indices[j], indices[i]
    end

    local current = 1

    return function()
        if current > #indices then
            return nil
        end

        local value = array[indices[current]]
        current = current + 1
        return value
    end
end

m.MessageType = {
    CUSTOMER_ADHESION = "drug_cs_adhesion",
    CUSTOMER_DEAL = "drug_cs_deal",
    CUSTOMER_ACCEPT = "drug_cs_accept",
    CUSTOMER_REFUSAL = "drug_cs_refus",
    CUSTOMER_CANCELED = "drug_cs_canceled",
    CUSTOMER_REMOVAL = "drug_cs_removal",
    CUSTOMER_REFUSAL_RESPONSE = "drug_cs_refus_res",
    CUSTOMER_COUNTER_REFUSAL = "drug_cs_ct_refus",
    CUSTOMER_COUNTER_ACCEPT = "drug_cs_ct_accept",
    CUSTOMER_BYE = "drug_cs_bye",

    BULK_CUSTOMER_NOTICE = "drug_bcs_notice",
    BULK_CUSTOMER_DEAL = "drug_bcs_deal",

    PLAYER_ACCEPT = "drug_pl_accept",
    PLAYER_REFUSAL = "drug_pl_refus",
    PLAYER_COUNTER_OFFER = "drug_ct_offer",

    COPS_HERE = "drug_cops_here"
}

m.TranslationKeys = {
    [m.MessageType.CUSTOMER_ADHESION] = 6,
    [m.MessageType.CUSTOMER_DEAL] = 4,
    [m.MessageType.CUSTOMER_ACCEPT] = 6,
    [m.MessageType.CUSTOMER_REFUSAL] = 4,
    [m.MessageType.CUSTOMER_CANCELED] = 4,
    [m.MessageType.CUSTOMER_REMOVAL] = 4,
    [m.MessageType.CUSTOMER_REFUSAL_RESPONSE] = 6,
    [m.MessageType.CUSTOMER_COUNTER_REFUSAL] = 6,
    [m.MessageType.CUSTOMER_COUNTER_ACCEPT] = 6,
    [m.MessageType.CUSTOMER_BYE] = 3,

    [m.MessageType.BULK_CUSTOMER_NOTICE] = 2,
    [m.MessageType.BULK_CUSTOMER_DEAL] = 2,

    [m.MessageType.PLAYER_ACCEPT] = 6,
    [m.MessageType.PLAYER_REFUSAL] = 6,
    [m.MessageType.PLAYER_COUNTER_OFFER] = 6,

    [m.MessageType.COPS_HERE] = 3
}
