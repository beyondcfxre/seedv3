--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("billing-gta5")
local CFG = m:CFG()

local ui = Modules.Get("ui")

local paymentGateway = Modules.Get("payment-gateway-gta5")

local jobsbuilder = Modules.Get("jobsbuilder")

local billState = {
    onDraft = nil,
    paymentOptions = nil,
}

local fineState = {
    onIssue = nil,
    billIdx = nil,
}

local function getPaymentOptions(amount, billSocietyId)
    local options = {}

    if amount <= GlobalCFG.MaxCashPaymentLimit or not CHECK_SERVER(eServerType.HURRICANE) then
        options[#options + 1] = { method = paymentGateway.Methods.CASH, label = i18n("pay_in_cash") }
    end

    options[#options + 1] = { method = paymentGateway.Methods.CREDIT_CARD, label = i18n("pay_by_card") }

    local societies = CPlayer.GetCharacterSocieties()
    for i = 1, #societies do
        local society = societies[i]
        local gradeIdx, grade = CPlayer.GetCharacterSocietyGrade(society, society.gradeId)

        if society.type == "job" and society.id ~= billSocietyId and gradeIdx ~= -1 and (grade.permissions & E.SGPermissions.MANAGE_TREASURY) ~= 0 then
            options[#options + 1] = {
                method = paymentGateway.Methods.SOCIETY_ACCOUNT,
                societyId = society.id,
                label = i18n("billing_pay_society", society.name),
                description = i18n("billing_pay_society_desc"),
            }
        end
    end

    return options
end

local function playSendAnim(onSend)
    m:Thread(function()
        local ped = CPlayer().Ped
        TaskStartScenarioInPlace(ped, "CODE_HUMAN_MEDIC_TIME_OF_DEATH", 0, true)
        Wait(5000)
        ClearPedTasks(ped)

        onSend()
    end)
end

local function hideBill(draft)
    local onDraft = billState.onDraft

    ui.vueUi:SendMessage({ action = "bill_hide" })
    ui.vueUi:Unfocus("bill")

    billState = {}

    if onDraft then
        onDraft(draft)
    end
end

function m.CloseBillEditor()
    if billState.onDraft then
        hideBill()
    end
end

function m.CloseBillViewer()
    if billState.paymentOptions then
        hideBill()
    end
end

local function hideFine()
    ui.vueUi:SendMessage({ action = "fine_hide" })
    ui.vueUi:Unfocus("fine")

    fineState = {}
end

local function resolveAddress(coords)
    if not coords then return "" end

    local streetHash = GAME.GetStreetNameAtCoord(coords)
    return GAME.GetStreetNameFromHashKey(streetHash)
end

local function getSocietyCoords(societyId)
    local jobNode = jobsbuilder and jobsbuilder.GetWorldJobBySocietyId(societyId)
    local blip = jobNode and jobNode.blip
    return blip and blip.coords or nil
end

function m.OpenBillEditor(societyId, onDraft)
    local society = CPlayer.GetCharacterSociety(societyId)
    local companyLogoUrl = society.settings.logoUrl
    local companyAddress = resolveAddress(getSocietyCoords(societyId))

    billState.onDraft = onDraft

    ui.vueUi:SendMessage({
        action = "bill_setDraftData",
        data = {
            visible = true,
            issuerName = society.name,
            issuerSubtitle = companyAddress,
            issuerLogoUrl = companyLogoUrl,
            presets = society.settings.billPresets or {},
            maxLabelLength = CFG.MaxItemLabelLength,
            maxRecipientNameLength = CFG.MaxRecipientNameLength,
        },
    })

    ui.vueUi:Focus(true, false, "bill")
end

function m.OpenBillViewer(bill)
    local companyAddress = resolveAddress(bill.companyCoords)
    local paymentOptions = getPaymentOptions(bill.amount, bill.societyId)

    billState.paymentOptions = paymentOptions

    local uiPaymentOptions = {}
    for i = 1, #paymentOptions do
        uiPaymentOptions[i] = { id = i, label = paymentOptions[i].label, description = paymentOptions[i].description }
    end

    ui.vueUi:SendMessage({
        action = "bill_setInterfaceData",
        data = {
            visible = true,
            issuerName = bill.companyName or i18nU("billing_bill"),
            issuerSubtitle = companyAddress,
            issuerLogoUrl = bill.companyLogoUrl or "",
            number = bill.invoiceNumber or "",
            authorName = bill.authorName or "",
            recipientName = bill.recipientName or "",
            discountPercent = bill.discountPercent or 0,
            items = bill.items,
            issuedAt = bill.issuedAt or 0,
            paymentOptions = uiPaymentOptions,
        },
    })

    ui.vueUi:Focus(true, false, "bill")
end

local function resolveFineDocumentTitle(schemaName)
    return schemaName == "government" and i18n("court_fine") or i18n("ticket")
end

function m.OpenFineViewer(bill, billIdx)
    local character = CPlayer.Get("GM").character

    fineState.billIdx = billIdx

    ui.vueUi:SendMessage({
        action = "fine_setInterfaceData",
        data = {
            visible = true,
            documentTitle = resolveFineDocumentTitle(bill.schemaName),
            issuerName = bill.societyName,
            issuerSubtitle = resolveAddress(bill.societyCoords),
            issuerLogoUrl = bill.societyLogoUrl or "",
            number = bill.invoiceNumber,
            recipientName = ("%s %s"):format(character.firstname, character.lastname),
            items = bill.items,
            issuedAt = bill.issuedAt or 0,
            location = resolveAddress(bill.location),
        },
    })

    ui.vueUi:Focus(true, false, "fine")
end

function m.OpenFineEditor(societyId, presets, recipientName, onIssue)
    fineState.onIssue = onIssue

    local society = CPlayer.GetCharacterSociety(societyId)
    local companyLogoUrl = society.settings.logoUrl
    local companyAddress = resolveAddress(getSocietyCoords(societyId))

    ui.vueUi:SendMessage({
        action = "fine_setDraftData",
        data = {
            visible = true,
            documentTitle = resolveFineDocumentTitle(society.extra?.SchemaName),
            issuerName = society.name,
            issuerSubtitle = companyAddress,
            issuerLogoUrl = companyLogoUrl,
            recipientName = recipientName,
            location = resolveAddress(CPlayer().Coords),
            presets = presets,
            maxLabelLength = CFG.MaxItemLabelLength,
        },
    })

    ui.vueUi:Focus(true, false, "fine")
end

local UiReceivers = {
    ["bill_hideUI"] = function(_, cb)
        hideBill()

        cb({})
    end,

    ["bill_pay"] = function(data, cb)
        local option = billState.paymentOptions and billState.paymentOptions[data.paymentId]
        if not option then
            cb({})
            return
        end

        m:EmitServerCb("payTemporaryBill", function(errorCode)
            if type(errorCode) == "number" then
                GAME.Notification(i18n(CFG.Errors[errorCode]))
            else
                GAME.Notification(i18n("billing_bill_paid"))
            end

            hideBill()
        end, option.method, option.societyId)

        cb({})
    end,

    ["bill_decline"] = function(_, cb)
        GAME.Notification(i18n("billing_bill_declined"))
        m:EmitServer("declineTemporaryBill")

        hideBill()

        cb({})
    end,

    ["bill_issue"] = function(data, cb)
        hideBill({ items = data.items, discountPercent = data.discountPercent, recipientName = data.recipientName })

        cb({})
    end,

    ["fine_hideUI"] = function(_, cb)
        hideFine()

        cb({})
    end,

    ["fine_pay"] = function(_, cb)
        local billIdx = fineState.billIdx

        m:Thread(function()
            m.PayFine(billIdx)
        end)

        hideFine()

        cb({})
    end,

    ["fine_decline"] = function(_, cb)
        hideFine()

        cb({})
    end,

    ["fine_issue"] = function(data, cb)
        local onIssue = fineState.onIssue

        playSendAnim(function()
            onIssue(data.entries)
        end)

        hideFine()

        cb({})
    end,
}

ui:On("ready", function()
    ui.vueUi:on("message", function(data, cb)
        local receiver = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)
end)

m:OnNet("temporaryBillReceived", m.OpenBillViewer)
