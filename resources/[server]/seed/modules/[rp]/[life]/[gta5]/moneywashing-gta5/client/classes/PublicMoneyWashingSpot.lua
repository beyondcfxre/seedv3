--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('moneywashing-gta5')

local worldEditorMod = Modules.Get('world-editor')

local target = Modules.Get('target')

local PublicMoneyWashingSpot = m.PublicMoneyWashingSpot

function PublicMoneyWashingSpot.New(baseNode, coords)
    local self = PublicMoneyWashingSpot:Adopt(baseNode)
    self.coords = coords
    self:Spawn()
    return self
end

function PublicMoneyWashingSpot:Spawn()
    self.zone = target.Circle({ coords = self.coords, radius = 1.0 }, { mode = 'prompt' })
    m.activeZone = self.zone

    self.zone:AddOption(i18n('access_moneywash')):on('select', function()
        if m.isWashing then return end
        m:EmitServer('startWashing')
    end)

    self.zone:on('exited', function()
        if not m.isWashing then return end
        m.isWashing = false
        self.zone:ResumeHelp()
        m:EmitServer('stopWashing')
        GAME.Notification('Vous avez arrêté de blanchir de l\'argent')
    end)
end

function PublicMoneyWashingSpot:Destroy()
    PublicMoneyWashingSpot.Super.Destroy(self)

    if self.zone then
        if m.activeZone == self.zone then
            m.activeZone = nil
        end

        self.zone:Destroy()
        self.zone = nil
    end
end

function PublicMoneyWashingSpot.ShouldDisplay(clData)
    return clData.coords ~= nil
end

function PublicMoneyWashingSpot.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)

    return PublicMoneyWashingSpot.New(
        baseNode,
        clData.coords and vector3(clData.coords.x, clData.coords.y, clData.coords.z) or nil
    )
end
