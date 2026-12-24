--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local categories = {}

local validationsMenu = nil

local validationsButton = nil

local function getVisibleCategories()
    local visible, total = {}, 0

    for i = 1, #categories do
        local category = categories[i]

        if CPlayer.HasPermission(category.permission) then
            local count = category.getCount()

            visible[#visible + 1] = { category = category, count = count }
            total = total + count
        end
    end

    return visible, total
end

local function renderCategories(visible)
    validationsMenu:Reset(true)

    for i = 1, #visible do
        local category, count = visible[i].category, visible[i].count

        local button = validationsMenu:AddButton(category.label)

        if category.icon then
            button:SetIcon(category.icon)
        end

        button:SetRightText(count > 0 and tostring(count) or nil)

        button:on('buttonPress', function()
            category.open(validationsMenu)
        end)
    end

    validationsMenu:Refresh()
end

function m.RefreshValidations()
    if not validationsMenu then
        return
    end

    local visible, total = getVisibleCategories()

    if #visible == 0 then
        if validationsButton then
            validationsButton:Remove()
            validationsButton = nil
        end
    else
        if not validationsButton then
            validationsButton = m.adminMenu:AddButton(i18n('validations_pending'))
            validationsButton:SetIcon('clipboard-check')
            validationsButton:on('buttonPress', function()
                m.OpenToNextMenu(validationsMenu, true)
            end)
        end

        validationsButton:SetRightText(total > 0 and tostring(total) or nil)
    end

    if validationsMenu:IsVisible() then
        renderCategories(visible)
    end
end

function m.RegisterValidationCategory(def)
    categories[#categories + 1] = def
    m.RefreshValidations()
end

m:On('adminMenuCreated', function()
    validationsMenu = SEED.Classes.xMenu('admin_validations_menu', i18n('validations_pending'), i18n('validations_pending_desc'))

    validationsMenu:on('open', function()
        renderCategories(getVisibleCategories())
    end)

    m.adminMenu:on('open', m.RefreshValidations)

    m.RefreshValidations()
end)
