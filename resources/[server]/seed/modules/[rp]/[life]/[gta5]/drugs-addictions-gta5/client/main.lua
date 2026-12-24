--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

if not Modules.Get('drugs-addictions-gta5'):CFG().Enabled then
    return
end

local m = iAm('drugs-addictions-gta5')
local CFG = m:CFG()

local drugsMod = Modules.Get('drugs-gta5')

local isConsumingDrug = false
local currentEffectClearFn = nil
local drugLackEffects = {}

local drugsByType = {}
local levelsByDrug = {}
local levelNames = {}

local function indexSettings()
    table.wipe(drugsByType)
    table.wipe(levelsByDrug)
    table.wipe(levelNames)

    for _, drug in ipairs(CFG.Drugs or {}) do
        drugsByType[drug.type] = drug

        local levels = {}
        for _, level in ipairs(drug.levels or {}) do
            levels[level.level] = level.minTimes
        end

        levelsByDrug[drug.type] = levels
    end

    for _, entry in ipairs(CFG.LevelNames or {}) do
        levelNames[entry.level] = entry.name
    end
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', indexSettings)

function m.RegisterDrugLackEffect(drugName, effects)
    drugLackEffects[drugName] = effects
end

local function startDrugAnim(anim, cb, drugType)
    local freeAnimDict <const> = GAME.RequestAnimDict(anim.dict)
    local coords <const> = CPlayer().Coords
    local startTime <const> = anim.startTime ~= nil and anim.startTime or 0
    local duration <const> = drugType == 'weed' and -1 or anim.duration
    TaskPlayAnimAdvanced(CPlayer().Ped, anim.dict, anim.anim, coords.x, coords.y, coords.z, 0.0, 0.0, CPlayer().Heading, 2.0, 2.0, duration, rageE.AF.SECONDARY | rageE.AF.UPPERBODY, startTime)
    freeAnimDict()

    SEED.SetTimeout(anim.duration, function()
        if drugType == 'weed' then
            m:Thread(function()
                local helpText <const> = "Appuyez sur ~INPUT_context_primary~ arrêter de fumer"
                local use <const> = GAME.GetControl('context_primary')

                repeat
                    GAME.HelpText(helpText)
                    Wait(0)
                until use:JustReleased()

                drugsMod:EmitServer('consumedDrug')
                ClearPedTasks(CPlayer().Ped)
                if cb then
                    cb()
                end
            end)
        elseif cb then
            cb()
        end
    end)
end

local function disableControls()
    DisableControlAction(0, 22, true)
    DisableControlAction(0, 23, true)
    DisableControlAction(0, 24, true)
    DisableControlAction(0, 25, true)
    DisableControlAction(0, 140, true)
end

local function getDrugsConsumptions()
    local character = CPlayer.Get('GM').character
    if not character then
        return {}
    end

    character.drugsConsumptions = character.drugsConsumptions or {}

    return character.drugsConsumptions
end

local function updateGmData(drugType)
    local drugsConsumptions = getDrugsConsumptions()
    local data = drugsConsumptions[drugType]

    if not data then
        drugsConsumptions[drugType] = {
            times = 1,
            timeSinceLastConsumption = 0,
            lastConsumptionTimer = GetGameTimer()
        }
    else
        data.times += 1
        data.timeSinceLastConsumption = 0
        data.lastConsumptionTimer = GetGameTimer()
    end
end

local function getDrugAddictionLevel(drugType)
    local consumptions = getDrugsConsumptions()
    local data = consumptions[drugType]
    if not data then
        return 0
    end

    local levels = levelsByDrug[drugType]
    if not levels or not levels[1] then
        return 0
    end

    if data.times >= levels[1] then
        return 1
    end

    return 0

end

local function checkLacks()
    m:ThreadNow(function()
        while true do
            local drugsConsumptions = getDrugsConsumptions()
            local currentTimer = GetGameTimer()

            for drugType, data in pairs(drugsConsumptions) do
                local drugAddictionLevel = getDrugAddictionLevel(drugType)
                if drugAddictionLevel < 1 then
                    goto skip
                end

                if (currentTimer - data.lastConsumptionTimer) > CFG.DependencyStart and not currentEffectClearFn then
                    local effect = drugLackEffects[drugType][drugAddictionLevel]

                    if effect then
                        GAME.Notification(('Vous êtes ~r~en manque~s~ de %s.'):format(drugType))
                        currentEffectClearFn = effect()
                    end
                end

                ::skip::
            end

            Wait(DEV and 1000 or 30 * 1000)
        end
    end)
end

SEED.On('character:hookGmData', function(character)
    local currentTimer = GetGameTimer()

    character.drugsConsumptions = character.drugsConsumptions or {}

    for drugType, data in pairs(character.drugsConsumptions) do
        data.lastConsumptionTimer = currentTimer - ((data.timeSinceLastConsumption or 0) * 1000)
    end
end)

m:OnStop(function()
    if currentEffectClearFn then
        currentEffectClearFn()
        currentEffectClearFn = nil
    end
end)

m:OnStart(function()
    drugsMod:OnNet('consumingDrug', function(drugType)
        if isConsumingDrug then
            return
        end

        isConsumingDrug = true

        local anim = drugsByType[drugType]
        if anim then
            startDrugAnim(anim, function()
                isConsumingDrug = false
                updateGmData(drugType)

                if currentEffectClearFn then
                    currentEffectClearFn()
                    currentEffectClearFn = nil
                    GAME.Notification(('Vous avez ~g~calmé votre manque~s~ de %s.'):format(drugType))
                end
            end, drugType)
        end

        m:ThreadNow(function()
            while isConsumingDrug do
                disableControls()
                Wait(0)
            end
        end)
    end)

    SEED.On('playerSpawned', function(spawn, firstSpawn)
        if not firstSpawn then
            return
        end

        checkLacks()
    end)

    local function getDrugLevelName(drugType, consumptionTimes)
        local levels = levelsByDrug[drugType]
        if not levels then
            return 0
        end

        local lastBiggerLevel = 0
        local levelId = nil

        for level, minPoints in pairs(levels) do
            if consumptionTimes >= minPoints and level > lastBiggerLevel then
                lastBiggerLevel = level
                levelId = level
            end
        end

        return levelNames[levelId] or 'Aucune dépendance'
    end

    RegisterCommand('addictions', function()
        local drugsConsumptions = getDrugsConsumptions()

        for _, drug in ipairs(CFG.Drugs or {}) do
            local consumption = drugsConsumptions[drug.type]
            local times = consumption and consumption.times or 0

            TriggerEvent('chat:addMessage', {
                color = { 172, 119, 255 },
                multiline = true,
                args = { drug.name, getDrugLevelName(drug.type, times) }
            })
        end
    end)

    TriggerEvent('chat:addSuggestion', '/addictions', 'Obtenir des informations sur vos addictions.')
end)