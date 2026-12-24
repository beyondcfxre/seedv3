--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("billboards-gta5")

local CFG = m:CFG()

local adminMod = Modules.Get("admin")

local billboardsMenu = nil

local currentSettings = {
    pricePerFacePerDay = CFG.pricePerFacePerDay,
    maxReservationDays = CFG.maxReservationDays
}

local function refreshMenu()
    billboardsMenu:Reset()

    local priceInput = billboardsMenu:AddInput(i18n("billboards_price_per_face_day"), tostring(currentSettings.pricePerFacePerDay), tostring(CFG.pricePerFacePerDay))
    priceInput:SetIcon("dollar-sign")
    priceInput:on("inputChange", function(value)
        local price = tonumber(value)
        if not price or price < 0 then
            GAME.Notification(i18n("billboards_invalid_price"))
            priceInput:SetValue(tostring(currentSettings.pricePerFacePerDay))
            return
        end

        price = math.floor(price)

        m:TriggerServerCallback("admin:setBillboardSetting", function(err)
            if err then
                GAME.Notification(i18n(err == 0x2 and "billboards_no_permission" or err == 0x3 and "billboards_invalid_value" or "generic_error"))
                priceInput:SetValue(tostring(currentSettings.pricePerFacePerDay))
                return
            end

            currentSettings.pricePerFacePerDay = price
            priceInput:SetValue(tostring(price))
            GAME.Notification(i18n("billboards_price_updated"))
        end, "pricePerFacePerDay", price)
    end)

    local maxDaysInput = billboardsMenu:AddInput(i18n("billboards_max_reservation_days"), tostring(currentSettings.maxReservationDays), tostring(CFG.maxReservationDays))
    maxDaysInput:SetIcon("calendar-days")
    maxDaysInput:on("inputChange", function(value)
        local days = tonumber(value)
        if not days or days < 1 then
            GAME.Notification(i18n("billboards_invalid_duration"))
            maxDaysInput:SetValue(tostring(currentSettings.maxReservationDays))
            return
        end

        days = math.floor(days)

        m:TriggerServerCallback("admin:setBillboardSetting", function(err)
            if err then
                GAME.Notification(i18n(err == 0x2 and "billboards_no_permission" or err == 0x3 and "billboards_invalid_value" or "generic_error"))
                maxDaysInput:SetValue(tostring(currentSettings.maxReservationDays))
                return
            end

            currentSettings.maxReservationDays = days
            maxDaysInput:SetValue(tostring(days))
            GAME.Notification(i18n("billboards_max_duration_updated"))
        end, "maxReservationDays", days)
    end)

    billboardsMenu:Refresh()
end

local function initMenu()
    billboardsMenu = SEED.Classes.xMenu("billboards_admin", i18n("billboards_admin_title"), i18n("billboards_admin_subtitle"))

    billboardsMenu:on("beforeOpening", function()
        m:TriggerServerCallback("admin:getBillboardSettings", function(settings)
            if settings then
                currentSettings.pricePerFacePerDay = settings.pricePerFacePerDay
                currentSettings.maxReservationDays = settings.maxReservationDays
            end

            refreshMenu()
        end)
    end)
end

m:OnStart(function()
    initMenu()
end)

adminMod:OnStarted(function()
    adminMod.adminServerManagementMenu:AddButton(i18n("billboards_admin_title")):SetRightText("➤"):SetIcon("megaphone"):on("buttonPress", function()
        if not CPlayer.HasPermission("staff_remove_billboards") then
            GAME.Notification(i18n("billboards_no_permission"))
            return
        end

        adminMod.adminServerManagementMenu:SwitchTo(billboardsMenu)
    end)
end)
