--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('admin')
local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

m.DefaultReportPriority = 1000

m.MaxGivenSocietyVehicles = 50

local addableRanks = {}
local isRankAddable = {}
local tagColorPerRankHash = {}
local reportPriorityPerRank = {}

local function indexSettings()
    table.wipe(addableRanks)
    table.wipe(isRankAddable)
    table.wipe(tagColorPerRankHash)
    table.wipe(reportPriorityPerRank)

    for _, rankCfg in ipairs(CFG.Ranks or {}) do
        if rankCfg.canBeAdded then
            addableRanks[#addableRanks + 1] = rankCfg.rank
            isRankAddable[rankCfg.rank] = true
        end

        tagColorPerRankHash[GetHashKey(rankCfg.rank)] = rankCfg.tagColor
        reportPriorityPerRank[rankCfg.rank] = rankCfg.reportPriority
    end

    table.sort(addableRanks)
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'Ranks') then
        indexSettings()
    end
end)

function m.GetAddableRanks()
    return addableRanks
end

function m.IsRankAddable(rankName)
    return isRankAddable[rankName] == true
end

function m.GetRankTagColor(rankHash)
    return tagColorPerRankHash[rankHash] or 0
end

function m.GetRankReportPriority(rankName)
    return reportPriorityPerRank[rankName] or m.DefaultReportPriority
end

local function checkType(value, expectedType)
    return value ~= nil and type(value) == expectedType
end

function m.IsValidWarn(obj)
    if not (
        checkType(obj.id, "number") or
        checkType(obj.label, "string") or
        checkType(obj.expirationTime, "number") or
        checkType(obj.stages, "table")
    ) then
        return
    end

    if not checkType(obj.stages, "table") or #obj.stages == 0 then
        return
    end

    obj.label = Utils.ValidateInputString(obj.label, { allowAllCharacters = true, collapseWhitespace = true })
    if not obj.label then
        return
    end

    return true
end

local WorldSync = Modules.Get('world-sync')

m.PersistentPropsSync = WorldSync.RegisterChannel('persistent_props', {
    priority = WorldSync.Priority.P1,
    idType = 'str',
    spatial = true,
    posField = 'coords',
    codec = {
        { 'model', 'u32' },
        { 'coords', 'vec3_q' },
        { 'rx', 'i16_s', 180 },
        { 'ry', 'i16_s', 180 },
        { 'rz', 'i16_s', 180 },
        { 'sx', 'u16_s', 1000 },
        { 'sy', 'u16_s', 1000 },
        { 'sz', 'u16_s', 1000 },
        { 'flags', 'bitmask', { 'freezeState', 'modelSigned', 'hasScale' } },
    },
})

function m.NormalizeAngle(angle)
    if type(angle) ~= 'number' or angle ~= angle or angle == math.huge or angle == -math.huge then
        return 0.0
    end
    return ((angle + 180.0) % 360.0) - 180.0
end

function m.EncodePersistentPropKey(id)
    local bytes = ObjectId.ToBytes(id)
    if bytes then
        return '\1' .. bytes
    end
    return '\0' .. tostring(id)
end

function m.DecodePersistentPropKey(key)
    local tag = string.byte(key, 1)
    if tag == 1 and #key == 13 then
        return ObjectId.FromBytes(string.sub(key, 2))
    elseif tag == 0 then
        return string.sub(key, 2)
    end
    if #key == 12 then
        return ObjectId.FromBytes(key)
    end
    return key
end