--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('basic')
local cfg = s:Get('cfg')

local inventory = Modules.Get('inventory')

local clothesShops = Modules.Get('clothes-shops-gta5')

local function OpenCloakroomMenu(job, zone, zoneId)
	if not clothesShops then
		return
	end

	zone:PauseHelp()

	clothesShops.OpenJobWardrobe({ id = job.id, name = job.name }, 'outfits', function()
		zone:ResumeHelp()
	end)
end

s:Def('OpenCloakroomMenu', OpenCloakroomMenu)

local function OpenStockInventory(job, zone, zoneId, closedCb)
	m:EmitServer('openedStock', job.id)

	inventory.OpenInventory({
		target = {
			id = job.inventoryId,
			name = ('Coffre - %s'):format(job.name)
		},
		hooks = {
			['removeTargetItem'] = function(data, cb)
				m:EmitServer('getStockItem', job.id, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
				cb()
			end,
			['addTargetItem'] = function(data, cb)
				m:EmitServer('putStockItem', job.id, data.name, data.amount, data.uniqueId, data.toSlot, data.fromSlot)
				cb()
			end,
			['dropTargetItem'] = function(data, cb)
				m:EmitServer('dropStockItem', job.id, data.name, data.amount, data.uniqueId, data.fromSlot)
				cb()
			end,
			['pickupToTarget'] = function(data, cb)
				m:EmitServer('putStockLoot', job.id, data.lootId, data.toSlot)
				cb()
			end,
			['closed'] = function()
				m:EmitServer('closedStock', job.id)
				if closedCb then closedCb() end
			end
		}
	})
end

s:Def('OpenStockInventory', OpenStockInventory)

local function OpenStockMenu(job, zone, zoneId)
	zone:PauseHelp()

	m.CallSchemaDefinition('OpenStockInventory', job, zone, zoneId, function()
		zone:ResumeHelp()
	end)
end

s:Def('OpenStockMenu', OpenStockMenu)

local function OpenJobActionsMenu(job, menu)
	local jobActionsMenu <const> = menu or SEED.Classes.xMenu("job_actions", i18nU('actions_menu'), i18n('available_actions'))

    if not menu then
        jobActionsMenu:Show(not jobActionsMenu:IsVisible(true), false)
    end
end

s:Def('OpenJobActionsMenu', OpenJobActionsMenu)