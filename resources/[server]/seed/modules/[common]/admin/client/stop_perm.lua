--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')

local MIN_RADIUS, MAX_RADIUS <const> = 5, 300

local zones = {}
local radius = 30

local menu = nil

function m.IsPermissionStopped(permissionId)
    if #zones == 0 or permissionId == 'manage_stop_perm' then
        return false
    end

    if CPlayer.HasPermission('manage_stop_perm') then
        return false
    end

    local coords = CPlayer.Coords

    for i = 1, #zones do
        local zone = zones[i]

        if #(coords - zone.coords) <= zone.radius then
            return true
        end
    end

    return false
end

local function refreshMenu()
    menu:Reset()

    if #zones == 0 then
        menu:AddButton(i18n("admin_no_stop_perm")):SetIcon('shield-off')
    end

    for i = 1, #zones do
        local zone = zones[i]

        menu:AddButton(('Stop Perm #%d (%dm)'):format(zone.id, zone.radius), i18n("admin_stop_perm_zone_desc", zone.author)):SetIcon('shield-ban'):on('buttonPress', function()
            m:TriggerServerCallback('removeStopPermZone', function(removed)
                if not removed then
                    GAME.Notification(i18n("generic_error"))
                    return
                end

                GAME.Notification(i18n("admin_stop_perm_removed"))
            end, zone.id)
        end)
    end

    menu:AddSeparator(i18n("admin_new_stop_perm"))

    local radiusInput = menu:AddInput(i18n("radius"), tostring(radius), ('%d - %d'):format(MIN_RADIUS, MAX_RADIUS))
    radiusInput:SetIcon('ruler')
    radiusInput:on('inputChange', function(value)
        radius = tonumber(value)
    end)
end

local function drawZone(coords, zoneRadius, r, g, b)
    DrawMarker(1, coords.x, coords.y, coords.z - 1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, zoneRadius * 2.0, zoneRadius * 2.0, 2.0, r, g, b, 60, false, false, 2, false)
end

m:OnNet('stopPermZones', function(newZones)
    zones = newZones or {}

    for i = 1, #zones do
        local coords = zones[i].coords
        zones[i].coords = vec3(coords.x, coords.y, coords.z)
    end

    if menu and menu:IsVisible() then
        refreshMenu()
    end
end)

m:On('adminMenuCreated', function()
    menu = SEED.Classes.xMenu('admin_stop_perm_menu', 'Stop Perm', i18n("admin_stop_perm_desc"))
    menu:SetInfoPanel({
        title = i18n("explanations"),
        description = i18n("admin_stop_perm_info")
    })

    menu:SetActionButton({ label = i18n("admin_create_around_me"), icon = 'shield-ban' }):on('buttonPress', function()
        if not radius or radius < MIN_RADIUS or radius > MAX_RADIUS then
            GAME.Notification(i18n("admin_invalid_radius_range", MIN_RADIUS, MAX_RADIUS))
            return
        end

        m:TriggerServerCallback('createStopPermZone', function(created)
            if not created then
                GAME.Notification(i18n("generic_error"))
                return
            end

            GAME.Notification(i18n("admin_stop_perm_active"))
        end, radius)
    end)

    menu:on('beforeOpening', refreshMenu)

    menu:on('open', function()
        m:Thread(function()
            while menu:IsVisible() do
                if radius and radius >= MIN_RADIUS and radius <= MAX_RADIUS then
                    drawZone(CPlayer.Coords, radius, 60, 160, 255)
                end

                for i = 1, #zones do
                    drawZone(zones[i].coords, zones[i].radius, 255, 60, 60)
                end

                Wait(0)
            end
        end)
    end)

    m.adminMenu:AddButton('Stop Perm'):SetRightText("➤"):SetIcon('shield-ban'):on('buttonPress', function()
        if not CPlayer.HasPermission('manage_stop_perm') then
            GAME.Notification(i18nU('no_access_functionality'))
            return
        end

        m.OpenToNextMenu(menu, true)
    end)
end)
