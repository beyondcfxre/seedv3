--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('vangelico-heist-gta5')
local CFG = m:CFG()

local heists = Modules.Get('heists-handler-gta5')

local worldEditorMod = Modules.Get('world-editor')

m.GasPostfxName = 'ChopVision'

local contracts = Modules.Get('contracts-gta5')

local CONTRACT <const> = {
    name = i18n('jewelry_store'),
    rating = 3,
    minPlayers = 2,
    payout = function()
        return {
            min = #CFG.CabinetsList * 4 * CFG.RobbedJewelsPrices.robbed_ring,
            max = #CFG.CabinetsList * CFG.RobbedJewelsPrices.robbed_gold_necklace
        }
    end,
    description = "vangelico_heist_contract_desc"
}

if IS_SERVER and contracts and contracts.RegisterEditor then
    contracts.RegisterEditor('vangelico-heist-gta5', CONTRACT)
end

m:OnStart(function()
    m.heist = heists.Heist('vangelico', i18n('jewelry_store'), nil, {
        ['start'] = {
            ped = {
                coords = CFG.StartPedCoords,
                model = `u_m_m_jewelsec_01`,
                scenario = 'WORLD_HUMAN_GUARD_STAND'
            }
        }
    }, CFG.NextLaunchDelayMinutes * 60 * 1000, CFG.MinCopsToStart, nil, CONTRACT, CFG)
end)

local function refreshHeistRequirements()
    if m.heist then
        m.heist.minCopsToStart = not DEV and CFG.MinCopsToStart or 0
        m.heist.nextLaunchDelay = CFG.NextLaunchDelayMinutes * 60 * 1000
    end
end

local function refreshHeistStartPed()
    if not m.heist or not CFG.StartPedCoords then
        return
    end

    m.heist.interactions['start'].ped.coords = CFG.StartPedCoords
    m.heist:emit('interactionsChanged')
end

local function refreshHeistContract()
    if IS_SERVER and m.heist then
        m.heist:RegisterContract(CFG)
    end
end

m:On('settingsInit', function()
    refreshHeistRequirements()
    refreshHeistStartPed()
    refreshHeistContract()
end)

m:On('settingsChanged', function(changed)
    refreshHeistContract()

    if worldEditorMod.HasSettingChanged(changed, 'MinCopsToStart') or worldEditorMod.HasSettingChanged(changed, 'NextLaunchDelayMinutes') then
        refreshHeistRequirements()
    end

    if worldEditorMod.HasSettingChanged(changed, 'StartPedCoords') then
        refreshHeistStartPed()
    end
end)