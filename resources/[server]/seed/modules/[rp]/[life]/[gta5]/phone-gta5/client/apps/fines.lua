--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local billing <const> = Modules.Get('billing-gta5')

local function getBills()
    local gm <const> = CPlayer.Get('GM')

    return gm and gm.character and gm.character.permanentBills or {}
end

local function getUiFines()
    local bills <const> = getBills()
    local fines <const> = {}

    for i = 1, #bills do
        local bill <const> = bills[i]
        local labels <const> = {}

        for j = 1, #(bill.items or {}) do
            labels[j] = bill.items[j].label
        end

        fines[i] = {
            id = tostring(bill.id or i),
            index = i,
            number = bill.invoiceNumber or '',
            issuer = bill.societyName or '',
            kind = bill.schemaName == 'government' and 'judicial' or 'fine',
            reason = table.concat(labels, ', '),
            amount = bill.amount or 0,
            issuedAt = (bill.issuedAt or 0) * 1000
        }
    end

    return fines
end

local function pushFines()
    m.UI.Send('fines:set', getUiFines())
end

m.UI.On('Fines', function(data, cb)
    local action = type(data) == 'table' and data.action

    if action == 'getFines' then
        cb(getUiFines())
    elseif action == 'open' then
        local index <const> = tonumber(data.index)
        local bill <const> = index and getBills()[index]

        if not bill or not billing then
            cb(false)
            return
        end

        cb(true)

        m.impl.ToggleOpen(false)
        billing.OpenFineViewer(bill, index)
    elseif action == 'pay' then
        local index <const> = tonumber(data.index)

        if not index or not getBills()[index] or not billing then
            cb(false)
            return
        end

        CreateThread(function()
            cb(billing.PayFine(index))
        end)
    end
end)

if billing then
    billing:On('permanentBillsChanged', pushFines)
end

m:On('phoneToggled', function(open)
    if open then
        pushFines()
    end
end)

SEED.On('playerSpawned', function(_, firstSpawn)
    if firstSpawn then
        pushFines()
    end
end)
