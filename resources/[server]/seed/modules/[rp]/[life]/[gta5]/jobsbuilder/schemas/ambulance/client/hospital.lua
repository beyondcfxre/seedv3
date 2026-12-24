--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local s = m.Schema('ambulance')

local paymentGateway = Modules.Get('payment-gateway-gta5')

local STORE_PUSHED_DISTANCE <const> = 2.5
local PHARMACY_MAX_AMOUNT <const> = 10

local function notifyError(errorCode)
    GAME.Notification({ s.Errors[errorCode] or s.Errors[0x1] })
end

function s.GetEquipmentPointNear(coords)
    for nodeId, point in pairs(s.equipmentPoints) do
        if #(coords - point.xyz) <= STORE_PUSHED_DISTANCE then
            return nodeId
        end
    end

    return nil
end

function s.TakeHospitalEquipment(nodeId, isWheelchair)
    m:EmitServerCb('ambulance:takeEquipment', function(errorCode)
        if errorCode then
            notifyError(errorCode)
        end
    end, nodeId, isWheelchair)
end

function s.StoreHospitalEquipment(nodeId)
    m:EmitServerCb('ambulance:storeEquipment', function(errorCode)
        if errorCode then
            notifyError(errorCode)
            return
        end

        GAME.Notification(i18n('hospital_equipment_stored'))
    end, nodeId)
end

function s.OpenHospitalHealerMenu(hospital)
    m:EmitServerCb('ambulance:healerInfo', function(errorCode, info)
        if errorCode then
            notifyError(errorCode)
            return
        end

        local menu = SEED.Classes.xMenu('hospital_healer', i18n('hospital_healer'), i18n('hospital_healer_subtitle'), true, true)

        local lockReason = nil
        if info.medicOnDuty then
            lockReason = i18n(s.Errors[0xC])
        elseif info.fullHealth then
            lockReason = i18n(s.Errors[0xD])
        end

        menu:AddButton(i18n('illegal_doctor_heal'))
            :SetIcon('stethoscope')
            :SetRightText(SEED.LocalizeCurrency(info.price, 'cash', true))
            :SetDescription(lockReason or i18n('hospital_healer_description'))
            :SetLocked(lockReason ~= nil)
            :on('buttonPress', function()
                paymentGateway.OpenPaymentMenu(info.price, true, menu, function(paymentMethod)
                    if not paymentMethod then
                        return
                    end

                    m:EmitServerCb('ambulance:healerHeal', function(healErrorCode)
                        if healErrorCode then
                            notifyError(healErrorCode)
                            return
                        end

                        GAME.Notification(i18n('illegal_doctor_healed'))
                        menu:Show(false)
                    end, hospital.id, paymentMethod)
                end, true)
            end)

        menu:Show(true)
    end, hospital.id)
end

function s.OpenHospitalPharmacyMenu(hospital)
    m:EmitServerCb('ambulance:pharmacyInfo', function(errorCode, items)
        if errorCode then
            notifyError(errorCode)
            return
        end

        local menu = SEED.Classes.xMenu('hospital_pharmacy', i18n('hospital_pharmacy'), i18n('hospital_pharmacy_subtitle'), true, true)

        if #items == 0 then
            menu:AddButton(i18n('hospital_pharmacy_empty')):SetLocked(true)
        end

        for i = 1, #items do
            local item = items[i]
            local amount = 1

            local function describe(button)
                local price = SEED.LocalizeCurrency(item.price * amount, 'cash', true)
                button:SetDescription(item.health > 0 and i18n('hospital_pharmacy_item_heals', price, item.health) or price)
            end

            local button = menu:AddNumeralList(item.label, 1, PHARMACY_MAX_AMOUNT):SetIcon('pill')
            describe(button)

            button:on('listChange', function(listIndex)
                amount = listIndex
                describe(button)
            end)

            button:on('buttonPress', function()
                local boughtAmount = amount

                paymentGateway.OpenPaymentMenu(item.price * boughtAmount, true, menu, function(paymentMethod)
                    if not paymentMethod then
                        return
                    end

                    m:EmitServerCb('ambulance:pharmacyBuy', function(buyErrorCode)
                        if buyErrorCode then
                            notifyError(buyErrorCode)
                            return
                        end

                        GAME.Notification(i18n('purchase_g_complete'))
                        SEED.PlayUiSound('purchase')
                    end, hospital.id, item.index, boughtAmount, paymentMethod)
                end, true)
            end)
        end

        menu:Show(true)
    end, hospital.id)
end
