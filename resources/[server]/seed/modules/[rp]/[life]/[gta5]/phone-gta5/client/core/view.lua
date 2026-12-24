--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m <const> = iAm('phone-gta5')

local target <const> = Modules.Get('target')

local MAX_DISTANCE <const> = 3.0

local viewing

local function serverIdOf(ped)
    local player = NetworkGetPlayerIndexFromPed(ped)

    return player ~= -1 and GetPlayerServerId(player) or nil
end

local function stop(tellServer)
    if not viewing then
        return
    end

    viewing = nil
    m.UI.Send('view:close')

    if tellServer then
        m:EmitServer('phone:view:stop')
    end
end

local function watch()
    CreateThread(function()
        local viewed <const> = viewing

        while viewing == viewed do
            local player = GetPlayerFromServerId(viewed)
            local ped = player ~= -1 and GetPlayerPed(player) or 0

            if ped == 0 or not Player(viewed).state.phoneOpen or IsPedDeadOrDying(PlayerPedId(), true)
                or #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(ped)) > MAX_DISTANCE then
                stop(true)
                return
            end

            Wait(100)
        end
    end)
end

m:OnStart(function()
    target.Player({ distance = MAX_DISTANCE })
        :AddOption(i18n("phone_view_option"), 'smartphone')
        :ShowWhen(function(ctx)
            local serverId = serverIdOf(ctx.entity)

            return serverId ~= nil and not m.impl.IsOpen() and GlobalState['phone:viewTurn'] == true
                and Player(serverId).state.phoneOpen == true
        end)
        :on('select', function(ctx)
            local serverId = serverIdOf(ctx.entity)

            if serverId then
                m:EmitServer('phone:view:request', serverId)
            end
        end)
end)

m:OnNet('phone:view:ask', function(requester)
    GAME.ChoiceNotification(i18n("phone"), i18n("request"), i18n("phone_view_request_text"), nil, nil, function()
        m:EmitServer('phone:view:answer', requester, true)
    end, function()
        m:EmitServer('phone:view:answer', requester, false)
    end)
end)

m:OnNet('phone:view:mirror', function(on, viewer, turn)
    m.UI.Send('view:mirror', { on = on == true, to = viewer, turn = turn })
end)

m.UI.On('viewPeer', function(data, cb)
    cb('ok')

    if type(data) == 'table' and type(data.peerId) == 'string' and type(data.to) == 'number' then
        m:EmitServer('phone:view:peer', data.peerId, data.to)
    end
end)

m:OnNet('phone:view:full', function()
    GAME.Notification(i18n("phone_view_full"))
end)

m:OnNet('phone:view:unavailable', function()
    GAME.Notification(i18n("phone_view_unavailable"))
end)

m:OnNet('phone:view:start', function(targetId, turn)
    if m.impl.IsOpen() then
        m:EmitServer('phone:view:stop')
        return
    end

    viewing = targetId
    m.UI.Send('view:open', { turn = turn })
    watch()
end)

m:OnNet('phone:view:peer', function(peerId)
    if viewing then
        m.UI.Send('view:peer', { peerId = peerId })
    end
end)

m:OnNet('phone:view:stop', function()
    stop(false)
end)

m.UI.On('viewEnd', function(data, cb)
    cb('ok')

    if viewing then
        if type(data) == 'table' and data.failed == true then
            GAME.Notification(i18n("phone_view_failed"))
        end

        stop(true)
    end
end)

m:On('phoneToggled', function(open)
    if open then
        stop(true)
    end
end)
