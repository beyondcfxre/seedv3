--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('bar')

local worldEditorMod = Modules.Get('world-editor')

local PublicPoledancePole = Class.Define('PublicPoledancePole', { extends = worldEditorMod.WorldNode, manual = true })

PublicPoledancePole.DEFAULT_DANCER_MODEL = 's_f_y_stripper_01'

function PublicPoledancePole.ReadDancerPromptDistance(value)
    value = tonumber(value)
    return value and value > 0 and value or nil
end

function PublicPoledancePole:GetDancerPromptDistance()
    return self.dancerPromptDistance or tonumber(s:Get('cfg').dancerPromptDistance) or 0.0
end

function PublicPoledancePole.GetStageLevelDance(level)
    local dances = s:Get('cfg').dancers.danceDicts
    return dances[(level - 1) % #dances + 1]
end

function PublicPoledancePole.GetStageLevelUp(level)
    local levelUps = s:Get('cfg').dancers.levelUps
    if level < 2 or #levelUps == 0 then
        return nil
    end

    return levelUps[(level - 2) % #levelUps + 1]
end

function PublicPoledancePole.GetEditorFields()
    return {
        {
            name = 'coords',
            label = 'editor_label_bar_position',
            type = 'vector3',
        },
        {
            name = 'dancer',
            label = 'editor_label_pole_dancer',
            help = 'editor_help_pole_dancer',
            type = 'boolean',
            optional = true,
            default = false,
        },
        {
            name = 'dancerModel',
            label = 'editor_label_pole_dancer_model',
            type = 'pedModel',
            optional = true,
            default = PublicPoledancePole.DEFAULT_DANCER_MODEL,
        },
        {
            name = 'bar',
            label = 'editor_label_pole_bar',
            help = 'editor_help_pole_bar',
            type = 'job',
            optional = true,
        },
        {
            name = 'dancerPromptDistance',
            label = 'editor_label_pole_dancer_prompt_distance',
            help = 'editor_help_pole_dancer_prompt_distance',
            type = 'number',
            optional = true,
            min = 1,
            max = 10,
        },
    }
end

function PublicPoledancePole.GetEditorProperties()
    return {
        label = i18n('node_type_poledance_poles_label'),
        icon = 'nightlife',
        description = i18n('node_type_poledance_poles_description')
    }
end

s.PublicPoledancePole = PublicPoledancePole
worldEditorMod.RegisterNodeType('poledance-poles', PublicPoledancePole)

local PublicPrivatePole = Class.Define('PublicPrivatePole', { extends = PublicPoledancePole, manual = true })

function PublicPrivatePole.GetEditorFields()
    return {
        {
            name = 'coords',
            label = 'editor_label_bar_position',
            type = 'vector3',
        },
        {
            name = 'dancerModel',
            label = 'editor_label_pole_dancer_model',
            type = 'pedModel',
            optional = true,
            default = PublicPoledancePole.DEFAULT_DANCER_MODEL,
        },
    }
end

function PublicPrivatePole.GetEditorProperties()
    return {
        label = i18n('node_type_private_poles_label'),
        icon = 'favorite',
        description = i18n('node_type_private_poles_description')
    }
end

s.PublicPrivatePole = PublicPrivatePole
worldEditorMod.RegisterNodeType('private-poles', PublicPrivatePole)

local PublicPrivateBooth = Class.Define('PublicPrivateBooth', { extends = worldEditorMod.WorldNode, manual = true })

function PublicPrivateBooth.GetEditorFields()
    return {
        {
            name = 'coords',
            label = 'editor_label_booth_point',
            help = 'editor_help_booth_point',
            type = 'vector4',
        },
        {
            name = 'dancerModel',
            label = 'editor_label_pole_dancer_model',
            type = 'pedModel',
            optional = true,
            default = ((s:Get('cfg') or {}).privateDance or {}).dancerModel or PublicPoledancePole.DEFAULT_DANCER_MODEL,
        },
    }
end

function PublicPrivateBooth.GetEditorProperties()
    return {
        label = i18n('node_type_private_booths_label'),
        icon = 'weekend',
        description = i18n('node_type_private_booths_description')
    }
end

s.PublicPrivateBooth = PublicPrivateBooth
worldEditorMod.RegisterNodeType('private-booths', PublicPrivateBooth)
