--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("billing-gta5")
local CFG = m:CFG()

function m.PayPermanentBill(menu, billIdx)
    local p = promise.new()
    m:EmitServerCb("payPermanentBill", function(err)
        p:resolve(err)
    end, billIdx)
    local err = Citizen.Await(p)

    if err then
        local errorLabel = CFG.Errors[err]

        if errorLabel then
            GAME.Notification(i18n(errorLabel))
        end
        return
    end

    GAME.Notification(i18n("billing_bill_paid"))
    table.remove(CPlayer.Get('GM').character.permanentBills, billIdx)
    menu:Show(false)
end

function m.PayFine(billIdx)
    local p = promise.new()
    m:EmitServerCb("payPermanentBill", function(err)
        p:resolve(err or false)
    end, billIdx)
    local err = Citizen.Await(p)

    if err then
        local errorLabel = CFG.Errors[err]

        if errorLabel then
            GAME.Notification(i18n(errorLabel))
        end

        return false
    end

    GAME.Notification(i18n("billing_fine_paid"))
    table.remove(CPlayer.Get('GM').character.permanentBills, billIdx)
    m:Emit("permanentBillsChanged")

    return true
end

function m.SendTemporaryBill(targetPlayerServerId, societyId, items, discountPercent, recipientName)
    local p = promise.new()

    m:EmitServerCb("sendTemporaryBill", function(errorCode)
        p:resolve(errorCode)
    end, targetPlayerServerId, societyId, items, discountPercent, recipientName)

    local errorCode = Citizen.Await(p)
    if errorCode then
        GAME.Notification(i18n(CFG.Errors[errorCode]))
        return false
    end

    GAME.Notification(i18n("billing_bill_sent"))
    return true
end

m:OnNet("temporaryBillSettled", function(paid)
    m:Emit("temporaryBillSettled", paid)
end)

m:OnNet("temporaryBillCancelled", function()
    m.CloseBillViewer()
    GAME.Notification(i18n("billing_bill_withdrawn"))
end)

m:OnNet("receivePermanentBill", function(bill)
    local permanentBills = CPlayer.Get('GM').character.permanentBills
    permanentBills[#permanentBills + 1] = bill
    m:Emit("permanentBillsChanged")

    m.OpenFineViewer(bill, #permanentBills)
end)

m:OnNet("removePermanentBillings", function()
    local character = CPlayer.Get('GM').character
    table.wipe(character.permanentBills)
    m:Emit("permanentBillsChanged")
    GAME.Notification(i18n("billing_bills_deleted"))
end)

m:OnNet("removePermanentBill", function(billId)
    local permanentBills = CPlayer.Get('GM').character.permanentBills

    for i = 1, #permanentBills do
        if permanentBills[i].id == billId then
            table.remove(permanentBills, i)
            m:Emit("permanentBillsChanged")
            GAME.Notification(i18n("billing_bill_deleted"))
            return
        end
    end
end)