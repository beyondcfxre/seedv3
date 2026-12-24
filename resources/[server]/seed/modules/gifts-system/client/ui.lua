--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not Modules.Get('gifts-system'):CFG().Enabled then
    return
end

local m = iAm('gifts-system')

local CFG = m:CFG()

local ui = Modules.Get('ui')

local claimedCount = 0
local nextGiftAt = 0
local unlockToken = 0
local claimedLabels = {}
local claimsAwaitingReveal = {}

local function announceClaimedGift(day)
    local claim = claimsAwaitingReveal[day]
    if not claim or not claim.answered or not claim.revealed then
        return
    end

    claimsAwaitingReveal[day] = nil

    GAME.Notification(i18n('gifts_claimed', claimedLabels[day]))
end

local function getRemainingSeconds()
    if nextGiftAt == 0 then
        return 0
    end

    return math.max(0, math.ceil((nextGiftAt - GetGameTimer()) / 1000))
end

local function buildGifts()
    local gifts = {}
    local remaining = getRemainingSeconds()

    for day = 1, CFG.GiftMax do
        if day <= claimedCount then
            gifts[day] = { day = day, state = 'claimed', icon = m.GetGiftRewardIcon(CFG.GiftRewards[day]), label = claimedLabels[day] }
        elseif day == claimedCount + 1 and remaining == 0 then
            gifts[day] = { day = day, state = 'claimable' }
        elseif day == claimedCount + 1 then
            gifts[day] = { day = day, state = 'locked', unlocksIn = remaining }
        else
            gifts[day] = { day = day, state = 'locked' }
        end
    end

    return gifts
end

local function sendGifts()
    if not ui.vueUi then
        return
    end

    ui.vueUi:SendMessage({ action = 'pauseMenu_setGifts', gifts = buildGifts() })
end

local function scheduleUnlock()
    unlockToken = unlockToken + 1

    local delay = nextGiftAt - GetGameTimer()
    if delay <= 0 then
        return
    end

    local token = unlockToken

    SEED.SetTimeout(delay, function()
        if token ~= unlockToken then
            return
        end

        sendGifts()
    end)
end

function m.SetGiftsData(giftsClaimedCount, timeRemainingNextGift)
    claimedCount = giftsClaimedCount
    nextGiftAt = timeRemainingNextGift > 0 and (GetGameTimer() + timeRemainingNextGift * 1000) or 0

    sendGifts()
    scheduleUnlock()
end

local UiReceivers = {
    ['pauseMenu_claimGift'] = function(data, cb)
        local day = tonumber(data.day)
        if not day or day ~= claimedCount + 1 then
            sendGifts()
            cb({})
            return
        end

        local claim = { answered = false, revealed = false }
        claimsAwaitingReveal[day] = claim

        m:TriggerServerCallback('requestClaimGift', function(err, label)
            if err then
                claimsAwaitingReveal[day] = nil

                GAME.Notification(i18n('gifts_claim_failed'))
            else
                claimedCount = day
                claimedLabels[day] = label
                nextGiftAt = day < CFG.GiftMax and (GetGameTimer() + CFG.GiftCooldown * 1000) or 0

                claim.answered = true
                announceClaimedGift(day)
            end

            sendGifts()
            scheduleUnlock()

            cb({})
        end, day)
    end,

    ['pauseMenu_giftRevealed'] = function(data, cb)
        local day = tonumber(data.day)
        local claim = day and claimsAwaitingReveal[day]
        if claim then
            claim.revealed = true
            announceClaimedGift(day)
        end

        cb({})
    end
}

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        local receiver = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)

    sendGifts()
end)
