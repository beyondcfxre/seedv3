--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('police')

local ui = Modules.Get('ui')

local openingSocietyId = nil
local openSocietyId = nil

local function notifyError(err)
    local label = s.Errors[err]

    if label then
        GAME.Notification(i18n(label))
    end
end

local function hideArchive()
    ui.vueUi:SendMessage({ action = 'bodycamReplays_setInterfaceData', data = { visible = false } })
    ui.vueUi:Unfocus()
end

function m.ClosePoliceBodycamReplays(societyId)
    if societyId and (openingSocietyId or openSocietyId) ~= societyId then
        return
    end

    openingSocietyId = nil

    if openSocietyId then
        openSocietyId = nil
        hideArchive()
    end
end

function m.OpenPoliceBodycamReplays(societyId)
    if openingSocietyId or openSocietyId then
        return
    end

    openingSocietyId = societyId

    m:EmitServerCb('police:openBodycamTerminal', function(err, access)
        if openingSocietyId ~= societyId then
            return
        end

        openingSocietyId = nil

        if err then
            notifyError(err)
            return
        end

        openSocietyId = societyId
        ui.vueUi:Focus(true, false)
        ui.vueUi:SendMessage({ action = 'bodycamReplays_setInterfaceData', data = { visible = true, canDelete = access.canDelete == true } })
    end, societyId)
end

m:OnStart(function()
    CreateThread(function()
        while not ui.IsReady() or not ui.vueUi do
            Wait(0)
        end

        ui.vueUi:on('message', function(data, cb)
            local action = data?.action

            if action == 'bodycamReplays_hideUI' then
                m.ClosePoliceBodycamReplays()
                cb({ success = true })
            elseif action == 'bodycamReplays_list' then
                local societyId = openSocietyId
                if not societyId then
                    cb({ success = false })
                    return
                end

                m:EmitServerCb('police:listBodycamRecordings', function(err, recordings, canDelete)
                    if err then
                        notifyError(err)
                        cb({ success = false })
                        return
                    end

                    cb({ success = true, recordings = recordings, canDelete = canDelete == true })
                end, societyId)
            elseif action == 'bodycamReplays_delete' then
                local societyId = openSocietyId
                if not societyId or type(data.id) ~= 'string' then
                    cb({ success = false })
                    return
                end

                m:EmitServerCb('police:deleteBodycamRecording', function(err)
                    if err then
                        notifyError(err)
                    end

                    cb({ success = err == nil })
                end, societyId, data.id)
            end
        end)
    end)
end)

m:OnStop(function()
    m.ClosePoliceBodycamReplays()
end)
