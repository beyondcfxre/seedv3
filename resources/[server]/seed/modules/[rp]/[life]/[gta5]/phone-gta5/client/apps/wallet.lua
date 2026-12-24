--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

m.UI.On('Wallet', function(data, cb)
    local action = type(data) == 'table' and data.action

    if action == 'getBalance' then
        m.TriggerCallback('wallet:getBalance', cb)
    elseif action == 'getTransactions' then
        m.TriggerCallback('wallet:getTransactions', cb, data.page, data.recent)
    elseif action == 'doesNumberExist' then
        m.TriggerCallback('wallet:doesNumberExist', cb, data.number)
    elseif action == 'sendPayment' then
        m.TriggerCallback('wallet:sendPayment', cb, { amount = data.amount, phoneNumber = data.number })
    end
end)

m:OnNet('phone:wallet:addTransaction', function(transaction, balance)
    m.UI.Send('wallet:addTransaction', transaction)

    if type(balance) == 'number' then
        m.UI.Send('wallet:setBalance', balance)
    end
end)

Modules.Get('banking-gta5'):On('cbankAccount:init', function(account)
    if account:DbGetId() ~= CPlayer.GetCharacterMainBankAccountId() then
        return
    end

    account:on('balanceUpdated', function(balance)
        if m.phoneState.number then
            m.UI.Send('wallet:setBalance', balance)
        end
    end)
end)
