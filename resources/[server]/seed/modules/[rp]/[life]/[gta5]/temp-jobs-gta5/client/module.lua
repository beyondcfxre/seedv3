--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('temp-jobs-gta5')
local CFG = m:CFG()

local tempJobsById = {}
local validElectricBoxModels = {}
local binModels = {}
local treesModels = {}
local stonesModels = {}
local stonesByType = {}

local function indexSettings()
    m.NormalizeLegacySettings()
    table.wipe(tempJobsById)
    table.wipe(validElectricBoxModels)
    table.wipe(binModels)
    table.wipe(treesModels)
    table.wipe(stonesModels)
    table.wipe(stonesByType)

    for _, jobCfg in ipairs(CFG.Jobs or {}) do
        local dutyPedCoords <const> = jobCfg.dutyPedCoords

        local job = {
            label = jobCfg.label,
            description = jobCfg.description,
            blip = { sprite = jobCfg.blipSprite, colour = jobCfg.blipColour ~= 0 and jobCfg.blipColour or nil, name = jobCfg.blipName },
            dutyPed = {
                model = m.ModelHash(jobCfg.dutyPedModel),
                coords = dutyPedCoords,
                name = jobCfg.dutyPedName,
                npcOutfitId = jobCfg.dutyPedOutfitId,
            },
            blockMovementClipsetChange = jobCfg.blockMovementClipsetChange or nil,
            outfit = { male = jobCfg.outfitMale, female = jobCfg.outfitFemale },
        }

        if jobCfg.vehicleModel and jobCfg.vehicleModel ~= '' then
            job.vehicle = {
                model = m.ModelHash(jobCfg.vehicleModel),
                platePrefix = jobCfg.vehiclePlatePrefix,
                outCoords = jobCfg.vehicleOutCoords,
                putCoords = jobCfg.vehiclePutCoords,
                trunk = jobCfg.vehicleTrunk or nil,
                livery = jobCfg.vehicleLivery ~= 0 and jobCfg.vehicleLivery or nil,
            }
        end

        tempJobsById[jobCfg.id] = job
    end

    for _, model in ipairs(CFG.ValidElectricBoxModels or {}) do
        validElectricBoxModels[m.ModelHash(model)] = true
    end

    for _, model in ipairs(CFG.BinModels or {}) do
        binModels[m.ModelHash(model)] = true
    end

    for _, model in ipairs(CFG.TreesModels or {}) do
        treesModels[#treesModels + 1] = m.ModelHash(model)
    end

    for _, model in ipairs(CFG.StonesModel or {}) do
        stonesModels[#stonesModels + 1] = m.ModelHash(model)
    end

    for _, stone in ipairs(CFG.Stones or {}) do
        stonesByType[stone.type] = stone
    end
end

m:On('settingsInit', indexSettings)
m:On('settingsChanged', indexSettings)

function m.GetTempJob(jobId)
    return tempJobsById[jobId]
end

function m.GetTempJobs()
    return tempJobsById
end

function m.IsValidElectricBoxModel(modelHash)
    return validElectricBoxModels[modelHash] == true
end

function m.GetBinModels()
    return binModels
end

function m.GetTreesModels()
    return treesModels
end

function m.GetStonesModels()
    return stonesModels
end

function m.GetStone(stoneType)
    return stonesByType[stoneType]
end

function m.GetStones()
    return stonesByType
end

function m.GetStoneMarkerColor()
    local color <const> = CFG.StoneMarkerColor or {}
    return color.r or 0, color.g or 0, color.b or 0
end

function m.EnsureCarryControlsMode()
    DisableControlAction(0, 22, true)
    DisableControlAction(0, 23, true)
    DisableControlAction(0, 24, true)
    DisableControlAction(0, 25, true)
    DisableControlAction(0, 140, true)
end