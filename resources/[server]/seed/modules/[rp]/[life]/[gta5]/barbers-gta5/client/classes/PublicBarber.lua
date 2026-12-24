--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('barbers-gta5')

local worldEditorMod = Modules.Get('world-editor')

local target = Modules.Get('target')

local PublicBarber = m.PublicBarber

function PublicBarber.New(baseNode, coords, blip)
    local self = PublicBarber:Adopt(baseNode)
    self.coords = coords
    self.blip = blip

    self:Spawn()

    return self
end

function PublicBarber:Spawn()
    self.zone = target.Circle({ coords = self.coords - vec3(0, 0, 0.90), radius = 1.0 }, { mode = 'prompt' })

    self.zone:AddOption(i18n('access_to_barber')):on('select', function()
        m.OpenBarberUI(self.zone)
    end)
end

function PublicBarber:Destroy()
    PublicBarber.Super.Destroy(self)

    if self.zone then
        self.zone:Destroy()
        self.zone = nil
    end
end

function PublicBarber.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicBarber.New(baseNode, clData.coords, blip)
end
