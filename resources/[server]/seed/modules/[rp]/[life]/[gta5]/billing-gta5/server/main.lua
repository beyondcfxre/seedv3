--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('billing-gta5')

if not m then
    return
end

local CFG = m:CFG()

local characterBilling = nil

local function getCharacterBilling()
    if not characterBilling then
        characterBilling = m.Server and m.Server.CharacterBilling or nil
    end

    return characterBilling
end

local METHODS <const> = { CASH = 1, CREDIT_CARD = 2, SOCIETY_ACCOUNT = 3, DIRTY = 4 }
local SGP <const> = E.SGPermissions

local ERR <const> = CFG.Errors and {
    GENERIC = 0x1,
    INVALID_AMOUNT = 0x2,
    INVALID_DESCRIPTION = 0x3,
    TARGET_PENDING = 0x4,
    NOT_ENOUGH_MONEY = 0x5,
    NO_BANK_ACCOUNT = 0x6,
    NEED_BILL = 0x7,
    SELF_PENDING = 0x8,
} or {
    GENERIC = 0x1,
    INVALID_AMOUNT = 0x2,
    INVALID_DESCRIPTION = 0x3,
    TARGET_PENDING = 0x4,
    NOT_ENOUGH_MONEY = 0x5,
    NO_BANK_ACCOUNT = 0x6,
    NEED_BILL = 0x7,
    SELF_PENDING = 0x8,
}

local MAX_QUANTITY <const> = CFG.MaxQuantity or 999
local MAX_UNIT_PRICE <const> = CFG.MaxUnitPrice or 999999999
local MAX_LABEL_LENGTH <const> = CFG.MaxItemLabelLength or 64
local MAX_RECIPIENT_LENGTH <const> = CFG.MaxRecipientNameLength or 48
local BILL_TIMEOUT <const> = CFG.TemporaryBillTimeout or (120 * 1000)
local BILL_ITEM <const> = CFG.BillItem or 'blank_bill'

local pendingBills = {}

local pendingByAuthor = {}

local function newInvoiceNumber()
    return ('FAC-%s-%04d'):format(os.date('%Y%m'), math.random(0, 9999))
end

local function getSociety(societyId)
    local societyModule = Modules.Get('society')
    return societyModule and societyModule.GetSociety and societyModule.GetSociety(societyId) or nil
end

local function hasItem(player, itemName)
    return player:GetItemCount(itemName) > 0
end

local function removeItem(player, itemName, amount)
    return player:RemoveItem(itemName, amount)
end

local function validateItems(items)
    if type(items) ~= 'table' or #items < 1 or #items > 32 then
        return nil, ERR.INVALID_DESCRIPTION
    end

    local clean = {}
    local total = 0

    for i = 1, #items do
        local entry = items[i]

        if type(entry) ~= 'table' or type(entry.label) ~= 'string' then
            return nil, ERR.INVALID_DESCRIPTION
        end

        local label = Utils.ValidateInputString(entry.label, { maxLength = MAX_LABEL_LENGTH, allowAllCharacters = true })
        if not label then
            return nil, ERR.INVALID_DESCRIPTION
        end

        local quantity = math.tointeger(tonumber(entry.quantity) or 1)
        local unitPrice = math.tointeger(tonumber(entry.unitPrice) or 0)

        if not quantity or quantity < 1 or quantity > MAX_QUANTITY then
            return nil, ERR.INVALID_AMOUNT
        end

        if not unitPrice or unitPrice < 0 or unitPrice > MAX_UNIT_PRICE then
            return nil, ERR.INVALID_AMOUNT
        end

        clean[#clean + 1] = {
            label = label,
            quantity = quantity,
            unitPrice = unitPrice,
        }

        total = total + quantity * unitPrice
    end

    if total <= 0 then
        return nil, ERR.INVALID_AMOUNT
    end

    return clean
end

local function buildViewerPayload(pending)
    local society = getSociety(pending.societyId) or {}

    return {
        id = pending.id,
        societyId = pending.societyId,
        companyName = society.name or pending.societyName,
        companyLogoUrl = society.settings and society.settings.logoUrl or nil,
        invoiceNumber = pending.invoiceNumber,
        authorName = pending.authorName,
        recipientName = pending.recipientName,
        discountPercent = pending.discountPercent,
        items = pending.items,
        amount = pending.amount,
        issuedAt = pending.issuedAt,
    }
