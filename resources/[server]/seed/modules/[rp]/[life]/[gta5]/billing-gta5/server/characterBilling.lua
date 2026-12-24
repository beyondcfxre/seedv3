--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('billing-gta5')

if not m then
    return
end

local B = {}

m.Server = m.Server or {}
m.Server.CharacterBilling = B

local MAX_BILL_ITEMS <const> = 32

function B.Ensure(character)
    character.permanentBills = character.permanentBills or {}
    return character.permanentBills
end

function B.ComputeTotal(bill)
    local total = 0

    for _, entry in ipairs(bill.items or {}) do
        local quantity = tonumber(entry.quantity) or 1
        local unitPrice = tonumber(entry.unitPrice) or tonumber(entry.price) or 0
        total = total + quantity * unitPrice
    end

    if type(bill.discountPercent) == 'number' and bill.discountPercent > 0 then
        total = total * (1.0 - math.min(100, bill.discountPercent) / 100.0)
    end

    if type(bill.amount) == 'number' then
        total = bill.amount
    end

    return math.max(0, math.floor(total + 0.5))
end

local function newInvoiceNumber()
    return ('FAC-%s-%04d'):format(os.date('%Y%m'), math.random(0, 9999))
end

function B.NormalizeBill(bill)
    bill.id = bill.id or DB.GenerateId()
    bill.invoiceNumber = bill.invoiceNumber or newInvoiceNumber()
    bill.issuedAt = bill.issuedAt or os.time()
    bill.amount = B.ComputeTotal(bill)

    local items = {}

    for i = 1, math.min(#(bill.items or {}), MAX_BILL_ITEMS) do
        local entry = bill.items[i]

        if type(entry) == 'table' and type(entry.label) == 'string' then
            items[#items + 1] = {
                label = entry.label:sub(1, 64),
                quantity = math.max(1, math.floor(tonumber(entry.quantity) or 1)),
                unitPrice = math.max(0, math.floor(tonumber(entry.unitPrice) or 0)),
            }
        end
    end

    bill.items = items

    return bill
end

function B.AddBill(character, bill, sendToClient)
    local bills = B.Ensure(character)
    bill = B.NormalizeBill(bill)

    bills[#bills + 1] = bill
    SEED.SaveCharacter(character)

    if sendToClient ~= false then
        local player = SEED.GetPlayerByCharacterId(character.id)
        if player then
            m:EmitClient('receivePermanentBill', player.source, bill)
        end
    end

    SEED.Emit('billing:permanentBillAdded', character, bill)

    return bill
end

function B.RemoveBill(character, billId)
    local bills = B.Ensure(character)

    for i = #bills, 1, -1 do
        if bills[i].id == billId then
            table.remove(bills, i)
            SEED.SaveCharacter(character)
            return true
        end
    end

    return false
end

function B.RemoveAllBills(character)
    character.permanentBills = {}
    SEED.SaveCharacter(character)
end

function B.GetBill(character, index)
    local bills = B.Ensure(character)
    return bills[index]
end

function B.PayBill(player, index)
    local character = player:GetCharacter()
    local bill = character and B.GetBill(character, index)

    if not bill then
        return 'generic_error'
    end

    local amount = B.ComputeTotal(bill)

    if amount <= 0 then
        return 'billing_error_invalid_amount'
    end

    if not player:HasEnoughCurrency('cash', amount) then
        return 'billing_error_not_enough_money'
    end

    if not player:RemoveCurrency('cash', amount, ('bill:%s'):format(tostring(bill.invoiceNumber))) then
        return 'billing_error_not_enough_money'
    end

    local societyModule = Modules.Get('society')

    if bill.societyId and societyModule and societyModule.AddTreasury then
        societyModule.AddTreasury(bill.societyId, amount, ('bill:%s'):format(tostring(bill.invoiceNumber)))
    end

    table.remove(B.Ensure(character), index)
    SEED.SaveCharacter(character)

    local logs = Modules.Get('logs')
    if logs then
        logs.Write('billing.paid', '${actor} a payé la facture ${invoice} (${amount})', {
            actor = player,
            invoice = tostring(bill.invoiceNumber),
            amount = amount,
        })
    end

    SEED.Emit('billing:permanentBillPaid', player, bill, amount)

    return nil, amount
end

function m.SendPermanentBill(target, bill)
    local character = nil
    local player = nil

    if type(target) == 'string' then
        character = SEED.GetCharacter(target)
        player = SEED.GetPlayerByCharacterId(target)
    elseif target then
        player = target
        character = target:GetCharacter()
    end

    if not character then
        return nil
    end

    local saved = B.AddBill(character, bill, player ~= nil)

    if player then
        player:Notify(i18n('billing_received_fine'))
    end

    return saved
end

exports('sendPermanentBill', m.SendPermanentBill)
exports('addBill', B.AddBill)
