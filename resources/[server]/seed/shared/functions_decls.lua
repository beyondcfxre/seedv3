--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

function SEED.OnNet(eventName, eventRoutine) end

if IS_SERVER then
    function SEED.EmitClient(eventName, playerId, ...) end

    function SEED.EmitClients(eventName, playersId, ...) end

    function SEED.EmitClientsMap(eventName, playersIdMap, exceptId, ...) end

    function SEED.EmitLatentClient(eventName, playerId, bps, ...) end

    function SEED.EmitLatentClients(eventName, playersId, bps, ...) end

    function SEED.OnNetCb(eventName, eventRoutine) end

    function SEED.RegisterServerCallback(eventName, eventRoutine) end
else
    function SEED.EmitServer(eventName, ...) end

    function SEED.EmitLatentServer(eventName, bps, ...) end

    function SEED.EmitServerCb(eventName, cb, ...) end

    function SEED.TriggerServerCallback(eventName, cb, ...) end

    function SEED.EmitLatentServerCb(eventName, cb, bps, ...) end
end