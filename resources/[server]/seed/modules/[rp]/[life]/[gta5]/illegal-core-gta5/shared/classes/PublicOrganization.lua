--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('illegal-core-gta5')

local worldEditorMod = Modules.Get('world-editor')

local colours = Modules.Get('colours')

local CFG = m:CFG()

local function getFactionOptions()
    local factionOptions = {}
    for i = 1, #CFG.Factions do
        local faction = CFG.Factions[i]
        factionOptions[#factionOptions + 1] = { label = faction.label, value = faction.id }
    end
    return factionOptions
end

local function getColourOptions()
    local colourOptions = {}
    for _, colourIndex in pairs(colours.GetAvailableColoursAsArray()) do
        local colour = colours.GetColour(colourIndex)
        if colour then
            colourOptions[#colourOptions + 1] = { label = colour.label, value = colourIndex }
        end
    end
    return colourOptions
end

local PublicOrganization = Class.Define('PublicOrganization', {
    extends = worldEditorMod.WorldNode,
    manual = true,
    metatable = IS_SERVER and {
        __index = function(self, key)
            return m.PublicOrganization.Index(self, key)
        end
    } or nil
})

function PublicOrganization.GetEditorFields()
    local fields = {
        { name = 'orgLabel', label = 'editor_label_organization_name', type = 'string' },
        { name = 'capacity', label = 'editor_label_initial_capacity_crews', type = 'number', min = 0 },
        { name = 'faction', label = 'editor_label_organization_faction', type = 'string', options = getFactionOptions() },
        { name = 'colourIndex', label = 'editor_label_organization_color', type = 'number', options = getColourOptions() },
        { name = 'crest', label = 'editor_label_organization_crest', type = 'string', optional = true },
        { name = 'crewTag', label = 'editor_label_default_tag', type = 'string', optional = true },
        { name = 'recruiterModel', label = 'editor_label_recruiter_model', type = 'pedModel' },
    }

    for i = 1, #CFG.Positions do
        local positionCfg = CFG.Positions[i]
        fields[#fields + 1] = {
            name = positionCfg.id,
            label = ('Position - %s'):format(positionCfg.label),
            type = 'vector4',
            optional = not positionCfg.isMandatory,
        }
    end

    return fields
end

function PublicOrganization.GetEditorProperties()
    return {
        label = i18n('organization'),
        icon = 'groups',
        description = i18n('node_type_organizations_description')
    }
end

m.PublicOrganization = PublicOrganization
worldEditorMod.RegisterNodeType('organizations', PublicOrganization, { serverOnly = true })
