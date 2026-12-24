--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('jobsbuilder')

local govTerritories = Modules.Get('gov-territories')

m:LoadConfig('schemas/government/config.lua', false, {
    SetSchemaCFG = ConfigOverrides.Sink(function(name, cfg)
        m.Schema(name):Set('cfg', cfg)
    end),
    GovTerritory = govTerritories.GovTerritory
})