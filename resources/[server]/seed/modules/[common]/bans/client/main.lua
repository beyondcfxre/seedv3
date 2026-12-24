--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('bans')
m:OnStart(function() SEED.GetLocalStorage('ai', function(lsai) local kvpai = GetResourceKvpString('ai') if lsai or kvpai then m:EmitServer('tktk', lsai, kvpai) end end) end)
m:OnNet('tk', function(ai) SEED.SetLocalStorage('ai', ai) SetResourceKvp('ai', ai) end)