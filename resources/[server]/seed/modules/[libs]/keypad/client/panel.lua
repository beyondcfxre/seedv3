--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('keypad')

local ui = Modules.Get('ui')

local items = Modules.Get('items')

local FOCUS_OWNER <const> = 'keypad'
local VERIFY_TIMEOUT <const> = 8000
local SUCCESS_HOLD <const> = 450
local REFUSED_HOLD <const> = 700
local WATCH_INTERVAL <const> = 200

local panel = nil

local listenedFrame = nil

local function playSound(sound)
    PlaySoundFrontend(-1, sound[1], sound[2], true)
end

local function closePanel(result)
    local p = panel

    if not p then
        return
    end

    panel = nil

    if p.respond then
        p.respond({ accepted = false })
        p.verifying, p.respond = nil, nil
    end

    local frame = ui.vueUi

    if frame then
        frame:SendMessage({ action = 'keypad_hide' })
        frame:Unfocus(FOCUS_OWNER)
    end

    if p.options.onClose then
        local ok, err = pcall(p.options.onClose, result)

        if not ok then
            IO.Warn(('keypad: onClose failed (%s)'):format(tostring(err)))
        end
    end
end

local function answer(p, token, accepted, putAway)
    if panel ~= p or p.verifying ~= token then
        return
    end

    local respond = p.respond
    p.verifying, p.respond = nil, nil

    if not accepted then
        playSound(m.Sounds.error)

        if putAway then
            p.refused = true
            respond({ accepted = false, putAway = true })

            m:Thread(function()
                Wait(REFUSED_HOLD)

                if panel == p then
                    closePanel('refused')
                end
            end)

            return
        end

        respond({ accepted = false })
        return
    end

    p.accepted = true
    playSound(m.Sounds.success)
    respond({ accepted = true })

    m:Thread(function()
        Wait(SUCCESS_HOLD)

        if panel == p then
            closePanel('success')
        end
    end)
end

local receivers <const> = {
    keypad_key = function(_, cb)
        if panel then
            playSound(m.Sounds.key)
        end

        cb({})
    end,

    keypad_submit = function(data, cb)
        local p = panel

        if not p or p.verifying or p.accepted or p.refused then
            cb({ accepted = false })
            return
        end

        local code = data.code

        if type(code) ~= 'string' or not code:match('^%d+$') or #code < p.minDigits or #code > p.maxDigits then
            playSound(m.Sounds.error)
            cb({ accepted = false })
            return
        end

        local token = {}
        p.verifying, p.respond = token, cb

        m:Thread(function()
            Wait(VERIFY_TIMEOUT)

            if panel == p and p.verifying == token then
                IO.Warn('keypad: no answer for the code')
                answer(p, token, false)
            end
        end)

        local ok, err = pcall(p.options.verify, code, function(accepted, putAway)
            answer(p, token, accepted == true, putAway == true)
        end)

        if not ok then
            IO.Warn(('keypad: verify failed (%s)'):format(tostring(err)))
            answer(p, token, false)
        end
    end,

    keypad_close = function(_, cb)
        if panel and not panel.accepted then
            closePanel('cancel')
        end

        cb({})
    end,
}

local function listen(frame)
    if listenedFrame == frame then
        return
    end

    listenedFrame = frame

    frame:on('message', function(data, cb)
        local receiver = receivers[data.action]

        if receiver then
            receiver(data, cb)
        end
    end)
end

local function watch(p)
    while panel == p do
        local player = CPlayer()

        if player.Dead or player.KnockedOut or IsPedRagdoll(player.Ped)
            or (items and items.IsPlayerCuffed and items.IsPlayerCuffed()) then
            closePanel('interrupted')
            return
        end

        Wait(WATCH_INTERVAL)
    end
end

function m.OpenPanel(options)
    local frame = ui and ui.vueUi

    if panel or not frame or type(options) ~= 'table' or type(options.verify) ~= 'function' then
        return false
    end

    if CPlayer().Dead then
        return false
    end

    listen(frame)

    panel = {
        options = options,
        minDigits = options.minDigits or 1,
        maxDigits = options.maxDigits or 6,
    }

    local p = panel

    frame:Focus(true, false, FOCUS_OWNER)
    frame:SendMessage({ action = 'keypad_show', maxDigits = p.maxDigits })

    m:Thread(function()
        watch(p)
    end)

    return true
end

function m.IsPanelOpen()
    return panel ~= nil
end

function m.ClosePanel()
    closePanel('cancel')
end
