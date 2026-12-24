--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('pacific-bank-heist-gta5')
local CFG = m:CFG()

local heists = Modules.Get('heists-handler-gta5')

local contracts = Modules.Get('contracts-gta5')

local ITEMS_NEEDED <const> = {
    { 'bank_thermal_charge', 4 },
    { 'bank_hacking_kit', 1 }
}

local CONTRACT <const> = {
    name = 'Pacific Bank',
    rating = 5,
    minPlayers = 4,
    items = ITEMS_NEEDED,
    payout = function() return { min = #CFG.Trolleys * CFG.TrolleyCashReward.min, max = #CFG.Trolleys * CFG.TrolleyCashReward.max } end,
    description = "pacific_heist_contract_desc"
}

if IS_SERVER and contracts and contracts.RegisterEditor then
    contracts.RegisterEditor('pacific-bank-heist-gta5', CONTRACT)
end

m:OnStart(function()
    m.heist = heists.Heist('pacific-bank', 'Pacific Bank', nil, {
        ['start'] = {
            ped = {
                coords = CFG.StartPedCoords,
                model = `s_m_m_prisguard_01`,
                scenario = 'WORLD_HUMAN_GUARD_STAND'
            }
        }
    }, CFG.NextLaunchDelayMinutes * 60 * 1000, CFG.MinCopsToStart, ITEMS_NEEDED, CONTRACT, CFG)
end)

local function refreshHeistSettings()
    if not m.heist then
        return
    end

    m.heist.minCopsToStart = not DEV and CFG.MinCopsToStart or 0
    m.heist.nextLaunchDelay = CFG.NextLaunchDelayMinutes * 60 * 1000
    m.heist.interactions['start'].ped.coords = CFG.StartPedCoords

    if IS_SERVER then
        m.heist:RegisterContract(CFG)
    end
end

m:On('settingsInit', refreshHeistSettings)
m:On('settingsChanged', refreshHeistSettings)