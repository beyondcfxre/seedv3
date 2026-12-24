--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('makeup-gta5')

local worldEditorMod = Modules.Get('world-editor')

local target = Modules.Get('target')

local PublicMakeup = m.PublicMakeup

function PublicMakeup.New(baseNode, coords, blip)
    local self = PublicMakeup:Adopt(baseNode)
    self.coords = coords
    self.blip = blip

    self:Spawn()

    return self
end

function PublicMakeup:Spawn()
    self.zone = target.Circle({ coords = self.coords, radius = 1.0 }, { mode = 'prompt' })

    self.zone:AddOption(i18n('open_makeup_shop')):on('select', function()
        m.OpenMakeupShop(self.zone)
    end)
end

function PublicMakeup:Destroy()
    PublicMakeup.Super.Destroy(self)

    if self.zone then
        self.zone:Destroy()
        self.zone = nil
    end
end

function PublicMakeup.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicMakeup.New(baseNode, clData.coords, blip)
end
