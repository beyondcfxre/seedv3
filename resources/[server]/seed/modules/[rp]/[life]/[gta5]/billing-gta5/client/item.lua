--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("billing-gta5")

local inventory = Modules.Get("inventory")

local jobsbuilder = Modules.Get("jobsbuilder")

local emotes = Modules.Get("emotes-gta5")

local HOLD_OUT <const> = { dict = "mp_common", clip = "givetake1_a" }

local settling = nil

m:On("temporaryBillSettled", function(paid)
    if settling then
        settling:resolve(paid)
    end
end)

local function fill()
    local picked = promise.new()
    jobsbuilder.PickJob(function(job)
        picked:resolve(job)
    end)

    local job = Citizen.Await(picked)
    if not job then
        GAME.Notification(i18n("billing_need_society"))
        return nil, nil
    end

    local writing = emotes ~= nil and emotes.StartWritingEmote()
    if writing then
        inventory.ReleaseHandProp()
    end

    local filled = promise.new()
    m.OpenBillEditor(job.id, function(draft)
        filled:resolve(draft or false)
    end)

    local draft = Citizen.Await(filled)

    if writing then
        emotes.StopWritingEmote()

        if draft then
            inventory.RestoreHand(true)
        end
    end

    return draft and job.id or nil, draft or nil
end

local function holdOut(societyId, draft, targetServerId)
    local pending <const> = promise.new()
    settling = pending

    if not m.SendTemporaryBill(targetServerId, societyId, draft.items, draft.discountPercent, draft.recipientName) then
        settling = nil
        return false
    end

    if pending.state == 0 then
        local freeAnimDict = GAME.RequestAnimDict(HOLD_OUT.dict)
        TaskPlayAnim(CPlayer().Ped, HOLD_OUT.dict, HOLD_OUT.clip, 8.0, -8.0, -1, rageE.AF.UPPERBODY | rageE.AF.SECONDARY, 0.0, false, false, false)
        freeAnimDict()
    end

    local paid = Citizen.Await(pending)
    settling = nil

    StopAnimTask(CPlayer().Ped, HOLD_OUT.dict, HOLD_OUT.clip, 2.0)

    return paid == true
end

m:OnStart(function()
    inventory.RegisterHandContext("bill", function()
        local societyId, draft = nil, nil

        return {
            label = i18nU("bill"),
            distance = 3.0,
            canTarget = function()
                return draft ~= nil
            end,
            onStart = function()
                societyId, draft = fill()

                return draft ~= nil
            end,
            onInteract = function(targetServerId)
                return holdOut(societyId, draft, targetServerId)
            end,
            onCancel = function()
                m.CloseBillEditor()
                m:EmitServer("cancelTemporaryBill")

                if settling then
                    settling:resolve(false)
                end
            end
        }
    end)
end)
