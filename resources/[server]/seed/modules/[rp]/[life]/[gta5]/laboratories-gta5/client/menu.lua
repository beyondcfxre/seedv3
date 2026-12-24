--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm("laboratories-gta5")

local CFG <const> = m:CFG()

local menu = nil

local currentMenuIndex = 1

local function regenerateMenu(pos, menuData)
    local menuIndex = currentMenuIndex + 1
    currentMenuIndex = menuIndex
    local priceButton = nil
    local timeButton = nil
    local deliveryRequest = {}
    menu:Reset()
    local expiration = menuData and GetGameTimer() / 1000 + menuData.readyAt or 0
    if menuData and menuData.state == m.DeliveryStates.IN_PROGRESS then
        expiration = GetGameTimer() / 1000 + menuData.expireAt
    end
    if menuData == nil then
        for _, material in ipairs(m.GetMaterials()) do
            local materialName = material.item
            local input = menu:AddInput(material.name, nil, "0", ""):SetIcon("package")

            input:on("inputChange", function(value)
                local quantity = value == "" and 0 or tonumber(value)
                if not quantity or quantity < 0 then
                    GAME.Notification(i18n("laboratories_invalid_number"))
                    input:SetValue(tostring(deliveryRequest[materialName] or ""))
                    return
                end

                if quantity > material.maxDelivery then
                    GAME.Notification(i18n("laboratories_not_enough_stock", material.name))
                    input:SetValue(tostring(deliveryRequest[materialName] or ""))
                    return
                end

                deliveryRequest[materialName] = quantity > 0 and quantity or nil

                if priceButton then
                    priceButton:SetText(i18n("laboratories_total_price", Utils.Math.GroupDigits(m.CalculateDeliveryPrice(deliveryRequest))))
                    menu:Refresh()
                end
            end)
        end

        priceButton = menu:AddButton(i18n("laboratories_total_price", Utils.Math.GroupDigits(m.CalculateDeliveryPrice(deliveryRequest))), ""):SetIcon("tag")

        menu:AddButton(i18n("laboratories_place_order"), ""):SetIcon("shopping-cart"):on("buttonPress", function()
            local hasMaterial = false

            for _, quantity in pairs(deliveryRequest) do
                hasMaterial = hasMaterial or quantity > 0
            end

            if not hasMaterial then
                GAME.Notification(i18n("laboratories_select_material"))
                return
            end

            m:EmitServerCb("createDelivery", function(data)
                if not data then
                    return
                end
                regenerateMenu(pos, data)
            end, deliveryRequest)
        end)
    else
        menu:AddButton(i18n("laboratories_order_in_progress"), ""):SetIcon("clipboard-list")

        if menuData.state == m.DeliveryStates.PREPARING or menuData.state == m.DeliveryStates.IN_PROGRESS then
            timeButton = menu:AddButton(i18n("laboratories_preparing", SEED.SecondsToLocalizedString(0)), ""):SetIcon("timer")
        end

        if menuData.state == m.DeliveryStates.READY_TO_DELIVER then
            menu:AddButton(i18n("laboratories_launch_delivery"), ""):SetIcon("truck"):on("buttonPress", function()
                m:EmitServerCb("launchDelivery", function(success)
                    if not success then
                        return
                    end
                    menuData.state = m.DeliveryStates.IN_PROGRESS
                    menuData.expireAt = CFG.AllowedTimeToRetrieveDeliverySecs
                    regenerateMenu(pos, menuData)
                end)
            end)
        end

        if menuData.state == m.DeliveryStates.IN_PROGRESS then
            menu:AddButton(i18n("laboratories_gps_point"), ""):SetIcon("map-pin"):on("buttonPress", function()
                SetNewWaypoint(menuData.path.zone.x, menuData.path.zone.y)
                GAME.Notification(i18n('laboratories_gps_set'))
            end)
        end

        for _, material in ipairs(m.GetMaterials()) do
            local button = menu:AddButton(material.name, "")
            local current = menuData.materials[material.item] or 0

            button:SetRightText(("%s"):format(current))
        end

        if menuData.state ~= m.DeliveryStates.IN_PROGRESS then
            local cancelDeliveryButton = menu:AddButton(i18n("laboratories_cancel_delivery"), "")
            cancelDeliveryButton:SetIcon('triangle-alert')
            cancelDeliveryButton:on("buttonPress", function()
                m:EmitServer('cancelDelivery', menuData.id)
                menu:Show(false)
            end)
        end
    end

    CreateThread(function()
        while menu:IsVisible() and currentMenuIndex == menuIndex do
            if menuData and timeButton then
                local now = GetGameTimer() / 1000
                local timeLeft = expiration - now

                if menuData.state == m.DeliveryStates.PREPARING and timeLeft <= 0 then
                    menuData.state = m.DeliveryStates.READY_TO_DELIVER
                    regenerateMenu(pos, menuData)
                    return
                end

                if menuData.state == m.DeliveryStates.PREPARING then
                    timeButton:SetText(i18n("laboratories_preparing", SEED.SecondsToLocalizedString(timeLeft)))
                elseif menuData.state == m.DeliveryStates.IN_PROGRESS then
                    timeButton:SetText(i18n("laboratories_time_left", SEED.SecondsToLocalizedString(timeLeft)))
                end
                menu:Refresh()
            end

            if #(GetEntityCoords(CPlayer().Ped, true) - pos) > CFG.ComputerInteractionDistance then
                menu:Show(false, true)
                return
            end

            Wait(500)
        end
    end)
    menu:Show(true)
end

function m.OpenMenu(pos, menuData)
    regenerateMenu(pos, menuData)
end

m:OnStarted(function()
    menu = SEED.Classes.xMenu("labo_delivery", i18n("laboratories_order"), "", true, false)
end)
