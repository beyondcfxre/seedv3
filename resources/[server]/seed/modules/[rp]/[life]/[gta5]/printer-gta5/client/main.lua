--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("printer-gta5")
local CFG = m:CFG()

local inventory = Modules.Get('inventory')

local ui = Modules.Get("ui")

local emotes = Modules.Get('emotes-gta5')

local target = Modules.Get("target")

m:OnStart(function()
	target.Model(CFG.PrinterModels, { distance = 2.0 }):AddOption("Utiliser", "printer"):on('select', function()
		local personalInventory = CPlayer.GetCharacterInventory()
		if not personalInventory then
			return
		end

		if not personalInventory:HasItem(CFG.RequiredItem) then
			GAME.Notification('~r~Action impossible~s~ : Il vous faut du papier à imprimer !')
			return
		end

		local urlBox = SEED.Classes.InputBox("Url de l'image", { type = "text" })
		urlBox:on("confirmed", function(url)
			urlBox:Close()

			local item = personalInventory:GetItem(CFG.RequiredItem)
			if not item then
				return
			end

			local amountBox = SEED.Classes.InputBox(("Quantité (max %s)"):format(item.amount), { type = "number" })
			amountBox:on("confirmed", function(amount)
				m:EmitServer("printImage", url, amount)
				amountBox:Close()
			end)
		end)
	end)
end)

ui:On('ready', function()
	ui.vueUi:on('message', function(data, cb)
		if data.action ~= "printer_close" then
			return
		end

		ui.vueUi:SendMessage({
			action = "printer_setInterfaceData",
			interfaceId = 'printer',
			data = { visible = false }
		})
		ui.vueUi:Unfocus()

		emotes.CancelEmote()

		cb("ok")
	end)
end)

m:OnNet("openPaper", function(url, text)
	if not ui.vueUi then
		return
	end

	inventory.CloseInventory()

	ui.vueUi:Focus(true, false)

	ui.vueUi:SendMessage({
		action = "printer_setInterfaceData",
		interfaceId = 'printer',
		name = 'Printer',
		data = {
			visible = true,
			url = url,
			text = text,
		}
	})

	local mapEmote = emotes.GetEmote('map2')

	if mapEmote then
		emotes.PlayEmote(CPlayer().Ped, mapEmote, 'map2')
	end
end)