end

local function releasePending(pending)
    if not pending then
        return
    end

    pendingBills[pending.targetCharacterId] = nil
    pendingByAuthor[pending.authorCharacterId] = nil
end

local function settle(pending, paid)
    releasePending(pending)

    local author = SEED.GetPlayerByCharacterId(pending.authorCharacterId)
    if author then
        m:EmitClient('temporaryBillSettled', author.source, paid == true)
    end
end

m:OnNetCb('sendTemporaryBill', function(playerId, reply, targetServerId, societyId, items, discountPercent, recipientName)
    local author = SEED.GetPlayer(playerId)
    local target = SEED.GetPlayer(tonumber(targetServerId) or 0)

    if not author or not target then
        return reply(ERR.GENERIC)
    end

    local authorCharacter = author:GetCharacter()
    local targetCharacter = target:GetCharacter()

    if not authorCharacter or not targetCharacter then
        return reply(ERR.GENERIC)
    end

    if author.source == target.source then
        return reply(ERR.SELF_PENDING)
    end

    if pendingBills[targetCharacter.id] then
        return reply(ERR.TARGET_PENDING)
    end

    if pendingByAuthor[authorCharacter.id] then
        return reply(ERR.TARGET_PENDING)
    end

    if #(author:GetCoords() - target:GetCoords()) > 4.0 then
        return reply(ERR.GENERIC)
    end

    local society = getSociety(societyId)
    if not society then
        return reply(ERR.GENERIC)
    end

    local societyModule = Modules.Get('society')

    if societyModule and not societyModule.Can(author, societyId, SGP.MANAGE_BILL_PRESETS) then
        return reply(ERR.GENERIC)
    end

    if not hasItem(author, BILL_ITEM) then
        return reply(ERR.NEED_BILL)
    end

    local cleanItems, itemError = validateItems(items)
    if not cleanItems then
        return reply(itemError)
    end

    discountPercent = math.floor(tonumber(discountPercent) or 0)
    if discountPercent < 0 or discountPercent > 100 then
        return reply(ERR.INVALID_AMOUNT)
    end

    recipientName = Utils.ValidateInputString(tostring(recipientName or ''), {
        maxLength = MAX_RECIPIENT_LENGTH,
        allowAllCharacters = true,
    }) or ('%s %s'):format(targetCharacter.firstname or '', targetCharacter.lastname or '')

    local total = 0
    for _, entry in ipairs(cleanItems) do
        total = total + entry.quantity * entry.unitPrice
    end

    total = math.max(0, math.floor(total * (1.0 - discountPercent / 100.0) + 0.5))

    if total <= 0 then
        return reply(ERR.INVALID_AMOUNT)
    end

    local pending = {
        id = DB.GenerateId(),
        invoiceNumber = newInvoiceNumber(),
        authorCharacterId = authorCharacter.id,
        authorName = ('%s %s'):format(authorCharacter.firstname or '', authorCharacter.lastname or ''),
        targetCharacterId = targetCharacter.id,
        targetSource = target.source,
        societyId = societyId,
        societyName = society.name,
        items = cleanItems,
        discountPercent = discountPercent,
        recipientName = recipientName,
        amount = total,
        issuedAt = os.time(),
        expiresAt = GetGameTimer() + BILL_TIMEOUT,
    }

    pendingBills[targetCharacter.id] = pending
    pendingByAuthor[authorCharacter.id] = targetCharacter.id

    m:EmitClient('temporaryBillReceived', target.source, buildViewerPayload(pending))

    reply(nil)
end)

