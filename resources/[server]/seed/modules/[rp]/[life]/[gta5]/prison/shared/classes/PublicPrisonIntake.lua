--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('prison')

local worldEditorMod = Modules.Get('world-editor')

local PublicPrisonIntake = Class.Define('PublicPrisonIntake', { extends = worldEditorMod.WorldNode, manual = true })

function PublicPrisonIntake.GetEditorFields()
    return {
        { name = 'route', label = 'editor_label_intake_route', help = 'editor_help_intake_route', type = 'vector3', isArray = true, minItems = 2, route = true, routeStop = 'lockerStop' },
        { name = 'lockerStop', label = 'editor_label_intake_locker_stop', type = 'number', optional = true, hidden = true },
        { name = 'guideModel', label = 'editor_label_intake_guide_model', type = 'pedModel' },
        { name = 'guideCoords', label = 'editor_label_intake_guide_position', type = 'vector4' },
        { name = 'guideRoute', label = 'editor_label_intake_guide_route', help = 'editor_help_intake_guide_route', type = 'vector3', isArray = true, minItems = 1, route = true, routeFrom = 'guideCoords' },
    }
end

function PublicPrisonIntake.GetEditorProperties()
    return {
        label = i18n('node_type_prison_intakes_label'),
        icon = 'route',
        description = i18n('node_type_prison_intakes_description')
    }
end

m.PublicPrisonIntake = PublicPrisonIntake
worldEditorMod.RegisterNodeType('prison-intakes', PublicPrisonIntake)
