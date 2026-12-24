--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('tv-gta5')

m.StateBagKey = 'tvData'
m.StartTimeoutMs = 5000
m.DefaultDurationSeconds = 60

local CFG = m:CFG()

local worldEditorMod = Modules.Get('world-editor')

local tvModelsByHash = {}
local tvModelHashes = {}
local bigScreenModelHashes = {}

local function indexSettings()
    table.wipe(tvModelsByHash)
    table.wipe(tvModelHashes)
    table.wipe(bigScreenModelHashes)

    for _, tvModel in ipairs(CFG.TvModels or {}) do
        local raw = tvModel.model
        local hash = type(raw) == 'string' and GetHashKey(raw) or tonumber(raw)
        if hash and hash == hash and hash ~= math.huge and hash ~= -math.huge then
            hash = math.tointeger(hash) or math.floor(hash)
            if hash > 0x7FFFFFFF then
                hash = hash - 0x100000000
            end

            tvModelsByHash[hash] = {
                scale = tvModel.scale,
                offset = tvModel.offset,
                rotation = tvModel.rotation,
                renderDist = tvModel.renderDist ~= 0 and tvModel.renderDist or nil,
                bigScreen = tvModel.bigScreen == true,
            }

            tvModelHashes[#tvModelHashes + 1] = hash

            if tvModel.bigScreen then
                bigScreenModelHashes[#bigScreenModelHashes + 1] = hash
            end
        end
    end
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', function(changed)
    if worldEditorMod.HasSettingChanged(changed, 'TvModels') then
        indexSettings()
    end
end)

function m.GetTvModelConfig(modelHash)
    if type(modelHash) == 'number' and modelHash > 0x7FFFFFFF then
        modelHash = modelHash - 0x100000000
    end
    return tvModelsByHash[modelHash]
end

function m.GetTvModelHashes()
    return tvModelHashes
end

function m.GetBigScreenModelHashes()
    return bigScreenModelHashes
end

function m.IsBigScreenModel(modelHash)
    local tvModel = m.GetTvModelConfig(modelHash)
    return tvModel ~= nil and tvModel.bigScreen
end
