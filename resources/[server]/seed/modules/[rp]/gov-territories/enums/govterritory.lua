--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('gov-territories')

if MAP == 'ninja' then
    m.GovTerritory = {
        KONOHA = 1,
        SUNA = 2
    }

    m.GovTerritoryList = { m.GovTerritory.KONOHA, m.GovTerritory.SUNA }
    m.GovTerritoryLabels = { "Konoha", "Suna" }
elseif MAP == 'london' then
    m.GovTerritory = {
        LONDON = 1
    }

    m.GovTerritoryList = { m.GovTerritory.LONDON }
    m.GovTerritoryLabels = { "Londres" }
else
    m.GovTerritory = {
        LOS_SANTOS_COUNTY = 1,
        BLAINE_COUNTY = 2,
        CAYO_PERICO = 3,
        ROX_WOOD = 4
    }

    m.GovTerritoryList = { m.GovTerritory.LOS_SANTOS_COUNTY, m.GovTerritory.BLAINE_COUNTY, m.GovTerritory.CAYO_PERICO }
    m.GovTerritoryLabels = { "Los Santos County", "Blaine County", "Cayo Perico" }
end

m.GovTerritory.DEFAULT = 1
