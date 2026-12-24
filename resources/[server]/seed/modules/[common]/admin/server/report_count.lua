--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = Modules.Get('admin')

if not m then
    return
end

function m.SendReportCount(playerId)
    local player = SEED.GetPlayer(playerId)

    if not player or not m.HasPermission(player, 'take_reports') then
        return
    end

    m:EmitClient('openReportCountMenu', playerId, m.GetReportCounts())
end
