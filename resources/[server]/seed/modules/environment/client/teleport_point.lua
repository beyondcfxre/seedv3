--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm("environment")

local ui = Modules.Get('ui')

local rageMenu = Modules.Get('rage-menu')

local CONTROL_FRONTEND_ACCEPT <const> = 191

local openElevator = nil

local function pushData(data)
    ui.vueUi:SendMessage({ action = 'setInterfaceData', interfaceId = 'elevator', data = data })
end

local function showHints(elevator)
    CreateThread(function()
        local hints <const> = rageMenu.InstructionalButton.New()
        hints:Add(i18n('elevator_choose_floor'), CONTROL_FRONTEND_ACCEPT)
        hints:Add(i18n('go_back'), { key = 'Escape', pad = 'b' }, { onClick = m.CloseElevatorMenu })
        hints:Refresh()
        hints:Visible(true)

        while openElevator == elevator do
            hints:Draw()
            Wait(0)
        end

        hints:Destroy()
    end)
end

function m.OpenElevatorMenu(elevatorPointId, elevatorFloorIdx, elevatorFloors, name)
    if openElevator or not ui.vueUi then return end

    local floors = {}
    for i = 1, #elevatorFloors do
        floors[i] = { label = elevatorFloors[i].label }
    end

    openElevator = { id = elevatorPointId, floorIdx = elevatorFloorIdx, floors = elevatorFloors }

    ui.vueUi:Focus(true, false)
    showHints(openElevator)

    pushData({ visible = true, name = name or '', current = elevatorFloorIdx, floors = floors })
end

function m.CloseElevatorMenu()
    if not openElevator then return end

    openElevator = nil

    ui.vueUi:Unfocus()
    pushData({ visible = false })
end

local UiReceivers <const> = {
    ['elevator_select'] = function(data, cb)
        local elevator <const> = openElevator
        local floorIdx <const> = tonumber(data.floor)
        local floor <const> = elevator and floorIdx and elevator.floors[floorIdx]

        if not floor or floorIdx == elevator.floorIdx then
            cb({})
            return
        end

        local p = promise.new()
        m:TriggerServerCallback("teleportElevator", function(err)
            p:resolve(err)
        end, elevator.id, elevator.floorIdx, floorIdx)

        local err = Citizen.Await(p)

        cb({})

        if err then
            local errorLabel = m.Errors[err]

            if errorLabel then
                GAME.Notification(errorLabel)
            end

            return
        end

        m.CloseElevatorMenu()
        SEED.DoScreenFadeOut(400)
        Wait(400)

        GAME.Teleport(CPlayer().Ped, floor.coords, { noOffset = true })

        SEED.DoScreenFadeIn(600)
        Wait(600)
    end,

    ['elevator_hideUI'] = function(_, cb)
        m.CloseElevatorMenu()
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
