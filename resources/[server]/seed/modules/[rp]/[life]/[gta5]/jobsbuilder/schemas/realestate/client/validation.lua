--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('realestate')

local adminMod = Modules.Get('admin')

local properties = Modules.Get('properties-gta5')

local propertiesToValidate = {}

m:OnNet('realestate:refreshPropertiesToValidate', function(_propertiesToValidate)
    propertiesToValidate = _propertiesToValidate
    adminMod.RefreshValidations()
end)

m:OnNet('realestate:cachePropertyToValidate', function(propertyToValidate)
    GAME.Notification(i18n('new_property_to_validate'))
    propertiesToValidate[#propertiesToValidate + 1] = propertyToValidate
    adminMod.RefreshValidations()
end)

m:OnNet('realestate:uncachePropertyToValidate', function(propertyId)
    for i = 1, #propertiesToValidate do
        if propertiesToValidate[i].id == propertyId then
            table.remove(propertiesToValidate, i)
            break
        end
    end

    adminMod.RefreshValidations()
end)

adminMod:OnStarted(function()
    if IS_PROJECT_ATTRIBUTE('wl') then
        return
    end

    local lastProperty = nil

    local propertiesValidationMenu = SEED.Classes.xMenu('admin_properties_validation_menu', i18n('validation_properties'), i18n('validation_properties_desc'))
    propertiesValidationMenu:SetSearchable(true, i18n('search_property'))

    local propertiesActionMenu = SEED.Classes.xMenu('admin_property_validation_menu', i18n('validation_properties'), i18n('available_actions'))

    propertiesActionMenu:on('open', function()
        if not lastProperty then return end

        propertiesActionMenu:Reset()

        if lastProperty.type ~= properties.PropertyType.BUILDING then
            propertiesActionMenu:AddCheckbox(i18n('preview_interior')):SetIcon('eye'):on('checkboxChange', function(checked)
                if checked then
                    local interior = properties.GetInteriorCfg(lastProperty.extra.interiorId)
                    if not interior then
                        GAME.Notification(i18n('generic_error'))
                        return
                    end

                    m.CreatePropertyInteriorPreviewCam(interior)
                elseif not checked then
                    m.DestroyPropertyInteriorPreviewCam()
                end
            end)
        end

        propertiesActionMenu:AddButton(i18n('teleport_to_property')):SetIcon('map-pin'):on('buttonPress', function()
            GAME.Notification(i18n('teleported_to_property'))
            GAME.Teleport(CPlayer().Ped, lastProperty.extra.coords)
        end)

        propertiesActionMenu:AddButton(i18n('approve_the_construction')):SetIcon('check'):on('buttonPress', function()
            m:EmitServer('realestate:validateProperty', lastProperty.id)
            propertiesActionMenu:Show(false, true)
        end)

        propertiesActionMenu:AddButton(i18n('deny_the_construction')):SetIcon('x'):on('buttonPress', function()
            m:EmitServer('realestate:denyProperty', lastProperty.id)
            propertiesActionMenu:Show(false, true)
        end)

        propertiesActionMenu:Refresh()
    end)

    propertiesActionMenu:on('close', function()
        m.DestroyPropertyInteriorPreviewCam()
    end)

    propertiesValidationMenu:on('open', function()
        propertiesValidationMenu:Reset()

        if #propertiesToValidate < 1 then
            propertiesValidationMenu:AddButton(i18n('no_properties_to_validate')):SetIcon('circle-check')
        else
            for i = 1, #propertiesToValidate do
                local property = propertiesToValidate[i]
                local description = i18n('property_to_validate_desc', properties.PropertyTypeLabels[property.type], property.ownerPropertyName or i18nU('unknown'))

                propertiesValidationMenu:AddButton(property.extra.rpId, description):SetIcon('house'):on('buttonPress', function()
                    lastProperty = property
                    propertiesValidationMenu:SwitchTo(propertiesActionMenu)
                end)
            end
        end

        propertiesValidationMenu:Refresh()
    end)

    adminMod.RegisterValidationCategory({
        id = 'properties',
        label = i18n('validation_category_properties'),
        icon = 'house',
        permission = 'manage_properties',
        getCount = function()
            return #propertiesToValidate
        end,
        open = function(parentMenu)
            parentMenu:SwitchTo(propertiesValidationMenu)
        end
    })
end)
