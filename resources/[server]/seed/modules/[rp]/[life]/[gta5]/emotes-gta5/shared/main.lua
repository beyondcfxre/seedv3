--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('emotes-gta5')

if IS_SERVER then
    m:LoadConfigs()
else
    m:LoadConfig('config.lua')
    m:LoadConfig('config/config.expressions.lua')
    m:LoadConfig('config/config.walks.lua')

    local LAZY_CONFIGS <const> = {
        Dances = 'config/config.dances.lua',
        Emotes = 'config/config.emotes.lua',
        Poses = 'config/config.poses.lua',
        PropEmotes = 'config/config.propemotes.lua',
        SharedEmotes = 'config/config.sharedemotes.lua',
    }
    local loadingLazyConfig = {}

    local cfg = m:CFG()

    function m.HasAnyLazyEmoteConfigLoaded()
        for key in pairs(LAZY_CONFIGS) do
            if rawget(cfg, key) ~= nil then
                return true
            end
        end

        return false
    end

    function m.ReleaseLazyEmoteConfigs()
        for key, configFile in pairs(LAZY_CONFIGS) do
            rawset(cfg, key, nil)
            if m.loadedConfigFiles then
                m.loadedConfigFiles[configFile] = nil
            end
        end
    end

    setmetatable(cfg, {
        __index = function(t, k)
            local configFile = LAZY_CONFIGS[k]
            if not configFile or loadingLazyConfig[k] then
                return nil
            end

            loadingLazyConfig[k] = true
            m:LoadConfig(configFile)
            loadingLazyConfig[k] = nil

            return rawget(t, k)
        end
    })
end

m.VehicleBlacklist = {}

function m.GetPropPlacement(placement)
    local idx = 1
    local offset, rotation = nil, nil

    if type(placement[idx]) == 'vector3' then
        offset = placement[idx]
        idx = idx + 1
    else
        offset = vec3(placement[idx] or 0.0, placement[idx + 1] or 0.0, placement[idx + 2] or 0.0)
        idx = idx + 3
    end

    if type(placement[idx]) == 'vector3' then
        rotation = placement[idx]
    else
        rotation = vec3(placement[idx] or 0.0, placement[idx + 1] or 0.0, placement[idx + 2] or 0.0)
    end

    return offset, rotation
end

function m.GetEmoteFileName(emoteType, emote)
    if emoteType == 'walks' then
        return ('%s-%s'):format(emoteType, emote[1])
    elseif emoteType == 'propEmotes' then
        return ('%s-%s-%s-%s'):format(emoteType, emote[1], emote[2], emote.options.propModel)
    end

    return ('%s-%s-%s'):format(emoteType, emote[1], emote[2])
end

m.SMOKE_EXHALE_STATE = 'smokingExhale'
m.SMOKING_HAND_TAKER = 'smoking'

function m.GetWeaponStyleFileName(styleId)
    return ('weapons-%s'):format((styleId:gsub(':', '-')))
end

function m.GetWeaponStyleTipFileName(styleId)
    return ('%s-tip'):format(m.GetWeaponStyleFileName(styleId))
end

function m.GetVehicleBlacklistFilePath()
    return ('%s/data/vehicle_blacklist.json'):format(m:GetPath())
end

function m.GetVehicleBlacklistIds()
    local emoteIds = {}

    for emoteId in pairs(m.VehicleBlacklist) do
        emoteIds[#emoteIds + 1] = emoteId
    end

    table.sort(emoteIds)

    return emoteIds
end

m:OnStart(function()
    local emoteIds = Utils.LoadJsonFile(CURRENT_RESOURCE, m.GetVehicleBlacklistFilePath()) or {}

    for i = 1, #emoteIds do
        m.VehicleBlacklist[emoteIds[i]] = true
    end
end)
