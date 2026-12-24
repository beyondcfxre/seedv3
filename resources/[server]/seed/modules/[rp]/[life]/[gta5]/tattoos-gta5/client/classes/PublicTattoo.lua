--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('tattoos-gta5')

local worldEditorMod = Modules.Get('world-editor')

local PublicTattoo = m.PublicTattoo

function PublicTattoo.New(baseNode, coords, blip)
    local self = PublicTattoo:Adopt(baseNode)
    self.coords = coords
    self.blip = blip

    return self
end

worldEditorMod.RegisterInteriorEntry({
    nodeType = 'tattoos',
    label = function()
        return i18n('tattoo_get_tattooed')
    end,
    isBusy = function()
        return m.IsTattooUiOpen()
    end,
    onSelect = function()
        m.OpenTattooUI()
    end
})

function PublicTattoo.FromClientData(clData)
    local baseNode = worldEditorMod.WorldNode.FromClientData(clData)
    local blip = clData.blip and worldEditorMod.WorldBlip.FromClientData(clData.blip) or nil

    return PublicTattoo.New(baseNode, clData.coords, blip)
end
