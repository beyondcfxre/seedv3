--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local svMode = nil
local cdnUrlSetting = ''

if Package and Package.Require then
    IS_SERVER = Server ~= nil
    CURRENT_RESOURCE = Package.GetName() or 'seed'
    VERSION = Package.GetVersion() or '1.0.0'

    if IS_SERVER then
        MAP = Server.GetMap()

        local svSettings = Server.GetCustomSettings()

        LITTLE_BIRDS_MODE = svSettings.little_birds_mode == true
        NO_ASSETS = svSettings.sv_noAssets == true

        PROJECT = svSettings.sv_projectType or 'rp:life'
        Server.SetValue('sv_projectType', PROJECT, true)
        PROJECT_ATTRIBUTES_RAW = svSettings.sv_projectAttributes or ''
        Server.SetValue('sv_projectAttributes', PROJECT_ATTRIBUTES_RAW, true)

        svMode = svSettings.sv_mode or 'PROD'
        Server.SetValue('sv_mode', svMode, true)
        SERVER_ID = svSettings.sv_id or 'unity'
        Server.SetValue('sv_id', SERVER_ID, true)
        SERVER_NAME = svSettings.sv_simpleName or 'ServerName'
        Server.SetValue('sv_simpleName', SERVER_NAME, true)
        cdnUrlSetting = svSettings.seed_cdnUrl or ''
        Server.SetValue('seed_cdnUrl', cdnUrlSetting, true)
    else
        MAP = Client.GetMap()

        PROJECT = Client.GetValue('sv_projectType') or 'rp:life'
        PROJECT_ATTRIBUTES_RAW = Client.GetValue('sv_projectAttributes') or ''
        svMode = Client.GetValue('sv_mode') or 'PROD'
        SERVER_ID = Client.GetValue('sv_id') or 'unity'
        SERVER_NAME = Client.GetValue('sv_simpleName') or 'ServerName'
        cdnUrlSetting = Client.GetValue('seed_cdnUrl') or ''
    end

    GAMENAME = 'nanos'
    IS_NANOS = true
    PRODUCT_NAME = 'nanos world'
else
    IS_SERVER = IsDuplicityVersion()
    CURRENT_RESOURCE = GetCurrentResourceName() or 'seed'
    VERSION = GetResourceMetadata(CURRENT_RESOURCE, 'version', 0) or '1.0.0'
    MAP = GetConvar('sv_map', GAMENAME) or 'gta5'

    PROJECT = GetConvar('sv_projectType', 'rp:life')
    PROJECT_ATTRIBUTES_RAW = GetConvar('sv_projectAttributes', '')

    svMode = GetConvar('sv_mode', 'PROD')
    SERVER_ID = GetConvar('sv_id', 'unity')
    SERVER_NAME = GetConvar('sv_simpleName', 'ServerName')
    cdnUrlSetting = GetConvar('seed_cdnUrl', '')

    IS_CFX = true
    IS_RAGE = true

    local gameName = nil

    if IS_SERVER then
        LITTLE_BIRDS_MODE = GetConvarBool('little_birds_mode', false)
        NO_ASSETS = GetConvarBool('sv_noAssets', false)

        gameName = GetConvar('gamename', 'gta5')

        if gameName == 'gta5' and CreateVoiceChannel ~= nil then
            gameName = 'gta5g9'
        end
    else
        local platformGameMap = {
            ['fivem'] = 'gta5',
            ['libertym'] = 'gta4',
            ['rdr3'] = 'rdr3'
        }

        gameName = platformGameMap[GetGameName()]

        if gameName == 'gta5' and IsGameEnhancedVersion() then
            gameName = 'gta5g9'
        end
    end

    if gameName == 'gta5' then
        GAMENAME = 'gta5'
        FULL_GAMENAME = 'gta5'
        IS_GTA = true
        IS_GTA5 = true
        IS_GTA5_G8 = true
        PRODUCT_NAME = 'FiveM'
    elseif gameName == 'gta5g9' then
        GAMENAME = 'gta5'
        FULL_GAMENAME = 'gta5g9'
        IS_GTA = true
        IS_GTA5 = true
        IS_GTA5_G9 = true
        PRODUCT_NAME = 'FiveM Enhanced'
    elseif gameName == 'gta4' then
        GAMENAME = 'gta4'
        FULL_GAMENAME = 'gta4'
        IS_GTA = true
        IS_GTA4 = true
        PRODUCT_NAME = 'LibertyM'
    elseif gameName == 'rdr3' then
        GAMENAME = 'rdr3'
        FULL_GAMENAME = 'rdr3'
        IS_RDR = true
        IS_RDR3 = true
        PRODUCT_NAME = 'RedM'
    else
        GAMENAME = 'gta5'
        FULL_GAMENAME = 'gta5'
        PRODUCT_NAME = 'Unknown'
    end
