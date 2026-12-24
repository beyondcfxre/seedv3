--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('moneywashing-gta5')
local CFG = m:CFG()

local eco = Modules.Get('economy')

local ERRORS <const> = {
    [0x1] = 'Vous vous êtes éloigné de la zone de blanchiment, l\'action a été annulée',
    [0x2] = 'Vous n\'avez plus assez d\'argent pour blanchir, il vous faut un minimum de %s',
}

m.isWashing = false
m.activeZone = nil

m:OnNet('startedWashing', function()
    if m.isWashing then return end
    m.isWashing = true

    if m.activeZone then
        m.activeZone:PauseHelp()
    end

    GAME.Notification('Vous avez commencé à blanchir de l\'argent, veuillez patienter...')
end)

m:OnNet('stoppedWashing', function(errCode)
    if not m.isWashing then return end
    m.isWashing = false

    if m.activeZone then
        m.activeZone:ResumeHelp()
    end

    local message = ERRORS[errCode]
    if message then
        GAME.Notification(message:format(eco.SLA(CFG.Slice, eco.AT.MIXED, 'black_cash', true)))
    end
end)