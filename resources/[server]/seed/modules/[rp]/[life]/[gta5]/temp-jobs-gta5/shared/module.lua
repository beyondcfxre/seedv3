--[[
@SEED_LICENSE_HEADER
Copyright (c) 2025 SEED Project. All rights reserved.

This software is proprietary and confidential.
Unauthorized copying of this file, via any medium is strictly prohibited.
Use is subject to license terms and written authorization from SLANTING STUDIOS.
]]

local m = iAm('temp-jobs-gta5')

m.CV_ERRORS = {
    GENERIC = 0x1,
    INVALID_FIELDS = 0x2,
    NO_PHONE = 0x3,
    PHONE_MISMATCH = 0x4,
    ALREADY_APPLIED = 0x5,
    NOT_RECRUITING = 0x6,
    NOT_INTERIM = 0x7,
    ALREADY_MEMBER = 0x8,
    ALREADY_IN_JOB = 0x9,
    SOCIETY_FULL = 0xA,
}

local function isDict(t)
    return type(t) == 'table' and next(t) ~= nil and t[1] == nil
end

local function modelOf(v)
    if type(v) == 'number' or type(v) == 'string' then
        return v
    end

    return nil
end

function m.NormalizeLegacySettings()
    local CFG = m:CFG()

    if type(CFG.Jobs) ~= 'table' and type(CFG.TempJobs) == 'table' then
        local jobs = {}

        for id, job in pairs(CFG.TempJobs) do
            local ped = job.dutyPed or {}
            local vehicle = job.vehicle
            local entry = {
                id = id,
                label = job.label,
                description = job.description,
                blipSprite = job.blip and job.blip.sprite or 1,
                blipColour = job.blip and job.blip.colour or 0,
                blipName = job.blip and job.blip.name or job.label,
                dutyPedModel = modelOf(ped.model),
                dutyPedCoords = ped.coords,
                dutyPedName = ped.name,
                dutyPedOutfitId = ped.npcOutfitId,
                blockMovementClipsetChange = job.blockMovementClipsetChange,
                outfitMale = job.outfit and job.outfit.male,
                outfitFemale = job.outfit and job.outfit.female,
            }

            if vehicle then
                entry.vehicleModel = modelOf(vehicle.model)
                entry.vehiclePlatePrefix = vehicle.platePrefix
                entry.vehicleOutCoords = vehicle.outCoords
                entry.vehiclePutCoords = vehicle.putCoords
                entry.vehicleTrunk = vehicle.trunk
                entry.vehicleLivery = vehicle.livery or 0
            end

            jobs[#jobs + 1] = entry
        end

        table.sort(jobs, function(a, b)
            return tostring(a.id) < tostring(b.id)
        end)

        CFG.Jobs = jobs
    end

    for _, key in ipairs({ 'ValidElectricBoxModels', 'BinModels' }) do
        if isDict(CFG[key]) then
            local list = {}

            for model in pairs(CFG[key]) do
                list[#list + 1] = model
            end

            CFG[key] = list
        end
    end

    if isDict(CFG.Stones) then
        local list = {}

        for stoneType, stone in pairs(CFG.Stones) do
            list[#list + 1] = { type = stoneType, label = stone.label, price = stone.price, weight = stone.weight }
        end

        table.sort(list, function(a, b)
            return (a.price or 0) > (b.price or 0)
        end)

        CFG.Stones = list
    end

    local color = CFG.StoneMarkerColor

    if type(color) == 'table' and color.r == nil and color[1] then
        CFG.StoneMarkerColor = { r = color[1], g = color[2], b = color[3] }
    end

    if type(CFG.RemovedBoxes) == 'table' then
        for i, box in ipairs(CFG.RemovedBoxes) do
            if type(box) ~= 'table' or box.coords == nil then
                CFG.RemovedBoxes[i] = { coords = box }
            end
        end
    end
end

function m.ModelHash(model)
    if type(model) == 'number' then
        return model
    end

    return GetHashKey(model or '')
end