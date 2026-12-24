--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm("drugs-selling-gta5")

local CFG <const> = m:CFG()

local function isPlayerMessage(baseType)
	return
		baseType == m.MessageType.PLAYER_ACCEPT or
		baseType == m.MessageType.PLAYER_COUNTER_OFFER or
		baseType == m.MessageType.PLAYER_REFUSAL
end

local function generateMessageContent(baseType, message)
	if not m.TranslationKeys[baseType] then
		return "undefined"
	end

	if
		baseType == m.MessageType.BULK_CUSTOMER_DEAL or
		baseType == m.MessageType.CUSTOMER_DEAL or
		baseType == m.MessageType.PLAYER_COUNTER_OFFER
	then
		local drug = not CHECK_SERVER(eServerType.HURRICANE)
			and (message.dealDrug:find("^[aeiouyAEIOUY]") and i18n("drugs_selling_drug_of_vowel", message.dealDrug) or i18n("drugs_selling_drug_of", message.dealDrug))
			or i18n("drugs_selling_drug_of", message.dealDrug)

		return i18n(message.type,  message.dealAmount, drug, message.dealPrice)
	end

	if baseType == m.MessageType.CUSTOMER_ACCEPT or baseType == m.MessageType.CUSTOMER_COUNTER_ACCEPT then
		local streetHash = GAME.GetStreetNameAtCoord(vec3(message.gps.x, message.gps.y, message.gps.z))
		local streetName = GAME.GetStreetNameFromHashKey(streetHash) or i18n("drugs_selling_unknown_street")
		return i18n(message.type, i18n("drugs_selling_wait_time"), streetName)
	end

	return i18n(message.type)
end

local function isMessageDeal(baseType)
	return baseType == m.MessageType.BULK_CUSTOMER_DEAL or baseType == m.MessageType.CUSTOMER_DEAL
end

function m.PatchMessage(message)

	local baseType = message.type:sub(1, -3)
	message.isIncoming = not isPlayerMessage(baseType)
	message.content = generateMessageContent(baseType, message)
	message.isDeal = isMessageDeal(baseType)

	if message.gps then
		message.gps = {
			x = message.gps.x,
			y = message.gps.y,
		}
	end

	return message
end
