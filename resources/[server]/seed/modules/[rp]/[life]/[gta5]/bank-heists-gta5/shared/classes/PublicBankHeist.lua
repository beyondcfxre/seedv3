--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('bank-heists-gta5')

local worldEditorMod = Modules.Get('world-editor')

local heists = Modules.Get('heists-handler-gta5')

local PublicBankHeist = Class.Define('PublicBankHeist', { extends = worldEditorMod.WorldNode, manual = true })

function PublicBankHeist.GetEditorFields()
    return {
        { name = 'label', label = 'editor_label_heist_name', type = 'string', optional = true },
        { name = 'startPedCoords', label = 'editor_label_starting_npc', type = 'vector4' },
        { name = 'cardCoords', label = 'editor_label_card_position', type = 'vector3' },
        { name = 'grabCoords', label = 'editor_label_pickup_position', type = 'vector3' },
        { name = 'cashCoords', label = 'editor_label_cash_position', type = 'vector4' },
        { name = 'doorModel', label = 'editor_label_door_model', type = 'objectModel' },
        { name = 'doorCoords', label = 'editor_label_door_position', type = 'vector3' },
        { name = 'rewardMin', label = 'editor_label_min_reward', type = 'number', min = 0 },
        { name = 'rewardMax', label = 'editor_label_max_reward', type = 'number', min = 0 },
    }
end

function PublicBankHeist.GetEditorProperties()
    return {
        label = i18n('node_type_bank_heists_label'),
        icon = 'account_balance',
        description = i18n('node_type_bank_heists_description')
    }
end

function PublicBankHeist:GetHeistId()
    return 'bank_heist_' .. self.id
end

local contracts = Modules.Get('contracts-gta5')

local ITEMS_NEEDED <const> = {
    { 'bank_vault_card', 1 }
}

local CONTRACT <const> = {
    group = "bank_heist",
    name = i18n("bank_heist"),
    rating = 4,
    minPlayers = 3,
    items = ITEMS_NEEDED,
    description = "bank_heists_contract_desc"
}

if IS_SERVER and contracts and contracts.RegisterEditor then
    contracts.RegisterEditor('bank-heists-gta5', CONTRACT)
end

function PublicBankHeist:RegisterHeist()
    local CFG = m:CFG()
    local contract = table.clone(CONTRACT)

    contract.adminCoords = function() return self.startPedCoords end
    contract.payout = function() return { min = self.rewardMin, max = self.rewardMax } end

    self.heist = heists.Heist(self:GetHeistId(), self.label or i18n('bank_heist'), nil, {
        ['start'] = {
            ped = {
                coords = self.startPedCoords,
                model = `s_m_m_prisguard_01`,
                scenario = 'WORLD_HUMAN_GUARD_STAND'
            }
        }
    }, CFG.NextLaunchDelayMinutes * 60 * 1000, CFG.MinCopsToStart, ITEMS_NEEDED, contract, CFG)

    return self.heist
end

m.PublicBankHeist = PublicBankHeist
worldEditorMod.RegisterNodeType('bank-heists', PublicBankHeist)