end

DEV_RC = svMode == 'DEV_RC'
DEV = DEV_RC or svMode == 'DEV'
PROD = not DEV_RC and not DEV

if DEV and IS_SERVER then
    SetConvar('sv_devMode', 'true')
end

eServerType = {
    PNP = 0,
    UNITY = 1,
    HURRICANE = 2
}

local serverSlugMap <const> = {
    ['unity'] = '7t03b3',
    ['unity_legacy'] = '938j2x',
    ['unity_state'] = '8d35a4',
    ['fratworld'] = '75w2jsub'
}

function CHECK_SERVER_ID(server)
    if server == SERVER_ID then
        return true
    end

    local serverSlug = serverSlugMap[server]
    return serverSlug and serverSlug == SERVER_ID
end

function GET_SERVER_SLUG()
    return serverSlugMap[SERVER_ID] or SERVER_ID
end

function GET_CDN_URL()
    local url = cdnUrlSetting:match('^%s*(.-)%s*$'):gsub('/+$', '')

    if url == '' then
        return 'https://cdn.slanting.io/servers/' .. GET_SERVER_SLUG()
    end

    return url
end

function RESOLVE_CDN_URL(pathOrUrl)
    if pathOrUrl:find('^%a[%w+.%-]*:') or pathOrUrl:find('^//') then
        return pathOrUrl
    end

    return ('%s/%s'):format(GET_CDN_URL(), (pathOrUrl:gsub('^/+', '')))
end

local serverType = eServerType.PNP

if CHECK_SERVER_ID('unity') or CHECK_SERVER_ID('unity_legacy') or CHECK_SERVER_ID('unity_london_wl') then
    serverType = eServerType.UNITY
elseif CHECK_SERVER_ID('hurricane') or CHECK_SERVER_ID('hurricane') then
    serverType = eServerType.HURRICANE
end

function CHECK_SERVER(svType)
    return serverType == svType
end

local function stringsplit(s, sep)
    local t = {}

    for str in s:gmatch(('([^%s]+)'):format(sep or '%s')) do
        t[#t + 1] = str
    end

    return t
end

local projectParts <const> = stringsplit(PROJECT, ':')

function MATCH_PROJECT(projectMatch)
    local projectMatchParts = stringsplit(projectMatch, ':')

    for i = 1, #projectMatchParts do
        local projectMatchPart = projectMatchParts[i]

        if projectMatchPart == '*' or projectMatchPart == projectParts[i] then
            if i == #projectMatchParts then
                return true
            end
        else
            break
        end
    end

    return false
end

local projectAttributes <const> = {}

local projectAttributesRawParts <const> = stringsplit(PROJECT_ATTRIBUTES_RAW, ',')
for i = 1, #projectAttributesRawParts do
    local projectAttributesRawPart <const> = projectAttributesRawParts[i]
    local startPos <const> = string.find(projectAttributesRawPart, '=')

    if startPos then
    else
        projectAttributes[projectAttributesRawPart] = true
    end
end

function HAS_PROJECT_ATTRIBUTE(name)
    return projectAttributes[name] ~= nil
end

function IS_PROJECT_ATTRIBUTE(name)
    return projectAttributes[name] == true
end

function GET_PROJECT_ATTRIBUTE(name)
    return projectAttributes[name]
end

local assetCache = {}

function HAS_ASSET(name)
    if assetCache[name] == nil then
        local state = GetResourceState(name)

        if IS_SERVER then
            assetCache[name] = state == 'started' or state == 'starting'
        else
            assetCache[name] = state ~= 'missing'
        end
    end

    return assetCache[name]
end
