--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('billboards-gta5')

if not m then
    return
end

m:OnNetCb('getBillboards', function(_playerId, reply)
    reply(m.GetCatalog())
end)

m:OnNetCb('getSettings', function(_playerId, reply)
    reply(m.Settings or m.LoadSettings())
end)

m:OnNet('reserveBillboard', function(playerId, billboardId, days, imageUrl, jobId)
    local player = SEED.GetPlayer(playerId)

    if not player then
        return
    end

    if type(billboardId) ~= 'string' and type(billboardId) ~= 'number' then
        return
    end

    if type(jobId) ~= 'string' and jobId ~= nil then
        return
    end

    local ok, errCode = m.Reserve(tostring(billboardId), days, imageUrl, jobId, player)

    if ok then
        player:Notify(i18n('billboards_reserved'))
        return
    end

    if errCode == 0x2 then
        player:Notify(i18n('billboards_no_permission'))
    elseif errCode == 0x3 then
        player:Notify(i18n('invalid_input'))
    else
        player:Notify(i18n('generic_error'))
    end
end)

m:OnNet('deleteBillboardAsStaff', function(playerId, billboardId)
    local player = SEED.GetPlayer(playerId)

    if not player or (type(billboardId) ~= 'string' and type(billboardId) ~= 'number') then
        return
    end

    if not player:HasPermission('staff_remove_billboards') then
        player:Notify(i18n('billboards_no_permission'))
        return
    end

    if m.DeleteReservation(tostring(billboardId), player, true) then
        player:Notify(i18n('billboards_reservation_removed'))
    else
        player:Notify(i18n('generic_error'))
    end
end)

m:OnNetCb('admin:getBillboardSettings', function(playerId, reply)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:HasPermission('staff_remove_billboards') then
        return reply(nil)
    end

    reply(m.Settings or m.LoadSettings())
end)

m:OnNetCb('admin:setBillboardSetting', function(playerId, reply, setting, value)
    local player = SEED.GetPlayer(playerId)

    if not player or not player:HasPermission('staff_remove_billboards') then
        return reply(0x2)
    end

    if setting ~= 'pricePerFacePerDay' and setting ~= 'maxReservationDays' then
        return reply(0x3)
    end

    local ok, errCode = m.UpdateSettings({ [setting] = value })

    reply((not ok) and (errCode or 0x1) or nil)
end)

m:OnStart(function()
    m.Load()
end)
