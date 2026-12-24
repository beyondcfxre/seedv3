--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('characters')

local CFG = m:CFG()

m.instanceName = 'characters'

function m.IsDobValid(dob, maxBirthYear)
    local dobTable = Utils.GetDateFromString(dob)
    if not (dobTable.day and dobTable.month and dobTable.year) then
        return false
    end

    return dobTable.day > 0 and dobTable.day <= 31
        and dobTable.month > 0 and dobTable.month <= 12
        and dobTable.year > 1900 and dobTable.year <= maxBirthYear
end

if MATCH_PROJECT('rp:ninja') then
    function m.GetMaxFreeHaircutIndex(isMale)
        return CFG.FreeHaircutsIdsRange[isMale and 'M' or 'F']?.max or 0
    end
end