m:OnNetCb('payTemporaryBill', function(playerId, reply, method, societyAccountId)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()

    if not player or not character then
        return reply(ERR.GENERIC)
    end

    local pending = pendingBills[character.id]
    if not pending then
        return reply(ERR.GENERIC)
    end

    if pending.expiresAt < GetGameTimer() then
        settle(pending, false)
        return reply(ERR.GENERIC)
    end

    method = math.tointeger(tonumber(method)) or METHODS.CASH
    local amount = pending.amount
    local paid = false

    if method == METHODS.CASH or method == METHODS.CREDIT_CARD then
        paid = player:RemoveCurrency('cash', amount, ('temporary-bill:%s'):format(pending.invoiceNumber))
    elseif method == METHODS.SOCIETY_ACCOUNT then
        local societyModule = Modules.Get('society')
        local society = getSociety(societyAccountId)

        if not societyModule or not society then
            return reply(ERR.NO_BANK_ACCOUNT)
        end

        if not societyModule.HasGradePermission(character, society.id, SGP.MANAGE_TREASURY) then
            return reply(ERR.NO_BANK_ACCOUNT)
        end

        paid = societyModule.RemoveTreasury(society.id, amount, ('bill:%s'):format(pending.invoiceNumber))

        if not paid then
            return reply(ERR.NOT_ENOUGH_MONEY)
        end
    elseif method == METHODS.DIRTY then
        if player:HasEnoughCurrency('black_cash', amount) then
            paid = player:RemoveCurrency('black_cash', amount, ('temporary-bill:%s'):format(pending.invoiceNumber))
        else
            return reply(ERR.NOT_ENOUGH_MONEY)
        end
    else
        return reply(ERR.GENERIC)
    end

    if not paid then
        return reply(ERR.NOT_ENOUGH_MONEY)
    end

    local societyModule = Modules.Get('society')

    if pending.societyId and societyModule and societyModule.AddTreasury then
        societyModule.AddTreasury(pending.societyId, amount, ('bill:%s'):format(pending.invoiceNumber))
    end

    local author = SEED.GetPlayerByCharacterId(pending.authorCharacterId)
    if author and hasItem(author, BILL_ITEM) then
        removeItem(author, BILL_ITEM, 1)
    end

    local logs = Modules.Get('logs')
    if logs then
        logs.Write('billing.temporaryPaid', '${actor} a payé la facture ${invoice} (${amount})', {
            actor = player,
            invoice = pending.invoiceNumber,
            amount = amount,
        })
    end

    settle(pending, true)
    reply(nil)
end)

m:OnNet('declineTemporaryBill', function(playerId)
    local player = SEED.GetPlayer(playerId)
    local character = player and player:GetCharacter()
    local pending = character and pendingBills[character.id]

    if pending then
        settle(pending, false)
    end
end)

m:OnNet('cancelTemporaryBill', function(playerId)
    local author = SEED.GetPlayer(playerId)
    local character = author and author:GetCharacter()

    if not character then
        return
    end

    local targetCharacterId = pendingByAuthor[character.id]
    local pending = targetCharacterId and pendingBills[targetCharacterId]

    if not pending then
        return
    end

    releasePending(pending)

    local target = SEED.GetPlayerByCharacterId(pending.targetCharacterId)
    if target then
        m:EmitClient('temporaryBillCancelled', target.source)
    end
end)

m:OnNetCb('payPermanentBill', function(playerId, reply, billIndex)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return reply(ERR.GENERIC)
    end

    billIndex = math.tointeger(tonumber(billIndex) or -1)

    if not billIndex or billIndex < 1 then
        return reply(ERR.GENERIC)
    end

    local repository = getCharacterBilling()
    if not repository then
        return reply(ERR.GENERIC)
    end

    local err = repository.PayBill(player, billIndex)

    reply(err)
end)

CreateThread(function()
    while true do
        Wait(2000)

        local timeNow = GetGameTimer()

        for targetCharacterId, pending in pairs(pendingBills) do
            if pending.expiresAt < timeNow then
                settle(pending, false)

                local target = SEED.GetPlayerByCharacterId(targetCharacterId)
                if target then
                    m:EmitClient('temporaryBillCancelled', target.source)
                end
            end
        end
    end
end)

AddEventHandler('playerDropped', function()
    local src = source

    for targetCharacterId, pending in pairs(pendingBills) do
        if pending.targetSource == src then
            settle(pending, false)
            break
        end
    end

    local player = SEED.GetPlayer(src)
    local character = player and player:GetCharacter()

    if character then
        local targetCharacterId = pendingByAuthor[character.id]
        local pending = targetCharacterId and pendingBills[targetCharacterId]

        if pending then
            releasePending(pending)

            local target = SEED.GetPlayerByCharacterId(pending.targetCharacterId)
            if target then
                m:EmitClient('temporaryBillCancelled', target.source)
            end
        end
    end
end)

IO.Debug('billing-gta5: server ready')
