--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

SEED.BootAt = os.time()
SEED.IsShuttingDown = false

local ownerIdentifiers = {}

for _, list in ipairs({ GlobalCFG.Owners or {} }) do
    for _, identifier in ipairs(list) do
        ownerIdentifiers[identifier] = true
    end
end

for identifier in (GetConvar('seed_ownerIdentifiers', ''):gmatch('[^,%s]+')) do
    ownerIdentifiers[identifier] = true
end

function SEED.IsOwnerIdentifier(identifier)
    return identifier ~= nil and ownerIdentifiers[identifier] == true
end

local function resolveUrls(urls)
    local resolved = {}

    for _, url in ipairs(type(urls) == 'table' and urls or {}) do
        if type(url) == 'string' and url ~= '' then
            resolved[#resolved + 1] = RESOLVE_CDN_URL(url)
        end
    end

    return resolved
end

local function buildLoadingScreenData()
    local config = GlobalCFG.LoadingScreen

    if type(config) ~= 'table' then
        return {}
    end

    local data = {
        ui = config.ui,
        color = config.color,
        tips = config.tips,
        tipHoldMs = config.tipHoldMs,
    }

    if type(config.videoUrl) == 'string' and config.videoUrl ~= '' then
        data.videoUrl = RESOLVE_CDN_URL(config.videoUrl)
    end

    if type(config.images) == 'table' then
        data.images = {
            urls = resolveUrls(config.images.urls),
            holdMs = config.images.holdMs,
            fadeMs = config.images.fadeMs,
            shuffle = config.images.shuffle,
        }
    end

    if type(config.logo) == 'table' and type(config.logo.url) == 'string' then
        data.logo = { url = RESOLVE_CDN_URL(config.logo.url) }
    elseif config.logo == nil and SEED.Theme and SEED.Theme.logo_url then
        data.logo = { url = SEED.Theme.logo_url }
    end

    if type(config.music) == 'table' then
        data.music = {
            urls = resolveUrls(config.music.urls),
            volume = config.music.volume,
            fadeInMs = config.music.fadeInMs,
        }
    end

    return data
end

AddEventHandler('playerConnecting', function(_, _, deferrals)
    deferrals.handover(buildLoadingScreenData())
end)

function SEED.EnsurePlayer(src)
    src = tonumber(src)

    if not src or src <= 0 or not GetPlayerName(src) then
        return nil
    end

    if SEED.Players[src] then
        return SEED.Players[src]
    end

    local ok, err = xpcall(function()
        local player = SEED.CreatePlayer(src)
        player.isOwner = SEED.IsOwnerIdentifier(player:GetIdentifier('license')) or SEED.IsOwnerIdentifier(player:GetIdentifier('fivem'))
        player:ApplyRoles()

        IO.Debug(('player %d (%s) created'):format(src, player:GetName()))
        SEED.Emit('player:created', player)
    end, debug.traceback)

    if not ok then
        IO.Warn(('player %d creation failed:\n%s'):format(src, tostring(err)))
    end

    return SEED.Players[src]
end

AddEventHandler('playerJoining', function()
    SEED.EnsurePlayer(source)
end)

CreateThread(function()
    for _, playerId in ipairs(GetPlayers()) do
        SEED.EnsurePlayer(playerId)
    end
end)

AddEventHandler('playerDropped', function(reason)
    local src = source
    local player = SEED.GetPlayer(src)

    if not player then
        return
    end

    if player:GetCharacter() then
        SEED.SavePlayerPosition(player)
        player:Save()
        SEED.Emit('player:characterDropped', player)
    end

    SEED.Emit('player:dropped', player, reason)
    player:Destroy()

    IO.Debug(('player %d dropped (%s)'):format(src, tostring(reason)))
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= CURRENT_RESOURCE then
        return
    end

    SEED.IsShuttingDown = true

    for _, player in pairs(SEED.GetPlayers()) do
        if player:GetCharacter() then
            SEED.SavePlayerPosition(player)
            player:Save()
        end
    end

    DB.Flush()
end)

function SEED.RefreshCharacterSocieties(character)
    local societies = character and character.societies
    if type(societies) ~= 'table' then
        return
    end

    local societyMod = Modules and Modules.Get and Modules.Get('society')

    for i = 1, #societies do
        local entry = societies[i]
        local society = societyMod and societyMod.GetSociety and entry and entry.id and societyMod.GetSociety(entry.id)

        if society and societyMod.BuildMembership then
            local rebuilt = societyMod.BuildMembership(society, entry.gradeId, entry.inService)

            for key, value in pairs(entry) do
                if rebuilt[key] == nil then
                    rebuilt[key] = value
                end
            end

            societies[i] = rebuilt
        elseif type(entry) == 'table' then
            entry.grades = entry.grades or {}
            entry.extra = entry.extra or {}
            entry.settings = entry.settings or {}
            entry.permissionsGroups = entry.permissionsGroups or {}
        end
    end
end

function SEED.SelectCharacter(player, character)
    character.statuses = character.statuses or {}
    character.currencies = character.currencies or {}
    character.skills = character.skills or {}
    character.societies = character.societies or {}
    character.vehicles = character.vehicles or {}

    SEED.NormalizeStatuses(character)

    SEED.RefreshCharacterSocieties(character)

    player:SetCharacter(character)

    for currencyName, definition in pairs(GlobalCFG.Currencies or {}) do
        if character.currencies[currencyName] == nil then
            character.currencies[currencyName] = {
                name = currencyName,
                amount = definition.start or 0,
            }
        end
    end

    player:SetSession('positionReady', false)

    SEED.Emit('player:characterSelected', player, character)
    return character
end

function SEED.UnloadCharacter(player)
    if not player:GetCharacter() then
        return
    end

    SEED.SavePlayerPosition(player)
    player:SaveCharacter()

    player:SetCharacter(nil)
    SEED.Emit('player:characterUnloaded', player)
end

function SEED.GetStatus(player, statusType)
    local character = player:GetCharacter()

    if not character or not character.statuses then
        return 0
    end

    local status = character.statuses[statusType]

    if type(status) == 'table' then
        return math.floor(tonumber(status.amount) or 0)
    end

    return math.floor(tonumber(status) or 0)
end

function SEED.SetStatus(player, statusType, amount)
    local character = player:GetCharacter()
    local definition = GlobalCFG.Statuses and GlobalCFG.Statuses[statusType]

    if not character or not definition then
        return
    end

    character.statuses = character.statuses or {}

    local status = character.statuses[statusType]

    if type(status) ~= 'table' then
        status = { amount = tonumber(status) or 0, maximum = definition.maximum or 100 }
        character.statuses[statusType] = status
    end

    local maximum = tonumber(status.maximum) or tonumber(definition.maximum) or 100
    local value = math.max(0, math.min(maximum, tonumber(amount) or 0))

    status.amount = value
    status.maximum = maximum

    SEED.EmitClient('status:amountUpdated', player.source, statusType, value)
    SEED.Emit('player:statusUpdated', player, statusType, value)
end

function SEED.AddStatus(player, statusType, amount)
    SEED.SetStatus(player, statusType, SEED.GetStatus(player, statusType) + amount)
end

function SEED.RemoveStatus(player, statusType, amount)
    SEED.SetStatus(player, statusType, SEED.GetStatus(player, statusType) - amount)
end

function SEED.TransferMoney(player, currencyName, from, amount)
    amount = math.floor(amount or 0)

    if amount <= 0 or not from:HasEnoughCurrency(currencyName, amount) then
        return false
    end

    local taken = from:RemoveCurrency(currencyName, amount, 'transfer')

    if not taken then
        return false
    end

    player:AddCurrency(currencyName, amount, 'transfer')
    return true
end

CreateThread(function()
    DB.Initialize()

    while not AUTH do
        Wait(0)
    end

    AUTH.Initialize()
end)

function SEED.StartModule(module)
    if module.state == 'started' or module.state == 'starting' then
        return
    end

    module:EmitSync('settingsInit')
    module:Start()
end

CreateThread(function()
    Wait(500)

    while not DB.IsReady() do
        Wait(100)
    end

    for _, module in ipairs(Modules.GetList()) do
        SEED.StartModule(module)
    end

    IO.Debug(('server: %d module(s) started'):format(#Modules.GetList()))
end)

function SEED.ReloadModuleSettings(moduleName)
    local module = Modules.Get(moduleName)

    if not module then
        return false
    end

    module:ReloadConfigs()
    module:EmitSync('settingsChanged', nil)

    return true
end

SEED.On('player:created', function(player)
    if GlobalCFG.WelcomeMessage then
        player:Notify(GlobalCFG.WelcomeMessage)
    end
end)

SEED.OnNetCb('core:ping', function(playerId, reply)
    reply(true, SEED.BootAt, DB.GetDriver())
end)
