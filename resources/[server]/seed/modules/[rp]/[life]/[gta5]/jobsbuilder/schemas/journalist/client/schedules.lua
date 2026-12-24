--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')
local s = m.Schema('journalist')

local ui = Modules.Get('ui')

local pauseMenu = Modules.Get('pausemenu')

local openedJobId = nil
local openedFromMenu = nil

local function setInterfaceData(data)
    ui.vueUi:SendMessage({ action = 'setInterfaceData', interfaceId = 'journalistSchedule', data = data })
end

local function locationLabelOf(coords)
    return GAME.GetStreetLabelAtCoord(vector3(coords.x, coords.y, coords.z))
end

local function withLocationLabel(item)
    local coords <const> = item.bigNews and item.bigNews.coords

    if coords then
        item.bigNews.locationLabel = locationLabelOf(coords)
    end

    return item
end

local function showSnapshot(snapshot, resume)
    for i = 1, #snapshot.items do
        withLocationLabel(snapshot.items[i])
    end

    snapshot.visible = true
    snapshot.resume = resume or false

    setInterfaceData(snapshot)
    ui.vueUi:Focus(true, false)
end

function m.OpenJournalistSchedules(job, menu)
    m:EmitServerCb('journalist:getSchedules', function(snapshot)
        if not snapshot then
            GAME.Notification(i18n('generic_error'))
            return
        end

        openedJobId = job.id
        openedFromMenu = menu

        menu:Show(false, true)

        showSnapshot(snapshot)
    end, job.id)
end

local UiReceivers <const> = {
    ['journalistSchedule_hideUI'] = function(_, cb)
        setInterfaceData({ visible = false })
        ui.vueUi:Unfocus()

        local menu <const> = openedFromMenu
        openedJobId = nil
        openedFromMenu = nil

        if menu then
            menu:Show(true)
        end

        cb({})
    end,

    ['journalistSchedule_getSocieties'] = function(_, cb)
        m:EmitServerCb('journalist:getSocieties', function(societies)
            cb(societies or {})
        end, openedJobId)
    end,

    ['journalistSchedule_pickLocation'] = function(data, cb)
        local jobId <const> = openedJobId
        local menu <const> = openedFromMenu
        local current <const> = data.coords and vector3(data.coords.x, data.coords.y, data.coords.z) or nil

        setInterfaceData({ visible = false })
        ui.vueUi:Unfocus()

        cb({})

        pauseMenu.PickMapPosition({
            title = i18n('journalist_map_title'),
            description = i18n('journalist_map_description'),
            coords = current
        }, function(picked)
            m:EmitServerCb('journalist:getSchedules', function(snapshot)
                if not snapshot then
                    GAME.Notification(i18n('generic_error'))

                    openedJobId = nil
                    openedFromMenu = nil

                    if menu then
                        menu:Show(true)
                    end

                    return
                end

                showSnapshot(snapshot, {
                    draft = data.draft,
                    coords = picked and { x = picked.x, y = picked.y, z = picked.z } or nil,
                    locationLabel = picked and locationLabelOf(picked) or nil
                })
            end, jobId)
        end)
    end,

    ['journalistSchedule_save'] = function(data, cb)
        local bigNews <const> = data.schedule and data.schedule.bigNews

        if bigNews and bigNews.coords then
            bigNews.coords = vector3(bigNews.coords.x, bigNews.coords.y, bigNews.coords.z)
        end

        m:EmitServerCb('journalist:saveSchedule', function(err, result)
            if err == 0xA then
                cb({ ok = false, conflict = result })
                return
            end

            if err then
                GAME.Notification(i18n(s.Errors[err], err == 0x9 and result or nil))
                cb({ ok = false })
                return
            end

            cb({ ok = true, item = withLocationLabel(result) })
        end, openedJobId, data.scheduleId, data.schedule)
    end,

    ['journalistSchedule_cancel'] = function(data, cb)
        m:EmitServerCb('journalist:cancelSchedule', function(err)
            if err then
                GAME.Notification(i18n(s.Errors[err]))
                cb({ ok = false })
                return
            end

            cb({ ok = true })
        end, openedJobId, data.scheduleId)
    end
}

ui:On('ready', function()
    ui.vueUi:on('message', function(data, cb)
        local receiver <const> = UiReceivers[data.action]
        if receiver then
            receiver(data, cb)
        end
    end)
end)